import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../errors/app_failure.dart';
import 'secure_token_store.dart';

/// Raw image response from `GET /images/profile?imageId=...`.
class ImageFetchResult {
  const ImageFetchResult({this.bytes, this.etag, this.notModified = false});

  final Uint8List? bytes;
  final String? etag;
  final bool notModified;
}

/// Callback returning a valid Firebase ID token, refreshing when `forceRefresh` is true.
typedef TokenProvider = Future<String?> Function({bool forceRefresh});

/// Centralized HTTP client with Bearer auth, single-flight 401 refresh, and error mapping.
class ApiClient {
  ApiClient({
    required this.tokenStore,
    Dio? dio,
    this._externalTokenProvider,
    this.onConnectivitySignal,
    this.onSessionExpired,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: AppConfig.apiBaseUrl,
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 15),
               sendTimeout: const Duration(seconds: 20),
               headers: const {'Accept': 'application/json'},
             ),
           );

  final SecureTokenStore tokenStore;
  final Dio _dio;
  final TokenProvider? _externalTokenProvider;
  final void Function(bool isOnline)? onConnectivitySignal;
  final void Function()? onSessionExpired;

  // Deduplicates concurrent token refreshes when multiple requests hit 401 at once.
  Future<String?>? _refreshing;

  /// Resolves the best available Bearer token from Firebase Auth or encrypted storage.
  Future<String?> getToken({bool forceRefresh = false}) async {
    final external = _externalTokenProvider;
    if (external != null) {
      final token = await external(forceRefresh: forceRefresh);
      if (token != null && token.isNotEmpty) {
        if (forceRefresh) {
          await tokenStore.updateTokens(idToken: token);
        }
        return token;
      }
    }

    if (forceRefresh) {
      return _refreshViaRest();
    }
    return (await tokenStore.read())?.idToken;
  }

  /// Refreshes an expired Firebase ID token using the stored refresh token once at a time.
  Future<String?> _refreshViaRest() async {
    return _refreshing ??= _requestRefresh().whenComplete(
      () => _refreshing = null,
    );
  }

  Future<String?> _requestRefresh() async {
    try {
      final stored = await tokenStore.read();
      final refreshToken = stored?.refreshToken;
      if (refreshToken == null ||
          refreshToken.isEmpty ||
          AppConfig.firebaseWebApiKey.isEmpty) {
        return null;
      }

      final refreshDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      final response = await refreshDio.post<Map<String, dynamic>>(
        'https://securetoken.googleapis.com/v1/token?key=${Uri.encodeQueryComponent(AppConfig.firebaseWebApiKey)}',
        data: {'grant_type': 'refresh_token', 'refresh_token': refreshToken},
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final data = response.data;
      final newIdToken = data?['id_token'] as String?;
      final newRefreshToken = data?['refresh_token'] as String?;
      if (newIdToken == null || newIdToken.isEmpty) {
        return null;
      }
      await tokenStore.updateTokens(
        idToken: newIdToken,
        refreshToken: newRefreshToken,
      );
      return newIdToken;
    } catch (_) {
      return null;
    }
  }

  Future<Response<T>> _send<T>(
    Future<Response<T>> Function(Options options) execute, {
    bool authenticated = true,
    Map<String, String>? extraHeaders,
    ResponseType responseType = ResponseType.json,
    ValidateStatus? validateStatus,
    String? contentType,
  }) async {
    var token = authenticated ? await getToken() : null;
    if (authenticated && (token == null || token.isEmpty)) {
      throw AppFailure.unauthorized();
    }

    for (var attempt = 0; ; attempt++) {
      try {
        final response = await execute(
          Options(
            headers: {
              ...?extraHeaders,
              if (token != null) 'Authorization': 'Bearer $token',
            },
            responseType: responseType,
            validateStatus: validateStatus,
            contentType: contentType,
          ),
        );
        onConnectivitySignal?.call(true);
        return response;
      } on DioException catch (error) {
        if (error.type == DioExceptionType.cancel) rethrow;
        if (authenticated && error.response?.statusCode == 401) {
          if (attempt == 0) {
            token = await getToken(forceRefresh: true);
            if (token != null && token.isNotEmpty) continue;
          }
          await tokenStore.clear();
          onSessionExpired?.call();
        }
        throw _mapDioError(error);
      }
    }
  }

  AppFailure _mapDioError(DioException err) {
    final status = err.response?.statusCode;
    if (status != null) {
      onConnectivitySignal?.call(true);
      return AppFailure.fromBackendError(status, err.response?.data);
    }
    if (err.type == DioExceptionType.connectionError ||
        err.type == DioExceptionType.connectionTimeout) {
      // Do not mark device Wi-Fi/internet offline just because the backend port refused a connection.
      return AppFailure.network(
        "Can't reach the Pairly server at ${AppConfig.apiBaseUrl}. Check that the backend is running on this network.",
      );
    }
    if (err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout) {
      return AppFailure.network(
        'The request timed out. Please check your connection and try again.',
      );
    }
    return AppFailure.server();
  }

  Map<String, dynamic> _unwrapMap(Object? body) {
    if (body is Map<String, dynamic>) {
      final inner = body['data'];
      if (inner is Map<String, dynamic>) return inner;
      return body;
    }
    throw AppFailure.server();
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool authenticated = true,
  }) async {
    final response = await _send<dynamic>(
      (options) => _dio.request(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options.copyWith(method: method),
      ),
      authenticated: authenticated,
    );
    return _unwrapMap(response.data);
  }

  /// Hits `GET /matches` (direct JSON array with no envelope and no query parameters).
  Future<List<Map<String, dynamic>>> getMatchesArray({
    CancelToken? cancelToken,
  }) async {
    final res = await _send<dynamic>(
      (options) => _dio.get<dynamic>(
        '/matches',
        options: options,
        cancelToken: cancelToken,
      ),
    );
    final body = res.data;
    if (body is List) {
      return body
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);
    }
    throw AppFailure.server();
  }

  /// Uploads a JPEG/PNG/WebP image using multipart field name `image`.
  Future<Map<String, dynamic>> uploadProfileImage({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
    CancelToken? cancelToken,
  }) async {
    final formData = FormData.fromMap({
      'image': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType.parse(mimeType),
      ),
    });
    final res = await _send<dynamic>(
      (options) => _dio.post<dynamic>(
        '/profiles/me/image',
        data: formData.clone(),
        options: options,
        cancelToken: cancelToken,
      ),
      contentType: 'multipart/form-data',
    );
    return _unwrapMap(res.data);
  }

  /// Fetches authenticated image bytes from `GET /images/profile?imageId=...` with ETag support.
  Future<ImageFetchResult> fetchImageBytes(
    String imageId, {
    String? etag,
    CancelToken? cancelToken,
  }) async {
    final res = await _send<List<int>>(
      (options) => _dio.get<List<int>>(
        '/images/profile',
        queryParameters: {'imageId': imageId},
        options: options,
        cancelToken: cancelToken,
      ),
      extraHeaders: {
        if (etag != null && etag.isNotEmpty) 'If-None-Match': etag,
      },
      responseType: ResponseType.bytes,
      validateStatus: (status) =>
          status != null && ((status >= 200 && status < 300) || status == 304),
    );
    if (res.statusCode == 304) {
      return ImageFetchResult(etag: etag, notModified: true);
    }
    final data = res.data;
    final nextEtag = res.headers.value('etag');
    return ImageFetchResult(
      bytes: data != null ? Uint8List.fromList(data) : null,
      etag: nextEtag,
    );
  }
}

import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../api/api_client.dart';

/// Authenticated per-UID image cache supporting offline display, ETag revalidation, and LRU bounds.
class AuthenticatedImageCache {
  AuthenticatedImageCache({required this._apiClient});

  static const int _maxMemoryEntries = 30;
  static final RegExp _safeImageId = RegExp(r'^[A-Za-z0-9_-]{3,80}$');

  final ApiClient _apiClient;
  final LinkedHashMap<String, Uint8List> _memory = LinkedHashMap();
  final Map<String, String> _etags = <String, String>{};
  final Map<String, Future<Uint8List?>> _inFlight =
      <String, Future<Uint8List?>>{};
  String? _activeUid;

  /// Scopes cached disk files to one authenticated UID; wipes prior data on account switch.
  Future<void> setActiveUid(String? uid) async {
    if (_activeUid == uid) return;
    await clear();
    _activeUid = uid;
  }

  /// Returns cached bytes immediately from memory if already decoded this session.
  Uint8List? peekMemory(String imageId) => _memory[imageId];

  /// Fetches authenticated image bytes with deduplication, disk fallback, and ETag 304 support.
  Future<Uint8List?> getImage(
    String imageId, {
    CancelToken? cancelToken,
  }) async {
    if (!_safeImageId.hasMatch(imageId)) return null;

    final memHit = _memory.remove(imageId);
    if (memHit != null) {
      // Refresh LRU position.
      _memory[imageId] = memHit;
      return memHit;
    }

    final existingRequest = _inFlight[imageId];
    if (existingRequest != null) return existingRequest;

    final future = _loadImage(imageId, cancelToken: cancelToken);
    _inFlight[imageId] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(imageId);
    }
  }

  Future<Uint8List?> _loadImage(
    String imageId, {
    CancelToken? cancelToken,
  }) async {
    final diskBytes = await _readFromDisk(imageId);
    if (diskBytes != null) {
      _putMemory(imageId, diskBytes);
    }

    try {
      final result = await _apiClient.fetchImageBytes(
        imageId,
        etag: diskBytes != null ? _etags[imageId] : null,
        cancelToken: cancelToken,
      );
      if (result.notModified && diskBytes != null) {
        return diskBytes;
      }
      final bytes = result.bytes;
      if (bytes != null && bytes.isNotEmpty) {
        _putMemory(imageId, bytes);
        if (result.etag != null) {
          _etags[imageId] = result.etag!;
        }
        await _writeToDisk(imageId, bytes);
        return bytes;
      }
    } on DioException catch (err) {
      if (err.type == DioExceptionType.cancel) {
        return diskBytes;
      }
    } catch (_) {
      // Serve cached disk bytes when offline or backend unreachable.
    }
    return diskBytes;
  }

  void _putMemory(String imageId, Uint8List bytes) {
    _memory.remove(imageId);
    _memory[imageId] = bytes;
    while (_memory.length > _maxMemoryEntries) {
      _memory.remove(_memory.keys.first);
    }
  }

  Future<Directory?> _userDir() async {
    final uid = _activeUid;
    if (uid == null || uid.isEmpty) return null;
    try {
      final support = await getApplicationSupportDirectory();
      final safeUid = uid.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      return Directory('${support.path}/pairly_images/$safeUid');
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> _readFromDisk(String imageId) async {
    try {
      final dir = await _userDir();
      if (dir == null) return null;
      final file = File('${dir.path}/$imageId.webp');
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeToDisk(String imageId, Uint8List bytes) async {
    try {
      final dir = await _userDir();
      if (dir == null) return;
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final file = File('${dir.path}/$imageId.webp');
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {
      // Disk caching is best-effort for offline display.
    }
  }

  Future<void> clear() async {
    _memory.clear();
    _etags.clear();
    try {
      final support = await getApplicationSupportDirectory();
      final root = Directory('${support.path}/pairly_images');
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    } catch (_) {
      // Ignore cleanup errors on platforms without file support (e.g. widget tests).
    }
  }
}

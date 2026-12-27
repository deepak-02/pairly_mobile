import 'package:equatable/equatable.dart';

/// Categories of user-facing errors returned across repositories and BLoCs.
enum FailureType { network, unauthorized, validation, conflict, server }

/// Immutable error value object that keeps raw exceptions out of UI widgets.
class AppFailure extends Equatable {
  const AppFailure({
    required this.type,
    required this.message,
    this.code,
    this.fieldErrors = const {},
    this.statusCode,
  });

  final FailureType type;
  final String message;
  final String? code;
  final Map<String, String> fieldErrors;
  final int? statusCode;

  factory AppFailure.network([
    String message =
        'Pairly needs an internet connection to load this content. Check your Wi-Fi or mobile data and try again.',
  ]) => AppFailure(
    type: FailureType.network,
    code: 'NETWORK_UNAVAILABLE',
    message: message,
  );

  factory AppFailure.unauthorized([
    String message = 'For your security, please sign in again to continue.',
    String code = 'AUTH_EXPIRED',
  ]) => AppFailure(
    type: FailureType.unauthorized,
    code: code,
    message: message,
    statusCode: 401,
  );

  factory AppFailure.server([
    String message =
        "We couldn't reach the Pairly server. Your changes are still here—try again in a moment.",
    String code = 'SERVER_ERROR',
    int? statusCode,
  ]) => AppFailure(
    type: FailureType.server,
    code: code,
    message: message,
    statusCode: statusCode,
  );

  factory AppFailure.fromBackendError(int? statusCode, Object? data) {
    String? code;
    String? message;
    final fields = <String, String>{};

    if (data is Map) {
      final err = data['error'];
      if (err is Map) {
        code = err['code'] is String ? err['code'] as String : null;
        message = err['message'] is String ? err['message'] as String : null;
        final details = err['details'];
        if (details is List) {
          for (final item in details) {
            if (item is Map &&
                item['field'] is String &&
                item['message'] is String) {
              fields[item['field'] as String] = item['message'] as String;
            }
          }
        }
      }
    }

    final type = switch (statusCode) {
      401 => FailureType.unauthorized,
      403 => FailureType.unauthorized,
      409 => FailureType.conflict,
      400 || 413 || 415 => FailureType.validation,
      _ => FailureType.server,
    };

    final fallback = switch (statusCode) {
      401 => 'For your security, please sign in again to continue.',
      403 => 'Complete your 18+ profile setup to continue.',
      404 => 'The requested item could not be found.',
      409 => 'This action conflicts with an existing record.',
      413 => 'The uploaded image must be 5 MB or smaller.',
      415 => 'Only JPEG, PNG, and WebP images are supported.',
      429 => 'Too many requests. Please wait a moment and try again.',
      _ =>
        "We couldn't reach the Pairly server. Your changes are still here—try again in a moment.",
    };

    return AppFailure(
      type: type,
      code: code ?? 'HTTP_${statusCode ?? 0}',
      message: (message != null && message.trim().isNotEmpty)
          ? message.trim()
          : fallback,
      fieldErrors: fields,
      statusCode: statusCode,
    );
  }

  @override
  List<Object?> get props => [type, message, code, fieldErrors, statusCode];
}

import 'package:firebase_core/firebase_core.dart';

/// Single place to configure the Pairly backend URL.
abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://129.225.74.146:5001',
  );

  /// Public Firebase Web API key used as a fallback for token refresh REST calls.
  static String get firebaseWebApiKey => Firebase.app().options.apiKey;

  /// Rewrites localhost backend image URLs to match `apiBaseUrl`.
  static String? resolveImageUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) return null;
    if (parsed.host == 'localhost' || parsed.host == '127.0.0.1') {
      final base = Uri.parse(apiBaseUrl);
      return parsed
          .replace(
            scheme: base.scheme,
            host: base.host,
            port: base.hasPort ? base.port : null,
          )
          .toString();
    }
    return trimmed;
  }

  static String? extractImageId(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    final id = Uri.tryParse(rawUrl)?.queryParameters['imageId'];
    return (id == null || id.isEmpty) ? null : id;
  }

  static String imageUrlForId(String imageId) =>
      '$apiBaseUrl/images/profile?imageId=${Uri.encodeQueryComponent(imageId)}';
}

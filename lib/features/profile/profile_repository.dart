import 'dart:typed_data';

import '../../core/api/api_client.dart';
import '../../core/cache/session_cache.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_failure.dart';
import '../../utils/input_validators.dart';
import 'models/user_profile.dart';

/// Uploaded image result returned by `POST /profiles/me/image`.
class UploadedImageResult {
  const UploadedImageResult({required this.imageId, required this.imageUrl});

  final String? imageId;
  final String? imageUrl;
}

class ProfileRepository {
  ProfileRepository({required this._apiClient, required this._sessionCache});

  final ApiClient _apiClient;
  final SessionCache _sessionCache;
  UserProfile? _cached;
  Future<UserProfile> _save(UserProfile profile) async {
    _cached = profile;
    await _sessionCache.saveProfile(profile.uid, profile.toCacheJson());
    return profile;
  }

  Future<UserProfile> fetchProfile({required String uid}) async {
    try {
      final data = await _apiClient.request('GET', '/profiles/me');
      if (data['profileComplete'] != true) {
        throw AppFailure.server(
          'Please finish setting up your profile first.',
          'ONBOARDING_REQUIRED',
          403,
        );
      }
      return _save(UserProfile.fromJson(data));
    } on AppFailure catch (failure) {
      if (failure.type == FailureType.network) {
        final offline = _sessionCache.readProfile(uid);
        if (offline != null && offline['profileComplete'] == true) {
          final profile = UserProfile.fromJson(offline);
          _cached = profile;
          return profile;
        }
      }
      rethrow;
    }
  }

  Future<UserProfile> createProfile({
    required String fullName,
    DateTime? dateOfBirth,
    required String gender,
    required String city,
    required String bio,
    required List<String> interests,
  }) async {
    final payload = <String, dynamic>{
      'fullName': fullName.trim(),
      if (dateOfBirth != null)
        'dob': InputValidators.formatIsoDate(dateOfBirth),
      'gender': gender,
      'city': city.trim(),
      'bio': bio.trim(),
      'interests': interests,
    };
    final data = await _apiClient.request(
      'POST',
      '/profiles/me',
      data: payload,
    );
    return _save(UserProfile.fromJson(data));
  }

  Future<UserProfile> updateProfile({
    required String fullName,
    required String gender,
    required String city,
    required String bio,
    required List<String> interests,
  }) async {
    final data = await _apiClient.request(
      'PATCH',
      '/profiles/me',
      data: {
        'fullName': fullName.trim(),
        'gender': gender,
        'city': city.trim(),
        'bio': bio.trim(),
        'interests': interests,
      },
    );
    return _save(UserProfile.fromJson(data));
  }

  Future<UploadedImageResult> uploadImage({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) async {
    final data = await _apiClient.uploadProfileImage(
      bytes: bytes,
      filename: filename,
      mimeType: mimeType,
    );
    final imageId = data['imageId'] as String?;
    final imageUrl = AppConfig.resolveImageUrl(data['imageUrl'] as String?);
    final current = _cached;
    if (current != null) {
      await _save(current.copyWith(imageId: imageId, imageUrl: imageUrl));
    }
    return UploadedImageResult(imageId: imageId, imageUrl: imageUrl);
  }

  Future<void> removeImage() async {
    await _apiClient.request('DELETE', '/profiles/me/image');
    final current = _cached;
    if (current != null) {
      await _save(current.copyWith(clearImage: true));
    }
  }

  void clear() {
    _cached = null;
  }
}

import 'package:equatable/equatable.dart';

import '../../../core/config/app_config.dart';

/// Sanitized public profile shown on Discover cards (never includes email, DOB, or full name).
class DiscoverProfile extends Equatable {
  const DiscoverProfile({
    required this.uid,
    required this.firstName,
    required this.age,
    required this.gender,
    required this.city,
    required this.bio,
    required this.interests,
    this.imageId,
    this.imageUrl,
  });

  final String uid;
  final String firstName;
  final int age;
  final String gender;
  final String city;
  final String bio;
  final List<String> interests;
  final String? imageId;
  final String? imageUrl;

  factory DiscoverProfile.fromJson(Map<String, dynamic> json) {
    final resolvedUrl = AppConfig.resolveImageUrl(json['imageUrl'] as String?);
    final rawId = json['imageId'] as String?;
    final imageId = (rawId != null && rawId.isNotEmpty)
        ? rawId
        : AppConfig.extractImageId(resolvedUrl);

    final rawInterests = json['interests'];
    final interests = rawInterests is List
        ? rawInterests.whereType<String>().toList(growable: false)
        : const <String>[];

    return DiscoverProfile(
      uid: (json['uid'] as String?) ?? '',
      firstName: (json['firstName'] as String?) ?? '',
      age: (json['age'] as num?)?.toInt() ?? 18,
      gender: (json['gender'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      bio: (json['bio'] as String?) ?? '',
      interests: interests,
      imageId: imageId,
      imageUrl: resolvedUrl,
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'uid': uid,
    'firstName': firstName,
    'age': age,
    'gender': gender,
    'city': city,
    'bio': bio,
    'interests': interests,
    'imageId': imageId,
    'imageUrl': imageUrl,
  };

  @override
  List<Object?> get props => [
    uid,
    firstName,
    age,
    gender,
    city,
    bio,
    interests,
    imageId,
    imageUrl,
  ];
}

/// Decision recorded for a target profile in Discover.
enum DiscoverDecision { accept, decline }

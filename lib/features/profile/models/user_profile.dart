import 'package:equatable/equatable.dart';

import '../../../constants/profile_options.dart';
import '../../../core/config/app_config.dart';
import '../../../utils/input_validators.dart';

/// Immutable profile model representing the signed-in user's editable and derived fields.
class UserProfile extends Equatable {
  const UserProfile({
    required this.uid,
    required this.fullName,
    required this.age,
    this.dateOfBirth,
    required this.gender,
    required this.city,
    required this.bio,
    required this.interests,
    this.imageId,
    this.imageUrl,
    required this.profileComplete,
  });

  final String uid;
  final String fullName;
  final int age;
  final DateTime? dateOfBirth;
  final String gender;
  final String city;
  final String bio;
  final List<String> interests;
  final String? imageId;
  final String? imageUrl;
  final bool profileComplete;

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'You';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawUrl = json['imageUrl'] as String?;
    final resolvedUrl = AppConfig.resolveImageUrl(rawUrl);
    final rawImageId = json['imageId'] as String?;
    final imageId = (rawImageId != null && rawImageId.isNotEmpty)
        ? rawImageId
        : AppConfig.extractImageId(resolvedUrl);

    final rawInterests = json['interests'];
    final interests = rawInterests is List
        ? rawInterests.whereType<String>().toList(growable: false)
        : const <String>[];

    return UserProfile(
      uid: (json['uid'] as String?) ?? '',
      fullName: (json['fullName'] as String?) ?? '',
      age: (json['age'] as num?)?.toInt() ?? 18,
      dateOfBirth: InputValidators.parseIsoDate(json['dob']),
      gender: (json['gender'] as String?) ?? ProfileOptions.genderOptions.first,
      city: (json['city'] as String?) ?? '',
      bio: (json['bio'] as String?) ?? '',
      interests: interests,
      imageId: imageId,
      imageUrl: resolvedUrl,
      profileComplete: json['profileComplete'] == true,
    );
  }

  Map<String, dynamic> toCacheJson() => {
    'uid': uid,
    'fullName': fullName,
    'age': age,
    'gender': gender,
    'city': city,
    'bio': bio,
    'interests': interests,
    'imageId': imageId,
    'imageUrl': imageUrl,
    'profileComplete': profileComplete,
  };

  /// Creates an updated copy while keeping DOB and age immutable from client edits.
  UserProfile copyWith({
    String? fullName,
    String? gender,
    String? city,
    String? bio,
    List<String>? interests,
    String? imageId,
    String? imageUrl,
    bool clearImage = false,
    bool? profileComplete,
  }) {
    return UserProfile(
      uid: uid,
      fullName: fullName ?? this.fullName,
      age: age,
      dateOfBirth: dateOfBirth,
      gender: gender ?? this.gender,
      city: city ?? this.city,
      bio: bio ?? this.bio,
      interests: interests ?? this.interests,
      imageId: clearImage ? null : (imageId ?? this.imageId),
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      profileComplete: profileComplete ?? this.profileComplete,
    );
  }

  @override
  List<Object?> get props => [
    uid,
    fullName,
    age,
    dateOfBirth,
    gender,
    city,
    bio,
    interests,
    imageId,
    imageUrl,
    profileComplete,
  ];
}

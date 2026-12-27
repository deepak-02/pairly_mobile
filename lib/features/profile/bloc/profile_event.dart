part of 'profile_bloc.dart';

@immutable
sealed class ProfileEvent {}

class ProfileLoadRequested extends ProfileEvent {
  final String uid;

  ProfileLoadRequested({required this.uid});
}

class ProfileCreateRequested extends ProfileEvent {
  final String fullName;
  final DateTime? dateOfBirth;
  final String gender;
  final String city;
  final String bio;
  final List<String> interests;
  final Uint8List? pendingImageBytes;
  final String? pendingImageFilename;
  final String? pendingImageMimeType;

  ProfileCreateRequested({
    required this.fullName,
    this.dateOfBirth,
    required this.gender,
    required this.city,
    required this.bio,
    required this.interests,
    this.pendingImageBytes,
    this.pendingImageFilename,
    this.pendingImageMimeType,
  });
}

class ProfileUpdateRequested extends ProfileEvent {
  final String fullName;
  final String gender;
  final String city;
  final String bio;
  final List<String> interests;

  ProfileUpdateRequested({
    required this.fullName,
    required this.gender,
    required this.city,
    required this.bio,
    required this.interests,
  });
}

class ProfileImageUploadRequested extends ProfileEvent {
  final Uint8List bytes;
  final String filename;
  final String mimeType;

  ProfileImageUploadRequested({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });
}

class ProfileImageRemoveRequested extends ProfileEvent {}

class ProfileFeedbackCleared extends ProfileEvent {}

class ProfileCleared extends ProfileEvent {}

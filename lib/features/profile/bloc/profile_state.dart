part of 'profile_bloc.dart';

@immutable
sealed class ProfileState {}

final class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileSaving extends ProfileState {
  final UserProfile? profile;

  ProfileSaving({this.profile});
}

class ProfileImageUpdating extends ProfileState {
  final UserProfile? profile;

  ProfileImageUpdating({this.profile});
}

class ProfileLoaded extends ProfileState {
  final UserProfile profile;

  ProfileLoaded({required this.profile});
}

class ProfileSaved extends ProfileState {
  final UserProfile profile;
  final String? message;
  final String? warningMessage;

  ProfileSaved({required this.profile, this.message, this.warningMessage});
}

class ProfileError extends ProfileState {
  final String message;
  final UserProfile? profile;

  ProfileError({required this.message, this.profile});
}

/// Helper to read the latest known profile regardless of concrete state subtype.
UserProfile? profileFromState(ProfileState state) => switch (state) {
  ProfileLoaded(:final profile) => profile,
  ProfileSaved(:final profile) => profile,
  ProfileSaving(:final profile) => profile,
  ProfileImageUpdating(:final profile) => profile,
  ProfileError(:final profile) => profile,
  _ => null,
};

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_failure.dart';
import '../profile_repository.dart';
import '../models/user_profile.dart';

part 'profile_event.dart';
part 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final ProfileRepository _repository;

  ProfileBloc({required this._repository}) : super(ProfileInitial()) {
    // ── Load Profile ──────────────────────────────────────────────────────────
    on<ProfileLoadRequested>((event, emit) async {
      try {
        emit(ProfileLoading());
        final profile = await _repository.fetchProfile(uid: event.uid);
        emit(ProfileLoaded(profile: profile));
      } on AppFailure catch (failure) {
        emit(ProfileError(message: failure.message));
      } catch (e) {
        debugPrint('Load profile failed (${e.runtimeType})');
        emit(ProfileError(message: AppFailure.server().message));
      }
    });

    // ── Create Profile (Onboarding) ───────────────────────────────────────────
    on<ProfileCreateRequested>((event, emit) async {
      if (state is ProfileSaving) return;
      try {
        emit(ProfileSaving(profile: profileFromState(state)));
        var created = await _repository.createProfile(
          fullName: event.fullName,
          dateOfBirth: event.dateOfBirth,
          gender: event.gender,
          city: event.city,
          bio: event.bio,
          interests: event.interests,
        );

        String? photoWarning;
        final bytes = event.pendingImageBytes;
        if (bytes != null && bytes.isNotEmpty) {
          try {
            final uploaded = await _repository.uploadImage(
              bytes: bytes,
              filename: event.pendingImageFilename ?? 'photo.jpg',
              mimeType: event.pendingImageMimeType ?? 'image/jpeg',
            );
            created = created.copyWith(
              imageId: uploaded.imageId,
              imageUrl: uploaded.imageUrl,
            );
          } on AppFailure catch (uploadErr) {
            photoWarning =
                'Profile saved, but photo upload failed (${uploadErr.message}). You can add it from Edit Profile.';
          }
        }

        emit(ProfileSaved(profile: created, warningMessage: photoWarning));
      } on AppFailure catch (failure) {
        emit(ProfileError(message: failure.message));
      } catch (e) {
        debugPrint('Create profile failed (${e.runtimeType})');
        emit(ProfileError(message: AppFailure.server().message));
      }
    });

    // ── Update Profile ────────────────────────────────────────────────────────
    on<ProfileUpdateRequested>((event, emit) async {
      if (state is ProfileSaving) return;
      final current = profileFromState(state);
      try {
        emit(ProfileSaving(profile: current));
        final saved = await _repository.updateProfile(
          fullName: event.fullName,
          gender: event.gender,
          city: event.city,
          bio: event.bio,
          interests: event.interests,
        );
        emit(ProfileSaved(profile: saved, message: 'Profile updated.'));
      } on AppFailure catch (failure) {
        emit(ProfileError(message: failure.message, profile: current));
      } catch (e) {
        debugPrint('Update profile failed (${e.runtimeType})');
        emit(
          ProfileError(message: AppFailure.server().message, profile: current),
        );
      }
    });

    // ── Upload Profile Image ──────────────────────────────────────────────────
    on<ProfileImageUploadRequested>((event, emit) async {
      if (state is ProfileImageUpdating) return;
      final current = profileFromState(state);
      try {
        emit(ProfileImageUpdating(profile: current));
        final uploaded = await _repository.uploadImage(
          bytes: event.bytes,
          filename: event.filename,
          mimeType: event.mimeType,
        );
        final updated = current?.copyWith(
          imageId: uploaded.imageId,
          imageUrl: uploaded.imageUrl,
        );
        if (updated != null) {
          emit(
            ProfileSaved(profile: updated, message: 'Profile photo updated.'),
          );
        } else {
          emit(ProfileInitial());
        }
      } on AppFailure catch (failure) {
        emit(ProfileError(message: failure.message, profile: current));
      } catch (e) {
        debugPrint('Upload image failed (${e.runtimeType})');
        emit(
          ProfileError(message: AppFailure.server().message, profile: current),
        );
      }
    });

    // ── Remove Profile Image ──────────────────────────────────────────────────
    on<ProfileImageRemoveRequested>((event, emit) async {
      if (state is ProfileImageUpdating) return;
      final current = profileFromState(state);
      try {
        emit(ProfileImageUpdating(profile: current));
        await _repository.removeImage();
        final updated = current?.copyWith(clearImage: true);
        if (updated != null) {
          emit(
            ProfileSaved(profile: updated, message: 'Profile photo removed.'),
          );
        } else {
          emit(ProfileInitial());
        }
      } on AppFailure catch (failure) {
        emit(ProfileError(message: failure.message, profile: current));
      } catch (e) {
        debugPrint('Remove image failed (${e.runtimeType})');
        emit(
          ProfileError(message: AppFailure.server().message, profile: current),
        );
      }
    });

    // ── Clear Feedback ────────────────────────────────────────────────────────
    on<ProfileFeedbackCleared>((event, emit) {
      final current = profileFromState(state);
      if (current != null && (state is ProfileSaved || state is ProfileError)) {
        emit(ProfileLoaded(profile: current));
      }
    });

    // ── Clear Session Profile ─────────────────────────────────────────────────
    on<ProfileCleared>((event, emit) {
      _repository.clear();
      emit(ProfileInitial());
    });
  }
}

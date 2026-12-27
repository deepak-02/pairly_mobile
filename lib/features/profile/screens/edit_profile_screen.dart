import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/bloc/connectivity_cubit.dart';
import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_app_bar.dart';
import '../../../widgets/pairly_avatar.dart';
import '../../../widgets/pairly_status_banner.dart';
import '../bloc/profile_bloc.dart';
import '../models/user_profile.dart';
import '../widgets/pairly_photo_picker_sheet.dart';
import '../widgets/profile_form.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final UserProfile? _initialProfile;
  @override
  void initState() {
    super.initState();
    _initialProfile = profileFromState(context.read<ProfileBloc>().state);
  }

  Future<void> _selectPhoto(String? currentImageId) async {
    final isOnline = context.read<ConnectivityCubit>().state.isOnline;
    if (!isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reconnect to the internet to update your photo.'),
        ),
      );
      return;
    }

    final action = await showPairlyPhotoPickerSheet(
      context,
      hasExistingPhoto: currentImageId != null,
    );
    if (action == null || !mounted) return;

    final bloc = context.read<ProfileBloc>();
    if (action.removed) {
      bloc.add(ProfileImageRemoveRequested());
      return;
    }

    final bytes = action.bytes;
    if (bytes != null && bytes.isNotEmpty) {
      bloc.add(
        ProfileImageUploadRequested(
          bytes: bytes,
          filename: action.filename ?? 'profile.jpg',
          mimeType: action.mimeType ?? 'image/jpeg',
        ),
      );
    }
  }

  void _goBack() {
    context.read<ProfileBloc>().add(ProfileFeedbackCleared());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          context.read<ProfileBloc>().add(ProfileFeedbackCleared());
        }
      },
      child: Scaffold(
        appBar: PairlyAppBar(
          leading: IconButton(
            tooltip: 'Back to Profile',
            icon: const Icon(Icons.arrow_back, size: 22),
            onPressed: _goBack,
          ),
          title: Text('Edit Profile', style: context.textTheme.headlineMedium),
        ),
        body: SafeArea(
          top: false,
          child: BlocBuilder<ProfileBloc, ProfileState>(
            builder: (context, state) {
              final profile = profileFromState(state) ?? _initialProfile;
              final isSaving = state is ProfileSaving;
              final isUploadingImage = state is ProfileImageUpdating;
              final successMessage = state is ProfileSaved
                  ? state.message
                  : null;
              final errorMessage = state is ProfileError ? state.message : null;
              final age = profile?.age;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(PairlySpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (successMessage != null) ...[
                      PairlyStatusBanner(
                        message: successMessage,
                        variant: PairlyBannerVariant.success,
                      ),
                      const SizedBox(height: PairlySpacing.md),
                    ] else if (errorMessage != null) ...[
                      PairlyStatusBanner(
                        message: errorMessage,
                        variant: PairlyBannerVariant.error,
                      ),
                      const SizedBox(height: PairlySpacing.md),
                    ],
                    Center(
                      child: PairlyEditableAvatar(
                        imageId: profile?.imageId,
                        semanticLabel: 'Profile photo',
                        isUploading: isUploadingImage,
                        caption: isUploadingImage
                            ? 'Uploading photo...'
                            : 'Tap to change or remove photo',
                        onTap: isSaving
                            ? () {}
                            : () => _selectPhoto(profile?.imageId),
                      ),
                    ),
                    const SizedBox(height: PairlySpacing.md),
                    ProfileForm.edit(
                      profile: _initialProfile,
                      isSaving: isSaving,
                      age: age,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../theme/theme_tokens.dart';
import '../../../utils/input_validators.dart';
import '../../../widgets/pairly_avatar.dart';
import '../../../widgets/pairly_status_banner.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/models/auth_user.dart';
import '../bloc/profile_bloc.dart';
import '../widgets/pairly_photo_picker_sheet.dart';
import '../widgets/profile_form.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key, required this.authUser});

  final AuthUser authUser;

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  PhotoPickerAction? _pendingPhoto;
  Future<void> _selectPhoto() async {
    final action = await showPairlyPhotoPickerSheet(
      context,
      hasExistingPhoto: _pendingPhoto?.bytes != null,
    );
    if (action == null || !mounted) return;
    setState(() {
      _pendingPhoto = action.removed ? null : action;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final dob = widget.authUser.dateOfBirth;
    final calculatedAge = dob != null
        ? InputValidators.calculateAge(dob)
        : null;

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<ProfileBloc, ProfileState>(
          listenWhen: (prev, curr) =>
              prev is! ProfileSaved && curr is ProfileSaved,
          listener: (context, state) {
            if (state is ProfileSaved && state.warningMessage != null) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.warningMessage!)));
            }
            context.read<AuthBloc>().add(OnboardingCompleted());
          },
          builder: (context, state) {
            final isSaving = state is ProfileSaving;
            final errorMessage = state is ProfileError ? state.message : null;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(PairlySpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'STEP 1 OF 1 · PROFILE SETUP',
                    style: context.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: PairlySpacing.xs),
                  Text(
                    'Complete your profile',
                    style: context.textTheme.headlineLarge,
                  ),
                  const SizedBox(height: PairlySpacing.xs),
                  Text(
                    'This is what people see when you appear in Discover. Your email and date of birth stay private.',
                    style: context.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: PairlySpacing.lg),
                  if (errorMessage != null) ...[
                    PairlyStatusBanner(
                      message: errorMessage,
                      variant: PairlyBannerVariant.error,
                    ),
                    const SizedBox(height: PairlySpacing.md),
                  ],
                  Center(
                    child: PairlyEditableAvatar(
                      localBytes: _pendingPhoto?.bytes,
                      semanticLabel: 'Selected profile photo',
                      caption: _pendingPhoto?.bytes != null
                          ? 'Tap to change or remove photo'
                          : 'Optional photo · JPEG, PNG, or WebP (max 5 MB)',
                      onTap: isSaving ? () {} : _selectPhoto,
                    ),
                  ),
                  const SizedBox(height: PairlySpacing.lg),
                  ProfileForm.create(
                    isSaving: isSaving,
                    age: calculatedAge,
                    dateOfBirth: dob,
                    photo: _pendingPhoto,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

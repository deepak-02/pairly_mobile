import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../constants/profile_options.dart';
import '../../../core/bloc/connectivity_cubit.dart';
import '../../../theme/theme_tokens.dart';
import '../../../utils/input_validators.dart';
import 'pairly_age_readout.dart';
import '../../../widgets/pairly_button.dart';
import '../../../widgets/pairly_chip.dart';
import 'pairly_gender_selector.dart';
import 'pairly_photo_picker_sheet.dart';
import '../../../widgets/pairly_text_field.dart';
import '../bloc/profile_bloc.dart';
import '../models/user_profile.dart';

class ProfileForm extends StatefulWidget {
  const ProfileForm.create({
    super.key,
    required this.dateOfBirth,
    required this.photo,
    required this.isSaving,
    required this.age,
  }) : editing = false,
       profile = null;
  const ProfileForm.edit({
    super.key,
    required this.profile,
    required this.isSaving,
    required this.age,
  }) : editing = true,
       dateOfBirth = null,
       photo = null;
  final bool editing;
  final bool isSaving;
  final int? age;
  final DateTime? dateOfBirth;
  final UserProfile? profile;
  final PhotoPickerAction? photo;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final _nameController = TextEditingController(
    text: widget.profile?.fullName,
  );
  late final _cityController = TextEditingController(
    text: widget.profile?.city,
  );
  late final _bioController = TextEditingController(text: widget.profile?.bio);
  late String _selectedGender =
      widget.profile?.gender ?? ProfileOptions.genderOptions.first;
  late final Set<String> _selectedInterests = widget.editing
      ? {...?widget.profile?.interests}
      : {'Coffee', 'Photography', 'Books'};
  bool _hasSubmitted = false;
  String? get _nameError =>
      InputValidators.validateFullName(_nameController.text);
  String? get _cityError => InputValidators.validateCity(_cityController.text);
  String? get _bioError => InputValidators.validateBio(_bioController.text);
  String? get _interestsError =>
      InputValidators.validateInterests(_selectedInterests.toList());

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _toggleInterest(String interest) {
    setState(() {
      if (!_selectedInterests.add(interest)) {
        _selectedInterests.remove(interest);
      }
    });
  }

  void _revalidateIfNeeded() {
    if (widget.editing) {
      context.read<ProfileBloc>().add(ProfileFeedbackCleared());
    }
    if (_hasSubmitted) setState(() {});
  }

  void _saveProfile() {
    if (widget.editing && widget.profile == null) return;
    if (!context.read<ConnectivityCubit>().state.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.editing
                ? 'Reconnect to the internet to save profile changes.'
                : 'Connect to the internet to save your profile.',
          ),
        ),
      );
      return;
    }
    setState(() => _hasSubmitted = true);
    if (_nameError != null ||
        _cityError != null ||
        _bioError != null ||
        _interestsError != null) {
      return;
    }
    final bloc = context.read<ProfileBloc>();
    if (widget.editing) {
      bloc.add(
        ProfileUpdateRequested(
          fullName: _nameController.text.trim(),
          gender: _selectedGender,
          city: _cityController.text.trim(),
          bio: _bioController.text.trim(),
          interests: _selectedInterests.toList(growable: false),
        ),
      );
    } else {
      bloc.add(
        ProfileCreateRequested(
          fullName: _nameController.text.trim(),
          dateOfBirth: widget.dateOfBirth,
          gender: _selectedGender,
          city: _cityController.text.trim(),
          bio: _bioController.text.trim(),
          interests: _selectedInterests.toList(growable: false),
          pendingImageBytes: widget.photo?.bytes,
          pendingImageFilename: widget.photo?.filename,
          pendingImageMimeType: widget.photo?.mimeType,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = widget.isSaving;
    final scheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: PairlyTextField(
                label: 'Full name',
                controller: _nameController,
                hintText: widget.editing ? null : 'Your name',
                errorText: !_hasSubmitted ? null : _nameError,
                maxLength: InputValidators.maxNameLength,
                textInputAction: TextInputAction.next,
                enabled: !isSaving,
                onChanged: (_) => _revalidateIfNeeded(),
              ),
            ),
            const SizedBox(width: PairlySpacing.sm),
            Expanded(flex: 1, child: PairlyAgeReadout(age: widget.age)),
          ],
        ),
        const SizedBox(height: PairlySpacing.md),
        PairlyGenderSelector(
          options: ProfileOptions.genderOptions,
          selectedValue: _selectedGender,
          onSelected: (value) {
            if (isSaving) return;
            if (widget.editing) {
              context.read<ProfileBloc>().add(ProfileFeedbackCleared());
            }
            setState(() => _selectedGender = value);
          },
        ),
        const SizedBox(height: PairlySpacing.md),
        PairlyTextField(
          label: 'City',
          controller: _cityController,
          hintText: widget.editing ? null : 'Where are you based?',
          errorText: !_hasSubmitted ? null : _cityError,
          maxLength: InputValidators.maxCityLength,
          textInputAction: TextInputAction.next,
          enabled: !isSaving,
          onChanged: (_) => _revalidateIfNeeded(),
        ),
        const SizedBox(height: PairlySpacing.md),
        PairlyTextField(
          label: 'Short bio',
          controller: _bioController,
          hintText: widget.editing ? null : 'A short line about what you enjoy',
          errorText: !_hasSubmitted ? null : _bioError,
          maxLines: 3,
          maxLength: InputValidators.maxBioLength,
          showCounter: true,
          enabled: !isSaving,
          onChanged: (_) => _revalidateIfNeeded(),
        ),
        const SizedBox(height: PairlySpacing.md),
        Text('Interests', style: context.textTheme.labelMedium),
        const SizedBox(height: PairlySpacing.sm),
        Wrap(
          spacing: PairlySpacing.sm,
          runSpacing: PairlySpacing.sm,
          children: [
            for (final interest in ProfileOptions.availableInterests)
              PairlySelectableChip(
                label: interest,
                selected: _selectedInterests.contains(interest),
                onTap: isSaving ? () {} : () => _toggleInterest(interest),
              ),
          ],
        ),
        if (_hasSubmitted && _interestsError != null) ...[
          const SizedBox(height: PairlySpacing.xs),
          Text(
            _interestsError!,
            style: context.textTheme.labelSmall?.copyWith(color: scheme.error),
          ),
        ],
        SizedBox(height: widget.editing ? PairlySpacing.lg : PairlySpacing.xl),
        PairlyButton(
          label: widget.editing ? 'Save Profile' : 'Save & Start Discovering',
          loadingLabel: 'Saving...',
          isLoading: isSaving,
          expand: true,
          onPressed: isSaving ? null : _saveProfile,
        ),
        const SizedBox(height: PairlySpacing.md),
      ],
    );
  }
}

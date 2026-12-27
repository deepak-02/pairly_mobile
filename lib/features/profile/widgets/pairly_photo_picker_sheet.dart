import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../theme/theme_tokens.dart';

/// Result returned from the profile photo bottom sheet.
class PhotoPickerAction {
  const PhotoPickerAction.picked({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  }) : removed = false;

  const PhotoPickerAction.remove()
    : bytes = null,
      filename = null,
      mimeType = null,
      removed = true;

  final Uint8List? bytes;
  final String? filename;
  final String? mimeType;
  final bool removed;
}

const int _maxImageBytes = 5 * 1024 * 1024;

Future<PhotoPickerAction?> showPairlyPhotoPickerSheet(
  BuildContext context, {
  required bool hasExistingPhoto,
}) {
  return showModalBottomSheet<PhotoPickerAction>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final scheme = sheetContext.colorScheme;

      Future<void> pick(ImageSource source) async {
        try {
          final picker = ImagePicker();
          final file = await picker.pickImage(
            source: source,
            maxWidth: 1200,
            maxHeight: 1200,
            imageQuality: 85,
          );
          if (file == null || !sheetContext.mounted) return;

          final bytes = await file.readAsBytes();
          if (!sheetContext.mounted) return;

          if (bytes.isEmpty) {
            _showSheetError(sheetContext, 'Selected image is empty.');
            return;
          }
          if (bytes.length > _maxImageBytes) {
            _showSheetError(sheetContext, 'Choose an image smaller than 5 MB.');
            return;
          }

          final lower = file.name.toLowerCase();
          final String mimeType;
          if (lower.endsWith('.png')) {
            mimeType = 'image/png';
          } else if (lower.endsWith('.webp')) {
            mimeType = 'image/webp';
          } else if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
            mimeType = 'image/jpeg';
          } else {
            // System photo picker can omit extensions; default JPEG and let backend sniff bytes.
            mimeType = 'image/jpeg';
          }

          Navigator.of(sheetContext).pop(
            PhotoPickerAction.picked(
              bytes: bytes,
              filename: file.name.isNotEmpty ? file.name : 'profile.jpg',
              mimeType: mimeType,
            ),
          );
        } catch (_) {
          if (!sheetContext.mounted) return;
          _showSheetError(
            sheetContext,
            'Could not open photo picker. Check camera or gallery permissions.',
          );
        }
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            PairlySpacing.xl,
            PairlySpacing.xs,
            PairlySpacing.xl,
            PairlySpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Profile photo',
                style: sheetContext.textTheme.headlineMedium,
              ),
              const SizedBox(height: PairlySpacing.xs),
              Text(
                'Upload a JPEG, PNG, or WebP photo up to 5 MB.',
                style: sheetContext.textTheme.bodyMedium,
              ),
              const SizedBox(height: PairlySpacing.md),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: PairlyRadius.mdAll),
                leading: Icon(
                  Icons.photo_library_outlined,
                  color: scheme.primary,
                ),
                title: Text(
                  'Choose from gallery',
                  style: sheetContext.textTheme.titleMedium,
                ),
                onTap: () => pick(ImageSource.gallery),
              ),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: PairlyRadius.mdAll),
                leading: Icon(
                  Icons.photo_camera_outlined,
                  color: scheme.primary,
                ),
                title: Text(
                  'Take a photo',
                  style: sheetContext.textTheme.titleMedium,
                ),
                onTap: () => pick(ImageSource.camera),
              ),
              if (hasExistingPhoto)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: PairlyRadius.mdAll,
                  ),
                  leading: Icon(Icons.delete_outline, color: scheme.error),
                  title: Text(
                    'Remove photo',
                    style: sheetContext.textTheme.titleMedium?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                  onTap: () => Navigator.of(
                    sheetContext,
                  ).pop(const PhotoPickerAction.remove()),
                ),
            ],
          ),
        ),
      );
    },
  );
}

void _showSheetError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

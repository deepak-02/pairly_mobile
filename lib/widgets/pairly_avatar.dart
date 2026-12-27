import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/theme_tokens.dart';
import 'pairly_auth_image.dart';

/// Circular profile avatar rendering an authenticated backend image or clean icon fallback.
class PairlyAvatar extends StatelessWidget {
  const PairlyAvatar({
    super.key,
    this.imageId,
    this.localBytes,
    required this.size,
    required this.semanticLabel,
    this.borderWidth = 1,
    this.borderColor,
  });

  final String? imageId;
  final Uint8List? localBytes;
  final double size;
  final String semanticLabel;
  final double borderWidth;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodePx = (size * dpr).round().clamp(48, 640);

    return Semantics(
      label: semanticLabel,
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.surfaceContainerHigh,
          border: Border.all(
            color: borderColor ?? scheme.outlineVariant,
            width: borderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: PairlyAuthImage(
          imageId: imageId,
          localBytes: localBytes,
          semanticLabel: semanticLabel,
          alignment: Alignment.center,
          fallbackIconSize: size * 0.45,
          cacheWidthPx: decodePx,
        ),
      ),
    );
  }
}

/// Editable 96px profile avatar with camera badge and non-blocking upload spinner overlay.
class PairlyEditableAvatar extends StatelessWidget {
  const PairlyEditableAvatar({
    super.key,
    this.imageId,
    this.localBytes,
    required this.semanticLabel,
    required this.onTap,
    this.caption,
    this.isUploading = false,
  });

  final String? imageId;
  final Uint8List? localBytes;
  final String semanticLabel;
  final VoidCallback onTap;
  final String? caption;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: 'Change profile photo',
          child: InkWell(
            onTap: isUploading ? null : onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                children: [
                  PairlyAvatar(
                    imageId: imageId,
                    localBytes: localBytes,
                    size: 96,
                    semanticLabel: semanticLabel,
                  ),
                  if (isUploading)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.scrim.withValues(alpha: 0.45),
                        ),
                        child: Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                scheme.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: scheme.primary,
                        border: Border.all(
                          color: context.pairlyColors.canvasBackground,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        Icons.photo_camera_outlined,
                        size: 16,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: PairlySpacing.sm),
          Text(
            caption!,
            textAlign: TextAlign.center,
            style: context.textTheme.labelSmall,
          ),
        ],
      ],
    );
  }
}

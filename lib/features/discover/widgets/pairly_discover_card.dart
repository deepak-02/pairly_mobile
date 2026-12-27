import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_auth_image.dart';
import '../../../widgets/pairly_chip.dart';

class PairlyDiscoverCard extends StatelessWidget {
  const PairlyDiscoverCard({
    super.key,
    required this.firstName,
    required this.age,
    required this.city,
    required this.bio,
    required this.interests,
    this.imageId,
    this.showInterests = true,
    this.maxImageHeight = 380,
  });

  final String firstName;
  final int age;
  final String city;
  final String bio;
  final List<String> interests;
  final String? imageId;
  final bool showInterests;
  final double maxImageHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: PairlyRadius.xlAll,
          border: Border.all(color: scheme.outlineVariant),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: scheme.shadow,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              fit: FlexFit.loose,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availableHeight = constraints.maxHeight.isFinite
                      ? math.min(maxImageHeight, constraints.maxHeight)
                      : maxImageHeight;
                  final double imageHeight = (constraints.maxWidth * 5 / 4)
                      .clamp(0.0, math.max(0.0, availableHeight))
                      .toDouble();
                  final decodeW = (constraints.maxWidth * dpr).round().clamp(
                    240,
                    1200,
                  );
                  return SizedBox(
                    width: constraints.maxWidth,
                    height: imageHeight,
                    child: ColoredBox(
                      color: scheme.surfaceContainer,
                      child: PairlyAuthImage(
                        imageId: imageId,
                        semanticLabel: '$firstName, $age in $city',
                        fallbackIconSize: 56,
                        cacheWidthPx: decodeW,
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(PairlySpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          '$firstName, $age',
                          style: context.textTheme.headlineLarge?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: PairlySpacing.sm),
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                city,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (bio.trim().isNotEmpty) ...[
                    const SizedBox(height: PairlySpacing.sm),
                    Text(
                      bio,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                  if (showInterests && interests.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: PairlySpacing.xs,
                      runSpacing: PairlySpacing.xs,
                      children: [
                        for (final interest in interests)
                          PairlyInterestChip(label: interest),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

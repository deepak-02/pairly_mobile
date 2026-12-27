import 'package:flutter/material.dart';

import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_avatar.dart';

class PairlyMatchTile extends StatelessWidget {
  const PairlyMatchTile({
    super.key,
    required this.firstName,
    required this.age,
    required this.city,
    this.imageId,
    required this.matchedDateLabel,
  });

  final String firstName;
  final int age;
  final String city;
  final String? imageId;
  final String matchedDateLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      label: '$firstName, $age from $city, matched $matchedDateLabel',
      child: Container(
        padding: const EdgeInsets.all(PairlySpacing.md),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: PairlyRadius.lgAll,
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            PairlyAvatar(
              imageId: imageId,
              size: 56,
              semanticLabel: '$firstName, $age',
            ),
            const SizedBox(width: PairlySpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$firstName, $age',
                    style: context.textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    city,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: PairlySpacing.sm),
            Text(
              matchedDateLabel,
              style: context.textTheme.labelSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

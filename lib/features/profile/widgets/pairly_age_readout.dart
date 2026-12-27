import 'package:flutter/material.dart';

import '../../../theme/theme_tokens.dart';

class PairlyAgeReadout extends StatelessWidget {
  const PairlyAgeReadout({super.key, required this.age});

  final int? age;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final label = age != null ? '$age' : '18+';
    return Semantics(
      label: age != null
          ? 'Age $age, read only'
          : 'Verified adult age, read only',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Age',
            style: context.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: PairlySpacing.xs),
          Container(
            constraints: const BoxConstraints(
              minHeight: PairlySpacing.minTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: PairlySpacing.md,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: PairlyRadius.standardAll,
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: context.textTheme.bodyLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Icon(
                  Icons.lock_outline,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

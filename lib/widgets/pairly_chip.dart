import 'package:flutter/material.dart';

import '../theme/theme_tokens.dart';

/// Read-only pill chip displaying a user interest on Discover and Profile cards.
class PairlyInterestChip extends StatelessWidget {
  const PairlyInterestChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: PairlyRadius.fullAll,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(
        label,
        style: context.textTheme.labelMedium?.copyWith(color: scheme.onSurface),
      ),
    );
  }
}

/// Interactive selectable chip used for multi-select interests in setup and edit forms.
class PairlySelectableChip extends StatelessWidget {
  const PairlySelectableChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final bg = selected ? scheme.primaryContainer : scheme.surface;
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final border = selected ? scheme.primary : scheme.outlineVariant;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: PairlyRadius.fullAll,
        child: AnimatedContainer(
          duration: PairlyMotion.stateChange,
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(
            horizontal: PairlySpacing.md,
            vertical: PairlySpacing.sm,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: PairlyRadius.fullAll,
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check, size: 16, color: fg),
                const SizedBox(width: PairlySpacing.xs),
              ],
              Text(
                label,
                style: context.textTheme.labelMedium?.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

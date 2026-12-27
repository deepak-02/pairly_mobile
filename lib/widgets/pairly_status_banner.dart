import 'package:flutter/material.dart';

import '../theme/theme_tokens.dart';

enum PairlyBannerVariant { offline, error, success }

/// Reusable status banner for offline cache context, auth errors, and save confirmations.
class PairlyStatusBanner extends StatelessWidget {
  const PairlyStatusBanner({
    super.key,
    required this.message,
    required this.variant,
    this.trailingLabel,
    this.fullWidthBar = false,
  });

  final String message;
  final PairlyBannerVariant variant;
  final String? trailingLabel;
  final bool fullWidthBar;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.pairlyColors;

    final Color bg;
    final Color fg;
    final Color iconColor;
    final IconData icon;

    switch (variant) {
      case PairlyBannerVariant.offline:
        bg = Theme.of(context).brightness == Brightness.dark
            ? scheme.surfaceContainer
            : scheme.surfaceContainerHigh;
        fg = scheme.onSurface;
        iconColor = scheme.onSurfaceVariant;
        icon = Icons.cloud_off_outlined;
      case PairlyBannerVariant.error:
        bg = scheme.errorContainer;
        fg = scheme.onErrorContainer;
        iconColor = scheme.onErrorContainer;
        icon = Icons.error_outline;
      case PairlyBannerVariant.success:
        bg = semantic.successContainer;
        fg = semantic.onSuccessContainer;
        iconColor = semantic.onSuccessContainer;
        icon = Icons.check_circle_outline;
    }

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: fullWidthBar ? PairlySpacing.lg : PairlySpacing.md,
          vertical: fullWidthBar ? 10 : 12,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: fullWidthBar
              ? BorderRadius.zero
              : PairlyRadius.standardAll,
          border: variant == PairlyBannerVariant.offline
              ? fullWidthBar
                    ? Border(bottom: BorderSide(color: scheme.outlineVariant))
                    : Border.all(color: scheme.outlineVariant)
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: iconColor),
            const SizedBox(width: PairlySpacing.sm),
            Expanded(
              child: Text(
                message,
                style: context.textTheme.labelMedium?.copyWith(color: fg),
              ),
            ),
            if (trailingLabel != null) ...[
              const SizedBox(width: PairlySpacing.sm),
              Text(
                trailingLabel!,
                style: context.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact "Offline" pill shown in the top app bar when displaying cached data.
class PairlyOfflinePill extends StatelessWidget {
  const PairlyOfflinePill({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final bg = Theme.of(context).brightness == Brightness.dark
        ? scheme.surfaceContainer
        : scheme.surfaceContainerHigh;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: PairlyRadius.fullAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 14,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(width: PairlySpacing.xs),
          Text(
            'Offline',
            style: context.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

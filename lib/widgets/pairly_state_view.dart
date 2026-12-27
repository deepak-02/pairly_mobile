import 'package:flutter/material.dart';

import '../theme/theme_tokens.dart';
import 'pairly_button.dart';

/// Tone variants used by PairlyStateView to distinguish empty, offline, and error states.
enum PairlyStateTone { primary, neutral, error }

/// Reusable centered feedback view for All Caught Up, No Matches, No Internet, and Error screens.
class PairlyStateView extends StatelessWidget {
  const PairlyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.tone = PairlyStateTone.neutral,
    this.primaryLabel,
    this.primaryIcon,
    this.onPrimaryPressed,
    this.secondaryLabel,
    this.onSecondaryPressed,
    this.footer,
  });

  factory PairlyStateView.allCaughtUp({
    Key? key,
    required VoidCallback onAdjustFilter,
    required VoidCallback onViewMatches,
  }) => PairlyStateView(
    key: key,
    icon: Icons.task_alt,
    tone: PairlyStateTone.primary,
    title: "You're all caught up.",
    message:
        "You've seen every available profile right now. Check back later for new people or adjust your age filter.",
    primaryLabel: 'Adjust Age Filter',
    onPrimaryPressed: onAdjustFilter,
    secondaryLabel: 'View Matches',
    onSecondaryPressed: onViewMatches,
  );

  factory PairlyStateView.noMatches({
    Key? key,
    required VoidCallback onDiscoverPeople,
  }) => PairlyStateView(
    key: key,
    icon: Icons.group_outlined,
    tone: PairlyStateTone.neutral,
    title: 'No matches yet',
    message: "You'll see someone here when you both accept each other.",
    primaryLabel: 'Discover People',
    onPrimaryPressed: onDiscoverPeople,
  );

  factory PairlyStateView.noInternet({
    Key? key,
    required VoidCallback onRetry,
    String message =
        'Pairly needs an internet connection to load this content. Check your Wi-Fi or mobile data and try again.',
  }) => PairlyStateView(
    key: key,
    icon: Icons.wifi_off_outlined,
    tone: PairlyStateTone.neutral,
    title: 'No internet connection',
    message: message,
    primaryLabel: 'Try Again',
    primaryIcon: Icons.refresh,
    onPrimaryPressed: onRetry,
  );

  factory PairlyStateView.error({
    Key? key,
    required VoidCallback onRetry,
    String message =
        "We couldn't reach the Pairly server. Your changes are still here—try again in a moment.",
    Widget? footer,
  }) => PairlyStateView(
    key: key,
    icon: Icons.error_outline,
    tone: PairlyStateTone.error,
    title: 'Something went wrong.',
    message: message,
    primaryLabel: 'Try Again',
    primaryIcon: Icons.refresh,
    onPrimaryPressed: onRetry,
    footer: footer,
  );

  final IconData icon;
  final String title;
  final String message;
  final PairlyStateTone tone;
  final String? primaryLabel;
  final IconData? primaryIcon;
  final VoidCallback? onPrimaryPressed;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final Color bg;
    final Color fg;
    Border? border;

    switch (tone) {
      case PairlyStateTone.primary:
        bg = scheme.primaryContainer;
        fg = scheme.onPrimaryContainer;
      case PairlyStateTone.neutral:
        bg = scheme.surfaceContainerHigh;
        fg = scheme.onSurfaceVariant;
        border = Border.all(color: scheme.outlineVariant);
      case PairlyStateTone.error:
        bg = scheme.errorContainer;
        fg = scheme.onErrorContainer;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(
            horizontal: PairlySpacing.xl,
            vertical: PairlySpacing.section,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - PairlySpacing.section * 2)
                  .clamp(0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bg,
                    border: border,
                  ),
                  child: Icon(icon, size: 32, color: fg),
                ),
                const SizedBox(height: PairlySpacing.lg),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: Column(
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: context.textTheme.headlineLarge,
                      ),
                      const SizedBox(height: PairlySpacing.xs),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                if (primaryLabel != null && onPrimaryPressed != null) ...[
                  const SizedBox(height: PairlySpacing.lg),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Column(
                      children: [
                        PairlyButton(
                          label: primaryLabel!,
                          icon: primaryIcon,
                          onPressed: onPrimaryPressed,
                          expand: true,
                        ),
                        if (secondaryLabel != null &&
                            onSecondaryPressed != null) ...[
                          const SizedBox(height: PairlySpacing.sm),
                          PairlyButton(
                            label: secondaryLabel!,
                            variant: PairlyButtonVariant.secondary,
                            onPressed: onSecondaryPressed,
                            expand: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (footer != null) ...[
                  const SizedBox(height: PairlySpacing.xl),
                  footer!,
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class PairlySessionExpiredCard extends StatelessWidget {
  const PairlySessionExpiredCard({super.key, required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(PairlySpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: PairlyRadius.xlAll,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_clock_outlined, size: 20, color: scheme.error),
              const SizedBox(width: PairlySpacing.sm),
              Expanded(
                child: Text(
                  'Session expired',
                  style: context.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: PairlySpacing.sm),
          Text(
            'For your security, please sign in again to continue.',
            style: context.textTheme.bodyMedium,
          ),
          const SizedBox(height: PairlySpacing.md),
          PairlyButton(
            label: 'Sign In',
            variant: PairlyButtonVariant.secondary,
            onPressed: onSignIn,
            expand: true,
          ),
        ],
      ),
    );
  }
}

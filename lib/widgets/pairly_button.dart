import 'package:flutter/material.dart';

import '../theme/theme_tokens.dart';

/// Visual styles supported by PairlyButton across all screens.
enum PairlyButtonVariant { primary, secondary, destructive, text }

class PairlyButton extends StatelessWidget {
  const PairlyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PairlyButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.loadingLabel,
    this.expand = false,
    this.minHeight = PairlySpacing.minTouchTarget,
  });

  final String label;
  final VoidCallback? onPressed;
  final PairlyButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final String? loadingLabel;
  final bool expand;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final enabled = onPressed != null && !isLoading;

    final Color bg;
    final Color fg;
    final BorderSide side;

    switch (variant) {
      case PairlyButtonVariant.primary:
        bg = enabled ? scheme.primary : scheme.surfaceContainerHigh;
        fg = enabled ? scheme.onPrimary : scheme.onSurfaceVariant;
        side = BorderSide.none;
      case PairlyButtonVariant.secondary:
        bg = enabled ? scheme.surface : scheme.surfaceContainerHigh;
        fg = enabled ? scheme.onSurface : scheme.onSurfaceVariant;
        side = BorderSide(color: scheme.outlineVariant);
      case PairlyButtonVariant.destructive:
        bg = enabled ? scheme.error : scheme.surfaceContainerHigh;
        fg = enabled ? scheme.onError : scheme.onSurfaceVariant;
        side = BorderSide.none;
      case PairlyButtonVariant.text:
        bg = Colors.transparent;
        fg = enabled ? scheme.primary : scheme.onSurfaceVariant;
        side = BorderSide.none;
    }

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          ),
          const SizedBox(width: PairlySpacing.sm),
        ] else if (icon != null) ...[
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: PairlySpacing.sm),
        ],
        Flexible(
          child: Text(
            isLoading ? (loadingLabel ?? label) : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelLarge?.copyWith(color: fg),
          ),
        ),
      ],
    );

    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
        Size(expand ? double.infinity : 0, minHeight),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: PairlySpacing.xl, vertical: 12),
      ),
      backgroundColor: WidgetStatePropertyAll(bg),
      foregroundColor: WidgetStatePropertyAll(fg),
      overlayColor: WidgetStatePropertyAll(fg.withValues(alpha: 0.08)),
      elevation: const WidgetStatePropertyAll(0),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: PairlyRadius.mdAll, side: side),
      ),
    );

    final button = variant == PairlyButtonVariant.text
        ? TextButton(
            onPressed: enabled ? onPressed : null,
            style: style,
            child: content,
          )
        : ElevatedButton(
            onPressed: enabled ? onPressed : null,
            style: style,
            child: content,
          );

    return Opacity(
      opacity: enabled || isLoading ? 1.0 : 0.6,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

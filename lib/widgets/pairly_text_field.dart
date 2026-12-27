import 'package:flutter/material.dart';

import '../theme/theme_tokens.dart';

class PairlyTextField extends StatelessWidget {
  const PairlyTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixWidget,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.maxLength,
    this.showCounter = false,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
    this.errorIcon = Icons.error_outline,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixWidget;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final int? maxLength;
  final bool showCounter;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final IconData errorIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final hasError = errorText != null && errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(label, style: context.textTheme.labelMedium)),
            if (showCounter && maxLength != null)
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (_, value, _) => Text(
                  '${value.text.length} / $maxLength',
                  style: context.textTheme.labelSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: PairlySpacing.xs),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          maxLines: maxLines,
          maxLength: maxLength,
          autofillHints: autofillHints,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          enabled: enabled,
          readOnly: readOnly,
          onTap: onTap,
          style: maxLines > 1
              ? context.textTheme.bodyMedium?.copyWith(color: scheme.onSurface)
              : context.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: hintText,
            counterText: '',
            errorText: hasError ? '' : null,
            errorStyle: const TextStyle(height: 0, fontSize: 0),
            prefixIcon: prefixIcon != null
                ? Icon(
                    prefixIcon,
                    size: 20,
                    color: hasError ? scheme.error : scheme.onSurfaceVariant,
                  )
                : null,
            suffixIcon: suffixWidget,
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: PairlySpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(errorIcon, size: 15, color: scheme.error),
              ),
              const SizedBox(width: PairlySpacing.xs),
              Expanded(
                child: Text(
                  errorText!,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ),
            ],
          ),
        ] else if (helperText != null) ...[
          const SizedBox(height: PairlySpacing.xs),
          Text(helperText!, style: context.textTheme.labelSmall),
        ],
      ],
    );
  }
}

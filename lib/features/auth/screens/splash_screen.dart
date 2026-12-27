import 'package:flutter/material.dart';

import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_logo_mark.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PairlySpacing.xl,
            vertical: PairlySpacing.section,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 32),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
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
                    alignment: Alignment.center,
                    child: const PairlyLogoMark(size: 48),
                  ),
                  const SizedBox(height: PairlySpacing.md),
                  Text('Pairly', style: context.textTheme.displayLarge),
                  const SizedBox(height: PairlySpacing.xs),
                  Text(
                    'Intentional connections for adults 18+',
                    textAlign: TextAlign.center,
                    style: context.textTheme.bodyMedium,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: PairlySpacing.md),
                child: Semantics(
                  label: 'Checking your session',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.primary,
                          backgroundColor: scheme.outlineVariant,
                        ),
                      ),
                      const SizedBox(width: PairlySpacing.sm),
                      Flexible(
                        child: Text(
                          'Checking your session...',
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/theme_tokens.dart';

class PairlyImageSkeleton extends StatelessWidget {
  const PairlyImageSkeleton({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
  });

  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    return _PairlyPulseBox(
      width: width,
      height: height,
      borderRadius: borderRadius,
      shape: shape,
    );
  }
}

/// Shared subtle opacity pulse isolated with RepaintBoundary for 60fps+ smoothness.
class _PairlyPulseBox extends StatefulWidget {
  const _PairlyPulseBox({
    this.width,
    this.height,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.useHighTone = true,
  });

  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  final bool useHighTone;

  @override
  State<_PairlyPulseBox> createState() => _PairlyPulseBoxState();
}

class _PairlyPulseBoxState extends State<_PairlyPulseBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  late final Animation<double> _opacity = Tween<double>(
    begin: 0.45,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _opacity,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: widget.useHighTone
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainer,
            shape: widget.shape,
            borderRadius: widget.shape == BoxShape.circle
                ? null
                : widget.borderRadius,
          ),
        ),
      ),
    );
  }
}

class PairlyDiscoverSkeleton extends StatelessWidget {
  const PairlyDiscoverSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      label: 'Loading profile',
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: PairlyRadius.xlAll,
          border: Border.all(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AspectRatio(aspectRatio: 4 / 3, child: _PairlyPulseBox()),
            Padding(
              padding: const EdgeInsets.all(PairlySpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PairlyPulseBox(
                    width: 160,
                    height: 24,
                    borderRadius: PairlyRadius.smAll,
                  ),
                  const SizedBox(height: PairlySpacing.sm),
                  _PairlyPulseBox(
                    width: double.infinity,
                    height: 16,
                    borderRadius: PairlyRadius.smAll,
                    useHighTone: false,
                  ),
                  const SizedBox(height: PairlySpacing.sm),
                  _PairlyPulseBox(
                    width: 210,
                    height: 16,
                    borderRadius: PairlyRadius.smAll,
                    useHighTone: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PairlyMatchTileSkeleton extends StatelessWidget {
  const PairlyMatchTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      label: 'Loading match row',
      child: Container(
        padding: const EdgeInsets.all(PairlySpacing.md),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: PairlyRadius.lgAll,
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            const _PairlyPulseBox(
              width: 56,
              height: 56,
              shape: BoxShape.circle,
            ),
            const SizedBox(width: PairlySpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PairlyPulseBox(
                    width: 120,
                    height: 16,
                    borderRadius: PairlyRadius.smAll,
                  ),
                  const SizedBox(height: PairlySpacing.xs),
                  _PairlyPulseBox(
                    width: 84,
                    height: 14,
                    borderRadius: PairlyRadius.smAll,
                    useHighTone: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PairlyProfileSkeleton extends StatelessWidget {
  const PairlyProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      label: 'Loading profile',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(PairlySpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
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
                      const _PairlyPulseBox(
                        width: 80,
                        height: 80,
                        shape: BoxShape.circle,
                      ),
                      const SizedBox(width: PairlySpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _PairlyPulseBox(
                              width: 150,
                              height: 22,
                              borderRadius: PairlyRadius.smAll,
                            ),
                            const SizedBox(height: PairlySpacing.xs),
                            _PairlyPulseBox(
                              width: 90,
                              height: 14,
                              borderRadius: PairlyRadius.smAll,
                              useHighTone: false,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: PairlySpacing.md),
                  _PairlyPulseBox(
                    width: double.infinity,
                    height: 14,
                    borderRadius: PairlyRadius.smAll,
                    useHighTone: false,
                  ),
                  const SizedBox(height: PairlySpacing.sm),
                  _PairlyPulseBox(
                    width: 220,
                    height: 14,
                    borderRadius: PairlyRadius.smAll,
                    useHighTone: false,
                  ),
                  const SizedBox(height: PairlySpacing.md),
                  Row(
                    children: [
                      _PairlyPulseBox(
                        width: 72,
                        height: 28,
                        borderRadius: PairlyRadius.fullAll,
                      ),
                      const SizedBox(width: PairlySpacing.xs),
                      _PairlyPulseBox(
                        width: 88,
                        height: 28,
                        borderRadius: PairlyRadius.fullAll,
                      ),
                      const SizedBox(width: PairlySpacing.xs),
                      _PairlyPulseBox(
                        width: 64,
                        height: 28,
                        borderRadius: PairlyRadius.fullAll,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: PairlySpacing.lg),
            _PairlyPulseBox(
              width: 72,
              height: 14,
              borderRadius: PairlyRadius.smAll,
              useHighTone: false,
            ),
            const SizedBox(height: PairlySpacing.sm),
            Container(
              padding: const EdgeInsets.all(PairlySpacing.lg),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: PairlyRadius.xlAll,
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PairlyPulseBox(
                    width: 120,
                    height: 18,
                    borderRadius: PairlyRadius.smAll,
                  ),
                  const SizedBox(height: PairlySpacing.lg),
                  _PairlyPulseBox(
                    width: 96,
                    height: 18,
                    borderRadius: PairlyRadius.smAll,
                    useHighTone: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

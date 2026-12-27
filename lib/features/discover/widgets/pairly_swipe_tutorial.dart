import 'package:flutter/material.dart';

import '../../../theme/theme_tokens.dart';
import '../../../widgets/pairly_button.dart';

/// First-time Discover gesture tutorial overlay showing left, right, and upward swipes.
class PairlySwipeTutorialOverlay extends StatefulWidget {
  const PairlySwipeTutorialOverlay({super.key, required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  State<PairlySwipeTutorialOverlay> createState() =>
      _PairlySwipeTutorialOverlayState();
}

class _PairlySwipeTutorialOverlayState extends State<PairlySwipeTutorialOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Computes the animated demo card's offset, angle, and badge for the current frame.
  _DemoPose _poseFor(double t) {
    // 0.00..0.33: swipe left (Decline), 0.33..0.66: swipe right (Accept), 0.66..1.00: swipe up (Accept).
    if (t < 0.33) {
      final p = _pingPong(t / 0.33);
      return _DemoPose(
        offset: Offset(-46 * p, 6 * p),
        angle: -0.14 * p,
        label: 'DECLINE',
        icon: Icons.close,
        strength: p,
        kind: _DemoKind.decline,
      );
    }
    if (t < 0.66) {
      final p = _pingPong((t - 0.33) / 0.33);
      return _DemoPose(
        offset: Offset(46 * p, 6 * p),
        angle: 0.14 * p,
        label: 'ACCEPT',
        icon: Icons.check,
        strength: p,
        kind: _DemoKind.acceptRight,
      );
    }
    final p = _pingPong((t - 0.66) / 0.34);
    return _DemoPose(
      offset: Offset(0, -34 * p),
      angle: 0,
      label: 'ACCEPT',
      icon: Icons.arrow_upward,
      strength: p,
      kind: _DemoKind.acceptUp,
    );
  }

  /// Smoothly eases 0 -> 1 -> 0 within a normalized segment.
  double _pingPong(double s) {
    final curved = s < 0.5 ? s * 2 : (1 - s) * 2;
    return Curves.easeInOutCubic.transform(curved.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final semantic = context.pairlyColors;

    return Positioned.fill(
      child: Material(
        color: scheme.scrim,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onDismiss,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(PairlySpacing.xl),
                child: GestureDetector(
                  onTap: () {},
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: Container(
                      padding: const EdgeInsets.all(PairlySpacing.xl),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: PairlyRadius.xlAll,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'How to discover',
                            textAlign: TextAlign.center,
                            style: context.textTheme.headlineMedium,
                          ),
                          const SizedBox(height: PairlySpacing.xs),
                          Text(
                            'Swipe cards naturally or use the buttons below each profile.',
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: PairlySpacing.lg),
                          SizedBox(
                            height: 150,
                            child: Center(
                              child: AnimatedBuilder(
                                animation: _controller,
                                builder: (context, _) {
                                  final pose = _poseFor(_controller.value);
                                  final accent = switch (pose.kind) {
                                    _DemoKind.decline => scheme.error,
                                    _DemoKind.acceptRight => semantic.success,
                                    _DemoKind.acceptUp => semantic.success,
                                  };
                                  return Transform.translate(
                                    offset: pose.offset,
                                    child: Transform.rotate(
                                      angle: pose.angle,
                                      alignment: Alignment.bottomCenter,
                                      child: Container(
                                        width: 112,
                                        height: 124,
                                        decoration: BoxDecoration(
                                          color: scheme.surfaceContainer,
                                          borderRadius: PairlyRadius.lgAll,
                                          border: Border.all(
                                            color: pose.strength > 0.25
                                                ? accent.withValues(
                                                    alpha: pose.strength,
                                                  )
                                                : scheme.outlineVariant,
                                            width: 2,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: pose.strength > 0.25
                                            ? Opacity(
                                                opacity: pose.strength,
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      pose.icon,
                                                      size: 26,
                                                      color: accent,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      pose.label,
                                                      style: context
                                                          .textTheme
                                                          .labelSmall
                                                          ?.copyWith(
                                                            color: accent,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            letterSpacing: 0.6,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              )
                                            : Icon(
                                                Icons.person_outline,
                                                size: 36,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: PairlySpacing.md),
                          _LegendRow(
                            icon: Icons.arrow_back,
                            accent: scheme.error,
                            gesture: 'Swipe left',
                            action: 'Decline',
                          ),
                          const SizedBox(height: PairlySpacing.sm),
                          _LegendRow(
                            icon: Icons.arrow_forward,
                            accent: semantic.success,
                            gesture: 'Swipe right',
                            action: 'Accept',
                          ),
                          const SizedBox(height: PairlySpacing.sm),
                          _LegendRow(
                            icon: Icons.arrow_upward,
                            accent: semantic.success,
                            gesture: 'Swipe up',
                            action: 'Accept',
                          ),
                          const SizedBox(height: PairlySpacing.lg),
                          PairlyButton(
                            label: 'Got it',
                            expand: true,
                            onPressed: widget.onDismiss,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _DemoKind { decline, acceptRight, acceptUp }

class _DemoPose {
  const _DemoPose({
    required this.offset,
    required this.angle,
    required this.label,
    required this.icon,
    required this.strength,
    required this.kind,
  });

  final Offset offset;
  final double angle;
  final String label;
  final IconData icon;
  final double strength;
  final _DemoKind kind;
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.icon,
    required this.accent,
    required this.gesture,
    required this.action,
  });

  final IconData icon;
  final Color accent;
  final String gesture;
  final String action;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent.withValues(alpha: 0.14),
          ),
          child: Icon(icon, size: 18, color: accent),
        ),
        const SizedBox(width: PairlySpacing.sm),
        Expanded(child: Text(gesture, style: context.textTheme.labelLarge)),
        Text(
          action,
          style: context.textTheme.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

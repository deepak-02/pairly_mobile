import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme_tokens.dart';
import 'pairly_avatar.dart';
import 'pairly_button.dart';
import 'pairly_logo_mark.dart';

Future<bool> showPairlyLogoutDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: PairlySpacing.xl),
        child: Padding(
          padding: const EdgeInsets.all(PairlySpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Log out of Pairly?',
                style: dialogContext.textTheme.headlineMedium,
              ),
              const SizedBox(height: PairlySpacing.xs),
              Text(
                'You can sign back in anytime with your email and password.',
                style: dialogContext.textTheme.bodyMedium,
              ),
              const SizedBox(height: PairlySpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: PairlyButton(
                      label: 'Cancel',
                      variant: PairlyButtonVariant.secondary,
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                    ),
                  ),
                  const SizedBox(width: PairlySpacing.sm),
                  Expanded(
                    child: PairlyButton(
                      label: 'Log Out',
                      variant: PairlyButtonVariant.destructive,
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

Future<bool> showPairlyMutualMatchDialog(
  BuildContext context, {
  required String currentUserName,
  String? currentUserImageId,
  required String matchedFirstName,
  String? matchedImageId,
}) async {
  final viewMatches = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss match confirmation',
    barrierColor: context.colorScheme.scrim,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (dialogContext, _, _) {
      return _MutualMatchCelebrationDialog(
        currentUserName: currentUserName,
        currentUserImageId: currentUserImageId,
        matchedFirstName: matchedFirstName,
        matchedImageId: matchedImageId,
      );
    },
  );
  return viewMatches ?? false;
}

class _MutualMatchCelebrationDialog extends StatefulWidget {
  const _MutualMatchCelebrationDialog({
    required this.currentUserName,
    this.currentUserImageId,
    required this.matchedFirstName,
    this.matchedImageId,
  });

  final String currentUserName;
  final String? currentUserImageId;
  final String matchedFirstName;
  final String? matchedImageId;

  @override
  State<_MutualMatchCelebrationDialog> createState() =>
      _MutualMatchCelebrationDialogState();
}

class _MutualMatchCelebrationDialogState
    extends State<_MutualMatchCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  late final List<_ConfettiParticle> _particles = _buildParticles();

  /// Fires celebratory haptic feedback and plays the finite burst + reveal animation once.
  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Generates deterministic confetti particles so frames never allocate or jump randomly.
  List<_ConfettiParticle> _buildParticles() {
    final rng = math.Random(42);
    const palette = [
      PairlyPalette.lightPrimary,
      PairlyPalette.darkPrimary,
      PairlyPalette.lightPrimaryContainer,
      PairlyPalette.darkSuccess,
      Color(0xFFF2C57C),
      PairlyPalette.lightOnPrimaryContainer,
    ];
    return List.generate(44, (index) {
      final angle = (-math.pi / 2) + (rng.nextDouble() - 0.5) * math.pi * 1.15;
      final speed = 150 + rng.nextDouble() * 240;
      return _ConfettiParticle(
        dx: math.cos(angle) * speed,
        dy: math.sin(angle) * speed,
        size: 5 + rng.nextDouble() * 6,
        spin: (rng.nextDouble() - 0.5) * 10,
        color: palette[index % palette.length],
        isCircle: index % 3 == 0,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;

    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final cardT = Curves.easeOutBack.transform(
              (_controller.value / 0.28).clamp(0.0, 1.0),
            );
            final avatarT = Curves.easeOutCubic.transform(
              (_controller.value / 0.34).clamp(0.0, 1.0),
            );
            final ringT = (_controller.value / 0.55).clamp(0.0, 1.0);
            final ringScale = 1.0 + ringT * 1.5;
            final ringOpacity = (1.0 - ringT) * 0.45;
            final slideOffset = 28 * (1.0 - avatarT);

            return Transform.scale(
              scale: 0.84 + 0.16 * cardT,
              child: Opacity(
                opacity: (_controller.value / 0.16).clamp(0.0, 1.0),
                child: Dialog(
                  insetPadding: const EdgeInsets.symmetric(
                    horizontal: PairlySpacing.xl,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(PairlySpacing.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: PairlySpacing.sm),
                        SizedBox(
                          width: 196,
                          height: 92,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: 22 - slideOffset,
                                child: PairlyAvatar(
                                  imageId: widget.currentUserImageId,
                                  size: 80,
                                  semanticLabel: widget.currentUserName,
                                  borderWidth: 4,
                                  borderColor: scheme.surface,
                                ),
                              ),
                              Positioned(
                                right: 22 - slideOffset,
                                child: PairlyAvatar(
                                  imageId: widget.matchedImageId,
                                  size: 80,
                                  semanticLabel: widget.matchedFirstName,
                                  borderWidth: 4,
                                  borderColor: scheme.surface,
                                ),
                              ),
                              Transform.scale(
                                scale: ringScale,
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: scheme.primary.withValues(
                                        alpha: ringOpacity,
                                      ),
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                              ),
                              Transform.scale(
                                scale: 0.6 + 0.4 * cardT,
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: scheme.primary,
                                    border: Border.all(
                                      color: scheme.surface,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: Center(
                                    child: PairlyLogoMark(
                                      size: 18,
                                      leftColor: scheme.onPrimary,
                                      rightColor: scheme.primaryContainer,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: PairlySpacing.lg),
                        Text(
                          "It's a match!",
                          textAlign: TextAlign.center,
                          style: context.textTheme.displayLarge,
                        ),
                        const SizedBox(height: PairlySpacing.xs),
                        Text(
                          'You and ${widget.matchedFirstName} both accepted each other. ${widget.matchedFirstName} has been added to your Matches list.',
                          textAlign: TextAlign.center,
                          style: context.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: PairlySpacing.lg),
                        PairlyButton(
                          label: 'View Matches',
                          expand: true,
                          onPressed: () => Navigator.of(context).pop(true),
                        ),
                        const SizedBox(height: PairlySpacing.sm),
                        PairlyButton(
                          label: 'Continue Discovering',
                          variant: PairlyButtonVariant.secondary,
                          expand: true,
                          onPressed: () => Navigator.of(context).pop(false),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, _) => CustomPaint(
                painter: _MatchConfettiPainter(
                  progress: _controller.value,
                  particles: _particles,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfettiParticle {
  const _ConfettiParticle({
    required this.dx,
    required this.dy,
    required this.size,
    required this.spin,
    required this.color,
    required this.isCircle,
  });

  final double dx;
  final double dy;
  final double size;
  final double spin;
  final Color color;
  final bool isCircle;
}

class _MatchConfettiPainter extends CustomPainter {
  const _MatchConfettiPainter({
    required this.progress,
    required this.particles,
  });

  final double progress;
  final List<_ConfettiParticle> particles;

  /// Paints deterministic confetti particles arcing upward and gently fading out.
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final origin = Offset(size.width / 2, size.height * 0.42);
    final fade = progress < 0.7
        ? 1.0
        : ((1.0 - progress) / 0.3).clamp(0.0, 1.0);
    final gravity = 320.0;
    final paint = Paint();

    for (final p in particles) {
      final t = progress;
      final x = origin.dx + p.dx * t;
      final y = origin.dy + p.dy * t + 0.5 * gravity * t * t;
      paint.color = p.color.withValues(alpha: fade * 0.9);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size * 0.5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.55,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  /// Repaints whenever the burst animation advances.
  @override
  bool shouldRepaint(covariant _MatchConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

import 'package:flutter/material.dart';

import '../theme/theme_tokens.dart';

class PairlyLogoMark extends StatelessWidget {
  const PairlyLogoMark({
    super.key,
    this.size = 24,
    this.leftColor,
    this.rightColor,
  });

  final double size;
  final Color? leftColor;
  final Color? rightColor;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Semantics(
      label: 'Pairly logo',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _PairlyLogoPainter(
          leftColor: leftColor ?? scheme.primary,
          rightColor: rightColor ?? scheme.onSurface,
        ),
      ),
    );
  }
}

class PairlyWordmark extends StatelessWidget {
  const PairlyWordmark({super.key, this.iconSize = 24, this.textStyle});

  final double iconSize;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PairlyLogoMark(size: iconSize),
        const SizedBox(width: PairlySpacing.sm),
        Flexible(
          child: Text(
            'Pairly',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle ?? context.textTheme.titleLarge,
          ),
        ),
      ],
    );
  }
}

class _PairlyLogoPainter extends CustomPainter {
  const _PairlyLogoPainter({required this.leftColor, required this.rightColor});

  final Color leftColor;
  final Color rightColor;

  /// Draws the two interlocking rounded C-links scaled from a 48x48 viewBox.
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 48.0;
    final sy = size.height / 48.0;
    canvas.save();
    canvas.scale(sx, sy);

    final leftPath = Path()
      ..moveTo(19, 10)
      ..cubicTo(12.3726, 10, 7, 15.3726, 7, 22)
      ..cubicTo(7, 28.6274, 12.3726, 34, 19, 34)
      ..lineTo(23, 34)
      ..lineTo(23, 28)
      ..lineTo(19, 28)
      ..cubicTo(15.6863, 28, 13, 25.3137, 13, 22)
      ..cubicTo(13, 18.6863, 15.6863, 16, 19, 16)
      ..lineTo(23, 16)
      ..lineTo(23, 10)
      ..close();

    final rightPath = Path()
      ..moveTo(29, 14)
      ..lineTo(25, 14)
      ..lineTo(25, 20)
      ..lineTo(29, 20)
      ..cubicTo(32.3137, 20, 35, 22.6863, 35, 26)
      ..cubicTo(35, 29.3137, 32.3137, 32, 29, 32)
      ..lineTo(25, 32)
      ..lineTo(25, 38)
      ..lineTo(29, 38)
      ..cubicTo(35.6274, 38, 41, 32.6274, 41, 26)
      ..cubicTo(41, 19.3726, 35.6274, 14, 29, 14)
      ..close();

    canvas.drawPath(leftPath, Paint()..color = leftColor);
    canvas.drawPath(rightPath, Paint()..color = rightColor);
    canvas.restore();
  }

  /// Repaints only when either mark color changes.
  @override
  bool shouldRepaint(covariant _PairlyLogoPainter oldDelegate) {
    return oldDelegate.leftColor != leftColor ||
        oldDelegate.rightColor != rightColor;
  }
}

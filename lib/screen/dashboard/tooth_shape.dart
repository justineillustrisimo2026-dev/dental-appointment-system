import 'package:flutter/material.dart';

/// Builds a tooth outline inside [size]. [scale] shrinks it around its centre
/// (used for the gap and the image so the gradient border shows around them).
Path toothPath(Size size, {double scale = 1.0}) {
  final double w = size.width;
  final double h = size.height;
  double x(double v) => w / 2 + (v - 0.5) * w * scale;
  double y(double v) => h / 2 + (v - 0.5) * h * scale;

  return Path()
    ..moveTo(x(0.50), y(0.18))
    // right crown
    ..cubicTo(x(0.62), y(0.04), x(0.82), y(0.00), x(0.92), y(0.12))
    ..cubicTo(x(1.00), y(0.24), x(0.98), y(0.42), x(0.92), y(0.56))
    // right root
    ..cubicTo(x(0.88), y(0.68), x(0.88), y(0.84), x(0.82), y(0.94))
    ..cubicTo(x(0.78), y(1.00), x(0.68), y(1.00), x(0.65), y(0.92))
    // gap between the roots
    ..cubicTo(x(0.60), y(0.80), x(0.56), y(0.70), x(0.50), y(0.70))
    ..cubicTo(x(0.44), y(0.70), x(0.40), y(0.80), x(0.35), y(0.92))
    // left root
    ..cubicTo(x(0.32), y(1.00), x(0.22), y(1.00), x(0.18), y(0.94))
    ..cubicTo(x(0.12), y(0.84), x(0.12), y(0.68), x(0.08), y(0.56))
    // left crown
    ..cubicTo(x(0.02), y(0.42), x(0.00), y(0.24), x(0.08), y(0.12))
    ..cubicTo(x(0.18), y(0.00), x(0.38), y(0.04), x(0.50), y(0.18))
    ..close();
}

class _ToothClipper extends CustomClipper<Path> {
  final double scale;
  const _ToothClipper(this.scale);

  @override
  Path getClip(Size size) => toothPath(size, scale: scale);

  @override
  bool shouldReclip(covariant _ToothClipper old) => old.scale != scale;
}

class _ToothBorderPainter extends CustomPainter {
  final Gradient gradient;
  final Color gapColor;
  final Color glowColor;

  const _ToothBorderPainter({
    required this.gradient,
    required this.gapColor,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Path outer = toothPath(size);

    // soft glow under the tooth
    canvas.drawPath(
      outer.shift(const Offset(0, 6)),
      Paint()
        ..color = glowColor
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // gradient border
    canvas.drawPath(
      outer,
      Paint()..shader = gradient.createShader(Offset.zero & size),
    );

    // thin gap between border and image
    canvas.drawPath(toothPath(size, scale: 0.945), Paint()..color = gapColor);
  }

  @override
  bool shouldRepaint(covariant _ToothBorderPainter old) =>
      old.gradient != gradient ||
      old.gapColor != gapColor ||
      old.glowColor != glowColor;
}

/// A tooth-shaped picture frame: [child] is clipped to a tooth and wrapped
/// by a gradient border, just like the round specialist portraits.
class ToothFrame extends StatelessWidget {
  final Widget child;
  final double width;
  final double height;
  final Gradient borderGradient;
  final Color gapColor;
  final Color glowColor;

  const ToothFrame({
    super.key,
    required this.child,
    required this.width,
    required this.height,
    required this.borderGradient,
    required this.gapColor,
    required this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _ToothBorderPainter(
          gradient: borderGradient,
          gapColor: gapColor,
          glowColor: glowColor,
        ),
        child: ClipPath(
          clipper: const _ToothClipper(0.90),
          child: SizedBox.expand(child: child),
        ),
      ),
    );
  }
}

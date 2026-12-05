import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Scales sizes to the phone's width so the same layout fits small,
/// normal and large phones. Design baseline = 390 px wide.
///
///   final r = Rsp.of(context);
///   SizedBox(height: r.h(230))   // height that also grows with text size
///   SizedBox(width: r.s(156))    // width scaled to the screen
class Rsp {
  final double width, height, k, textScale;
  const Rsp._(this.width, this.height, this.k, this.textScale);

  factory Rsp.of(BuildContext context) {
    final Size s = MediaQuery.sizeOf(context);
    return Rsp._(
      s.width,
      s.height,
      (s.width / 390).clamp(0.82, 1.25),
      MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.15),
    );
  }

  /// Scale a width / padding / icon size.
  double s(double v) => v * k;

  /// A height that holds text: grows with the phone's font setting but NEVER
  /// shrinks on narrow phones (text does not shrink either, so a smaller box
  /// would overflow).
  double h(double v) => v * textScale;

  bool get isSmall => width < 360;
  bool get isTablet => width >= 600;
}

/// Use as MaterialApp(builder: appResponsiveBuilder).
/// Stops huge system font sizes from breaking layouts and keeps pages
/// readable (centered, max 600 px) on tablets / browsers.
Widget appResponsiveBuilder(BuildContext context, Widget? child) {
  final MediaQueryData mq = MediaQuery.of(context);
  return MediaQuery(
    data: mq.copyWith(
      // pages see the real (centered) width on tablets / browsers too
      size: Size(math.min(mq.size.width, 600.0), mq.size.height),
      textScaler: mq.textScaler.clamp(
        minScaleFactor: 0.9,
        maxScaleFactor: 1.15,
      ),
    ),
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

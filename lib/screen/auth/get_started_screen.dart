import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ── IMPORT YOUR WELCOME SCREEN HERE ──
import 'package:dentalclinicsystem/screen/auth/welcome_screen.dart';

class GetStartedScreen extends StatefulWidget {
  const GetStartedScreen({super.key});

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ── MINT / TEAL / CYAN PALETTE ──
  static const Color _goldDeep = Color(0xFF00897B); // deep teal
  static const Color _goldMid = Color(0xFF26C6DA); // fresh cyan
  static const Color _goldShine = Color(0xFF9DF2D6); // mint shine
  static const Color _goldPrimary = Color(0xFF00A99D); // primary teal

  // ── PURE WHITE BACKGROUND & DARK TEXT ──
  static const Color _bgWhite = Colors.white;
  static const Color _textDark = Color(0xFF0F2E2C); // deep teal-black

  // Exact 4-step gradient matching the Welcome Screen curves and button
  LinearGradient get goldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  // ── DOCTOR IMAGE TUNING ──
  // Circle diameter. The doctor is centered inside this width.
  static const double _circleSize = 300;
  // Total image height. The extra height above the circle is how far her
  // head pops out (370 - 300 = 70px). Increase for more pop-out.
  static const double _imageHeight = 370;

  @override
  void initState() {
    super.initState();
    // ── SMOOTH ENTRANCE ANIMATION ──
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animCtrl,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
      ),
    );

    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _animCtrl,
            curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: _bgWhite,
      body: Stack(
        children: [
          // ── CURVES ──
          Positioned.fill(
            child: CustomPaint(painter: PerfectGoldPainter(goldGradient)),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) {
                // Everything scales with the space that is really available,
                // so nothing overflows on short / small phones.
                final double H = c.maxHeight, W = c.maxWidth;
                final double k = (H / 760).clamp(0.6, 1.2);
                final double circle = math.min(_circleSize * k, W * 0.78);
                final double imgH = circle * (_imageHeight / _circleSize);
                final double stageH = circle * (320 / _circleSize);
                // Match the 50px button height used on the Login screen.
                final double btnH = 50;
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: H),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          // ── SPACING: keeps the text below the top curves ──
                          SizedBox(height: 125 * k),

                          // ── HEADER TEXT ──
                          FadeTransition(
                            opacity: _fadeAnim,
                            child: SlideTransition(
                              position: _slideAnim,
                              child: Column(
                                children: [
                                  Text(
                                    'SMILE ART',
                                    style: GoogleFonts.dmSans(
                                      color: _goldPrimary,
                                      fontSize: 14,
                                      letterSpacing: 4.0,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Your Masterpiece\nSmile Begins Here.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.dmSans(
                                      color: _textDark,
                                      fontSize: (34 * k).clamp(24.0, 38.0),
                                      height: 1.1,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const Spacer(
                            flex: 1,
                          ), // Reduced spacer so the image fits nicely below
                          // ── CIRCULAR IMAGE WITH POP-OUT HEAD ──
                          FadeTransition(
                            opacity: _fadeAnim,
                            child: SlideTransition(
                              position: _slideAnim,
                              child: SizedBox(
                                height:
                                    stageH, // Head is allowed to overflow above this
                                width: double.infinity,
                                child: Stack(
                                  alignment: Alignment.bottomCenter,
                                  clipBehavior: Clip.none,
                                  children: [
                                    // 1. The Glossy Gradient Circle
                                    Positioned(
                                      bottom: 0,
                                      child: Container(
                                        width: circle,
                                        height: circle,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          // Same gradient as the "Let's Get Started" button
                                          gradient: goldGradient,
                                          // Glassy rim
                                          // ignore: deprecated_member_use
                                          border: Border.all(
                                            // ignore: deprecated_member_use
                                            color: Colors.white.withOpacity(
                                              0.55,
                                            ),
                                            width: 3,
                                          ),
                                          boxShadow: [
                                            // Deep floating shadow for depth
                                            BoxShadow(
                                              // ignore: deprecated_member_use
                                              color: _goldDeep.withOpacity(
                                                0.35,
                                              ),
                                              blurRadius: 40,
                                              spreadRadius: 2,
                                              offset: const Offset(0, 20),
                                            ),
                                            // Soft cyan glow around the edge
                                            BoxShadow(
                                              // ignore: deprecated_member_use
                                              color: _goldMid.withOpacity(0.25),
                                              blurRadius: 28,
                                              spreadRadius: -2,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: ClipOval(
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              // Inner shading: darker toward the bottom-right for roundness
                                              Container(
                                                decoration: BoxDecoration(
                                                  gradient: RadialGradient(
                                                    center: const Alignment(
                                                      0.6,
                                                      0.9,
                                                    ),
                                                    radius: 1.0,
                                                    colors: [
                                                      // ignore: deprecated_member_use
                                                      _goldDeep.withOpacity(
                                                        0.45,
                                                      ),
                                                      // ignore: deprecated_member_use
                                                      _goldDeep.withOpacity(
                                                        0.0,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              // Shine: bright glossy highlight at the top-left
                                              Container(
                                                decoration: BoxDecoration(
                                                  gradient: RadialGradient(
                                                    center: const Alignment(
                                                      -0.55,
                                                      -0.7,
                                                    ),
                                                    radius: 0.85,
                                                    colors: [
                                                      // ignore: deprecated_member_use
                                                      Colors.white.withOpacity(
                                                        0.6,
                                                      ),
                                                      // ignore: deprecated_member_use
                                                      Colors.white.withOpacity(
                                                        0.0,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              // Thin inner ring for a polished look
                                              Padding(
                                                padding: const EdgeInsets.all(
                                                  14,
                                                ),
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      // ignore: deprecated_member_use
                                                      color: Colors.white
                                                          .withOpacity(0.28),
                                                      width: 1.5,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    // 2. The Doctor Image: centered in the circle, body
                                    //    clipped to the circle, head popping out the top
                                    Positioned(
                                      bottom: 0,
                                      child: SizedBox(
                                        width: circle,
                                        height: imgH,
                                        child: ClipPath(
                                          clipper: const _PopOutClipper(),
                                          child: Image.asset(
                                            'assets/krischelle.png',
                                            fit: BoxFit.contain,
                                            alignment: Alignment.bottomCenter,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const Spacer(flex: 2),

                          // ── LETS GET STARTED BUTTON ──
                          FadeTransition(
                            opacity: _fadeAnim,
                            child: SlideTransition(
                              position: _slideAnim,
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: (W * 0.14).clamp(24.0, 55.0),
                                ),
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.mediumImpact();

                                    // ── FULLY FUNCTIONAL NAVIGATION ──
                                    Navigator.pushReplacement(
                                      context,
                                      PageRouteBuilder(
                                        pageBuilder:
                                            (
                                              context,
                                              animation,
                                              secondaryAnimation,
                                            ) => const WelcomeScreen(),
                                        transitionsBuilder:
                                            (
                                              context,
                                              animation,
                                              secondaryAnimation,
                                              child,
                                            ) {
                                              return FadeTransition(
                                                opacity: animation,
                                                child: child,
                                              );
                                            },
                                      ),
                                    );
                                  },
                                  child: Container(
                                    width: double.infinity,
                                    height: btnH,
                                    decoration: BoxDecoration(
                                      gradient: goldGradient,
                                      borderRadius: BorderRadius.circular(35),
                                      boxShadow: [
                                        BoxShadow(
                                          // ignore: deprecated_member_use
                                          color: _goldDeep.withOpacity(0.3),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              "Let's Get Started",
                                              style: GoogleFonts.dmSans(
                                                color: Colors.white,
                                                fontSize: 12.5 * k,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 2.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            // ignore: deprecated_member_use
                                            color: Colors.white.withOpacity(
                                              0.4,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.arrow_forward_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: 150 * k), // Bottom padding safeguard
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── POP-OUT CLIPPER ──
// Keeps the bottom half of the image inside the circle's curve, and lets
// everything above the circle's center line show in full. That's what makes
// the head "lap" over the top of the circle.
class _PopOutClipper extends CustomClipper<Path> {
  const _PopOutClipper();

  @override
  Path getClip(Size size) {
    final double r = size.width / 2;
    return Path()
      ..addOval(Rect.fromCircle(center: Offset(r, size.height - r), radius: r))
      ..addRect(Rect.fromLTRB(0, 0, size.width, size.height - r));
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ── PERFECTED GOLD PAINTER (same as Welcome Screen, now renders in mint/teal/cyan) ──
class PerfectGoldPainter extends CustomPainter {
  final LinearGradient gradient;
  PerfectGoldPainter(this.gradient);

  @override
  void paint(Canvas canvas, Size size) {
    final Rect fullRect = Offset.zero & size;

    // Solid Front Paint
    final Paint frontPaint = Paint()
      ..shader = gradient.createShader(fullRect)
      ..style = PaintingStyle.fill;

    // Translucent Back Paint for depth
    final Paint backPaint = Paint()
      ..shader = gradient.createShader(fullRect)
      ..style = PaintingStyle.fill
      ..colorFilter = ColorFilter.mode(
        // ignore: deprecated_member_use
        Colors.white.withOpacity(0.6),
        BlendMode.modulate,
      );

    // ── TOP RIGHT: LAYERED CURVES ──
    // 1. Top Back Curve
    final Path topBack = Path()
      ..moveTo(size.width * 0.35, 0)
      ..cubicTo(
        size.width * 0.5,
        size.height * 0.22,
        size.width * 0.85,
        size.height * 0.05,
        size.width,
        size.height * 0.2,
      )
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(topBack, backPaint);

    // 2. Top Front Curve
    final Path topFront = Path()
      ..moveTo(size.width * 0.5, 0)
      ..cubicTo(
        size.width * 0.65,
        size.height * 0.15,
        size.width * 0.9,
        0,
        size.width,
        size.height * 0.1,
      )
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(topFront, frontPaint);

    // ── BOTTOM LEFT: MIRRORED LAYERED CURVES ──
    // 1. Bottom Back Curve
    final Path bottomBack = Path()
      ..moveTo(size.width * 0.65, size.height)
      ..cubicTo(
        size.width * 0.5,
        size.height * 0.78,
        size.width * 0.15,
        size.height * 0.95,
        0,
        size.height * 0.8,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(bottomBack, backPaint);

    // 2. Bottom Front Curve
    final Path bottomFront = Path()
      ..moveTo(size.width * 0.5, size.height)
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.85,
        size.width * 0.1,
        size.height,
        0,
        size.height * 0.9,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(bottomFront, frontPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

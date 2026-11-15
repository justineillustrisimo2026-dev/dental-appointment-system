// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String? initialUsername;
  const ForgotPasswordScreen({super.key, this.initialUsername});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  // ── STEP 0 = VERIFY IDENTITY, STEP 1 = SET NEW PASSWORD ──
  int _step = 0;
  bool isLoading = false;
  bool _obscureNew = true, _obscureConfirm = true;

  final userCtrl = TextEditingController();
  final contactCtrl = TextEditingController();
  final newPassCtrl = TextEditingController();
  final confirmPassCtrl = TextEditingController();
  bool _f1 = false, _f2 = false, _f3 = false, _f4 = false;

  // ── ANIMATION VARIABLES ──
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ── MINT / TEAL / CYAN PALETTE ──
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  LinearGradient get goldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  @override
  void initState() {
    super.initState();
    if (widget.initialUsername != null) {
      userCtrl.text = widget.initialUsername!;
    }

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
    userCtrl.dispose();
    contactCtrl.dispose();
    newPassCtrl.dispose();
    confirmPassCtrl.dispose();
    super.dispose();
  }

  // ── STEP 1: VERIFY USERNAME + CONTACT NUMBER ──
  Future<void> _verifyIdentity() async {
    ScaffoldMessenger.of(context).clearSnackBars();
    if (userCtrl.text.trim().isEmpty || contactCtrl.text.trim().isEmpty) {
      _showMsg('Please fill all fields', Colors.redAccent.shade200);
      return;
    }
    if (contactCtrl.text.length != 11) {
      _showMsg('Contact must be 11 digits', Colors.redAccent.shade200);
      return;
    }

    setState(() => isLoading = true);

    // TODO: Replace this delay with your real API call that checks the
    // username + contact number against the patient record.
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;
    setState(() {
      isLoading = false;
      _step = 1;
    });
    HapticFeedback.mediumImpact();
  }

  // ── STEP 2: SAVE THE NEW PASSWORD ──
  Future<void> _resetPassword() async {
    ScaffoldMessenger.of(context).clearSnackBars();
    if (newPassCtrl.text.isEmpty || confirmPassCtrl.text.isEmpty) {
      _showMsg('Please fill all fields', Colors.redAccent.shade200);
      return;
    }
    if (newPassCtrl.text.length < 6) {
      _showMsg(
        'Password must be at least 6 characters',
        Colors.redAccent.shade200,
      );
      return;
    }
    if (newPassCtrl.text != confirmPassCtrl.text) {
      _showMsg('Passwords do not match', Colors.redAccent.shade200);
      return;
    }

    setState(() => isLoading = true);

    // TODO: Replace this delay with your real API call that saves the new
    // password for userCtrl.text.trim().
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;
    setState(() => isLoading = false);
    HapticFeedback.mediumImpact();

    _showMsg('Password reset successfully!', Colors.green.shade600);
    Navigator.pop(context); // Back to the login screen
  }

  void _showMsg(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── BACK BUTTON: step 2 goes back to step 1, step 1 goes back to login ──
  void _goBack() {
    ScaffoldMessenger.of(context).clearSnackBars();
    if (_step == 1) {
      setState(() => _step = 0);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _CurvePainter(goldGradient)),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 26),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Column(
                      children: [
                        const SizedBox(height: 24),

                        // ── LOGO ──
                        Container(
                          width: 90,
                          height: 90,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _cardWhite,
                            border: Border.all(
                              color: _goldMid.withOpacity(0.5),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _goldDeep.withOpacity(0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'assets/clinic_logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
                          ).createShader(bounds),
                          child: Text(
                            'SMILE ART',
                            style: GoogleFonts.cinzel(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // ── CARD ──
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: _cardWhite,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: _goldMid.withOpacity(0.28),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _goldDeep.withOpacity(0.13),
                                blurRadius: 40,
                                offset: const Offset(0, 16),
                                spreadRadius: -4,
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: _step == 0
                                  ? _buildVerifyStep()
                                  : _buildResetStep(),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ── BACK TO LOGIN ──
                        TextButton(
                          onPressed: _goBack,
                          child: RichText(
                            text: TextSpan(
                              text: _step == 0
                                  ? 'Remembered it? '
                                  : 'Wrong account? ',
                              style: GoogleFonts.dmSans(
                                color: _textMuted,
                                fontSize: 13,
                              ),
                              children: [
                                TextSpan(
                                  text: _step == 0
                                      ? '← Back to Login'
                                      : '← Go Back',
                                  style: GoogleFonts.dmSans(
                                    color: _goldPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── STEP 1 UI ──
  Widget _buildVerifyStep() {
    return Column(
      key: const ValueKey(0),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title('Forgot Password?'),
        const SizedBox(height: 6),
        Text(
          'Enter your username and the contact number you registered with to verify it\'s you.',
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 13,
            height: 1.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 22),
        _fieldLabel('Username'),
        const SizedBox(height: 6),
        _buildField(
          userCtrl,
          Icons.alternate_email_rounded,
          'Enter your username',
          _f1,
          (v) => setState(() => _f1 = v),
        ),
        const SizedBox(height: 18),
        _fieldLabel('Contact Number'),
        const SizedBox(height: 6),
        _buildField(
          contactCtrl,
          Icons.phone_android_rounded,
          'Enter your 11-digit number',
          _f2,
          (v) => setState(() => _f2 = v),
          kType: TextInputType.phone,
          formatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(11),
          ],
        ),
        const SizedBox(height: 28),
        _mainButton('VERIFY', _verifyIdentity),
      ],
    );
  }

  // ── STEP 2 UI ──
  Widget _buildResetStep() {
    return Column(
      key: const ValueKey(1),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title('Reset Password'),
        const SizedBox(height: 6),
        Text(
          'Create a new password for your account. Use at least 6 characters.',
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 13,
            height: 1.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 22),
        _fieldLabel('New Password'),
        const SizedBox(height: 6),
        _buildField(
          newPassCtrl,
          Icons.lock_outline_rounded,
          'Enter new password',
          _f3,
          (v) => setState(() => _f3 = v),
          isPass: true,
          obscure: _obscureNew,
          onToggle: () => setState(() => _obscureNew = !_obscureNew),
        ),
        const SizedBox(height: 18),
        _fieldLabel('Confirm Password'),
        const SizedBox(height: 6),
        _buildField(
          confirmPassCtrl,
          Icons.lock_reset_rounded,
          'Re-enter new password',
          _f4,
          (v) => setState(() => _f4 = v),
          isPass: true,
          obscure: _obscureConfirm,
          onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
        ),
        const SizedBox(height: 28),
        _mainButton('RESET PASSWORD', _resetPassword),
      ],
    );
  }

  Widget _title(String t) => Row(
    children: [
      Container(
        width: 4,
        height: 22,
        decoration: BoxDecoration(
          gradient: goldGradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 10),
      Text(
        t,
        style: GoogleFonts.dmSans(
          color: _textDark,
          fontSize: 22,
          fontWeight: FontWeight.w900,
        ),
      ),
    ],
  );

  Widget _fieldLabel(String label) => Text(
    label,
    style: GoogleFonts.dmSans(
      color: _textDark,
      fontSize: 13,
      fontWeight: FontWeight.w700,
    ),
  );

  Widget _mainButton(String label, VoidCallback onTap) => GestureDetector(
    onTap: isLoading ? null : onTap,
    child: Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: goldGradient,
        boxShadow: [
          BoxShadow(
            color: _goldDeep.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                label,
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  letterSpacing: 2.5,
                ),
              ),
      ),
    ),
  );

  Widget _buildField(
    TextEditingController ctrl,
    IconData icon,
    String hint,
    bool isFocused,
    ValueChanged<bool> onFocus, {
    bool isPass = false,
    bool obscure = false,
    VoidCallback? onToggle,
    TextInputType kType = TextInputType.text,
    List<TextInputFormatter>? formatters,
  }) {
    return Focus(
      onFocusChange: onFocus,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: _inputCream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isFocused ? _goldMid : _goldMid.withOpacity(0.22),
            width: isFocused ? 1.5 : 1,
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: _goldMid.withOpacity(0.15),
                    blurRadius: 14,
                    spreadRadius: -2,
                  ),
                ]
              : [],
        ),
        child: TextField(
          controller: ctrl,
          obscureText: isPass ? obscure : false,
          keyboardType: kType,
          inputFormatters: formatters,
          style: GoogleFonts.dmSans(
            color: _textDark,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(
              icon,
              color: isFocused ? _goldMid : _textMuted,
              size: 20,
            ),
            hintText: hint,
            hintStyle: GoogleFonts.dmSans(
              color: _textMuted.withOpacity(0.6),
              fontSize: 14,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 18,
              horizontal: 4,
            ),
            suffixIcon: isPass
                ? IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: _textMuted,
                      size: 18,
                    ),
                    onPressed: onToggle,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

// ── CURVE PAINTER (private, so it never clashes with the other screens) ──
class _CurvePainter extends CustomPainter {
  final LinearGradient gradient;
  _CurvePainter(this.gradient);

  @override
  void paint(Canvas canvas, Size size) {
    final Rect fullRect = Offset.zero & size;
    final Paint frontPaint = Paint()
      ..shader = gradient.createShader(fullRect)
      ..style = PaintingStyle.fill;
    final Paint backPaint = Paint()
      ..shader = gradient.createShader(fullRect)
      ..style = PaintingStyle.fill
      ..colorFilter = ColorFilter.mode(
        Colors.white.withOpacity(0.6),
        BlendMode.modulate,
      );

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

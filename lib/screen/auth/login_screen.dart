// ignore_for_file: deprecated_member_use
import '../dentist/dentist_main_screen.dart';
import '../dentist/dentist_dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import '../dashboard/dashboard_screen.dart';
import 'face_scan_screen.dart'; // <-- IMPORT

class LoginScreen extends StatefulWidget {
  final String? registeredFirstName,
      registeredLastName,
      registeredEmail,
      registeredContact;
  const LoginScreen({
    super.key,
    this.registeredFirstName,
    this.registeredLastName,
    this.registeredEmail,
    this.registeredContact,
  });
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final user = TextEditingController(); // email
  final pass = TextEditingController();
  bool isLoading = false, obscure = true;
  bool _userFocused = false, _passFocused = false;

  // Face ID is only offered when the typed email belongs to a dentist.
  bool _showFace = false;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _fieldFill = Color(0xFFE9F8F6);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _teal = Color(0xFF12A9BE);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  // ── DENTIST ACCOUNTS (demo): email -> [id, name, specialty] ──
  static const Map<String, List<String>> _dentistAccounts = {
    'lerahmapula@gmail.com': [
      'lerah',
      'Dr. Lerah Mapula',
      'Lead Orthodontist & Endodontist',
    ],
    'justineillustrisimo@gmail.com': [
      'justine',
      'Dr. Justine Illustrisimo',
      'General Dentist',
    ],
    'rianajanepepito@gmail.com': [
      'riana',
      'Dr. Riana Jane Pepito',
      'Oral Surgeon',
    ],
  };

  // Scales the existing layout down on shorter phone screens.
  double get _uiScale =>
      (MediaQuery.sizeOf(context).height / 850).clamp(0.78, 1.0);

  LinearGradient get goldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  @override
  void initState() {
    super.initState();
    if (widget.registeredEmail != null) {
      user.text = widget.registeredEmail!;
    }
    user.addListener(_onEmailChanged);
    _showFace = _isDentistEmail;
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

  bool get _isDentistEmail =>
      _dentistAccounts.containsKey(user.text.trim().toLowerCase());

  void _onEmailChanged() {
    final bool isDentist = _isDentistEmail;
    if (isDentist != _showFace && mounted) {
      setState(() => _showFace = isDentist);
    }
  }

  @override
  void dispose() {
    user.removeListener(_onEmailChanged);
    _animCtrl.dispose();
    user.dispose();
    pass.dispose();
    super.dispose();
  }

  // turns "maria.santos@gmail.com" into "Maria" (used when the patient
  // did not register in this session, so there is no saved first name)
  String _nameFromEmail(String email) {
    final String local = email.split('@').first.split(RegExp(r'[._\-+]')).first;
    if (local.isEmpty) return 'Patient';
    return local[0].toUpperCase() + local.substring(1);
  }

  // ── HANDLE REAL FACE SCAN RESULT ──
  Future<void> _handleFaceLogin() async {
    final String? dentistId = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const FaceScanScreen()),
    );

    if (dentistId != null) {
      String name = '';
      String spec = '';

      for (final account in _dentistAccounts.values) {
        if (account[0] == dentistId) {
          name = account[1];
          spec = account[2];
        }
      }

      DentistClinicDataStore.instance.loginDentist(dentistId, name, spec);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DentistMainScreen()),
        );
      }
    }
  }

  void _handleLogin() async {
    ScaffoldMessenger.of(context).clearSnackBars();
    if (user.text.trim().isEmpty || pass.text.trim().isEmpty) {
      _showMsg('Please enter your credentials', Colors.redAccent.shade200);
      return;
    }
    if (!RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(user.text.trim())) {
      _showMsg('Please enter a valid email address', Colors.redAccent.shade200);
      return;
    }

    setState(() => isLoading = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() => isLoading = false);

    final inputEmail = user.text.trim().toLowerCase();

    // ── DENTIST LOGIN (by email) ──
    final dentist = _dentistAccounts[inputEmail];
    if (dentist != null) {
      DentistClinicDataStore.instance.loginDentist(
        dentist[0],
        dentist[1],
        dentist[2],
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DentistMainScreen()),
      );
      return;
    }

    // ── PATIENT LOGIN ──
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DashboardScreen(
          patientName: widget.registeredEmail ?? user.text.trim(),
          firstName:
              widget.registeredFirstName ?? _nameFromEmail(user.text.trim()),
          lastName: widget.registeredLastName ?? 'Patient',
          contactNo: widget.registeredContact ?? '09123456789',
        ),
      ),
    );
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

  void _goRegister() {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: PerfectGoldPainter(goldGradient)),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final double w = (box.maxWidth - 52 * _uiScale).clamp(
                  240.0,
                  440.0,
                );

                final Widget content = FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: SizedBox(
                      width: w,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 10),
                          _buildHeader(),
                          const SizedBox(height: 22),
                          _buildCard(),
                          const SizedBox(height: 18),
                          GestureDetector(
                            onTap: _goRegister,
                            child: RichText(
                              text: TextSpan(
                                text: "Don't have an account? ",
                                style: GoogleFonts.dmSans(
                                  color: _textMuted,
                                  fontWeight: FontWeight.w400,
                                  fontSize: 13 * _uiScale,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Register Now →',
                                    style: GoogleFonts.dmSans(
                                      color: _goldPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13 * _uiScale,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                );

                // The page is scaled once to fit the FULL screen height (no
                // scrolling needed). When the keyboard opens it keeps that same
                // size and becomes scrollable instead of shrinking.
                final double kb = MediaQuery.viewInsetsOf(context).bottom;
                return SingleChildScrollView(
                  // extra room equal to the keyboard height lets the form
                  // scroll up so the password field stays reachable
                  padding: EdgeInsets.only(bottom: kb),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: kb > 0
                      ? const BouncingScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  child: SizedBox(
                    width: box.maxWidth,
                    height: box.maxHeight,
                    child: Center(
                      child: FittedBox(fit: BoxFit.scaleDown, child: content),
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

  // ── LOGO + BRAND + WELCOME ──
  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 100,
          height: 100,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _cardWhite,
            border: Border.all(color: _goldMid.withOpacity(0.5), width: 2),
            boxShadow: [
              BoxShadow(
                color: _goldDeep.withOpacity(0.22),
                blurRadius: 28,
                spreadRadius: 2,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Image.asset(
            'assets/clinic_logo.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ),
        const SizedBox(height: 16),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
            stops: [0.0, 0.35, 0.65, 1.0],
          ).createShader(bounds),
          child: Text(
            'SMILE ART',
            style: GoogleFonts.cinzel(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 9,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'DENTAL CLINIC',
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 5,
          ),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Welcome back!',
              style: GoogleFonts.dmSans(
                color: _teal,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.favorite_border_rounded, color: _teal, size: 20),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Log in to continue your dental journey',
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ── FORM CARD ──
  Widget _buildCard() {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: _goldMid.withOpacity(0.20), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _teal.withOpacity(0.14),
            blurRadius: 40,
            offset: const Offset(0, 16),
            spreadRadius: -4,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _fieldLabel('Email Address'),
            const SizedBox(height: 8),
            _buildField(
              user,
              Icons.email_rounded,
              'Enter your email',
              false,
              _userFocused,
              (v) => setState(() => _userFocused = v),
              kType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            _fieldLabel('Password'),
            const SizedBox(height: 8),
            _buildField(
              pass,
              Icons.lock_rounded,
              'Enter your password',
              true,
              _passFocused,
              (v) => setState(() => _passFocused = v),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ForgotPasswordScreen(initialUsername: user.text),
                    ),
                  );
                },
                child: Text(
                  'Forgot Password?',
                  style: GoogleFonts.dmSans(
                    color: _teal,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SizedBox(height: 13 * _uiScale),

            // ── SIGN IN ──
            GestureDetector(
              onTap: isLoading ? null : _handleLogin,
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  gradient: const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xFF0E8F9A), Color(0xFF26C6DA), _goldShine],
                    stops: [0.0, 0.6, 1.0],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _teal.withOpacity(0.38),
                      blurRadius: 20,
                      offset: const Offset(0, 9),
                    ),
                  ],
                ),
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'LOG IN',
                              style: GoogleFonts.dmSans(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5 * _uiScale,
                                letterSpacing: 2.5,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),

            // ── FACE ID (dentists only: shows after a dentist email is typed) ──
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _showFace
                  ? Column(
                      children: [
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Divider(
                                color: _textMuted.withOpacity(0.3),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                'OR',
                                style: GoogleFonts.dmSans(
                                  color: _textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(
                                color: _textMuted.withOpacity(0.3),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // ── FACE ID BUTTON ──
                        GestureDetector(
                          onTap: _handleFaceLogin,
                          child: Container(
                            width: double.infinity,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _fieldFill,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: _teal.withOpacity(0.7),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.face_retouching_natural,
                                  color: _teal,
                                  size: 21,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'LOGIN WITH FACE ID',
                                  style: GoogleFonts.dmSans(
                                    color: _teal,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11 * _uiScale,
                                    letterSpacing: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) => Text(
    label,
    style: GoogleFonts.dmSans(
      color: _textDark,
      fontSize: 12.5 * _uiScale,
      fontWeight: FontWeight.w800,
    ),
  );

  Widget _buildField(
    TextEditingController ctrl,
    IconData icon,
    String label,
    bool isPass,
    bool isFocused,
    ValueChanged<bool> onFocus, {
    TextInputType kType = TextInputType.text,
  }) {
    return Focus(
      onFocusChange: onFocus,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(8, 5, 4, 5),
        decoration: BoxDecoration(
          color: _fieldFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFocused ? _goldMid : _goldMid.withOpacity(0.28),
            width: isFocused ? 1.5 : 1,
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: _goldMid.withOpacity(0.18),
                    blurRadius: 14,
                    spreadRadius: -2,
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            // filled teal icon tile
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0E9AA7), Color(0xFF26C6DA)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: ctrl,
                obscureText: isPass ? obscure : false,
                keyboardType: kType,
                autocorrect: false,
                enableSuggestions: !isPass,
                style: GoogleFonts.dmSans(
                  color: _textDark,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
                decoration: InputDecoration(
                  hintText: label,
                  hintStyle: GoogleFonts.dmSans(
                    color: _textMuted.withOpacity(0.65),
                    fontSize: 13 * _uiScale,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
            if (isPass)
              IconButton(
                icon: Icon(
                  obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _textMuted,
                  size: 18,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                onPressed: () => setState(() => obscure = !obscure),
              ),
          ],
        ),
      ),
    );
  }
}

// The page's signature gradient curves (top-right and bottom-left).
// [showTop] / [showBottom] choose which corner to draw. [virtualHeight] lets the
// bottom curves keep their full-screen size when drawn inside a short panel.
class PerfectGoldPainter extends CustomPainter {
  final LinearGradient gradient;
  final bool showTop, showBottom;
  final double? virtualHeight;
  PerfectGoldPainter(
    this.gradient, {
    this.showTop = true,
    this.showBottom = true,
    this.virtualHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Size s = virtualHeight == null
        ? size
        : Size(size.width, virtualHeight!);

    canvas.save();
    if (virtualHeight != null) {
      canvas.clipRect(Offset.zero & size);
      canvas.translate(0, size.height - virtualHeight!);
    }

    final Rect fullRect = Offset.zero & s;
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

    if (showTop) {
      final Path topBack = Path()
        ..moveTo(s.width * 0.35, 0)
        ..cubicTo(
          s.width * 0.5,
          s.height * 0.22,
          s.width * 0.85,
          s.height * 0.05,
          s.width,
          s.height * 0.2,
        )
        ..lineTo(s.width, 0)
        ..close();
      canvas.drawPath(topBack, backPaint);

      final Path topFront = Path()
        ..moveTo(s.width * 0.5, 0)
        ..cubicTo(
          s.width * 0.65,
          s.height * 0.15,
          s.width * 0.9,
          0,
          s.width,
          s.height * 0.1,
        )
        ..lineTo(s.width, 0)
        ..close();
      canvas.drawPath(topFront, frontPaint);
    }

    if (showBottom) {
      final Path bottomBack = Path()
        ..moveTo(s.width * 0.65, s.height)
        ..cubicTo(
          s.width * 0.5,
          s.height * 0.78,
          s.width * 0.15,
          s.height * 0.95,
          0,
          s.height * 0.8,
        )
        ..lineTo(0, s.height)
        ..close();
      canvas.drawPath(bottomBack, backPaint);

      final Path bottomFront = Path()
        ..moveTo(s.width * 0.5, s.height)
        ..cubicTo(
          s.width * 0.35,
          s.height * 0.85,
          s.width * 0.1,
          s.height,
          0,
          s.height * 0.9,
        )
        ..lineTo(0, s.height)
        ..close();
      canvas.drawPath(bottomFront, frontPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

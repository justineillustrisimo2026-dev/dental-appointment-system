// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_screen.dart'; // also provides PerfectGoldPainter

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _firstCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _emailCtrl = TextEditingController(); // also the login ID
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool isLoading = false, obscure = true, obscureConfirm = true;

  // focus state per field (for the glowing border)
  final Map<String, bool> _focus = {};

  // 0 = Personal information, 1 = Account details
  int _step = 0;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ── SAME PALETTE AS LOGIN ──
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _fieldFill = Color(0xFFE9F8F6);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _teal = Color(0xFF12A9BE);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  // password-strength colors
  static const Color _okGreen = Color(0xFF059669);
  static const Color _warnOrange = Color(0xFFF59E0B);
  static const Color _badRed = Color(0xFFEF4444);

  // background curves (same as login)
  LinearGradient get goldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  // filled icon tile gradient (same as login field icons)
  static const LinearGradient _tileGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0E9AA7), Color(0xFF26C6DA)],
  );

  // main button gradient (same as login LOG IN button)
  static const LinearGradient _buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF0E8F9A), Color(0xFF26C6DA), _goldShine],
    stops: [0.0, 0.6, 1.0],
  );

  // ── PASSWORD RULES ──
  String get _pw => _passCtrl.text;
  bool get _hasLen => _pw.length >= 8;
  bool get _hasUpper => RegExp(r'[A-Z]').hasMatch(_pw);
  bool get _hasLower => RegExp(r'[a-z]').hasMatch(_pw);
  bool get _hasExtra => RegExp(r'[0-9]|[^A-Za-z0-9]').hasMatch(_pw);
  bool get _passValid => _hasLen && _hasUpper && _hasLower;

  // 0 = empty ... 4 = very strong
  int get _strength {
    if (_pw.isEmpty) return 0;
    int s = [_hasLen, _hasUpper, _hasLower].where((e) => e).length;
    if (_passValid && _hasExtra) s += 1;
    return s == 0 ? 1 : s;
  }

  String get _strengthLabel {
    switch (_strength) {
      case 0:
        return 'Required';
      case 1:
        return 'Weak';
      case 2:
        return 'Medium';
      case 3:
        return 'Strong';
      default:
        return 'Very strong';
    }
  }

  Color get _strengthColor {
    switch (_strength) {
      case 0:
        return _textMuted;
      case 1:
        return _badRed;
      case 2:
        return _warnOrange;
      case 3:
        return _goldPrimary;
      default:
        return _okGreen;
    }
  }

  @override
  void initState() {
    super.initState();
    // rebuild live so the strength meter and match indicator update as you type
    _passCtrl.addListener(() => setState(() {}));
    _confirmCtrl.addListener(() => setState(() {}));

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
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _contactCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ── STEP 1 -> STEP 2 ──
  void _next() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).clearSnackBars();
    if (_firstCtrl.text.trim().isEmpty ||
        _lastCtrl.text.trim().isEmpty ||
        _contactCtrl.text.trim().isEmpty) {
      _showMsg('Please fill all fields', Colors.redAccent.shade200);
      return;
    }
    if (_contactCtrl.text.length != 11) {
      _showMsg('Contact must be 11 digits', Colors.redAccent.shade200);
      return;
    }
    setState(() => _step = 1);
  }

  void _register() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).clearSnackBars();

    if (_emailCtrl.text.trim().isEmpty ||
        _passCtrl.text.isEmpty ||
        _confirmCtrl.text.isEmpty) {
      _showMsg('Please fill all fields', Colors.redAccent.shade200);
      return;
    }
    if (!RegExp(
      r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$',
    ).hasMatch(_emailCtrl.text.trim())) {
      _showMsg('Please enter a valid email address', Colors.redAccent.shade200);
      return;
    }
    if (!_passValid) {
      _showMsg(
        'Password must be 8+ characters with upper and lowercase letters',
        Colors.redAccent.shade200,
      );
      return;
    }
    if (_passCtrl.text != _confirmCtrl.text) {
      _showMsg('Passwords do not match', Colors.redAccent.shade200);
      return;
    }

    setState(() => isLoading = true);
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => isLoading = false);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            registeredFirstName: _firstCtrl.text.trim(),
            registeredLastName: _lastCtrl.text.trim(),
            // The email is the login ID.
            registeredEmail: _emailCtrl.text.trim(),
            registeredContact: _contactCtrl.text,
          ),
        ),
      );
    });
  }

  void _showMsg(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── STRONG PASSWORD GUIDE (compact, live) ──
  Widget _passwordGuide() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: _fieldFill.withOpacity(0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _passValid
              ? _okGreen.withOpacity(0.4)
              : _goldMid.withOpacity(0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _passValid
                    ? Icons.verified_user_rounded
                    : Icons.shield_outlined,
                size: 13,
                color: _passValid ? _okGreen : _teal,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  _passValid ? 'Strong password' : 'Strong password required',
                  style: GoogleFonts.dmSans(
                    color: _textDark,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                _strengthLabel,
                style: GoogleFonts.dmSans(
                  color: _strengthColor,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(4, (i) {
              final bool on = i < _strength;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 3.5,
                  margin: EdgeInsets.only(right: i == 3 ? 0 : 4),
                  decoration: BoxDecoration(
                    color: on ? _strengthColor : _goldMid.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 3,
            children: [
              _rule('8+ characters', _hasLen),
              _rule('A–Z', _hasUpper),
              _rule('a–z', _hasLower),
            ],
          ),
        ],
      ),
    );
  }

  // compact rule chip for the password guide
  Widget _rule(String text, bool ok) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 12,
          color: ok ? _okGreen : _textMuted.withOpacity(0.6),
        ),
        const SizedBox(width: 3),
        Text(
          text,
          style: GoogleFonts.dmSans(
            color: ok ? _okGreen : _textMuted,
            fontSize: 10.5,
            fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ── CONFIRM PASSWORD MATCH INDICATOR ──
  Widget _matchIndicator() {
    if (_confirmCtrl.text.isEmpty) return const SizedBox();
    final bool match = _passCtrl.text == _confirmCtrl.text;
    return Padding(
      padding: const EdgeInsets.only(top: 5, left: 4),
      child: Row(
        children: [
          Icon(
            match ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 13,
            color: match ? _okGreen : _badRed,
          ),
          const SizedBox(width: 6),
          Text(
            match ? 'Passwords match' : 'Passwords do not match',
            style: GoogleFonts.dmSans(
              color: match ? _okGreen : _badRed,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ── LOGO + BRAND + TITLE (same structure as login) ──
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
              'Create Account',
              style: GoogleFonts.dmSans(
                color: _teal,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.person_add_alt_1_rounded, color: _teal, size: 20),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Sign up to start your dental journey',
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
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
                final double w = (box.maxWidth - 48).clamp(240.0, 440.0);

                final Widget content = FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: SizedBox(
                      width: w,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 8),
                          _buildHeader(),
                          const SizedBox(height: 18),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                            alignment: Alignment.topCenter,
                            child: _buildCard(),
                          ),
                          const SizedBox(height: 16),
                          GestureDetector(
                            onTap: () {
                              ScaffoldMessenger.of(context).clearSnackBars();
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const LoginScreen(),
                                ),
                              );
                            },
                            child: RichText(
                              text: TextSpan(
                                text: 'Already a patient? ',
                                style: GoogleFonts.dmSans(
                                  color: _textMuted,
                                  fontWeight: FontWeight.w400,
                                  fontSize: 13,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Login →',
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
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                );

                // Fits the screen without scrolling. When the keyboard opens
                // the page keeps the same size and becomes scrollable.
                final double kb = MediaQuery.viewInsetsOf(context).bottom;
                return SingleChildScrollView(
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

  // two small bars: which of the 2 sections you are on
  Widget _stepBar() {
    Widget seg(int i, String label, IconData icon) {
      final bool on = _step >= i;
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 4,
              decoration: BoxDecoration(
                color: on ? _teal : _goldMid.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(icon, size: 14, color: on ? _teal : _textMuted),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      color: on ? _textDark : _textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        seg(0, '1. Personal info', Icons.person_rounded),
        const SizedBox(width: 10),
        seg(1, '2. Account details', Icons.lock_rounded),
      ],
    );
  }

  // ── FORM CARD: 2 sections (Personal info -> Account details) ──
  Widget _buildCard() {
    return Container(
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(30),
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
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _stepBar(),
            const SizedBox(height: 14),
            if (_step == 0) ..._personalSection() else ..._accountSection(),
          ],
        ),
      ),
    );
  }

  List<Widget> _personalSection() => [
    _buildField(
      'first',
      'First Name',
      _firstCtrl,
      Icons.badge_rounded,
      'Enter your first name',
      caps: TextCapitalization.words,
    ),
    const SizedBox(height: 12),
    _buildField(
      'last',
      'Last Name',
      _lastCtrl,
      Icons.badge_outlined,
      'Enter your last name',
      caps: TextCapitalization.words,
    ),
    const SizedBox(height: 12),
    _buildField(
      'contact',
      'Contact Number',
      _contactCtrl,
      Icons.phone_android_rounded,
      '11-digit mobile number',
      kType: TextInputType.phone,
      action: TextInputAction.done,
      formatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(11),
      ],
    ),
    const SizedBox(height: 18),
    _mainButton('NEXT', _next),
  ];

  List<Widget> _accountSection() => [
    _buildField(
      'email',
      'Email Address',
      _emailCtrl,
      Icons.email_rounded,
      'Enter your email (your login)',
      kType: TextInputType.emailAddress,
    ),
    const SizedBox(height: 12),
    _buildField(
      'pass',
      'Password',
      _passCtrl,
      Icons.lock_rounded,
      'Create a password',
      isPass: true,
      obs: obscure,
      onToggle: () => setState(() => obscure = !obscure),
    ),
    const SizedBox(height: 6),
    _passwordGuide(),
    const SizedBox(height: 12),
    _buildField(
      'confirm',
      'Confirm Password',
      _confirmCtrl,
      Icons.lock_reset_rounded,
      'Re-enter your password',
      isPass: true,
      obs: obscureConfirm,
      onToggle: () => setState(() => obscureConfirm = !obscureConfirm),
      action: TextInputAction.done,
    ),
    _matchIndicator(),
    const SizedBox(height: 16),
    Row(
      children: [
        GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            setState(() => _step = 0);
          },
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _fieldFill,
              shape: BoxShape.circle,
              border: Border.all(color: _teal.withOpacity(0.7), width: 1.5),
            ),
            child: const Icon(Icons.arrow_back_rounded, color: _teal, size: 22),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _mainButton('CREATE ACCOUNT', _register, loading: true),
        ),
      ],
    ),
  ];

  // main gradient button (same look as LOG IN, smaller)
  Widget _mainButton(String label, VoidCallback onTap, {bool loading = false}) {
    return GestureDetector(
      onTap: (loading && isLoading) ? null : onTap,
      child: Container(
        width: double.infinity,
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: _buttonGradient,
          boxShadow: [
            BoxShadow(
              color: _teal.withOpacity(0.38),
              blurRadius: 20,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Center(
          child: (loading && isLoading)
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
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    letterSpacing: 2.5,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) => Text(
    label,
    style: GoogleFonts.dmSans(
      color: _textDark,
      fontSize: 12.5,
      fontWeight: FontWeight.w800,
    ),
  );

  // label above + compact login-style field
  Widget _buildField(
    String key,
    String label,
    TextEditingController ctrl,
    IconData icon,
    String hint, {
    bool isPass = false,
    TextInputType kType = TextInputType.text,
    List<TextInputFormatter>? formatters,
    bool obs = true,
    VoidCallback? onToggle,
    TextInputAction action = TextInputAction.next,
    TextCapitalization caps = TextCapitalization.none,
  }) {
    final bool isFocused = _focus[key] ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        const SizedBox(height: 6),
        Focus(
          onFocusChange: (v) => setState(() => _focus[key] = v),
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
                SizedBox(
                  width: 32,
                  height: 32,
                  child: Icon(icon, color: _teal, size: 20),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    obscureText: isPass ? obs : false,
                    keyboardType: kType,
                    inputFormatters: formatters,
                    textInputAction: action,
                    textCapitalization: caps,
                    autocorrect: false,
                    enableSuggestions: !isPass,
                    style: GoogleFonts.dmSans(
                      color: _textDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: GoogleFonts.dmSans(
                        color: _textMuted.withOpacity(0.65),
                        fontSize: 13,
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
                      obs
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: _textMuted,
                      size: 18,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    onPressed: onToggle,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

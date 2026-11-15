// ignore_for_file: deprecated_member_use

import 'dart:io'; // Used for Mobile
import 'package:flutter/foundation.dart'; // Used for kIsWeb
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'login_screen.dart';
import 'camera_capture_screen.dart'; // Custom webcam screen (WEB ONLY)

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

  // ── UNIVERSAL IMAGE STATE ──
  XFile? _idImageFile;
  final ImagePicker _picker = ImagePicker();

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  // password-strength colors
  static const Color _okGreen = Color(0xFF059669);
  static const Color _warnOrange = Color(0xFFF59E0B);
  static const Color _badRed = Color(0xFFEF4444);

  LinearGradient get goldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  // clean two-tone gradient for badges, ring and button
  LinearGradient get accentGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldPrimary, _goldMid],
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

  void _register() {
    if (_firstCtrl.text.isEmpty ||
        _lastCtrl.text.isEmpty ||
        _contactCtrl.text.isEmpty ||
        _emailCtrl.text.isEmpty ||
        _passCtrl.text.isEmpty ||
        _confirmCtrl.text.isEmpty) {
      _showMsg('Please fill all fields', Colors.redAccent.shade200);
      return;
    }
    if (_contactCtrl.text.length != 11) {
      _showMsg('Contact must be 11 digits', Colors.redAccent.shade200);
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
    if (_idImageFile == null) {
      _showMsg(
        'Please take a photo or upload a valid ID.',
        Colors.redAccent.shade200,
      );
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
            registeredFirstName: _firstCtrl.text,
            registeredLastName: _lastCtrl.text,
            // The email is now the login ID. It is passed through the existing
            // registeredUsername parameter until LoginScreen is updated.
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

  // ── PICK IMAGE ──
  // WEB    + camera  -> custom live webcam screen (CameraCaptureScreen)
  // MOBILE + camera  -> native camera via image_picker (most reliable)
  // ANY    + gallery -> image_picker gallery
  Future<void> _pickImage(ImageSource source) async {
    try {
      XFile? file;

      if (source == ImageSource.camera && kIsWeb) {
        file = await Navigator.push<XFile>(
          context,
          MaterialPageRoute(
            builder: (_) => const CameraCaptureScreen(title: ''),
          ),
        );
      } else {
        file = await _picker.pickImage(
          source: source,
          imageQuality: 80,
          maxWidth: 1600,
          preferredCameraDevice: CameraDevice.rear,
        );
      }

      if (file != null && mounted) {
        setState(() => _idImageFile = file);
      }
    } on PlatformException catch (e) {
      final denied = e.code.contains('denied') || e.code.contains('access');
      _showMsg(
        denied
            ? 'Camera permission denied. Please allow camera access in Settings.'
            : 'Camera error: ${e.message ?? e.code}',
        Colors.redAccent,
      );
    } catch (e) {
      _showMsg('Could not open camera: $e', Colors.redAccent);
    }
  }

  void _showUploadIdSheet() {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: _cardWhite,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _goldMid.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Upload Valid ID',
                style: GoogleFonts.dmSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _buildUploadOption(
                      Icons.camera_alt_rounded,
                      'Camera',
                      () {
                        Navigator.pop(ctx);
                        // Small delay so the sheet fully closes before the
                        // camera opens (avoids context/route glitches).
                        Future.delayed(
                          const Duration(milliseconds: 250),
                          () => _pickImage(ImageSource.camera),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildUploadOption(
                      Icons.photo_library_rounded,
                      'Gallery',
                      () {
                        Navigator.pop(ctx);
                        Future.delayed(
                          const Duration(milliseconds: 250),
                          () => _pickImage(ImageSource.gallery),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUploadOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: _inputCream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _goldMid.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: _goldPrimary, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.dmSans(
                color: _textDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── SAFE IMAGE RENDERING (small thumbnail) ──
  Widget _buildPickedImage({double size = 46}) {
    if (_idImageFile == null) return const SizedBox();

    final Widget error = SizedBox(
      width: size,
      height: size,
      child: const Icon(Icons.broken_image_rounded, color: Colors.red),
    );

    if (kIsWeb) {
      return Image.network(
        _idImageFile!.path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, e, s) => error,
      );
    } else {
      return Image.file(
        File(_idImageFile!.path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, e, s) => error,
      );
    }
  }

  // ── COMPACT ID UPLOAD ROW ──
  Widget _buildIdUpload() {
    final bool has = _idImageFile != null;
    return GestureDetector(
      onTap: _showUploadIdSheet,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: has ? _okGreen.withOpacity(0.06) : _inputCream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: has ? _okGreen.withOpacity(0.5) : _goldMid.withOpacity(0.4),
            width: has ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            has
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _buildPickedImage(size: 46),
                  )
                : Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _goldPrimary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.badge_rounded,
                      color: _goldPrimary,
                      size: 22,
                    ),
                  ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (has) ...[
                        const Icon(
                          Icons.check_circle_rounded,
                          color: _okGreen,
                          size: 16,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Flexible(
                        child: Text(
                          has ? 'ID uploaded' : 'Upload valid ID',
                          style: GoogleFonts.dmSans(
                            color: has ? _okGreen : _goldPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    has ? 'Tap to change' : 'Driver\'s License, Passport, UMID',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(color: _textMuted, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (has)
              GestureDetector(
                onTap: () => setState(() => _idImageFile = null),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _badRed.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: _badRed,
                    size: 18,
                  ),
                ),
              )
            else
              const Icon(Icons.cloud_upload_rounded, color: _goldMid, size: 22),
          ],
        ),
      ),
    );
  }

  // ── STRONG PASSWORD GUIDE (live) ──
  Widget _passwordGuide() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _inputCream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _passValid
              ? _okGreen.withOpacity(0.4)
              : _goldMid.withOpacity(0.25),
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
                size: 16,
                color: _passValid ? _okGreen : _goldPrimary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _passValid
                      ? 'Great, your password is strong'
                      : 'Strong password required',
                  style: GoogleFonts.dmSans(
                    color: _textDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                _strengthLabel,
                style: GoogleFonts.dmSans(
                  color: _strengthColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(4, (i) {
              final bool on = i < _strength;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 5,
                  margin: EdgeInsets.only(right: i == 3 ? 0 : 5),
                  decoration: BoxDecoration(
                    color: on ? _strengthColor : _goldMid.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          _rule('At least 8 characters', _hasLen),
          _rule('One uppercase letter (A–Z)', _hasUpper),
          _rule('One lowercase letter (a–z)', _hasLower),
          const SizedBox(height: 4),
          Text(
            'Tip: add a number or symbol to make it even stronger.',
            style: GoogleFonts.dmSans(color: _textMuted, fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  Widget _rule(String text, bool ok) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 15,
            color: ok ? _okGreen : _textMuted.withOpacity(0.6),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: GoogleFonts.dmSans(
              color: ok ? _okGreen : _textMuted,
              fontSize: 11.5,
              fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── CONFIRM PASSWORD MATCH INDICATOR ──
  Widget _matchIndicator() {
    if (_confirmCtrl.text.isEmpty) return const SizedBox();
    final bool match = _passCtrl.text == _confirmCtrl.text;
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 4),
      child: Row(
        children: [
          Icon(
            match ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 15,
            color: match ? _okGreen : _badRed,
          ),
          const SizedBox(width: 6),
          Text(
            match ? 'Passwords match' : 'Passwords do not match',
            style: GoogleFonts.dmSans(
              color: match ? _okGreen : _badRed,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ── HEADER: clinic logo, brand name, "Sign up" ──
  Widget _buildHeader() {
    return Column(
      children: [
        // clinic logo (original image)
        Container(
          width: 90,
          height: 90,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _cardWhite,
            border: Border.all(color: _goldMid.withOpacity(0.5), width: 2),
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
            filterQuality: FilterQuality.high,
          ),
        ),
        const SizedBox(height: 14),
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
        const SizedBox(height: 14),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [_goldDeep, _goldPrimary, _goldMid],
          ).createShader(bounds),
          child: Text(
            'Sign up',
            style: GoogleFonts.dmSans(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Create your patient account',
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 13.5,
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
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: PerfectGoldPainter(goldGradient)),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 20,
                ),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Column(
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 22),

                        Container(
                          decoration: BoxDecoration(
                            color: _cardWhite,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: _goldMid.withOpacity(0.2),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _goldDeep.withOpacity(0.12),
                                blurRadius: 30,
                                offset: const Offset(0, 15),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ── 1. PERSONAL INFO ──
                                _section(Icons.person_rounded, 'Personal info'),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildField(
                                        'first',
                                        _firstCtrl,
                                        Icons.badge_rounded,
                                        'First Name',
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildField(
                                        'last',
                                        _lastCtrl,
                                        Icons.badge_outlined,
                                        'Last Name',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _buildField(
                                  'contact',
                                  _contactCtrl,
                                  Icons.phone_android_rounded,
                                  'Contact No. (11 digits)',
                                  kType: TextInputType.phone,
                                  formatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(11),
                                  ],
                                ),

                                // ── 2. IDENTITY ──
                                const SizedBox(height: 26),
                                _section(
                                  Icons.verified_user_rounded,
                                  'Identity verification',
                                ),
                                const SizedBox(height: 14),
                                _buildIdUpload(),

                                // ── 3. ACCOUNT ──
                                const SizedBox(height: 26),
                                _section(Icons.lock_rounded, 'Account details'),
                                const SizedBox(height: 14),
                                _buildField(
                                  'email',
                                  _emailCtrl,
                                  Icons.email_outlined,
                                  'Email Address',
                                  kType: TextInputType.emailAddress,
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 6,
                                    left: 4,
                                  ),
                                  child: Text(
                                    'You\'ll use this email to log in.',
                                    style: GoogleFonts.dmSans(
                                      color: _textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildField(
                                  'pass',
                                  _passCtrl,
                                  Icons.lock_outline_rounded,
                                  'Password',
                                  isPass: true,
                                  obs: obscure,
                                  onToggle: () =>
                                      setState(() => obscure = !obscure),
                                ),
                                const SizedBox(height: 10),
                                _passwordGuide(),
                                const SizedBox(height: 12),
                                _buildField(
                                  'confirm',
                                  _confirmCtrl,
                                  Icons.lock_reset_rounded,
                                  'Confirm Password',
                                  isPass: true,
                                  obs: obscureConfirm,
                                  onToggle: () => setState(
                                    () => obscureConfirm = !obscureConfirm,
                                  ),
                                ),
                                _matchIndicator(),

                                const SizedBox(height: 28),

                                // ── CREATE ACCOUNT BUTTON ──
                                GestureDetector(
                                  onTap: isLoading ? null : _register,
                                  child: Container(
                                    width: double.infinity,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(28),
                                      gradient: accentGradient,
                                      boxShadow: [
                                        BoxShadow(
                                          color: _goldDeep.withOpacity(0.35),
                                          blurRadius: 18,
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
                                                strokeWidth: 2.2,
                                              ),
                                            )
                                          : Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  'CREATE ACCOUNT',
                                                  style: GoogleFonts.dmSans(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 1.5,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                const Icon(
                                                  Icons.arrow_forward_rounded,
                                                  color: Colors.white,
                                                  size: 18,
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        TextButton(
                          onPressed: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          ),
                          child: RichText(
                            text: TextSpan(
                              text: 'Already a patient? ',
                              style: GoogleFonts.dmSans(
                                color: _textMuted,
                                fontSize: 13,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Login →',
                                  style: GoogleFonts.dmSans(
                                    color: _goldPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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

  // section header: gradient icon badge + title + divider line
  Widget _section(IconData icon, String label) => Row(
    children: [
      Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          gradient: accentGradient,
          borderRadius: BorderRadius.circular(11),
          boxShadow: [
            BoxShadow(
              color: _goldPrimary.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 17),
      ),
      const SizedBox(width: 10),
      Text(
        label,
        style: GoogleFonts.dmSans(
          color: _textDark,
          fontSize: 14.5,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.2,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(child: Container(height: 1, color: _goldMid.withOpacity(0.2))),
    ],
  );

  Widget _buildField(
    String key,
    TextEditingController ctrl,
    IconData icon,
    String label, {
    bool isPass = false,
    TextInputType kType = TextInputType.text,
    List<TextInputFormatter>? formatters,
    bool obs = true,
    VoidCallback? onToggle,
  }) {
    final bool isFocused = _focus[key] ?? false;
    return Focus(
      onFocusChange: (v) => setState(() => _focus[key] = v),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: _inputCream,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFocused ? _goldMid : _goldMid.withOpacity(0.15),
            width: isFocused ? 1.5 : 1,
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: _goldMid.withOpacity(0.18),
                    blurRadius: 10,
                    spreadRadius: -2,
                  ),
                ]
              : [],
        ),
        child: TextField(
          controller: ctrl,
          obscureText: isPass ? obs : false,
          keyboardType: kType,
          inputFormatters: formatters,
          style: GoogleFonts.dmSans(
            color: _textDark,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(
              icon,
              color: isFocused ? _goldMid : _textMuted,
              size: 18,
            ),
            hintText: label,
            hintStyle: TextStyle(
              color: _textMuted.withOpacity(0.5),
              fontSize: 13,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            suffixIcon: isPass
                ? IconButton(
                    icon: Icon(
                      obs ? Icons.visibility_off : Icons.visibility,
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

class PerfectGoldPainter extends CustomPainter {
  final LinearGradient gradient;
  PerfectGoldPainter(this.gradient);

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

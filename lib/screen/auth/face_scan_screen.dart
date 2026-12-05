// ignore_for_file: deprecated_member_use

// lib/screen/auth/face_scan_screen.dart
//
// ONE file for everything that uses the camera:
//   • FaceScanScreen      - dentist face login. Opens the camera by itself,
//                           counts down, takes the photo and checks it with
//                           Face++. Pops with the dentist id, or null.
//   • CameraCaptureScreen - the plain photo screen (register screen: valid ID).
//
// camera_capture_screen.dart is now only a one-line re-export of this file,
// so any file that still imports it keeps working.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

class CameraCaptureScreen extends StatefulWidget {
  /// Header subtitle, e.g. "Capture Valid ID" or "Face Scan".
  final String title;

  /// Hint shown on top of the preview.
  final String instruction;

  /// Use the front (selfie) camera when available.
  final bool preferFront;

  /// Shows an oval face guide + face tips instead of the ID-card frame.
  final bool faceMode;

  const CameraCaptureScreen({
    super.key,
    this.title = 'Capture Valid ID',
    this.instruction = 'Align your ID inside the frame',
    this.preferFront = false,
    this.faceMode = false,
  });

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  bool _isCapturing = false;
  String? _errorMessage;

  // ── Same palette as the register screen ──
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  LinearGradient get _gradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  /// Turns raw camera exceptions into messages a person can act on.
  String _friendlyError(Object e) {
    if (e is CameraException) {
      switch (e.code) {
        case 'CameraAccessDenied':
        case 'CameraAccessDeniedWithoutPrompt':
        case 'CameraAccessRestricted':
        case 'NotAllowedError':
          return 'Camera permission was denied.\n\n'
              'Click the lock icon in the address bar (or open your phone '
              'Settings) and allow camera access, then tap Retry.';
        case 'cameraNotFound':
        case 'NotFoundError':
          return 'No camera was found on this device.';
        case 'NotReadableError':
        case 'CameraNotReadable':
          return 'The camera is being used by another app or browser tab.\n\n'
              'Close it and tap Retry.';
        default:
          return 'Camera error (${e.code}): ${e.description ?? ''}';
      }
    }
    return 'Error initializing camera: $e';
  }

  Future<void> _initializeCamera() async {
    if (mounted) {
      setState(() {
        _errorMessage = null;
        _isCameraInitialized = false;
      });
    }

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(() => _errorMessage = 'No cameras found on this device.');
        }
        return;
      }

      final wanted = widget.preferFront
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final camera = _cameras.firstWhere(
        (c) => c.lensDirection == wanted,
        orElse: () => _cameras.first,
      );

      await _controller?.dispose();
      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      _controller = controller;

      await controller.initialize();

      if (!mounted) return;
      setState(() => _isCameraInitialized = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = _friendlyError(e));
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _isCapturing) {
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isCapturing = true);
    try {
      final XFile picture = await controller.takePicture();
      if (!mounted) return;
      Navigator.pop(context, picture);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCapturing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error taking picture: $e',
            style: GoogleFonts.dmSans(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          backgroundColor: Colors.redAccent.shade200,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  // ───────────────────────── UI ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _WavePainter(_gradient))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 18),
                  Expanded(child: _buildBody()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _cardWhite,
              border: Border.all(color: _goldMid.withOpacity(0.4), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: _goldDeep.withOpacity(0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.close_rounded, color: _goldPrimary),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
                ).createShader(bounds),
                child: Text(
                  'SMILE ART',
                  style: GoogleFonts.cinzel(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.title,
                style: GoogleFonts.dmSans(
                  color: _textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 44), // balances the close button
      ],
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) return _buildError();
    if (!_isCameraInitialized || _controller == null) return _buildLoading();
    return _buildCamera();
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
    color: _cardWhite,
    borderRadius: BorderRadius.circular(28),
    border: Border.all(color: _goldMid.withOpacity(0.2), width: 1.5),
    boxShadow: [
      BoxShadow(
        color: _goldDeep.withOpacity(0.1),
        blurRadius: 30,
        offset: const Offset(0, 15),
      ),
    ],
  );

  Widget _buildLoading() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 32),
        decoration: _cardDecoration,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                color: _goldPrimary,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Starting camera…',
              style: GoogleFonts.dmSans(
                color: _textDark,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Please allow camera access if asked',
              style: GoogleFonts.dmSans(color: _textMuted, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: _cardDecoration,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.videocam_off_rounded,
                  color: Colors.redAccent,
                  size: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Camera Unavailable',
                style: GoogleFonts.dmSans(
                  color: _textDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(
                  color: _textMuted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              _gradientButton(
                label: 'RETRY',
                icon: Icons.refresh_rounded,
                onTap: _initializeCamera,
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Go Back',
                  style: GoogleFonts.dmSans(
                    color: _textMuted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCamera() {
    return Column(
      children: [
        // ── Preview card ──
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: _cardDecoration,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                color: Colors.black,
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CameraPreview(_controller!),
                      // Frame overlay sizes itself to the preview
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: CustomPaint(
                            painter: widget.faceMode
                                ? _OvalFramePainter(_goldShine)
                                : _FramePainter(_goldShine),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            widget.instruction,
                            style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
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
        const SizedBox(height: 14),

        // ── Tips ──
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _tip(Icons.wb_sunny_rounded, 'Good light'),
            const SizedBox(width: 10),
            _tip(
              widget.faceMode ? Icons.face_rounded : Icons.flare_rounded,
              widget.faceMode ? 'Face centered' : 'No glare',
            ),
            const SizedBox(width: 10),
            _tip(
              widget.faceMode
                  ? Icons.visibility_rounded
                  : Icons.text_fields_rounded,
              widget.faceMode ? 'No mask/cap' : 'Readable',
            ),
          ],
        ),
        const SizedBox(height: 18),

        // ── Capture button ──
        GestureDetector(
          onTap: _isCapturing ? null : _takePicture,
          child: Container(
            width: 82,
            height: 82,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _cardWhite,
              border: Border.all(color: _goldMid.withOpacity(0.5), width: 2),
              boxShadow: [
                BoxShadow(
                  color: _goldDeep.withOpacity(0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: _gradient,
              ),
              child: Center(
                child: _isCapturing
                    ? const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'TAP TO CAPTURE',
          style: GoogleFonts.dmSans(
            color: _goldPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _tip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: _inputCream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _goldMid.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: _goldPrimary),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.dmSans(
              color: _textDark,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _gradientButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
          ),
          boxShadow: [
            BoxShadow(
              color: _goldDeep.withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.dmSans(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Corner brackets that guide the user to frame their ID.
class _FramePainter extends CustomPainter {
  final Color color;
  _FramePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const len = 32.0;
    final w = size.width;
    final h = size.height;

    // top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );
    // top-right
    canvas.drawPath(
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w, 0)
        ..lineTo(w, len),
      paint,
    );
    // bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, h - len)
        ..lineTo(0, h)
        ..lineTo(len, h),
      paint,
    );
    // bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(w - len, h)
        ..lineTo(w, h)
        ..lineTo(w, h - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Oval guide for face scanning.
class _OvalFramePainter extends CustomPainter {
  final Color color;
  _OvalFramePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    final w = size.width * 0.62;
    final h = size.height * 0.78;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: w,
      height: h,
    );
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Same soft wave background used on the register screen.
class _WavePainter extends CustomPainter {
  final LinearGradient gradient;
  _WavePainter(this.gradient);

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

// ══════════════════════════════════════════════════════════════════════════
// FACE LOGIN FOR DENTISTS
// ══════════════════════════════════════════════════════════════════════════
enum _Phase { starting, countdown, verifying, success, failed, cameraError }

class FaceScanScreen extends StatefulWidget {
  /// If the login form already knows which dentist is signing in, pass the id
  /// ('lerah' | 'justine' | 'riana') to verify exactly that person.
  /// Leave it null to find out who it is by comparing with every dentist.
  final String? expectedDentistId;
  const FaceScanScreen({super.key, this.expectedDentistId});

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  // ── PUT YOUR FACE++ API KEYS HERE (same as your original face_scan_screen) ──
  static const String _apiKey = 'dipG3YFEJQqvnpfjpc36azXLKb8R348r';
  static const String _apiSecret = 'JLvvYJ53UtwMttFCR_EbPKvXuEHmB6yy';

  /// Dentist id -> name. The photo for each lives at assets/<id>.png
  static const Map<String, String> _names = <String, String>{
    'lerah': 'Dr. Lerah Mapula',
    'justine': 'Dr. Justine Illustrisimo',
    'riana': 'Dr. Riana Jane Pepito',
  };

  static const double _minConfidence = 75.0; // never accept less than this
  static const double _minGap = 10.0; // best match must beat the next by this

  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  LinearGradient get _gradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: <double>[0.0, 0.35, 0.65, 1.0],
  );

  CameraController? _cam;
  _Phase _phase = _Phase.starting;
  int _count = 3;
  Timer? _timer;
  String _message = '';
  String? _matchedName;

  @override
  void initState() {
    super.initState();
    _openCamera(); // opens by itself - no button to tap
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cam?.dispose();
    super.dispose();
  }

  // ── 1. camera ───────────────────────────────────────────────────────────
  Future<void> _openCamera() async {
    setState(() {
      _phase = _Phase.starting;
      _message = '';
    });
    try {
      final List<CameraDescription> cams = await availableCameras();
      if (cams.isEmpty)
        throw CameraException('cameraNotFound', 'No camera found.');
      final CameraDescription cam = cams.firstWhere(
        (CameraDescription c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cams.first,
      );
      final CameraController? old = _cam;
      _cam = null;
      await old?.dispose();
      final CameraController c = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      _cam = c;
      await c.initialize();
      if (!mounted) return;
      _startCountdown();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.cameraError;
        _message =
            e is CameraException &&
                (e.code.contains('AccessDenied') ||
                    e.code.contains('Restricted'))
            ? 'Camera permission was denied. Open your phone Settings, allow camera access for this app, then tap Retry.'
            : 'Could not start the camera. ($e)';
      });
    }
  }

  // ── 2. countdown -> automatic capture ───────────────────────────────────
  void _startCountdown() {
    _timer?.cancel();
    setState(() {
      _phase = _Phase.countdown;
      _count = 3;
      _message = '';
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_count <= 1) {
        t.cancel();
        _captureAndVerify();
      } else {
        HapticFeedback.selectionClick();
        setState(() => _count--);
      }
    });
  }

  Future<void> _captureAndVerify() async {
    final CameraController? c = _cam;
    if (c == null || !c.value.isInitialized) return;
    setState(() => _phase = _Phase.verifying);
    HapticFeedback.mediumImpact();
    try {
      final XFile pic = await c.takePicture();
      final Uint8List bytes = await pic.readAsBytes();
      final _Outcome r = await _identify(bytes);
      if (!mounted) return;
      if (r.dentistId != null) {
        HapticFeedback.heavyImpact();
        setState(() {
          _phase = _Phase.success;
          _matchedName = _names[r.dentistId];
        });
        await Future<void>.delayed(const Duration(milliseconds: 1000));
        if (mounted) Navigator.pop(context, r.dentistId);
      } else {
        setState(() {
          _phase = _Phase.failed;
          _message = r.message;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.failed;
        _message = 'Could not take the photo. ($e)';
      });
    }
  }

  // ── 3. Face++ check ─────────────────────────────────────────────────────
  Future<_Outcome> _identify(Uint8List selfie) async {
    final List<String> ids = widget.expectedDentistId != null
        ? <String>[widget.expectedDentistId!]
        : _names.keys.toList();

    // One at a time: free Face++ keys allow only 1 request at once.
    final Map<String, double> scores = <String, double>{};
    double needed = _minConfidence;
    for (final String id in ids) {
      final _Cmp r = await _compare(selfie, id);
      if (r.error != null) return _Outcome(null, r.error!);
      scores[id] = r.confidence!;
      needed = max(needed, r.threshold);
    }

    final List<MapEntry<String, double>> ranked = scores.entries.toList()
      ..sort(
        (MapEntry<String, double> a, MapEntry<String, double> b) =>
            b.value.compareTo(a.value),
      );
    final MapEntry<String, double> best = ranked.first;
    debugPrint('Face scores: $scores (needed $needed)');

    if (best.value < needed) {
      return _Outcome(
        null,
        widget.expectedDentistId != null
            ? 'Face does not match ${_names[best.key] ?? best.key}.'
            : 'Face not recognized. Try again in good light.',
      );
    }
    if (ranked.length > 1 && best.value - ranked[1].value < _minGap) {
      return _Outcome(
        null,
        'Could not tell who this is. Face the camera straight and try again.',
      );
    }
    return _Outcome(best.key, '');
  }

  /// Same Face++ compare call as your original face_scan_screen.dart.
  Future<_Cmp> _compare(
    Uint8List selfie,
    String dentistId, {
    bool retry = true,
  }) async {
    try {
      final http.MultipartRequest request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api-us.faceplusplus.com/facepp/v3/compare'),
      );
      request.fields['api_key'] = _apiKey;
      request.fields['api_secret'] = _apiSecret;
      request.files.add(
        http.MultipartFile.fromBytes(
          'image_file1',
          selfie,
          filename: 'selfie.jpg',
        ),
      );

      final ByteData bytes = await rootBundle.load('assets/$dentistId.png');
      request.files.add(
        http.MultipartFile.fromBytes(
          'image_file2',
          bytes.buffer.asUint8List(),
          filename: '$dentistId.png',
        ),
      );

      final http.StreamedResponse streamed = await request.send();
      final http.Response response = await http.Response.fromStream(streamed);
      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (data['error_message'] != null) {
        final String err = data['error_message'].toString();
        debugPrint('Face++ error: $err');
        // free Face++ keys allow 1 request at a time: wait and try once more
        if (retry && err.contains('CONCURRENCY_LIMIT')) {
          await Future<void>.delayed(const Duration(seconds: 1));
          return _compare(selfie, dentistId, retry: false);
        }
        if (err.contains('AUTHENTICATION_ERROR') ||
            err.contains('INVALID_API')) {
          return _Cmp.fail(
            'Face++ API key/secret is invalid. Check _apiKey and _apiSecret.',
          );
        }
        return _Cmp.fail('Face++ error: $err');
      }
      if (data['confidence'] == null) {
        return _Cmp.fail(
          'No face detected. Face the camera in good light and try again.',
        );
      }
      final num? t =
          (data['thresholds'] as Map<String, dynamic>?)?['1e-5'] as num?;
      return _Cmp(
        confidence: (data['confidence'] as num).toDouble(),
        threshold: t?.toDouble() ?? 0,
      );
    } on FormatException {
      return _Cmp.fail('Unexpected response from the face server.');
    } catch (e) {
      debugPrint('Face API Error: $e');
      return _Cmp.fail(
        'Could not reach the face server. If you are on a browser this is '
        'usually a CORS block - try the Android/iOS app. ($e)',
      );
    }
  }

  // ── UI ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: <Widget>[
          Positioned.fill(child: CustomPaint(painter: _WavePainter(_gradient))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              child: Column(
                children: <Widget>[
                  _header(),
                  const SizedBox(height: 18),
                  Expanded(
                    child: _phase == _Phase.cameraError
                        ? _errorCard()
                        : _scanCard(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration get _cardDeco => BoxDecoration(
    color: _cardWhite,
    borderRadius: BorderRadius.circular(28),
    border: Border.all(color: _goldMid.withOpacity(0.2), width: 1.5),
    boxShadow: <BoxShadow>[
      BoxShadow(
        color: _goldDeep.withOpacity(0.1),
        blurRadius: 30,
        offset: const Offset(0, 15),
      ),
    ],
  );

  Widget _header() => Row(
    children: <Widget>[
      GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _cardWhite,
            border: Border.all(color: _goldMid.withOpacity(0.4), width: 1.5),
          ),
          child: const Icon(Icons.close_rounded, color: _goldPrimary),
        ),
      ),
      Expanded(
        child: Column(
          children: <Widget>[
            ShaderMask(
              shaderCallback: (Rect b) => const LinearGradient(
                colors: <Color>[_goldDeep, _goldMid, _goldShine, _goldMid],
              ).createShader(b),
              child: Text(
                'SMILE ART',
                style: GoogleFonts.cinzel(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 6,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Dentist Face Login',
              style: GoogleFonts.dmSans(
                color: _textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 44),
    ],
  );

  Widget _scanCard() {
    final bool ready = _cam != null && _cam!.value.isInitialized;
    final bool failed = _phase == _Phase.failed;
    final bool ok = _phase == _Phase.success;
    final String status = switch (_phase) {
      _Phase.starting => 'Starting camera…',
      _Phase.countdown => 'Look at the camera',
      _Phase.verifying => 'Checking your face…',
      _Phase.success => 'Welcome, ${_matchedName ?? 'Doctor'}',
      _Phase.failed => _message,
      _Phase.cameraError => '',
    };

    return Column(
      children: <Widget>[
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: _cardDeco,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                color: Colors.black,
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      if (ready)
                        CameraPreview(_cam!)
                      else
                        const CircularProgressIndicator(color: _goldShine),
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: CustomPaint(
                            painter: _OvalFramePainter(
                              ok
                                  ? Colors.greenAccent
                                  : (failed ? Colors.redAccent : _goldShine),
                            ),
                          ),
                        ),
                      ),
                      if (_phase == _Phase.countdown)
                        Text(
                          '$_count',
                          style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontSize: 84,
                            fontWeight: FontWeight.w900,
                            shadows: const <Shadow>[
                              Shadow(blurRadius: 16, color: Colors.black54),
                            ],
                          ),
                        ),
                      if (_phase == _Phase.verifying)
                        const CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 4,
                        ),
                      if (ok)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Colors.greenAccent,
                          size: 96,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          status,
          textAlign: TextAlign.center,
          style: GoogleFonts.dmSans(
            color: failed ? Colors.redAccent : _textDark,
            fontSize: failed ? 13.5 : 16,
            fontWeight: FontWeight.w800,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          failed || ok || _phase == _Phase.verifying
              ? ''
              : 'Face centered • good light • no mask or cap',
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        if (failed)
          _button('TRY AGAIN', Icons.refresh_rounded, _startCountdown),
        if (failed)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.dmSans(
                color: _textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _errorCard() => Center(
    child: SingleChildScrollView(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: _cardDeco,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.videocam_off_rounded,
              color: Colors.redAccent,
              size: 40,
            ),
            const SizedBox(height: 14),
            Text(
              'Camera Unavailable',
              style: GoogleFonts.dmSans(
                color: _textDark,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _message,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                color: _textMuted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            _button('RETRY', Icons.refresh_rounded, _openCamera),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Go Back',
                style: GoogleFonts.dmSans(
                  color: _textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _button(String label, IconData icon, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: <Color>[_goldDeep, _goldMid, _goldShine, _goldMid],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
      );
}

class _Outcome {
  final String? dentistId;
  final String message;
  const _Outcome(this.dentistId, this.message);
}

class _Cmp {
  final double? confidence;
  final double threshold;
  final String? error;
  const _Cmp({this.confidence, this.threshold = 0, this.error});
  factory _Cmp.fail(String m) => _Cmp(error: m);
}

// ignore_for_file: deprecated_member_use

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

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

// lib/auth/face_scan_screen.dart

import 'dart:convert';
import 'package:camera/camera.dart' show XFile;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'camera_capture_screen.dart';

class FaceScanScreen extends StatefulWidget {
  const FaceScanScreen({super.key});

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  bool _isScanning = false;
  String _selectedDentist = 'lerah';
  String? _errorMsg;

  // ── LOGIN PAGE TEAL/MINT PALETTE ──
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  // ── PUT YOUR FACE++ API KEYS HERE ──
  static const String _apiKey = 'dipG3YFEJQqvnpfjpc36azXLKb8R348r';
  static const String _apiSecret = 'JLvvYJ53UtwMttFCR_EbPKvXuEHmB6yy';

  static const Map<String, String> _dentistNames = {
    'lerah': 'Dr. Lerah Mapula',
    'justine': 'Dr. Justine Illustrisimo',
    'riana': 'Dr. Riana Jane Pepito',
  };

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _errorMsg = null;
    });
    HapticFeedback.mediumImpact();

    try {
      final XFile? selfie = await Navigator.push<XFile>(
        context,
        MaterialPageRoute(
          builder: (_) => const CameraCaptureScreen(
            title: 'Face Scan',
            instruction: 'Center your face in the oval',
            preferFront: true,
            faceMode: true,
          ),
        ),
      );

      if (!mounted) return;

      if (selfie == null) {
        setState(() => _isScanning = false);
        return;
      }

      final _VerifyResult result = await _verifyFace(selfie, _selectedDentist);

      if (!mounted) return;

      if (result.matched) {
        HapticFeedback.heavyImpact();
        Navigator.pop(context, _selectedDentist);
      } else {
        setState(() {
          _isScanning = false;
          _errorMsg = result.message;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _errorMsg = 'Could not start the camera: $e';
      });
    }
  }

  Future<_VerifyResult> _verifyFace(XFile selfie, String dentistId) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api-us.faceplusplus.com/facepp/v3/compare'),
      );

      request.fields['api_key'] = _apiKey;
      request.fields['api_secret'] = _apiSecret;

      final selfieBytes = await selfie.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(
          'image_file1',
          selfieBytes,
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

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (data['error_message'] != null) {
        final err = data['error_message'].toString();
        debugPrint('Face++ error: $err');
        if (err.contains('AUTHENTICATION_ERROR') ||
            err.contains('INVALID_API')) {
          return _VerifyResult(
            false,
            'Face++ API key/secret is invalid. Check _apiKey and _apiSecret.',
          );
        }
        return _VerifyResult(false, 'Face++ error: $err');
      }

      if (data['confidence'] == null) {
        return _VerifyResult(
          false,
          'No face detected. Face the camera in good light and try again.',
        );
      }

      final double confidence = (data['confidence'] as num).toDouble();
      debugPrint('Face Match Confidence: $confidence%');

      if (confidence > 75.0) return _VerifyResult(true, '');
      return _VerifyResult(
        false,
        'Face does not match ${_dentistNames[dentistId] ?? dentistId}',
      );
    } on FormatException {
      return _VerifyResult(false, 'Unexpected response from the face server.');
    } catch (e) {
      debugPrint('Face API Error: $e');
      return _VerifyResult(
        false,
        'Could not reach the face server. If you are on a browser this is '
        'usually a CORS block - try the Android/iOS app. ($e)',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Matched to login background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _textDark, // Matched to text dark
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Biometric Login',
                style: GoogleFonts.dmSans(
                  color: _textDark, // Matched
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Select your profile and scan your face',
                style: GoogleFonts.dmSans(
                  color: _textMuted, // Matched
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 40),

              // ── DENTIST SELECTOR ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: _cardWhite, // Matched
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _goldMid.withOpacity(0.5),
                    ), // Matched
                    boxShadow: [
                      BoxShadow(
                        color: _goldDeep.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedDentist,
                      dropdownColor: _cardWhite,
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: _goldPrimary,
                      ),
                      style: GoogleFonts.dmSans(
                        color: _textDark, // Matched
                        fontWeight: FontWeight.w700,
                      ),
                      isExpanded: true,
                      onChanged: _isScanning
                          ? null
                          : (String? val) {
                              if (val != null) {
                                setState(() {
                                  _selectedDentist = val;
                                  _errorMsg = null;
                                });
                              }
                            },
                      items: const [
                        DropdownMenuItem(
                          value: 'lerah',
                          child: Text('Dr. Lerah Mapula'),
                        ),
                        DropdownMenuItem(
                          value: 'justine',
                          child: Text('Dr. Justine Illustrisimo'),
                        ),
                        DropdownMenuItem(
                          value: 'riana',
                          child: Text('Dr. Riana Jane Pepito'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 50),

              // ── SCANNER UI ──
              GestureDetector(
                onTap: _isScanning ? null : _startScan,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer Ring
                    Container(
                      width: 250,
                      height: 250,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _goldMid.withOpacity(0.3), // Matched
                          width: 4,
                        ),
                      ),
                    ),
                    // Inner Circle
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 220,
                      height: 220,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isScanning
                            ? _goldShine.withOpacity(0.3)
                            : _inputCream, // Matched
                        border: Border.all(
                          color: _goldPrimary.withOpacity(0.5), // Matched
                          width: 2,
                        ),
                        boxShadow: _isScanning
                            ? [
                                BoxShadow(
                                  color: _goldPrimary.withOpacity(0.2),
                                  blurRadius: 30,
                                  spreadRadius: 10,
                                ),
                              ]
                            : [],
                      ),
                      child: Icon(
                        _isScanning
                            ? Icons.face_retouching_natural
                            : Icons.face_rounded,
                        color: _goldPrimary, // Matched
                        size: 100,
                      ),
                    ),
                    // Loading Indicator
                    if (_isScanning)
                      const SizedBox(
                        width: 250,
                        height: 250,
                        child: CircularProgressIndicator(
                          color: _goldDeep, // Matched
                          strokeWidth: 5,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // ── STATUS TEXT ──
              if (_errorMsg != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Text(
                    _errorMsg!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSans(
                      color: Colors.redAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              else
                Text(
                  _isScanning
                      ? 'Scanning Biometrics...'
                      : 'Tap the circle to scan',
                  style: GoogleFonts.dmSans(
                    color: _goldPrimary, // Matched
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerifyResult {
  final bool matched;
  final String message;
  _VerifyResult(this.matched, this.message);
}

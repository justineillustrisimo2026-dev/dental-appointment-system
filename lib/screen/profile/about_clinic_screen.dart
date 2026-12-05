// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_settings.dart';

class AboutClinicScreen extends StatefulWidget {
  final bool isDarkMode;

  const AboutClinicScreen({super.key, this.isDarkMode = false});

  @override
  State<AboutClinicScreen> createState() => _AboutClinicScreenState();
}

class _AboutClinicScreenState extends State<AboutClinicScreen> {
  late bool isDark;

  AppSettings get _st => AppSettings.instance;
  String _t(String k) => _st.t(k);

  @override
  void initState() {
    super.initState();
    isDark = widget.isDarkMode;
  }

  @override
  void didUpdateWidget(AboutClinicScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDarkMode != widget.isDarkMode) {
      setState(() => isDark = widget.isDarkMode);
    }
  }

  // ── PALETTE (same as dashboard / profile) ──
  static const Color _primary = Color(0xFF00A99D);
  static const Color _mid = Color(0xFF26C6DA);
  static const Color _deep = Color(0xFF00897B);
  static const Color _shine = Color(0xFF9DF2D6);

  static const String _address = 'LG, Gaisano Grandmall, Liloan, Philippines';
  static const String _phone = '0960 449 8318';
  static const String _mail = 'smileart.dentalavenue@gmail.com';

  Color get bg => isDark ? const Color(0xFF0A1716) : const Color(0xFFF5FBFA);
  Color get cardBg => isDark ? const Color(0xFF112423) : Colors.white;
  Color get inner => isDark ? const Color(0xFF183230) : const Color(0xFFF1FAF8);
  Color get ink => isDark ? const Color(0xFFF1FAF8) : const Color(0xFF0F2E2C);
  Color get muted => isDark ? const Color(0xFF8FB5B0) : const Color(0xFF5E8A86);
  Color get bdr => isDark ? const Color(0xFF1F3F3C) : _mid.withOpacity(0.20);

  LinearGradient get _heroGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_deep, _mid, _shine, _mid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  LinearGradient get _buttonGradient => const LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF26C6DA), Color(0xFF9DF2D6)],
    stops: <double>[0.0, 0.6, 1.0],
  );

  List<BoxShadow> get _shadow => [
    BoxShadow(
      color: isDark
          ? Colors.black.withOpacity(0.25)
          : const Color(0xFF12A9BE).withOpacity(0.08),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  // ── LAUNCHERS ──
  Future<void> _launch(Uri uri) async {
    HapticFeedback.selectionClick();
    bool ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open ${uri.scheme}',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openMaps() => _launch(
    Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=Gaisano+Grand+Mall+Liloan+Cebu',
    ),
  );
  Future<void> _call() => _launch(Uri.parse('tel:09604349004'));
  Future<void> _mailTo() => _launch(Uri.parse('mailto:$_mail'));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _t('aboutClinicTitle'),
          style: GoogleFonts.dmSans(
            color: ink,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _hero(),
          const SizedBox(height: 14),
          _quickActions(),
          const SizedBox(height: 22),

          _sectionLabel(_t('aboutUs')),
          const SizedBox(height: 10),
          _card(
            padding: const EdgeInsets.all(16),
            child: Text(
              _t('aboutUsBody'),
              style: GoogleFonts.dmSans(
                color: muted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 22),

          _sectionLabel(_t('contactInfo')),
          const SizedBox(height: 10),
          _card(
            child: Column(
              children: [
                _infoRow(
                  Icons.location_on_rounded,
                  _t('visitUs'),
                  _address,
                  _openMaps,
                ),
                Divider(height: 1, color: bdr, indent: 66),
                _infoRow(Icons.phone_rounded, _t('callUs'), _phone, _call),
                Divider(height: 1, color: bdr, indent: 66),
                _infoRow(Icons.email_rounded, _t('emailUs'), _mail, _mailTo),
              ],
            ),
          ),
          const SizedBox(height: 22),

          _sectionLabel(_t('ourLocation')),
          const SizedBox(height: 10),
          _mapCard(),
        ],
      ),
    );
  }

  // ── HERO BANNER (150 high, same as the dashboard banner) ──
  Widget _hero() => Container(
    height: 150,
    width: double.infinity,
    decoration: BoxDecoration(
      gradient: _heroGradient,
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(
          color: _deep.withOpacity(0.30),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -30,
          top: -30,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.10),
            ),
          ),
        ),
        Positioned(
          left: -20,
          bottom: -40,
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.08),
            ),
          ),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 62,
                height: 62,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/clinic_logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (c, e, s) => const Icon(
                    Icons.medical_services_rounded,
                    color: _primary,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'SMILE ART',
                style: GoogleFonts.cinzel(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _t('dentalClinic'),
                style: GoogleFonts.dmSans(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ── CALL / EMAIL / DIRECTIONS ──
  Widget _quickActions() => Row(
    children: [
      Expanded(child: _action(Icons.phone_rounded, _t('call'), _call)),
      const SizedBox(width: 10),
      Expanded(child: _action(Icons.email_rounded, _t('email'), _mailTo)),
      const SizedBox(width: 10),
      Expanded(
        child: _action(Icons.directions_rounded, _t('directions'), _openMaps),
      ),
    ],
  );

  Widget _action(IconData icon, String label, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: bdr),
            boxShadow: _shadow,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _primary, size: 18),
              const SizedBox(height: 3),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      );

  // ── CONTACT ROW ──
  Widget _infoRow(
    IconData icon,
    String title,
    String desc,
    VoidCallback onTap,
  ) => InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: inner,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _primary, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: ink,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: muted, size: 20),
        ],
      ),
    ),
  );

  // ── MAP CARD ──
  Widget _mapCard() => _card(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _primary.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.map_rounded, color: _primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _t('tapDirections').replaceAll('\n', ' '),
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: muted,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _openMaps,
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              gradient: _buttonGradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF12A9BE).withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.near_me_rounded,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  _t('openMaps'),
                  style: GoogleFonts.dmSans(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  // ── HELPERS ──
  Widget _card({required Widget child, EdgeInsets? padding}) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: bdr),
      boxShadow: _shadow,
    ),
    child: child,
  );

  Widget _sectionLabel(String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 4,
        height: 16,
        decoration: BoxDecoration(
          gradient: _heroGradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        t,
        style: GoogleFonts.dmSans(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: ink,
        ),
      ),
    ],
  );
}

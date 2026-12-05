// ignore_for_file: deprecated_member_use, duplicate_ignore
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class DentistProfileScreen extends StatelessWidget {
  final Map<String, String> dentist;
  final bool isDarkMode;
  final VoidCallback? onBook; // optional: shows a Book Appointment bar

  const DentistProfileScreen({
    super.key,
    required this.dentist,
    required this.isDarkMode,
    this.onBook,
  });

  // ── MINT / TEAL / CYAN PALETTE & SHADOWS ──
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8); // soft mint tint
  static const Color _goldDeep = Color(0xFF00897B); // deep teal
  static const Color _goldMid = Color(0xFF26C6DA); // fresh cyan
  static const Color _goldShine = Color(0xFF9DF2D6); // mint shine
  static const Color _goldPrimary = Color(0xFF00A99D); // primary teal
  static const Color _textDark = Color(0xFF0F2E2C); // deep teal-black
  static const Color _textMuted = Color(0xFF5E8A86); // muted teal-grey

  Color get bg => isDark ? const Color(0xFF0A1716) : const Color(0xFFF5FBFA);
  Color get cardBg => isDark ? const Color(0xFF112423) : _cardWhite;
  Color get innerSurface => isDark ? const Color(0xFF183230) : _inputCream;
  Color get txt => isDark ? _inputCream : _textDark;
  Color get txtMuted => isDark ? const Color(0xFF8FB5B0) : _textMuted;
  Color get bdr =>
      // ignore: deprecated_member_use
      isDark ? const Color(0xFF1F3F3C) : _goldMid.withOpacity(0.20);

  bool get isDark => isDarkMode;

  LinearGradient get goldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  // Clean two-tone gradient for rings, chips and small accents
  LinearGradient get ringGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldMid, _goldShine],
  );

  // ── Optional keys in the dentist map: 'experience' (e.g. "8 yrs"),
  //    'rating' (e.g. "4.9"), 'reviews' (e.g. "120"). Fallbacks shown if absent.
  @override
  Widget build(BuildContext context) {
    final List<String> krischelleServices = [
      'Consultation',
      'Panoramic X-ray',
      'Tooth Extraction',
      'Cleaning',
      'Dental Filling',
      'Braces Installation',
      'Braces Adjustment',
      'Root Canal',
      'Teeth Bleaching',
      'Wisdom Tooth',
      'Dentures',
      'Dental Crown',
      'Dental Bridge',
    ];
    final List<String> clydeServices = [
      'Consultation',
      'Panoramic X-ray',
      'Tooth Extraction',
      'Cleaning',
      'Dental Filling',
      'Teeth Bleaching',
      'Dentures',
      'Dental Crown',
      'Dental Bridge',
    ];

    final bool isKrischelle = (dentist['name'] ?? '').contains('Krischelle');
    final String rawServices = dentist['services'] ?? '';
    final List<String> activeServices = rawServices.trim().isNotEmpty
        ? rawServices
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList()
        : (isKrischelle ? krischelleServices : clydeServices);

    final String experience = (dentist['experience'] ?? '').trim().isNotEmpty
        ? dentist['experience']!
        : '5+ yrs';
    final String rating = (dentist['rating'] ?? '').trim().isNotEmpty
        ? dentist['rating']!
        : '4.9';
    final String reviews = (dentist['reviews'] ?? '').trim();

    final double heroH = (MediaQuery.of(context).size.height * 0.36).clamp(
      240.0,
      330.0,
    );

    return Theme(
      data: ThemeData(brightness: isDark ? Brightness.dark : Brightness.light),
      child: Scaffold(
        backgroundColor: bg,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── HERO ──
            SliverAppBar(
              expandedHeight: heroH,
              pinned: true,
              stretch: true,
              backgroundColor: bg,
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              leadingWidth: 54,
              leading: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 0, 8),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.3),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withOpacity(0.25)),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: BoxDecoration(gradient: goldGradient),
                    ),
                    Positioned(
                      top: -50,
                      right: -40,
                      child: Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.14),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 100,
                      left: -70,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.10),
                        ),
                      ),
                    ),
                    Image.asset(
                      dentist['img'] ?? '',
                      fit: BoxFit.fitHeight,
                      alignment: Alignment.bottomCenter,
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(
                            child: Icon(
                              Icons.person_rounded,
                              color: Colors.white54,
                              size: 70,
                            ),
                          ),
                    ),
                    Positioned(
                      bottom: -2,
                      left: 0,
                      right: 0,
                      height: 70,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [bg.withOpacity(0.0), bg],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -1,
                      left: 0,
                      right: 0,
                      height: 26,
                      child: Container(
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(24),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── CONTENT ──
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  onBook != null ? 90 : 32,
                ),
                child: Column(
                  children: [
                    // ── FLOATING INFO CARD: name, specialty, stats ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: bdr),
                        boxShadow: [
                          BoxShadow(
                            color: _goldDeep.withOpacity(isDark ? 0.0 : 0.10),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            dentist['name'] ?? '',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.dmSans(
                              color: txt,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              gradient: ringGradient,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_rounded,
                                  color: Colors.white,
                                  size: 13,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    dentist['spec'] ?? '',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.dmSans(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: innerSurface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: IntrinsicHeight(
                              child: Row(
                                children: [
                                  _statBox(
                                    Icons.workspace_premium_rounded,
                                    experience,
                                    'Experience',
                                  ),
                                  _vDivider(),
                                  _statBox(
                                    Icons.star_rounded,
                                    rating,
                                    reviews.isEmpty
                                        ? 'Rating'
                                        : '$reviews reviews',
                                    iconColor: const Color(0xFFF5B301),
                                  ),
                                  _vDivider(),
                                  _statBox(
                                    Icons.medical_services_rounded,
                                    '${activeServices.length}',
                                    'Services',
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── ABOUT ──
                    Container(
                      width: double.infinity,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: bdr),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: -4,
                            right: 8,
                            child: Icon(
                              Icons.format_quote_rounded,
                              color: _goldPrimary.withOpacity(0.10),
                              size: 72,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _secTitle('About'),
                                const SizedBox(height: 8),
                                Text(
                                  dentist['desc'] ?? '',
                                  style: GoogleFonts.dmSans(
                                    color: txt.withOpacity(0.88),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── SERVICES ──
                    Row(
                      children: [
                        Expanded(child: _secTitle('Expertise & Services')),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _goldPrimary.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${activeServices.length} services',
                            style: GoogleFonts.dmSans(
                              color: _goldPrimary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: activeServices
                            .map(
                              (sv) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: bdr),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: _goldPrimary,
                                      size: 13,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      sv,
                                      style: GoogleFonts.dmSans(
                                        color: txt,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: onBook == null
            ? null
            : Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  10 + MediaQuery.of(context).padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: cardBg,
                  border: Border(top: BorderSide(color: bdr)),
                ),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    onBook!();
                  },
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: goldGradient,
                      borderRadius: BorderRadius.circular(23),
                    ),
                    child: Center(
                      child: Text(
                        'BOOK APPOINTMENT',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _vDivider() => Container(
    width: 1,
    color: bdr,
    margin: const EdgeInsets.symmetric(vertical: 4),
  );

  Widget _statBox(
    IconData icon,
    String value,
    String label, {
    Color iconColor = _goldPrimary,
  }) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: iconColor, size: 18),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: GoogleFonts.dmSans(
              color: txt,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(
            color: txtMuted,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _secTitle(String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 3,
        height: 14,
        decoration: BoxDecoration(
          gradient: goldGradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 7),
      Flexible(
        child: Text(
          t,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(
            color: txt,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

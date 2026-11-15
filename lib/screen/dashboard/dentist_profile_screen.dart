// ignore_for_file: deprecated_member_use, duplicate_ignore
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class DentistProfileScreen extends StatelessWidget {
  final Map<String, String> dentist;
  final bool isDarkMode;

  const DentistProfileScreen({
    super.key,
    required this.dentist,
    required this.isDarkMode,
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

  @override
  Widget build(BuildContext context) {
    // ── HARDCODED SERVICES LISTS ──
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

    // Check the name to decide which list to display
    final bool isKrischelle = dentist['name']!.contains('Krischelle');
    final List<String> activeServices = isKrischelle
        ? krischelleServices
        : clydeServices;

    return Theme(
      data: ThemeData(brightness: isDark ? Brightness.dark : Brightness.light),
      child: Scaffold(
        backgroundColor: bg,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── HERO HEADER: gradient, large portrait, curved sheet ──
            SliverAppBar(
              expandedHeight: 420.0,
              pinned: true,
              stretch: true,
              backgroundColor: bg,
              elevation: 0,
              leading: Padding(
                padding: const EdgeInsets.all(8.0),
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
                    // decorative circles
                    Positioned(
                      top: -50,
                      right: -40,
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.14),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 120,
                      left: -70,
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.10),
                        ),
                      ),
                    ),
                    // large full-height portrait (same size as before)
                    Image.asset(
                      dentist['img']!,
                      fit: BoxFit.fitHeight,
                      alignment: Alignment.bottomCenter,
                      errorBuilder: (context, error, stackTrace) =>
                          const Center(
                            child: Icon(
                              Icons.person_rounded,
                              color: Colors.white54,
                              size: 80,
                            ),
                          ),
                    ),
                    // soft fade into the page
                    Positioned(
                      bottom: -2,
                      left: 0,
                      right: 0,
                      height: 90,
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
                    // curved sheet that the content slides up into
                    Positioned(
                      bottom: -1,
                      left: 0,
                      right: 0,
                      height: 40,
                      child: Container(
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(36),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── PROFILE CONTENT ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── NAME & SPECIALTY ──
                    Text(
                      dentist['name']!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.dmSans(
                        color: txt,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _goldPrimary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _goldPrimary.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            color: _goldPrimary,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            dentist['spec']!,
                            style: GoogleFonts.dmSans(
                              color: _goldPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // ── ABOUT CARD ──
                    Container(
                      width: double.infinity,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: bdr),
                        boxShadow: [
                          BoxShadow(
                            color: _goldDeep.withOpacity(0.08),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          // big faded quote mark as a design accent
                          Positioned(
                            top: -6,
                            right: 10,
                            child: Icon(
                              Icons.format_quote_rounded,
                              color: _goldPrimary.withOpacity(0.10),
                              size: 110,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        gradient: ringGradient,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: _goldPrimary.withOpacity(
                                              0.35,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.person_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'About',
                                      style: GoogleFonts.dmSans(
                                        color: txt,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  dentist['desc'] ?? '',
                                  style: GoogleFonts.dmSans(
                                    color: txt.withOpacity(0.88),
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w500,
                                    height: 1.7,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 36),

                    // ── SERVICES HEADER with count ──
                    Row(
                      children: [
                        _secTitle('Expertise & Services'),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: ringGradient,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: _goldPrimary.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            '${activeServices.length} services',
                            style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ── 2-COLUMN SERVICES GRID ──
                    GridView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 2.6,
                          ),
                      itemCount: activeServices.length,
                      itemBuilder: (context, index) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: bdr, width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: _goldDeep.withOpacity(0.06),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  gradient: ringGradient,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  activeServices[index],
                                  style: GoogleFonts.dmSans(
                                    color: txt,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _secTitle(String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 4,
        height: 18,
        decoration: BoxDecoration(
          gradient: goldGradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        t,
        style: GoogleFonts.dmSans(
          color: txt,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
    ],
  );
}

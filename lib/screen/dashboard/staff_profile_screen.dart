// ignore_for_file: deprecated_member_use, duplicate_ignore

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class StaffProfileScreen extends StatelessWidget {
  final Map<String, String> staff;
  final bool isDarkMode;

  const StaffProfileScreen({
    super.key,
    required this.staff,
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

  // Helper: read an optional field from the staff map, or fall back to a
  // sensible default so the screen still looks complete if a key is missing
  // from mock_data.dart.
  String _f(String key, String fallback) {
    final String? v = staff[key];
    return (v == null || v.trim().isEmpty) ? fallback : v;
  }

  @override
  Widget build(BuildContext context) {
    final String bio = _f(
      'bio',
      "A dedicated member of the Smile Art team, committed to giving every "
          "patient a warm welcome and a smooth, comfortable visit from start "
          "to finish.",
    );
    final String department = _f('department', 'Front Office');
    final String experience = _f('experience', '2+ yrs');
    final String email = _f(
      'email',
      "${staff['name'] ?? 'staff'}@smileart.clinic"
          .toLowerCase()
          .replaceAll(' ', '.')
          .replaceAll(RegExp(r'[^a-z0-9@.]'), ''),
    );
    final String phone = _f('phone', '(032) 555-0147');
    final String schedule = _f('schedule', 'Mon – Sat · 8:00 AM – 5:00 PM');
    final List<String> responsibilities = (staff['responsibilities'] ?? '')
        .split('|')
        .map((String s) => s.trim())
        .where((String s) => s.isNotEmpty)
        .toList();
    final List<String> shownDuties = responsibilities.isNotEmpty
        ? responsibilities
        : const <String>[
            'Greeting & assisting patients',
            'Scheduling appointments',
            'Maintaining clinic records',
          ];

    return Theme(
      data: ThemeData(brightness: isDark ? Brightness.dark : Brightness.light),
      child: Scaffold(
        backgroundColor: bg,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── HERO HEADER (same language as the dentist profile) ──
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
                    Image.asset(
                      staff['img']!,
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
                    Positioned(
                      bottom: -2,
                      left: 0,
                      right: 0,
                      height: 80,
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
                    // ── NAME & ROLE ──
                    Text(
                      staff['name'] ?? 'Staff Member',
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
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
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
                                Icons.badge_rounded,
                                color: _goldPrimary,
                                size: 15,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                staff['role'] ?? 'Staff',
                                style: GoogleFonts.dmSans(
                                  color: _goldPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: innerSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: bdr),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.apartment_rounded,
                                color: txtMuted,
                                size: 14,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                department,
                                style: GoogleFonts.dmSans(
                                  color: txt,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                                        gradient: goldGradient,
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
                                  bio,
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

                    const SizedBox(height: 20),

                    // ── QUICK STATS: experience + schedule ──
                    Row(
                      children: [
                        Expanded(
                          child: _statTile(
                            Icons.workspace_premium_rounded,
                            experience,
                            'Experience',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _statTile(
                            Icons.event_available_rounded,
                            schedule.split('·').first.trim(),
                            'Work days',
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // ── CONTACT INFO ──
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _secTitle('Contact Information'),
                    ),
                    const SizedBox(height: 14),
                    _infoRow(Icons.mail_outline_rounded, 'Email', email),
                    const SizedBox(height: 10),
                    _infoRow(Icons.call_outlined, 'Phone', phone),
                    const SizedBox(height: 10),
                    _infoRow(Icons.schedule_rounded, 'Working Hours', schedule),

                    const SizedBox(height: 28),

                    // ── RESPONSIBILITIES ──
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _secTitle('Responsibilities'),
                    ),
                    const SizedBox(height: 14),
                    ...shownDuties.map(
                      (String d) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: bdr, width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: _goldDeep.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  gradient: goldGradient,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 15,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  d,
                                  style: GoogleFonts.dmSans(
                                    color: txt,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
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
          fontSize: 17,
          fontWeight: FontWeight.w900,
        ),
      ),
    ],
  );

  Widget _statTile(IconData icon, String value, String label) => Container(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
    decoration: BoxDecoration(
      color: innerSurface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _goldPrimary.withOpacity(0.25)),
    ),
    child: Column(
      children: [
        Icon(icon, color: _goldPrimary, size: 22),
        const SizedBox(height: 8),
        Text(
          value,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(
            color: txt,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.dmSans(
            color: txtMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _infoRow(IconData icon, String label, String value) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: bdr),
      boxShadow: [
        BoxShadow(
          color: _goldDeep.withOpacity(0.05),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _goldPrimary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _goldPrimary, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.dmSans(
                  color: txtMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.dmSans(
                  color: txt,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

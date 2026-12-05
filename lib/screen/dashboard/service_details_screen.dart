// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class ServiceDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> service;
  final bool isDarkMode;

  const ServiceDetailsScreen({
    super.key,
    required this.service,
    required this.isDarkMode,
  });

  @override
  State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  // ── MINT / TEAL / CYAN PALETTE ──
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFE9F8F6);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _teal = Color(0xFF12A9BE);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  bool get isDark => widget.isDarkMode;
  Map<String, dynamic> get service => widget.service;

  Color get bg => isDark ? const Color(0xFF0A1716) : const Color(0xFFF5FBFA);
  Color get cardBg => isDark ? const Color(0xFF112423) : _cardWhite;
  Color get innerSurface => isDark ? const Color(0xFF183230) : _inputCream;
  Color get txt => isDark ? _inputCream : _textDark;
  Color get txtMuted => isDark ? const Color(0xFF8FB5B0) : _textMuted;
  Color get bdr =>
      isDark ? const Color(0xFF1F3F3C) : _goldMid.withOpacity(0.20);

  LinearGradient get tealGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0E9AA7), _goldMid, _goldShine],
    stops: [0.0, 0.6, 1.0],
  );

  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _collapsed = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final c = _scroll.hasClients && _scroll.offset > 230;
      if (c != _collapsed.value) _collapsed.value = c;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _collapsed.dispose();
    super.dispose();
  }

  // ── Staggered fade + slide-up entrance for each section ──
  Widget _reveal(int order, Widget child) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 500 + order * 140),
    curve: Curves.easeOutCubic,
    builder: (context, v, c) => Opacity(
      opacity: v,
      child: Transform.translate(offset: Offset(0, 26 * (1 - v)), child: c),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final List<String> beforeCare = List<String>.from(service['before'] ?? []);
    final List<String> afterCare = List<String>.from(service['after'] ?? []);
    final List<String> warnings = List<String>.from(service['warnings'] ?? []);
    final List<String> steps = List<String>.from(service['steps'] ?? []);
    final List<String> benefits = List<String>.from(service['benefits'] ?? []);
    final String ideal = (service['ideal'] ?? '') as String;
    final String recovery = (service['recovery'] ?? '') as String;
    final double heroH = (MediaQuery.of(context).size.height * 0.42).clamp(
      280.0,
      400.0,
    );

    return Theme(
      data: ThemeData(
        brightness: isDark ? Brightness.dark : Brightness.light,
        splashFactory: NoSplash.splashFactory,
      ),
      child: Scaffold(
        backgroundColor: bg,
        bottomNavigationBar: _bookBar(),
        body: CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── HERO HEADER ──
            SliverAppBar(
              expandedHeight: heroH,
              pinned: true,
              stretch: true,
              elevation: 0,
              scrolledUnderElevation: 0,
              backgroundColor: bg,
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: false,
              leading: Padding(
                padding: const EdgeInsets.all(8),
                child: _glassBtn(Icons.arrow_back_rounded, () {
                  HapticFeedback.lightImpact();
                  Navigator.pop(context);
                }),
              ),
              title: ValueListenableBuilder<bool>(
                valueListenable: _collapsed,
                builder: (context, c, _) => AnimatedOpacity(
                  opacity: c ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    service['n'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      color: txt,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              centerTitle: true,
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: const [StretchMode.zoomBackground],
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      service['img'] as String,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: innerSurface,
                        child: Center(
                          child: Icon(
                            Icons.image_not_supported_rounded,
                            color: txtMuted,
                            size: 80,
                          ),
                        ),
                      ),
                    ),
                    // dark top fade so the back button always reads
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 120,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.45),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // soft fade into the page
                    Positioned(
                      bottom: -2,
                      left: 0,
                      right: 0,
                      height: 130,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [bg.withOpacity(0), bg],
                          ),
                        ),
                      ),
                    ),
                    // price badge floating on the photo
                    Positioned(
                      right: 20,
                      bottom: 26,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          gradient: tealGradient,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: _teal.withOpacity(0.45),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Text(
                          service['p'] as String,
                          style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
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
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _reveal(
                      0,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _teal.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _teal.withOpacity(0.25),
                              ),
                            ),
                            child: Text(
                              'DENTAL PROCEDURE',
                              style: GoogleFonts.dmSans(
                                color: _teal,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            service['n'] as String,
                            style: GoogleFonts.dmSans(
                              color: txt,
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── QUICK FACTS ──
                    _reveal(1, _facts()),
                    const SizedBox(height: 28),

                    // ── ABOUT ──
                    _reveal(
                      2,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _secTitle('About this Procedure'),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: _cardDeco(),
                            child: Text(
                              service['desc'] as String,
                              style: GoogleFonts.dmSans(
                                color: txt.withOpacity(0.85),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                height: 1.65,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (ideal.isNotEmpty || recovery.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _reveal(
                        3,
                        Column(
                          children: [
                            if (ideal.isNotEmpty)
                              _noteTile(
                                Icons.person_search_rounded,
                                'Best for',
                                ideal,
                              ),
                            if (ideal.isNotEmpty && recovery.isNotEmpty)
                              const SizedBox(height: 12),
                            if (recovery.isNotEmpty)
                              _noteTile(
                                Icons.healing_rounded,
                                'Recovery',
                                recovery,
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (steps.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      _reveal(
                        3,
                        _infoCard(
                          title: 'What Happens During the Visit',
                          items: steps,
                        ),
                      ),
                    ],
                    if (benefits.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _reveal(
                        4,
                        _infoCard(
                          title: 'Benefits',
                          items: benefits,
                          bullets: true,
                        ),
                      ),
                    ],
                    if (beforeCare.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _reveal(
                        4,
                        _infoCard(
                          title: 'How to Prepare (Before)',
                          items: beforeCare,
                        ),
                      ),
                    ],
                    if (afterCare.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _reveal(
                        5,
                        _infoCard(
                          title: 'Aftercare (What to do after)',
                          items: afterCare,
                        ),
                      ),
                    ],
                    if (warnings.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _reveal(
                        6,
                        _infoCard(
                          title: 'When we cannot perform this',
                          items: warnings,
                          isWarning: true,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── QUICK FACTS: side by side, stacked on very narrow phones ──
  Widget _facts() {
    final bool narrow = MediaQuery.of(context).size.width < 360;
    final Widget price = _factTile(
      Icons.payments_rounded,
      'Price',
      service['p'] as String,
    );
    final Widget dur = _factTile(
      Icons.access_time_rounded,
      'Duration',
      service['dur'] as String,
    );
    if (narrow) {
      return Column(
        children: [
          Row(children: [price]),
          const SizedBox(height: 10),
          Row(children: [dur]),
        ],
      );
    }
    return Row(children: [price, const SizedBox(width: 12), dur]);
  }

  // ── STICKY BOOKING BAR: price summary + book button ──
  Widget _bookBar() => Container(
    padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
    decoration: BoxDecoration(
      color: cardBg,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      border: Border(top: BorderSide(color: bdr)),
      boxShadow: [
        BoxShadow(
          color: _teal.withOpacity(isDark ? 0.15 : 0.12),
          blurRadius: 26,
          offset: const Offset(0, -8),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Starting at',
                style: GoogleFonts.dmSans(
                  color: txtMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                service['p'] as String,
                style: GoogleFonts.dmSans(
                  color: _teal,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
          const SizedBox(width: 18),
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                // Pop this screen and pass the service ID back to the dashboard
                Navigator.pop(context, service['id']);
              },
              child: Container(
                height: 58,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xFF0E8F9A), _goldMid, _goldShine],
                    stops: [0.0, 0.6, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: _teal.withOpacity(0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Book This Procedure',
                          maxLines: 1,
                          style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            letterSpacing: 0.3,
                          ),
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
  );

  // ── GLASS ROUND BUTTON (back) ──
  Widget _glassBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.35),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.35)),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    ),
  );

  // ── QUICK FACT TILE ──
  Widget _factTile(IconData icon, String label, String value) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDeco(radius: 20),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: tealGradient,
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: _teal.withOpacity(0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 20),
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
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    color: txt,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  BoxDecoration _cardDeco({double radius = 24}) => BoxDecoration(
    color: cardBg,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: bdr),
    boxShadow: [
      BoxShadow(
        color: isDark
            ? Colors.black.withOpacity(0.25)
            : _teal.withOpacity(0.07),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );

  // ── NOTE TILE: icon + label + longer text (Best for / Recovery) ──
  Widget _noteTile(IconData icon, String label, String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: _cardDeco(radius: 20),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: tealGradient,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.dmSans(
                  color: txtMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                text,
                style: GoogleFonts.dmSans(
                  color: txt,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ── INFO CARD: numbered steps (or red bullets for warnings) ──
  Widget _infoCard({
    required String title,
    required List<String> items,
    bool isWarning = false,
    bool bullets = false,
  }) {
    final bool dot = isWarning || bullets;
    final Color accent = isWarning ? Colors.redAccent : _goldPrimary;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isWarning
            ? Colors.redAccent.withOpacity(isDark ? 0.08 : 0.05)
            : cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isWarning ? Colors.redAccent.withOpacity(0.3) : bdr,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.25)
                : (isWarning ? Colors.redAccent : _teal).withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 22,
                decoration: BoxDecoration(
                  gradient: isWarning ? null : tealGradient,
                  color: isWarning ? Colors.redAccent : null,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.dmSans(
                    color: isWarning ? Colors.redAccent.shade400 : txt,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${items.length}',
                  style: GoogleFonts.dmSans(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(items.length, (i) {
            final bool last = i == items.length - 1;
            return Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  dot
                      ? Container(
                          margin: const EdgeInsets.only(top: 7, left: 8),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        )
                      : Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            gradient: tealGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${i + 1}',
                              style: GoogleFonts.dmSans(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        items[i],
                        style: GoogleFonts.dmSans(
                          color: txt.withOpacity(0.85),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ── SECTION TITLE with vertical gradient line ──
  Widget _secTitle(String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 4,
        height: 22,
        decoration: BoxDecoration(
          gradient: tealGradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 10),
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

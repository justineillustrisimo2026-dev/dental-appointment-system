// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// API base URL for the patient profile pages. Change once, used everywhere.
const String kApiBase = 'http://10.119.199.210:5000';

/// Extra breathing room under the dashboard's top bar. Raise it if the
/// page title still touches the bar on your phone; lower it for less space.
const double kProfileTopExtra = 28;

/// Space the profile pages must leave at the top so the dashboard's header
/// never covers the title or the back button.
double pTopGap(BuildContext context) {
  final MediaQueryData mq = MediaQuery.of(context);
  // mq.padding.top already includes the dashboard app bar when the dashboard
  // Scaffold extends its body behind it; viewPadding.top + 70 is the fallback.
  final double bar = mq.padding.top > mq.viewPadding.top + 70
      ? mq.padding.top
      : mq.viewPadding.top + 70;
  return bar + kProfileTopExtra;
}

/// Shared colours / gradients so every profile sub-page matches the profile.
class PTheme {
  final bool isDark;
  const PTheme(this.isDark);

  static const Color primary = Color(0xFF00A99D);
  static const Color mid = Color(0xFF26C6DA);
  static const Color deep = Color(0xFF00897B);
  static const Color shine = Color(0xFF9DF2D6);

  Color get bg => isDark ? const Color(0xFF0A1716) : const Color(0xFFF5FBFA);
  Color get cardBg => isDark ? const Color(0xFF112423) : Colors.white;
  Color get inner => isDark ? const Color(0xFF183230) : const Color(0xFFF1FAF8);
  Color get ink => isDark ? const Color(0xFFF1FAF8) : const Color(0xFF0F2E2C);
  Color get muted => isDark ? const Color(0xFF8FB5B0) : const Color(0xFF5E8A86);
  Color get bdr => isDark ? const Color(0xFF1F3F3C) : mid.withOpacity(0.20);

  LinearGradient get button => const LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF26C6DA), Color(0xFF9DF2D6)],
    stops: <double>[0.0, 0.6, 1.0],
  );

  static const LinearGradient bar = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF6FDDBF)],
  );

  List<BoxShadow> get shadow => [
    BoxShadow(
      color: isDark
          ? Colors.black.withOpacity(0.25)
          : const Color(0xFF12A9BE).withOpacity(0.08),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
}

/// Page title row with a back button (same look as the profile header).
class SubPageHeader extends StatelessWidget {
  final PTheme theme;
  final String title, subtitle;
  final VoidCallback onBack;
  const SubPageHeader({
    super.key,
    required this.theme,
    required this.title,
    required this.subtitle,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onBack();
          },
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: theme.bdr),
              boxShadow: theme.shadow,
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: PTheme.primary,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 4,
          height: 38,
          decoration: BoxDecoration(
            gradient: PTheme.bar,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                softWrap: true,
                style: GoogleFonts.dmSans(
                  color: theme.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.2,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                  color: theme.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class PCard extends StatelessWidget {
  final PTheme theme;
  final Widget child;
  final EdgeInsets padding;
  const PCard({
    super.key,
    required this.theme,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: theme.cardBg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: theme.bdr),
      boxShadow: theme.shadow,
    ),
    child: child,
  );
}

Widget pIconTile(PTheme t, IconData i) => Container(
  width: 40,
  height: 40,
  decoration: BoxDecoration(
    color: t.inner,
    borderRadius: BorderRadius.circular(12),
  ),
  child: Icon(i, color: PTheme.primary, size: 19),
);

void pSnack(BuildContext context, String msg, {bool ok = false}) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: ok ? Colors.green.shade600 : Colors.redAccent.shade200,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_settings.dart';
import 'profile_ui.dart';

/// Terms and Conditions page (sits inside the profile tab so the
/// dashboard header + bottom navigation stay visible).
class TermsPage extends StatelessWidget {
  final bool isDark;
  final VoidCallback onBack;
  const TermsPage({super.key, required this.isDark, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final PTheme th = PTheme(isDark);
    String t(String k) => AppSettings.instance.t(k);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SubPageHeader(
          theme: th,
          title: t('terms'),
          subtitle: t('termsUpdated'),
          onBack: onBack,
        ),
        const SizedBox(height: 18),
        PCard(
          theme: th,
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 1; i <= 7; i++) ...[
                const SizedBox(height: 14),
                Text(
                  t('t$i'),
                  style: GoogleFonts.dmSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: th.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  t('t${i}b'),
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    color: th.muted,
                    height: 1.55,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

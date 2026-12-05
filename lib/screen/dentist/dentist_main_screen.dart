// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'dentist_calendar_screen.dart';
import 'dentist_dashboard_screen.dart';
import 'dentist_patients_screen.dart';
import 'dentist_profile_screen.dart';

/// Hosts the 4 dentist tabs. The selected tab lives in
/// DentistClinicDataStore.selectedTabIndex, so buttons anywhere in the app
/// (e.g. the hero banner) can switch tabs with store.setTabIndex(n).
class DentistMainScreen extends StatefulWidget {
  const DentistMainScreen({super.key});

  @override
  State<DentistMainScreen> createState() => _DentistMainScreenState();
}

class _DentistMainScreenState extends State<DentistMainScreen> {
  // getter (not a field) so it also survives a hot reload
  DentistClinicDataStore get _store => DentistClinicDataStore.instance;

  Color get _bg => DentistPalette.bg;
  Color get _muted => DentistPalette.muted;
  static const Color _svcTeal = Color(0xFF12A9BE);
  static const LinearGradient _svcGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF1AB5CB), Color(0xFF6FDDBF)],
  );

  final List<Widget> _screens = const <Widget>[
    DentistDashboardScreen(),
    DentistPatientsScreen(),
    DentistCalendarScreen(),
    DentistProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStore);
  }

  @override
  void dispose() {
    _store.removeListener(_onStore);
    super.dispose();
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      // DM Sans everywhere (sheets, dialogs, plain Text) like the patient app
      data: ThemeData(
        brightness: _store.isDarkMode ? Brightness.dark : Brightness.light,
        textTheme: GoogleFonts.dmSansTextTheme(
          ThemeData(
            brightness: _store.isDarkMode ? Brightness.dark : Brightness.light,
          ).textTheme,
        ),
      ),
      child: Scaffold(
        backgroundColor: _bg,
        body: IndexedStack(index: _store.selectedTabIndex, children: _screens),
        bottomNavigationBar: _bottomNav(),
      ),
    );
  }

  Widget _bottomNav() {
    const List<List<dynamic>> items = <List<dynamic>>[
      [Icons.home_rounded, Icons.home_outlined, 'Home'],
      [Icons.people_alt_rounded, Icons.people_alt_outlined, 'Patients'],
      [Icons.calendar_month_rounded, Icons.calendar_month_outlined, 'Calendar'],
      [Icons.person_rounded, Icons.person_outline_rounded, 'Profile'],
    ];
    final int idx = _store.selectedTabIndex;

    return SafeArea(
      top: false,
      child: Container(
        height: 72,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: DentistPalette.card,
          borderRadius: BorderRadius.circular(36),
          border: Border.all(
            color: _svcTeal.withOpacity(DentistPalette.dark ? 0.22 : 0.16),
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: _svcTeal.withOpacity(0.16),
              blurRadius: 28,
              spreadRadius: -4,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            final double tabW = c.maxWidth / items.length;
            return Stack(
              children: <Widget>[
                // sliding gradient indicator
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 1200),
                  curve: Curves.easeOutCubic,
                  left: idx * tabW,
                  top: 0,
                  bottom: 0,
                  width: tabW,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: _svcGradient,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: _svcTeal.withOpacity(0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: List<Widget>.generate(items.length, (int i) {
                    final bool sel = idx == i;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (idx == i) return;
                          HapticFeedback.selectionClick();
                          _store.setTabIndex(i);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            AnimatedScale(
                              scale: sel ? 1.18 : 1.0,
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeOutBack,
                              child: AnimatedSlide(
                                offset: sel
                                    ? const Offset(0, -0.04)
                                    : Offset.zero,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 400),
                                  transitionBuilder:
                                      (Widget child, Animation<double> anim) =>
                                          ScaleTransition(
                                            scale: anim,
                                            child: FadeTransition(
                                              opacity: anim,
                                              child: child,
                                            ),
                                          ),
                                  child: Icon(
                                    sel
                                        ? items[i][0] as IconData
                                        : items[i][1] as IconData,
                                    key: ValueKey<bool>(sel),
                                    size: 23,
                                    color: sel ? Colors.white : _muted,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOut,
                              style: GoogleFonts.dmSans(
                                color: sel ? Colors.white : _muted,
                                fontSize: 11,
                                fontWeight: sel
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                letterSpacing: sel ? 0.3 : 0,
                              ),
                              child: Text(
                                items[i][2] as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

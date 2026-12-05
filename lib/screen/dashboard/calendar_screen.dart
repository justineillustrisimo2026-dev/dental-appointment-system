// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'app_theme.dart'; // ── GLOBAL THEME IMPORT ──

// ── MAIN SCREEN SETUP: Receives appointment data and handles calendar UI logic. ──
class CalendarScreen extends StatefulWidget {
  final List<Map<String, dynamic>> appointments;
  final String patientName, firstName, lastName;
  final void Function(dynamic idx, dynamic newDate, dynamic newTime)
  onReschedule;

  const CalendarScreen({
    super.key,
    required this.appointments,
    required this.patientName,
    required this.firstName,
    required this.lastName,
    required this.onReschedule,
  });

  String get contactNo => '—';

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen>
    with TickerProviderStateMixin {
  // ── DYNAMIC THEME GETTERS ──
  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  Color get bg => AppTheme.bg(isDark);
  Color get surface => AppTheme.surface(isDark);
  Color get cardBg => AppTheme.cardBg(isDark);
  Color get innerSurface => AppTheme.innerSurface(isDark);
  Color get ink => AppTheme.txt(isDark);
  Color get inkMuted => AppTheme.txtMuted(isDark);
  Color get bdr => AppTheme.bdr(isDark);

  Color get successGreen =>
      isDark ? const Color(0xFF10B981) : const Color(0xFF059669);
  Color get dangerRed =>
      isDark ? Colors.redAccent.shade200 : const Color(0xFFDC2626);
  Color get pendingOrange =>
      isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);

  // same gradient as the LOG IN button
  LinearGradient get goldGradient => const LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF26C6DA), Color(0xFF9DF2D6)],
    stops: <double>[0.0, 0.6, 1.0],
  );
  static const LinearGradient _barGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF6FDDBF)],
  );
  List<BoxShadow> get profileShadow => AppTheme.profileShadow(isDark);

  // ── MONTH PAGER: swipe left/right through 48 months (12 back, 35 ahead) ──
  static const int _monthSpan = 48;
  static const int _monthBase = 12; // page index of the current month
  late final PageController _monthCtrl = PageController(
    initialPage: _monthBase,
  );
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  // ── STATE VARIABLES ──
  String _filter = 'All';
  DateTime? _selectedDay;
  late TabController _tabCtrl;

  final _filters = ['All', 'Pending', 'Upcoming', 'Completed', 'Cancelled'];

  final List<String> _rescheduleSlots = [
    "10:00 AM",
    "10:30 AM",
    "11:00 AM",
    "11:30 AM",
    "12:00 PM",
    "12:30 PM",
    "01:00 PM",
    "01:30 PM",
    "02:00 PM",
    "02:30 PM",
    "03:00 PM",
    "03:30 PM",
    "04:00 PM",
    "04:30 PM",
    "05:00 PM",
    "05:30 PM",
    "06:00 PM",
    "06:30 PM",
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _filters.length, vsync: this);
    _tabCtrl.addListener(() {
      if (!_tabCtrl.indexIsChanging) {
        setState(() => _filter = _filters[_tabCtrl.index]);
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _monthCtrl.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════════
  // DATA HELPERS
  // ══════════════════════════════════════════════════════════════════════
  DateTime _monthForPage(int p) {
    final n = DateTime.now();
    return DateTime(n.year, n.month + (p - _monthBase));
  }

  int _pageForMonth(DateTime m) {
    final n = DateTime.now();
    final p = (m.year - n.year) * 12 + (m.month - n.month) + _monthBase;
    return p.clamp(0, _monthSpan - 1).toInt();
  }

  DateTime? _dateOf(Map<String, dynamic> a) {
    final d = a['date'];
    return d is DateTime ? d : null;
  }

  // Normalises status words so dentist-side values still show up correctly.
  String _st(Map<String, dynamic> a) {
    final s = (a['status'] ?? 'pending').toString().trim().toLowerCase();
    if (s == 'approved' || s == 'confirmed') return 'upcoming';
    if (s == 'declined' || s == 'rejected') return 'cancelled';
    return s;
  }

  int _minutes(String? t) {
    if (t == null || !RegExp(r'\d').hasMatch(t)) return 0;
    final s = t.trim().toUpperCase();
    final parts = s.replaceAll(RegExp(r'[^0-9:]'), '').split(':');
    int h = int.tryParse(parts[0]) ?? 0;
    final int m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    if (s.contains('PM') && h != 12) h += 12;
    if (s.contains('AM') && h == 12) h = 0;
    return h * 60 + m;
  }

  String _fmtTime(String t) {
    if (t.isEmpty) return '';
    final up = t.toUpperCase();
    if (up.contains('AM') || up.contains('PM')) return t;
    if (!RegExp(r'\d').hasMatch(t)) return t;
    final mins = _minutes(t);
    final int h24 = mins ~/ 60;
    final String m = (mins % 60).toString().padLeft(2, '0');
    final int h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    return '$h12:$m ${h24 >= 12 ? 'PM' : 'AM'}';
  }

  String _fmtDate(DateTime d) => DateFormat('EEE, MMM d, yyyy').format(d);

  String _relDay(DateTime d) {
    final today = DateUtils.dateOnly(DateTime.now());
    final diff = DateUtils.dateOnly(d).difference(today).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    return DateFormat('EEE, MMM d').format(d);
  }

  List<Map<String, dynamic>> get _filtered {
    var list = widget.appointments.where((a) => _dateOf(a) != null).toList();
    if (_selectedDay != null) {
      list = list
          .where((a) => DateUtils.isSameDay(_dateOf(a), _selectedDay))
          .toList();
    }
    if (_filter != 'All') {
      list = list.where((a) => _st(a) == _filter.toLowerCase()).toList();
    }
    final bool newestFirst = _filter == 'Completed' || _filter == 'Cancelled';
    list.sort((a, b) {
      int c = DateUtils.dateOnly(
        _dateOf(a)!,
      ).compareTo(DateUtils.dateOnly(_dateOf(b)!));
      if (c == 0) {
        c = _minutes(
          a['time']?.toString(),
        ).compareTo(_minutes(b['time']?.toString()));
      }
      return newestFirst ? -c : c;
    });
    return list;
  }

  int _countByStatus(String s) =>
      widget.appointments.where((a) => _st(a) == s).length;

  // number of active (non-cancelled) appointments on a date
  int _countOn(DateTime date) => widget.appointments
      .where(
        (a) => DateUtils.isSameDay(_dateOf(a), date) && _st(a) != 'cancelled',
      )
      .length;

  int _countInMonth(DateTime m) => widget.appointments.where((a) {
    final d = _dateOf(a);
    return d != null &&
        d.year == m.year &&
        d.month == m.month &&
        _st(a) != 'cancelled';
  }).length;

  Map<String, dynamic>? get _nextVisit {
    final today = DateUtils.dateOnly(DateTime.now());
    final c = widget.appointments.where((a) {
      final d = _dateOf(a);
      final s = _st(a);
      return d != null &&
          (s == 'upcoming' || s == 'pending') &&
          !DateUtils.dateOnly(d).isBefore(today);
    }).toList();
    if (c.isEmpty) return null;
    c.sort((a, b) {
      final int r = DateUtils.dateOnly(
        _dateOf(a)!,
      ).compareTo(DateUtils.dateOnly(_dateOf(b)!));
      if (r != 0) return r;
      return _minutes(
        a['time']?.toString(),
      ).compareTo(_minutes(b['time']?.toString()));
    });
    return c.first;
  }

  void _jumpToDate(DateTime d) {
    setState(() => _selectedDay = DateUtils.dateOnly(d));
    if (_monthCtrl.hasClients) {
      _monthCtrl.animateToPage(
        _pageForMonth(d),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _goToday() {
    HapticFeedback.selectionClick();
    setState(() => _selectedDay = null);
    if (_monthCtrl.hasClients) {
      _monthCtrl.animateToPage(
        _monthBase,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // ══════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    // Same offset the dashboard home feed uses: status bar + 70px app bar.
    // This keeps the title from sitting behind the dashboard's top bar.
    final double statusTop = MediaQueryData.fromView(
      View.of(context),
    ).padding.top;
    final double topGap = statusTop + 70 + 16;

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: topGap)),
          SliverToBoxAdapter(child: _buildHeader()),
          SliverToBoxAdapter(child: _buildNextVisit()),
          SliverToBoxAdapter(child: _buildStatsRow()),
          SliverToBoxAdapter(child: _buildCalendarCard()),
          SliverToBoxAdapter(child: _buildFilterTabs()),
          SliverToBoxAdapter(child: _buildListHeader()),
          _buildAppointmentSliver(),
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
        ],
      ),
    );
  }

  // ── PAGE TITLE (never clipped: it wraps instead of shrinking) ──
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 36,
            decoration: BoxDecoration(
              gradient: _barGradient,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Appointments',
                  style: GoogleFonts.dmSans(
                    color: ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Hello, ${widget.firstName}! Manage your schedule',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    color: inkMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── NEXT VISIT STRIP ──
  Widget _buildNextVisit() {
    final a = _nextVisit;
    if (a == null) return const SizedBox.shrink();
    final DateTime d = _dateOf(a)!;
    final String time = _fmtTime((a['time'] ?? '').toString());
    final String doctor = (a['doctor'] ?? 'Dentist').toString();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          _jumpToDate(d);
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: goldGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: profileShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.event_available_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.22),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'NEXT VISIT',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      (a['service'] ?? 'Appointment').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_relDay(d)}${time.isEmpty ? '' : ' • $time'} • $doctor',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── STATS ROW (tap a card to filter the list) ──
  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          _statCard(
            Icons.schedule_rounded,
            '${_countByStatus('pending')}',
            'Pending',
            pendingOrange,
            1,
          ),
          const SizedBox(width: 8),
          _statCard(
            Icons.hourglass_top_rounded,
            '${_countByStatus('upcoming')}',
            'Upcoming',
            AppTheme.goldPrimary,
            2,
          ),
          const SizedBox(width: 8),
          _statCard(
            Icons.check_circle_outline_rounded,
            '${_countByStatus('completed')}',
            'Completed',
            successGreen,
            3,
          ),
          const SizedBox(width: 8),
          _statCard(
            Icons.cancel_outlined,
            '${_countByStatus('cancelled')}',
            'Cancelled',
            dangerRed,
            4,
          ),
        ],
      ),
    );
  }

  Widget _statCard(
    IconData icon,
    String val,
    String label,
    Color color,
    int tabIndex,
  ) {
    final bool active = _tabCtrl.index == tabIndex;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          _tabCtrl.animateTo(active ? 0 : tabIndex);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? color.withOpacity(0.6) : bdr,
              width: active ? 1.5 : 1,
            ),
            boxShadow: profileShadow,
          ),
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 15),
              ),
              const SizedBox(height: 6),
              Text(
                val,
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: ink,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // SWIPEABLE MONTH CALENDAR
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildCalendarCard() {
    final DateTime now = DateTime.now();
    final bool onCurrentMonth =
        _month.year == now.year && _month.month == now.month;
    final bool showToday = !onCurrentMonth || _selectedDay != null;
    final int inMonth = _countInMonth(_month);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: bdr),
          boxShadow: profileShadow,
        ),
        child: Column(
          children: [
            // ── month title (animates as you swipe) ──
            Row(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.12, 0),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: <Widget>[
                        ...previous,
                        if (current != null) current,
                      ],
                    ),
                    child: Padding(
                      key: ValueKey<String>('${_month.year}-${_month.month}'),
                      padding: const EdgeInsets.only(left: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('MMMM').format(_month),
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: ink,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Text(
                            inMonth == 0
                                ? '${_month.year} • No appointments'
                                : '${_month.year} • $inMonth appointment${inMonth == 1 ? '' : 's'}',
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (showToday)
                  GestureDetector(
                    onTap: _goToday,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: innerSurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.goldPrimary.withOpacity(0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.today_rounded,
                            size: 13,
                            color: AppTheme.goldPrimary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Today',
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.goldPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            _weekdayRow(12),
            const SizedBox(height: 6),
            _monthPager(
              controller: _monthCtrl,
              current: _month,
              cellH: 44,
              gap: 2,
              onMonth: (m) => setState(() => _month = m),
              page: (m) => _monthGrid(
                m,
                selected: _selectedDay,
                onTap: (d) => setState(() {
                  _selectedDay = DateUtils.isSameDay(_selectedDay, d)
                      ? null
                      : d;
                }),
                markers: _countOn,
                isDisabled: (_) => false,
                cellH: 44,
                gap: 2,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 8),
            Container(height: 1, color: bdr),
            const SizedBox(height: 10),
            Row(
              children: [
                _legendDot(AppTheme.goldPrimary, 'Has appointment'),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Icon(
                        Icons.swap_horiz_rounded,
                        size: 14,
                        color: inkMuted.withOpacity(0.8),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Swipe to change month',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            fontSize: 10.5,
                            color: inkMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _weekdayRow(double fontSize) {
    return Row(
      children: ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
          .map(
            (d) => Expanded(
              child: Center(
                child: Text(
                  d,
                  style: GoogleFonts.dmSans(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    color: d == 'Su' ? dangerRed.withOpacity(0.55) : inkMuted,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  double _gridHeight(DateTime m, double cellH, double gap) {
    final first = DateTime(m.year, m.month, 1);
    final int offset = (first.weekday - 1) % 7;
    final int days = DateUtils.getDaysInMonth(m.year, m.month);
    final int rows = ((offset + days) / 7).ceil();
    return rows * cellH + (rows - 1) * gap;
  }

  // Horizontal PageView of months. Height animates to fit 4, 5 or 6 rows.
  Widget _monthPager({
    required PageController controller,
    required DateTime current,
    required double cellH,
    required double gap,
    required ValueChanged<DateTime> onMonth,
    required Widget Function(DateTime month) page,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      height: _gridHeight(current, cellH, gap),
      child: PageView.builder(
        controller: controller,
        physics: const BouncingScrollPhysics(),
        itemCount: _monthSpan,
        onPageChanged: (p) {
          HapticFeedback.selectionClick();
          onMonth(_monthForPage(p));
        },
        itemBuilder: (_, p) => page(_monthForPage(p)),
      ),
    );
  }

  Widget _monthGrid(
    DateTime month, {
    required DateTime? selected,
    required void Function(DateTime) onTap,
    required int Function(DateTime) markers,
    required bool Function(DateTime) isDisabled,
    required double cellH,
    required double gap,
    required double fontSize,
  }) {
    final first = DateTime(month.year, month.month, 1);
    final int offset = (first.weekday - 1) % 7; // Monday-first
    final int days = DateUtils.getDaysInMonth(month.year, month.month);
    final DateTime today = DateTime.now();

    return GridView.builder(
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisExtent: cellH,
        mainAxisSpacing: gap,
      ),
      itemCount: offset + days,
      itemBuilder: (_, i) {
        if (i < offset) return const SizedBox.shrink();
        final date = DateTime(month.year, month.month, i - offset + 1);
        final bool isSel =
            selected != null && DateUtils.isSameDay(selected, date);
        final bool isToday = DateUtils.isSameDay(today, date);
        final bool disabled = isDisabled(date);
        final bool isSunday = date.weekday == DateTime.sunday;
        final int n = markers(date).clamp(0, 3).toInt();

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: disabled
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap(date);
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              gradient: isSel ? goldGradient : null,
              color: isSel
                  ? null
                  : isToday
                  ? innerSurface
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isToday && !isSel
                  ? Border.all(
                      color: AppTheme.goldPrimary.withOpacity(0.55),
                      width: 1.5,
                    )
                  : null,
              boxShadow: isSel
                  ? [
                      BoxShadow(
                        color: AppTheme.goldPrimary.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: GoogleFonts.dmSans(
                    fontSize: fontSize,
                    fontWeight: isSel || isToday
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: isSel
                        ? Colors.white
                        : disabled
                        ? inkMuted.withOpacity(0.4)
                        : isSunday
                        ? dangerRed.withOpacity(0.55)
                        : isToday
                        ? AppTheme.goldPrimary
                        : ink,
                  ),
                ),
                if (n > 0)
                  Positioned(
                    bottom: 4,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        n,
                        (_) => Container(
                          width: 4,
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: isSel ? Colors.white : AppTheme.goldPrimary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _legendDot(Color c, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.dmSans(
            fontSize: 10.5,
            color: inkMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ── FILTER TABS ──
  Widget _buildFilterTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: bdr),
        ),
        child: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            gradient: goldGradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppTheme.goldPrimary.withOpacity(0.3),
                blurRadius: 8,
              ),
            ],
          ),
          dividerColor: Colors.transparent,
          labelPadding: const EdgeInsets.symmetric(horizontal: 14),
          labelColor: Colors.white,
          unselectedLabelColor: inkMuted,
          labelStyle: GoogleFonts.dmSans(
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
          unselectedLabelStyle: GoogleFonts.dmSans(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          tabs: _filters.map((f) => Tab(height: 34, text: f)).toList(),
        ),
      ),
    );
  }

  // ── LIST HEADER: title, selected-day chip, result count ──
  Widget _buildListHeader() {
    final int n = _filtered.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          _secTitle('Appointments'),
          const SizedBox(width: 10),
          // everything on the right scales down instead of overflowing
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_selectedDay != null) ...[
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedDay = null);
                        },
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
                          decoration: BoxDecoration(
                            color: innerSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppTheme.goldPrimary.withOpacity(0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                DateFormat('EEE, MMM d').format(_selectedDay!),
                                style: GoogleFonts.dmSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.goldPrimary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.close_rounded,
                                size: 14,
                                color: AppTheme.goldPrimary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: bdr),
                      ),
                      child: Text(
                        '$n found',
                        style: GoogleFonts.dmSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: inkMuted,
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
    );
  }

  Widget _secTitle(String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 4,
        height: 16,
        decoration: BoxDecoration(
          gradient: goldGradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        t,
        style: GoogleFonts.dmSans(
          color: ink,
          fontSize: 15,
          fontWeight: FontWeight.w900,
        ),
      ),
    ],
  );

  // ── APPOINTMENT LIST ──
  Widget _buildAppointmentSliver() {
    final list = _filtered;

    if (list.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: bdr),
              boxShadow: profileShadow,
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: innerSurface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.event_busy_rounded,
                    size: 26,
                    color: inkMuted.withOpacity(0.45),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _selectedDay != null
                      ? 'No appointments on this day'
                      : 'No appointments found',
                  style: GoogleFonts.dmSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Book a service to see it here',
                  style: GoogleFonts.dmSans(
                    fontSize: 11.5,
                    color: inkMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((_, i) {
        final appt = list[i];
        final bool showHeader =
            i == 0 ||
            !DateUtils.isSameDay(_dateOf(list[i]), _dateOf(list[i - 1]));
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showHeader) ...[
                const SizedBox(height: 16),
                _dateHeader(_dateOf(appt)!),
                const SizedBox(height: 10),
              ] else
                const SizedBox(height: 0),
              _appointmentCard(appt),
            ],
          ),
        );
      }, childCount: list.length),
    );
  }

  Widget _dateHeader(DateTime date) {
    final today = DateTime.now();
    final bool isToday = DateUtils.isSameDay(date, today);
    final bool isTomorrow = DateUtils.isSameDay(
      date,
      today.add(const Duration(days: 1)),
    );
    final String label = isToday
        ? 'Today'
        : isTomorrow
        ? 'Tomorrow'
        : DateFormat('EEEE, MMMM d').format(date);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isToday ? innerSurface : surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isToday ? AppTheme.goldPrimary.withOpacity(0.4) : bdr,
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: isToday ? AppTheme.goldPrimary : inkMuted,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Container(height: 1, color: bdr)),
      ],
    );
  }

  // ── APPOINTMENT CARD (same sizes/fonts as the dashboard Next Visit card) ──
  Widget _appointmentCard(Map<String, dynamic> a) {
    final String status = _st(a);
    final bool isPending = status == 'pending';
    final bool isUpcoming = status == 'upcoming';
    final bool isCompleted = status == 'completed';

    final Color statusColor = isPending
        ? pendingOrange
        : isUpcoming
        ? AppTheme.goldPrimary
        : isCompleted
        ? successGreen
        : dangerRed;

    final String statusLabel = isPending
        ? 'Pending Approval'
        : isUpcoming
        ? 'Confirmed'
        : status.isEmpty
        ? 'Unknown'
        : '${status[0].toUpperCase()}${status.substring(1)}';

    final DateTime? date = _dateOf(a);
    final String dateStr = date != null
        ? DateFormat('EEEE, MMMM d, yyyy').format(date)
        : 'TBD';
    final String timeStr = _fmtTime((a['time'] ?? 'TBD').toString());
    final String duration = (a['duration'] ?? '—').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isUpcoming ? statusColor.withOpacity(0.4) : bdr,
          width: isUpcoming ? 1.5 : 1,
        ),
        boxShadow: profileShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isUpcoming || isPending
                      ? statusColor.withOpacity(isDark ? 0.1 : 0.15)
                      : innerSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor.withOpacity(0.5)),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.dmSans(
                    color: statusColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: innerSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.goldPrimary.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  (a['price'] ?? '—').toString(),
                  style: GoogleFonts.dmSans(
                    color: AppTheme.goldPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.medical_services_rounded,
                  color: statusColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (a['service'] ?? 'Appointment').toString(),
                      style: GoogleFonts.dmSans(
                        color: ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (a['doctor'] ?? 'Dentist').toString(),
                      style: GoogleFonts.dmSans(
                        color: inkMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: bdr),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.goldPrimary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  color: AppTheme.goldPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Date & Time',
                      style: GoogleFonts.dmSans(
                        color: inkMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$dateStr • $timeStr',
                      style: GoogleFonts.dmSans(
                        color: ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: innerSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: bdr),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 14, color: inkMuted),
                    const SizedBox(width: 4),
                    Text(
                      duration,
                      style: GoogleFonts.dmSans(
                        color: inkMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isPending || isUpcoming)
            Row(
              children: [
                Expanded(
                  child: _actionButton(
                    label: 'Reschedule',
                    color: AppTheme.goldPrimary,
                    gradient: goldGradient,
                    onTap: () => _showReschedule(a),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _actionButton(
                    label: 'Summary',
                    color: AppTheme.goldPrimary,
                    outlined: true,
                    onTap: () =>
                        _showAppointmentSummary(a, statusLabel, statusColor),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _actionButton(
                    label: 'Cancel',
                    color: dangerRed,
                    outlined: true,
                    onTap: () => _showCancelDialog(a),
                  ),
                ),
              ],
            )
          else
            _actionButton(
              label: 'View Summary',
              color: AppTheme.goldPrimary,
              outlined: true,
              onTap: () => _showAppointmentSummary(a, statusLabel, statusColor),
            ),
        ],
      ),
    );
  }

  // ── ACTION BUTTONS ──
  Widget _actionButton({
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool outlined = false,
    Gradient? gradient,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        height: 38,
        width: double.infinity,
        decoration: BoxDecoration(
          color: outlined
              ? Colors.transparent
              : (gradient == null ? color : null),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: outlined ? color.withOpacity(0.5) : Colors.transparent,
          ),
          gradient: outlined
              ? null
              : (gradient ??
                    LinearGradient(colors: [color, color.withOpacity(0.8)])),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            style: GoogleFonts.dmSans(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: outlined ? color : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // APPOINTMENT SUMMARY SHEET
  // ══════════════════════════════════════════════════════════════════════
  void _showAppointmentSummary(
    Map<String, dynamic> a,
    String statusLabel,
    Color statusColor,
  ) {
    final DateTime? d = _dateOf(a);
    final dynamic code = a['confirmationCode'] ?? a['id'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: bdr,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.goldPrimary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: AppTheme.goldPrimary,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Appointment Summary',
                          style: GoogleFonts.dmSans(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: ink,
                          ),
                        ),
                        Text(
                          'Full booking details',
                          style: GoogleFonts.dmSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: statusColor.withOpacity(0.5)),
                    ),
                    child: Text(
                      statusLabel,
                      style: GoogleFonts.dmSans(
                        color: statusColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _buildSectionHeader('Patient Info'),
                  const SizedBox(height: 8),
                  _summaryRow(
                    Icons.person_outline_rounded,
                    'Name',
                    (a['patientName'] ??
                            '${widget.firstName} ${widget.lastName}')
                        .toString(),
                  ),
                  _summaryRow(
                    Icons.cake_outlined,
                    'Age',
                    a['patientAge'] == null ? '—' : '${a['patientAge']} yrs',
                  ),
                  _summaryRow(
                    Icons.phone_outlined,
                    'Contact',
                    (a['patientContact'] ?? widget.contactNo).toString(),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionHeader('Service Details'),
                  const SizedBox(height: 8),
                  _summaryRow(
                    Icons.medical_services_outlined,
                    'Service',
                    (a['service'] ?? '—').toString(),
                    highlight: true,
                  ),
                  _summaryRow(
                    Icons.payments_outlined,
                    'Price',
                    (a['price'] ?? '—').toString(),
                    valColor: AppTheme.goldPrimary,
                  ),
                  _summaryRow(
                    Icons.timer_outlined,
                    'Duration',
                    (a['duration'] ?? '—').toString(),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionHeader('Schedule'),
                  const SizedBox(height: 8),
                  _summaryRow(
                    Icons.calendar_today_outlined,
                    'Date',
                    d != null ? DateFormat('EEE, MMM d, yyyy').format(d) : '—',
                  ),
                  _summaryRow(
                    Icons.access_time_rounded,
                    'Time',
                    _fmtTime((a['time'] ?? '—').toString()),
                  ),
                  const SizedBox(height: 16),
                  _buildSectionHeader('Dentist'),
                  const SizedBox(height: 8),
                  _summaryRow(
                    Icons.person_outline_rounded,
                    'Name',
                    (a['doctor'] ?? '—').toString(),
                  ),
                  _summaryRow(
                    Icons.work_outline_rounded,
                    'Specialty',
                    (a['specialty'] ?? '—').toString(),
                  ),
                  if (code != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: innerSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppTheme.goldPrimary.withOpacity(0.4),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'CONFIRMATION CODE',
                            style: GoogleFonts.dmSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: inkMuted,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            code.toString(),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.dmSans(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.goldPrimary,
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            gradient: _barGradient,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.dmSans(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            color: ink,
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(
    IconData icon,
    String label,
    String val, {
    Color? valColor,
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: highlight ? innerSurface : innerSurface.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: highlight
                  ? Border.all(color: AppTheme.goldPrimary.withOpacity(0.3))
                  : null,
            ),
            child: Icon(
              icon,
              size: 17,
              color: highlight ? AppTheme.goldPrimary : inkMuted,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 12.5,
              color: highlight ? ink : inkMuted,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: valColor != null
                      ? valColor.withOpacity(0.1)
                      : innerSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  val,
                  textAlign: TextAlign.right,
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: valColor ?? ink,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  // RESCHEDULE SHEET (month calendar swipes here too)
  // ══════════════════════════════════════════════════════════════════════
  void _showReschedule(Map<String, dynamic> a) {
    final DateTime initial = _dateOf(a) ?? DateTime.now();
    final int startPage = _pageForMonth(initial);
    DateTime sheetMonth = _monthForPage(startPage);
    DateTime? sheetDate = initial;

    // match the saved time to one of the slots
    String? sheetTime;
    final int savedMinutes = _minutes(a['time']?.toString());
    for (final s in _rescheduleSlots) {
      if (_minutes(s) == savedMinutes) sheetTime = s;
    }

    final PageController ctrl = PageController(initialPage: startPage);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          height: MediaQuery.of(context).size.height * 0.88,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: bdr,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: innerSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.goldPrimary.withOpacity(0.3),
                        ),
                      ),
                      child: const Icon(
                        Icons.edit_calendar_rounded,
                        color: AppTheme.goldPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reschedule',
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: ink,
                            ),
                          ),
                          Text(
                            (a['service'] ?? '').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.dmSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    Text(
                      'Select New Date',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: bdr),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: Text(
                                    DateFormat('MMMM yyyy').format(sheetMonth),
                                    style: GoogleFonts.dmSans(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.swap_horiz_rounded,
                                size: 14,
                                color: inkMuted.withOpacity(0.8),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Swipe to change month',
                                style: GoogleFonts.dmSans(
                                  fontSize: 10.5,
                                  color: inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _weekdayRow(11),
                          const SizedBox(height: 6),
                          _monthPager(
                            controller: ctrl,
                            current: sheetMonth,
                            cellH: 40,
                            gap: 2,
                            onMonth: (m) => setSheet(() => sheetMonth = m),
                            page: (m) => _monthGrid(
                              m,
                              selected: sheetDate,
                              onTap: (d) => setSheet(() => sheetDate = d),
                              markers: (_) => 0,
                              isDisabled: (d) =>
                                  d.isBefore(
                                    DateUtils.dateOnly(DateTime.now()),
                                  ) ||
                                  d.weekday == DateTime.sunday,
                              cellH: 40,
                              gap: 2,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Select Time',
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _sheetTimeGrid(
                      sheetTime,
                      (t) => setSheet(() => sheetTime = t),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  MediaQuery.of(context).padding.bottom + 20,
                ),
                child: AnimatedOpacity(
                  opacity: (sheetDate != null && sheetTime != null)
                      ? 1.0
                      : 0.45,
                  duration: const Duration(milliseconds: 200),
                  child: GestureDetector(
                    onTap: (sheetDate != null && sheetTime != null)
                        ? () {
                            HapticFeedback.mediumImpact();
                            setState(() {
                              a['date'] = sheetDate;
                              a['time'] = sheetTime;
                            });
                            widget.onReschedule(null, sheetDate, sheetTime);
                            Navigator.pop(ctx);
                            _showSuccessSnack('Appointment rescheduled!');
                          }
                        : null,
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: goldGradient,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF12A9BE).withOpacity(0.38),
                            blurRadius: 20,
                            offset: const Offset(0, 9),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'CONFIRM CHANGES',
                          style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(ctrl.dispose);
  }

  Widget _sheetTimeGrid(String? current, Function(String) onSel) {
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisExtent: 42,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: _rescheduleSlots.length,
      itemBuilder: (_, i) {
        final t = _rescheduleSlots[i];
        final sel = current == t;
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onSel(t);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              gradient: sel ? goldGradient : null,
              color: sel ? null : cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: sel ? AppTheme.goldPrimary : bdr,
                width: sel ? 1.5 : 1,
              ),
              boxShadow: sel
                  ? [
                      BoxShadow(
                        color: AppTheme.goldPrimary.withOpacity(0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : [],
            ),
            child: Center(
              child: Text(
                _fmtTime(t),
                style: GoogleFonts.dmSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: sel ? Colors.white : ink,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ── CANCELLATION DIALOG ──
  void _showCancelDialog(Map<String, dynamic> a) {
    final DateTime d = _dateOf(a) ?? DateTime.now();
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: bdr),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: dangerRed.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.cancel_outlined, color: dangerRed, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                'Cancel Appointment?',
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to cancel your ${a['service']} appointment on ${_fmtDate(d)}?',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: inkMuted,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: innerSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: bdr),
                        ),
                        child: Center(
                          child: Text(
                            'Keep It',
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        setState(() => a['status'] = 'cancelled');
                        widget.onReschedule(null, null, null);
                        Navigator.pop(context);
                        _showSuccessSnack('Appointment cancelled.');
                      },
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: dangerRed,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            'Yes, Cancel',
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── SNACKBAR ──
  void _showSuccessSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Text(
              msg,
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
        backgroundColor: successGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

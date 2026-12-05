// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'dentist_dashboard_screen.dart';

class DentistCalendarScreen extends StatefulWidget {
  const DentistCalendarScreen({super.key});

  @override
  State<DentistCalendarScreen> createState() => _DentistCalendarScreenState();
}

class _DentistCalendarScreenState extends State<DentistCalendarScreen> {
  // getter (not a field) so it also survives a hot reload
  DentistClinicDataStore get _store => DentistClinicDataStore.instance;

  static const int _basePage = 1200; // page index that equals "this month"
  static const double _cell = 36;

  late final PageController _pageCtrl;
  late final DateTime _baseMonth;
  int _page = _basePage;
  DateTime? _selectedDay;
  int _filterIdx = 0;

  final List<String> _filters = ['All', 'Pending', 'Upcoming', 'Completed'];

  // ── THEME (light / dark) ──
  Color get _bgApp => DentistPalette.bg;
  Color get _cardWhite => DentistPalette.card;
  Color get _inputCream => DentistPalette.inner;
  Color get _textDark => DentistPalette.text;
  Color get _textMuted => DentistPalette.muted;
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _orange = Color(0xFFD35400);

  LinearGradient get _gradient => const LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF26C6DA), Color(0xFF9DF2D6)],
    stops: <double>[0.0, 0.6, 1.0],
  );

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _baseMonth = DateTime(now.year, now.month);
    _pageCtrl = PageController(initialPage: _basePage);
    _store.addListener(_onStoreChanged);
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _pageCtrl.dispose();
    super.dispose();
  }

  DateTime _monthOf(int page) =>
      DateTime(_baseMonth.year, _baseMonth.month + (page - _basePage));

  // ── DATA ──
  DateTime? _dateOf(DentistAppointmentModel a) {
    try {
      return DateFormat('MMM d, yyyy').parse(a.dateText);
    } catch (_) {
      return null;
    }
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isPending(DentistAppointmentModel a) =>
      _store.pendingAppointments.contains(a);

  List<DentistAppointmentModel> get _all => <DentistAppointmentModel>[
    ..._store.todaysAppointments,
    ..._store.pendingAppointments,
  ];

  bool _hasAppointment(DateTime d) => _all.any((a) {
    final x = _dateOf(a);
    return x != null && _sameDay(x, d);
  });

  List<DentistAppointmentModel> get _filtered {
    final conf = _store.todaysAppointments;
    final pend = _store.pendingAppointments;
    List<DentistAppointmentModel> base;
    switch (_filterIdx) {
      case 1:
        base = List.of(pend);
        break;
      case 2:
        base = conf
            .where(
              (a) =>
                  a.status != ArrivalStatus.completed &&
                  a.status != ArrivalStatus.cancelled,
            )
            .toList();
        break;
      case 3:
        base = conf.where((a) => a.status == ArrivalStatus.completed).toList();
        break;
      default:
        base = <DentistAppointmentModel>[...conf, ...pend];
    }
    if (_selectedDay != null) {
      base = base.where((a) {
        final d = _dateOf(a);
        return d != null && _sameDay(d, _selectedDay!);
      }).toList();
    }
    base.sort((a, b) {
      final da = _dateOf(a) ?? DateTime(2100);
      final db = _dateOf(b) ?? DateTime(2100);
      return da.compareTo(db);
    });
    return base;
  }

  int get _pendingCount => _store.pendingAppointments.length;
  int get _upcomingCount => _store.upcomingCount;
  int get _completedCount => _store.completedCount;

  // ── BUILD ──
  @override
  Widget build(BuildContext context) {
    final list = _filtered;

    return Scaffold(
      backgroundColor: _bgApp,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: <Widget>[
            SliverAppBar(
              backgroundColor: _bgApp,
              surfaceTintColor: Colors.transparent,
              pinned: true,
              elevation: 0,
              toolbarHeight: 64,
              automaticallyImplyLeading: false,
              titleSpacing: 20,
              title: DentistSharedHeader(store: _store),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _title('My Appointments'),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(
                        'Hello, ${_store.doctorFirstName}! Manage your schedule',
                        style: GoogleFonts.dmSans(
                          color: _textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _statsRow(),
                    const SizedBox(height: 12),
                    _calendarCard(),
                    const SizedBox(height: 12),
                    _filterChips(),
                    const SizedBox(height: 4),
                    if (list.isEmpty) _emptyBox() else ..._groupedList(list),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(String t) => Row(
    children: <Widget>[
      Container(
        width: 4,
        height: 16,
        decoration: BoxDecoration(
          gradient: _gradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        t,
        style: GoogleFonts.dmSans(
          color: _textDark,
          fontWeight: FontWeight.w900,
          fontSize: 15,
        ),
      ),
    ],
  );

  // ── STATS ──
  Widget _statsRow() {
    return Row(
      children: <Widget>[
        _stat(
          Icons.access_time_rounded,
          '$_pendingCount',
          'Pending',
          const Color(0xFFE67E22),
        ),
        const SizedBox(width: 8),
        _stat(
          Icons.hourglass_bottom_rounded,
          '$_upcomingCount',
          'Upcoming',
          _goldPrimary,
        ),
        const SizedBox(width: 8),
        _stat(
          Icons.check_circle_rounded,
          '$_completedCount',
          'Completed',
          const Color(0xFF1ABC9C),
        ),
      ],
    );
  }

  Widget _stat(IconData icon, String v, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: _cardWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _goldMid.withOpacity(0.25)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 14),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    v,
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _textDark,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: _textMuted,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── CALENDAR CARD: swipe left / right to change month ──
  Widget _calendarCard() {
    final month = _monthOf(_page);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _goldMid.withOpacity(0.3)),
      ),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Icon(Icons.chevron_left_rounded, color: _textMuted, size: 18),
              GestureDetector(
                onTap: () {
                  setState(() => _selectedDay = null);
                  _pageCtrl.animateToPage(
                    _basePage,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                  );
                },
                child: Column(
                  children: <Widget>[
                    Text(
                      DateFormat('MMMM yyyy').format(month),
                      style: GoogleFonts.dmSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: _textDark,
                      ),
                    ),
                    Text(
                      _selectedDay != null
                          ? DateFormat('MMM d').format(_selectedDay!)
                          : 'Swipe to change month',
                      style: GoogleFonts.dmSans(
                        fontSize: 9.5,
                        color: _selectedDay != null ? _goldPrimary : _textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: _textMuted, size: 18),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <String>['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: GoogleFonts.dmSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: d == 'Su'
                              ? Colors.redAccent.withOpacity(0.55)
                              : _textMuted,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: _cell * 6,
            child: PageView.builder(
              controller: _pageCtrl,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (p) {
                HapticFeedback.selectionClick();
                setState(() => _page = p);
              },
              itemBuilder: (_, p) => _monthGrid(_monthOf(p)),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              _legend(_goldPrimary, 'Has appointment'),
              const SizedBox(width: 14),
              _legend(_inputCream, 'Today', border: _goldPrimary),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(Color c, String label, {Color? border}) => Row(
    children: <Widget>[
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: border != null ? Border.all(color: border, width: 1.3) : null,
        ),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: GoogleFonts.dmSans(
          fontSize: 9.5,
          color: _textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );

  Widget _monthGrid(DateTime month) {
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final firstOffset = (DateTime(month.year, month.month, 1).weekday - 1) % 7;
    final today = DateTime.now();

    Widget cellAt(int i) {
      if (i < firstOffset || i >= firstOffset + daysInMonth) {
        return const SizedBox();
      }
      final day = i - firstOffset + 1;
      final date = DateTime(month.year, month.month, day);
      final isToday = _sameDay(date, today);
      final isSel = _selectedDay != null && _sameDay(_selectedDay!, date);
      final hasAppt = _hasAppointment(date);
      final isSunday = date.weekday == DateTime.sunday;

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedDay = isSel ? null : date);
        },
        child: Container(
          margin: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            gradient: isSel ? _gradient : null,
            color: isSel
                ? null
                : isToday
                ? _inputCream
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: isToday && !isSel
                ? Border.all(color: _goldPrimary.withOpacity(0.5), width: 1.3)
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Text(
                '$day',
                style: GoogleFonts.dmSans(
                  fontSize: 12.5,
                  fontWeight: isSel || isToday || hasAppt
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: isSel
                      ? Colors.white
                      : isSunday
                      ? Colors.redAccent.withOpacity(0.55)
                      : isToday
                      ? _goldPrimary
                      : _textDark,
                ),
              ),
              if (hasAppt && !isSel)
                Positioned(
                  bottom: 3,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: _goldPrimary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: List<Widget>.generate(
        6,
        (r) => SizedBox(
          height: _cell,
          child: Row(
            children: List<Widget>.generate(
              7,
              (c) => Expanded(child: cellAt(r * 7 + c)),
            ),
          ),
        ),
      ),
    );
  }

  // ── FILTER CHIPS ──
  Widget _filterChips() {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final sel = i == _filterIdx;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _filterIdx = i);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: sel ? _gradient : null,
                color: sel ? null : _cardWhite,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: sel ? Colors.transparent : _goldMid.withOpacity(0.3),
                ),
              ),
              child: Text(
                _filters[i],
                style: GoogleFonts.dmSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: sel ? Colors.white : _textMuted,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _emptyBox() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _goldMid.withOpacity(0.28)),
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _inputCream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.event_busy_rounded,
              color: _goldPrimary,
              size: 19,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedDay != null
                ? 'No appointments on this day'
                : _filterIdx == 1
                ? 'No pending appointments.'
                : 'No appointments found',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              color: _textDark,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Bookings appear here once the clinic staff confirms them.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              color: _textMuted,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── LIST GROUPED BY DATE ──
  List<Widget> _groupedList(List<DentistAppointmentModel> list) {
    final out = <Widget>[];
    DateTime? last;
    for (final a in list) {
      final d = _dateOf(a);
      if (d != null && (last == null || !_sameDay(last, d))) {
        out.add(const SizedBox(height: 10));
        out.add(_dateHeader(d));
        out.add(const SizedBox(height: 8));
        last = d;
      } else if (d == null && out.isEmpty) {
        out.add(const SizedBox(height: 10));
      }
      out.add(_appointmentCard(a));
    }
    return out;
  }

  Widget _dateHeader(DateTime date) {
    final today = DateTime.now();
    final isToday = _sameDay(date, today);
    final isTomorrow = _sameDay(
      date,
      DateTime(today.year, today.month, today.day + 1),
    );
    final label = isToday
        ? 'Today'
        : isTomorrow
        ? 'Tomorrow'
        : DateFormat('EEEE, MMMM d').format(date);
    return Row(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: isToday ? _inputCream : _cardWhite,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _goldMid.withOpacity(isToday ? 0.5 : 0.3),
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.dmSans(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: isToday ? _goldPrimary : _textMuted,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Container(height: 1, color: _goldMid.withOpacity(0.2))),
      ],
    );
  }

  // ── APPOINTMENT CARD ──
  Widget _appointmentCard(DentistAppointmentModel apt) {
    final pending = _isPending(apt);
    final done = apt.status == ArrivalStatus.completed;

    final String statusLabel = pending
        ? 'Awaiting Staff'
        : apt.status == ArrivalStatus.notYetArrived
        ? 'Not yet arrived'
        : apt.status == ArrivalStatus.arrived
        ? 'Arrived'
        : apt.status == ArrivalStatus.inSession
        ? 'In Session'
        : apt.status == ArrivalStatus.cancelled
        ? 'Cancelled'
        : 'Completed';
    final Color statusColor = pending ? _orange : _goldPrimary;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _goldMid.withOpacity(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _inputCream,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.medical_services_rounded,
                  color: statusColor,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      apt.service,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Patient: ${apt.patientName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: _textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '₱${apt.estimatedPrice}',
                style: GoogleFonts.dmSans(
                  color: _goldPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: statusColor.withOpacity(0.5)),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.dmSans(
                    color: statusColor,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.calendar_today_rounded,
                size: 12,
                color: _goldPrimary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${apt.dateText} • ${apt.timeText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    color: _textDark,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(Icons.timer_outlined, size: 12, color: _textMuted),
              const SizedBox(width: 3),
              Text(
                apt.isSessionActive
                    ? _store.formatTimer(apt.sessionSeconds)
                    : apt.durationText,
                style: GoogleFonts.dmSans(
                  color: apt.isSessionActive ? Colors.redAccent : _textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (apt.clinicalNote.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Note: ${apt.clinicalNote}',
              style: GoogleFonts.dmSans(
                color: _textMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (pending)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: _orange.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 12,
                    color: _orange,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Waiting for clinic staff to confirm',
                      style: GoogleFonts.dmSans(
                        color: _orange,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: <Widget>[
                Expanded(
                  child: _pill(
                    'Clinical Note',
                    filled: false,
                    onTap: () =>
                        showDentistClinicalNoteModal(context, _store, apt),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _pill(
                    done
                        ? 'Done'
                        : apt.status == ArrivalStatus.notYetArrived
                        ? 'Check-In'
                        : apt.isSessionActive
                        ? 'Complete Procedure'
                        : 'Start Procedure',
                    disabled: done,
                    onTap: () {
                      if (apt.status == ArrivalStatus.notYetArrived) {
                        _store.cycleArrivalStatus(apt);
                      } else {
                        _store.toggleSession(apt);
                      }
                    },
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _pill(
    String label, {
    required VoidCallback onTap,
    bool filled = true,
    bool disabled = false,
  }) {
    return GestureDetector(
      onTap: disabled
          ? null
          : () {
              HapticFeedback.lightImpact();
              onTap();
            },
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          gradient: filled && !disabled ? _gradient : null,
          color: disabled ? _inputCream : null,
          borderRadius: BorderRadius.circular(18),
          border: filled
              ? null
              : Border.all(color: _goldMid.withOpacity(0.55), width: 1.2),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.dmSans(
              color: disabled
                  ? _textMuted
                  : filled
                  ? Colors.white
                  : _goldPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }
}

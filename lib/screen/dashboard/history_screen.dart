// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends StatefulWidget {
  final List<Map<String, dynamic>> appointments;
  final String patientName, firstName, lastName;
  final bool isDarkMode;
  // Optional: let the caller re-pull the latest appointments (e.g. from
  // AppointmentService.instance) when the patient pulls down to refresh.
  final Future<void> Function()? onRefresh;

  const HistoryScreen({
    super.key,
    required this.appointments,
    required this.patientName,
    required this.firstName,
    required this.lastName,
    this.isDarkMode = false,
    this.onRefresh,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late bool isDark;
  String _query = '';

  @override
  void initState() {
    super.initState();
    isDark = widget.isDarkMode;
  }

  @override
  void didUpdateWidget(HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDarkMode != widget.isDarkMode) {
      setState(() => isDark = widget.isDarkMode);
    }
  }

  // ── MINT / TEAL / CYAN PALETTE (matches the rest of the app) ──
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8);
  static const Color _goldDeep = Color(0xFF00897B); // deep teal
  static const Color _goldMid = Color(0xFF26C6DA); // fresh cyan
  static const Color _goldShine = Color(0xFF9DF2D6); // mint shine
  static const Color _goldPrimary = Color(0xFF00A99D); // primary teal
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  Color get bg => isDark ? const Color(0xFF0A1716) : const Color(0xFFF5FBFA);
  Color get cardBg => isDark ? const Color(0xFF112423) : _cardWhite;
  Color get innerSurface => isDark ? const Color(0xFF183230) : _inputCream;
  Color get ink => isDark ? _inputCream : _textDark;
  Color get inkMuted => isDark ? const Color(0xFF8FB5B0) : _textMuted;
  Color get bdr =>
      isDark ? const Color(0xFF1F3F3C) : _goldMid.withOpacity(0.20);

  Color get successGreen =>
      isDark ? const Color(0xFF10B981) : const Color(0xFF059669);
  Color get pendingOrange =>
      isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);

  LinearGradient get goldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  // ── REAL HISTORY LOGIC ─────────────────────────────────────────────────
  // A visit belongs in history once its appointment time has passed (or the
  // dentist already marked it completed) — a cancelled/rejected booking never
  // counts as a visit. This is computed live from whatever list the Dashboard
  // passes in, so it always reflects the patient's actual appointments.
  DateTime? _dateTimeOf(Map<String, dynamic> a) {
    final DateTime? date = a['date'] as DateTime?;
    if (date == null) return null;
    final String raw = (a['time'] ?? '').toString();
    if (raw.isEmpty) return date;
    try {
      final List<String> p = raw.split(':');
      final int h = int.parse(p[0]);
      final int m = p.length > 1 ? int.parse(p[1].substring(0, 2)) : 0;
      return DateTime(date.year, date.month, date.day, h, m);
    } catch (_) {
      return date;
    }
  }

  bool _isVisit(Map<String, dynamic> a) {
    final String st = (a['status'] ?? '').toString().trim().toLowerCase();
    if (st == 'cancelled' || st == 'rejected') return false;
    if (st == 'completed') return true;
    final DateTime? dt = _dateTimeOf(a);
    return dt != null && dt.isBefore(DateTime.now());
  }

  List<Map<String, dynamic>> get _visits {
    final List<Map<String, dynamic>> list = widget.appointments
        .where(_isVisit)
        .toList();
    list.sort((a, b) {
      final DateTime da = _dateTimeOf(a) ?? DateTime(2000);
      final DateTime db = _dateTimeOf(b) ?? DateTime(2000);
      return db.compareTo(da); // most recent first
    });
    if (_query.trim().isEmpty) return list;
    final String q = _query.trim().toLowerCase();
    return list.where((Map<String, dynamic> a) {
      final String service = (a['service'] ?? '').toString().toLowerCase();
      final String doctor = (a['doctor'] ?? '').toString().toLowerCase();
      return service.contains(q) || doctor.contains(q);
    }).toList();
  }

  int get _amountOf {
    var a;
    final String price = (a['price'] ?? '').toString();
    return int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  }

  String _peso(int v) =>
      '₱${v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> visits = _visits;
    final int totalVisits = widget.appointments.where(_isVisit).length;
    final int totalSpent = widget.appointments
        .where(_isVisit)
        .fold<int>(0, (int sum, Map<String, dynamic> a) => sum + _amountOf);
    final DateTime? lastVisit = widget.appointments
        .where(_isVisit)
        .map(_dateTimeOf)
        .whereType<DateTime>()
        .fold<DateTime?>(
          null,
          (DateTime? latest, DateTime d) =>
              latest == null || d.isAfter(latest) ? d : latest,
        );

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _goldPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Appointment History',
          style: GoogleFonts.dmSans(
            color: ink,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: _goldPrimary,
          onRefresh: widget.onRefresh ?? () async {},
          child: totalVisits == 0
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  children: [SizedBox(height: 120), _emptyState()],
                )
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                  children: [
                    _statsCard(totalVisits, totalSpent, lastVisit),
                    const SizedBox(height: 18),
                    _searchField(),
                    const SizedBox(height: 20),
                    if (visits.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 50),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 48,
                                color: inkMuted.withOpacity(0.4),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No visits match "$_query"',
                                style: GoogleFonts.dmSans(
                                  color: inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ..._groupedTimeline(visits),
                  ],
                ),
        ),
      ),
    );
  }

  // ── STATS SUMMARY CARD ──────────────────────────────────────────────────
  Widget _statsCard(int visits, int spent, DateTime? lastVisit) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: goldGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: _goldPrimary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _statCol(
              Icons.event_available_rounded,
              '$visits',
              visits == 1 ? 'Visit' : 'Visits',
            ),
          ),
          Container(width: 1, height: 42, color: Colors.white.withOpacity(0.3)),
          Expanded(
            child: _statCol(Icons.payments_rounded, _peso(spent), 'Total Paid'),
          ),
          Container(width: 1, height: 42, color: Colors.white.withOpacity(0.3)),
          Expanded(
            child: _statCol(
              Icons.history_rounded,
              lastVisit != null ? DateFormat('MMM d').format(lastVisit) : '—',
              'Last Visit',
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCol(IconData icon, String value, String label) => Column(
    children: [
      Icon(icon, color: Colors.white, size: 20),
      const SizedBox(height: 6),
      Text(
        value,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.dmSans(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 15,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        label,
        style: GoogleFonts.dmSans(
          color: Colors.white.withOpacity(0.85),
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );

  // ── SEARCH ───────────────────────────────────────────────────────────────
  Widget _searchField() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: innerSurface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: bdr),
    ),
    child: Row(
      children: [
        Icon(Icons.search_rounded, color: _goldPrimary, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            onChanged: (String v) => setState(() => _query = v),
            style: GoogleFonts.dmSans(
              color: ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: 'Search by service or dentist',
              hintStyle: GoogleFonts.dmSans(color: inkMuted, fontSize: 13),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        if (_query.isNotEmpty)
          GestureDetector(
            onTap: () => setState(() => _query = ''),
            child: Icon(Icons.close_rounded, color: inkMuted, size: 18),
          ),
      ],
    ),
  );

  // ── TIMELINE, GROUPED BY MONTH ───────────────────────────────────────────
  List<Widget> _groupedTimeline(List<Map<String, dynamic>> visits) {
    final List<Widget> out = [];
    String? lastGroup;
    for (int i = 0; i < visits.length; i++) {
      final Map<String, dynamic> a = visits[i];
      final DateTime? dt = _dateTimeOf(a);
      final String group = dt != null
          ? DateFormat('MMMM yyyy').format(dt)
          : 'Undated';
      if (group != lastGroup) {
        if (lastGroup != null) out.add(const SizedBox(height: 6));
        out.add(_monthHeader(group));
        lastGroup = group;
      }
      out.add(
        _timelineTile(
          a,
          isLast: i == visits.length - 1 || _groupOf(visits, i + 1) != group,
        ),
      );
    }
    return out;
  }

  String _groupOf(List<Map<String, dynamic>> visits, int index) {
    if (index >= visits.length) return '';
    final DateTime? dt = _dateTimeOf(visits[index]);
    return dt != null ? DateFormat('MMMM yyyy').format(dt) : 'Undated';
  }

  Widget _monthHeader(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12, top: 4),
    child: Row(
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
          label,
          style: GoogleFonts.dmSans(
            color: ink,
            fontSize: 14.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  // a vertical timeline connector + the history card
  Widget _timelineTile(Map<String, dynamic> a, {required bool isLast}) {
    final String st = (a['status'] ?? '').toString().trim().toLowerCase();
    final bool completed = st == 'completed' || st.isEmpty
        ? true
        : st != 'cancelled' && st != 'rejected';
    final Color dotColor = completed ? successGreen : pendingOrange;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 22),
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: cardBg, width: 3),
                  boxShadow: [
                    BoxShadow(color: dotColor.withOpacity(0.4), blurRadius: 6),
                  ],
                ),
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: bdr)),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _historyCard(a),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: innerSurface,
              shape: BoxShape.circle,
              border: Border.all(color: bdr),
            ),
            child: Icon(
              Icons.history_rounded,
              size: 38,
              color: inkMuted.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No Visits Yet',
            style: GoogleFonts.dmSans(
              color: ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Once your appointment date and time have passed, '
            'your visit will securely appear here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              color: inkMuted,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
        ],
      ),
    ),
  );

  // ── HISTORY CARD ─────────────────────────────────────────────────────────
  Widget _historyCard(Map<String, dynamic> a) {
    final DateTime? date = a['date'] as DateTime?;
    final String dateStr = date != null
        ? DateFormat('MMM d, yyyy').format(date)
        : 'N/A';

    String timeStr = (a['time'] ?? 'N/A').toString();
    if (timeStr.contains(':')) {
      try {
        final parts = timeStr.split(':');
        int h = int.parse(parts[0]);
        final m = parts[1];
        final p = h >= 12 ? 'PM' : 'AM';
        if (h > 12) h -= 12;
        if (h == 0) h = 12;
        timeStr = '${h.toString().padLeft(2, '0')}:$m $p';
      } catch (_) {}
    }

    final String st = (a['status'] ?? '').toString().trim().toLowerCase();
    final bool explicitlyCompleted = st == 'completed';

    return GestureDetector(
      onTap: () => _showVisitDetails(a, dateStr, timeStr, explicitlyCompleted),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: bdr),
          boxShadow: [
            BoxShadow(
              color: _goldDeep.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: goldGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.medical_services_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (a['service'] ?? 'Service').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.dmSans(
                              color: ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (explicitlyCompleted
                                        ? successGreen
                                        : successGreen)
                                    .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: successGreen.withOpacity(0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: successGreen,
                                size: 11,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Completed',
                                style: GoogleFonts.dmSans(
                                  color: successGreen,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (a['doctor'] ?? 'Doctor').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        color: _goldPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 12,
                          color: inkMuted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          dateStr,
                          style: GoogleFonts.dmSans(
                            color: ink,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          Icons.access_time_rounded,
                          size: 12,
                          color: inkMuted,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          timeStr,
                          style: GoogleFonts.dmSans(
                            color: ink,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (a['price'] != null) ...[
                          const Spacer(),
                          Text(
                            a['price'].toString(),
                            style: GoogleFonts.dmSans(
                              color: _goldPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── VISIT DETAILS SHEET ───────────────────────────────────────────────────
  void _showVisitDetails(
    Map<String, dynamic> a,
    String dateStr,
    String timeStr,
    bool explicitlyCompleted,
  ) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 32),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: bdr,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: goldGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (a['service'] ?? 'Service').toString(),
                        style: GoogleFonts.dmSans(
                          color: ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                      Text(
                        'Visit summary',
                        style: GoogleFonts.dmSans(
                          color: inkMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(height: 1, color: bdr),
            const SizedBox(height: 6),
            _detailRow(
              Icons.person_outline_rounded,
              'Dentist',
              (a['doctor'] ?? '—').toString(),
            ),
            _detailRow(Icons.calendar_today_outlined, 'Date', dateStr),
            _detailRow(Icons.access_time_rounded, 'Time', timeStr),
            if (a['duration'] != null)
              _detailRow(
                Icons.timer_outlined,
                'Duration',
                a['duration'].toString(),
              ),
            if (a['price'] != null)
              _detailRow(
                Icons.payments_outlined,
                'Price',
                a['price'].toString(),
                valueColor: _goldPrimary,
              ),
            if (a['paymentMethod'] != null)
              _detailRow(
                Icons.account_balance_wallet_outlined,
                'Paid Via',
                a['paymentMethod'].toString(),
              ),
            if (a['paymentRef'] != null)
              _detailRow(
                Icons.confirmation_number_outlined,
                'Reference',
                a['paymentRef'].toString(),
              ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: successGreen.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: successGreen.withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: successGreen,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      explicitlyCompleted
                          ? 'Marked completed by the clinic.'
                          : 'Appointment time has passed and is now part of your visit history.',
                      style: GoogleFonts.dmSans(
                        color: ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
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

  Widget _detailRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(icon, size: 16, color: inkMuted),
        const SizedBox(width: 10),
        Text(
          label,
          style: GoogleFonts.dmSans(
            color: inkMuted,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.dmSans(
              color: valueColor ?? ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

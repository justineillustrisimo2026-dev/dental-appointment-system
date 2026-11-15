// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dentist_dashboard_screen.dart';
import 'dentist_patients_screen.dart';
import 'dentist_profile_screen.dart';

class DentistCalendarScreen extends StatefulWidget {
  const DentistCalendarScreen({super.key});

  @override
  State<DentistCalendarScreen> createState() => _DentistCalendarScreenState();
}

class _DentistCalendarScreenState extends State<DentistCalendarScreen> {
  final DentistClinicDataStore _store = DentistClinicDataStore.instance;

  int _selectedDay = 18;
  int _selectedFilterIndex = 0;

  final List<String> _filters = ['All', 'Pending', 'Upcoming', 'Completed'];

  // ── LOGIN PAGE TEAL/MINT PALETTE ──
  static const Color _bgApp = Color(0xFFF5FBFA);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  LinearGradient get _mobileGoldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _navigateTo(Widget screen) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => screen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  List<DentistAppointmentModel> get _filteredAppointments {
    if (_selectedFilterIndex == 1) {
      return _store.pendingAppointments;
    }
    if (_selectedDay != 18) {
      return [];
    }
    return _store.todaysAppointments.where((apt) {
      switch (_selectedFilterIndex) {
        case 0:
          return true;
        case 2:
          return apt.status != ArrivalStatus.completed;
        case 3:
          return apt.status == ArrivalStatus.completed;
        default:
          return true;
      }
    }).toList();
  }

  void _openNoteModal(DentistAppointmentModel apt) {
    HapticFeedback.lightImpact();
    final TextEditingController noteCtrl = TextEditingController(
      text: apt.clinicalNote,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _cardWhite,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(color: _goldMid.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 20,
                      decoration: BoxDecoration(
                        color: _goldPrimary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Clinical Note • ${apt.patientName}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded, color: _textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: _inputCream,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _goldMid.withOpacity(0.35)),
                  ),
                  child: TextField(
                    controller: noteCtrl,
                    maxLines: 4,
                    autofocus: true,
                    style: const TextStyle(
                      color: _textDark,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Add clinical note for this appointment...',
                      hintStyle: TextStyle(color: _textMuted, fontSize: 13),
                      contentPadding: EdgeInsets.all(16),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _goldPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      _store.updateClinicalNote(apt.id, noteCtrl.text.trim());
                      Navigator.pop(sheetContext);
                    },
                    child: const Text(
                      'Save Note',
                      style: TextStyle(fontWeight: FontWeight.w800),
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

  Widget _buildCalendarTopBar() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => _navigateTo(const DentistProfileScreen()),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: _mobileGoldGradient,
              border: Border.all(color: _cardWhite, width: 2),
            ),
            child: Center(
              child: Text(
                _store.doctorInitials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _store.clinicName,
                style: const TextStyle(
                  color: _textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _store.doctorFullName, // DYNAMIC NAME
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _textDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: () => _navigateTo(const DentistPatientsScreen()),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _cardWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _goldMid.withOpacity(0.32), width: 1.2),
            ),
            child: const Icon(
              Icons.search_rounded,
              color: _goldPrimary,
              size: 21,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final appointments = _filteredAppointments;

    return Scaffold(
      backgroundColor: _bgApp,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              backgroundColor: _bgApp,
              pinned: true,
              elevation: 0,
              toolbarHeight: 76,
              automaticallyImplyLeading: Navigator.canPop(context),
              iconTheme: const IconThemeData(color: _textDark),
              titleSpacing: 20,
              title: _buildCalendarTopBar(),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'My Appointments',
                      style: TextStyle(
                        color: _textDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hello, ${_store.doctorFullName} ! Manage your schedule', // DYNAMIC NAME
                      style: const TextStyle(
                        color: _textMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _buildMonthCalendarCard(),
                    const SizedBox(height: 18),
                    _buildFilterPillBar(),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _cardWhite,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _goldMid.withOpacity(0.35),
                            ),
                          ),
                          child: Text(
                            'Sep $_selectedDay, 2026',
                            style: const TextStyle(
                              color: _textMuted,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Divider(
                            color: _goldMid.withOpacity(0.25),
                            thickness: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (appointments.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 38,
                          horizontal: 24,
                        ),
                        decoration: BoxDecoration(
                          color: _cardWhite,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _goldMid.withOpacity(0.32),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: _inputCream,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.event_busy_rounded,
                                color: _goldPrimary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedFilterIndex == 1
                                  ? 'No pending appointments.'
                                  : 'No appointments for Sep $_selectedDay.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: _textDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...appointments.map(
                        (apt) => _buildCalendarAppointmentCard(apt),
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

  Widget _buildMonthCalendarCard() {
    const weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    const int startOffset = 1;
    const int daysInMonth = 30;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _goldMid.withOpacity(0.32), width: 1.2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => setState(() => _selectedDay = 18),
                icon: const Icon(Icons.chevron_left_rounded, color: _textDark),
              ),
              const Text(
                'September 2026',
                style: TextStyle(
                  color: _textDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _selectedDay = 18),
                icon: const Icon(Icons.chevron_right_rounded, color: _textDark),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(weekdays.length, (i) {
              return SizedBox(
                width: 36,
                child: Center(
                  child: Text(
                    weekdays[i],
                    style: TextStyle(
                      color: i == 6 ? const Color(0xFFF1948A) : _textMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: startOffset + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 4,
              childAspectRatio: 0.95,
            ),
            itemBuilder: (context, index) {
              if (index < startOffset) return const SizedBox.shrink();
              final int day = index - startOffset + 1;
              final bool isSelected = day == _selectedDay;
              final bool hasAppointment = day == 18;

              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedDay = day);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? _inputCream : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: isSelected
                        ? Border.all(color: _goldPrimary, width: 1.4)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          color: isSelected ? _goldPrimary : _textDark,
                          fontWeight: isSelected || hasAppointment
                              ? FontWeight.w900
                              : FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (hasAppointment)
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: _goldPrimary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPillBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _goldMid.withOpacity(0.3), width: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(_filters.length, (index) {
          final bool isActive = _selectedFilterIndex == index;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedFilterIndex = index);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: isActive ? _mobileGoldGradient : null,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                _filters[index],
                style: TextStyle(
                  color: isActive ? Colors.white : _textMuted,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCalendarAppointmentCard(DentistAppointmentModel apt) {
    final bool isPending = _store.pendingAppointments.contains(apt);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _goldMid.withOpacity(0.32), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isPending ? const Color(0xFFFFF5EB) : _inputCream,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isPending
                        ? const Color(0xFFF5B041).withOpacity(0.6)
                        : _goldMid.withOpacity(0.35),
                  ),
                ),
                child: Text(
                  isPending
                      ? 'Pending Approval'
                      : apt.status == ArrivalStatus.notYetArrived
                      ? 'Not yet arrived'
                      : apt.status == ArrivalStatus.arrived
                      ? 'Arrived'
                      : apt.status == ArrivalStatus.inSession
                      ? 'In Session'
                      : 'Completed',
                  style: TextStyle(
                    color: isPending ? const Color(0xFFD35400) : _goldPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _inputCream,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _goldMid.withOpacity(0.35)),
                ),
                child: Text(
                  '₱${apt.estimatedPrice}',
                  style: const TextStyle(
                    color: _goldPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: _inputCream,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.medical_services_rounded,
                  color: _goldPrimary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      apt.service,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Patient: ${apt.patientName}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: _goldMid.withOpacity(0.2)),
          const SizedBox(height: 16),

          if (isPending)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => _store.declineAppointment(apt),
                    child: const Text(
                      'Decline',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _goldPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => _store.approveAppointment(apt),
                    child: const Text(
                      'Approve',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _goldPrimary,
                      side: BorderSide(color: _goldMid.withOpacity(0.55)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => _openNoteModal(apt),
                    child: const Text(
                      'Clinical Note',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _goldPrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        if (apt.status == ArrivalStatus.notYetArrived) {
                          apt.status = ArrivalStatus.arrived;
                        } else if (apt.status == ArrivalStatus.arrived) {
                          apt.status = ArrivalStatus.completed;
                        }
                      });
                      _store.notifyChange();
                    },
                    child: Text(
                      apt.status == ArrivalStatus.notYetArrived
                          ? 'Check-In'
                          : apt.status == ArrivalStatus.arrived
                          ? 'Complete'
                          : 'Done',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

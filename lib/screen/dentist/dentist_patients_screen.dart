// ignore_for_file: deprecated_member_use, strict_top_level_inference, use_super_parameters

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'dentist_dashboard_screen.dart';
import 'dentist_calendar_screen.dart';
import 'dentist_profile_screen.dart';

class DentistPatientsScreen extends StatefulWidget {
  const DentistPatientsScreen({super.key});

  @override
  State<DentistPatientsScreen> createState() => _DentistPatientsScreenState();
}

class _DentistPatientsScreenState extends State<DentistPatientsScreen> {
  final TextEditingController _searchController = TextEditingController();
  // getter (not a field) so it also survives a hot reload
  DentistClinicDataStore get _store => DentistClinicDataStore.instance;
  String _searchQuery = '';
  final Set<String> _collapsed = <String>{}; // ids of collapsed cards

  // ── LOGIN PAGE TEAL/MINT PALETTE ──
  Color get _bgApp => DentistPalette.bg;
  Color get _cardWhite => DentistPalette.card;
  Color get _inputCream => DentistPalette.inner;
  static const Color _goldDeep = Color(0xFF00897B); // Deep Teal
  static const Color _goldMid = Color(0xFF26C6DA); // Cyan
  static const Color _goldShine = Color(0xFF9DF2D6); // Mint
  static const Color _goldPrimary = Color(0xFF00A99D); // Primary Teal
  Color get _textDark => DentistPalette.text;
  Color get _textMuted => DentistPalette.muted;

  LinearGradient get _mobileGoldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF26C6DA), Color(0xFF9DF2D6)],
    stops: <double>[0.0, 0.6, 1.0],
  );

  @override
  void initState() {
    super.initState();
    _store.addListener(_onStoreChanged);
  }

  void _onStoreChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _switchTabOrNavigate(int tabIndex, Widget fallbackScreen) {
    HapticFeedback.selectionClick();
    _store.setTabIndex(tabIndex);
  }

  Widget _buildPatientsTopBar() {
    return Row(
      children: <Widget>[
        GestureDetector(
          onTap: () => _switchTabOrNavigate(3, const DentistProfileScreen()),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: _mobileGoldGradient,
              border: Border.all(color: _cardWhite, width: 2),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: _goldDeep.withOpacity(0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                _store.doctorInitials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  letterSpacing: 0.5,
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
            children: <Widget>[
              Text(
                _store.clinicName,
                style: GoogleFonts.dmSans(
                  color: _textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                _store.doctorFirstName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                  color: _textDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 15.0,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _buildTopBarIconButton(
          icon: Icons.notifications_none_rounded,
          badgeCount: _store.unreadNotificationCount,
          onTap: _showNotificationsSheet,
        ),
      ],
    );
  }

  Widget _buildTopBarIconButton({
    required IconData icon,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: _cardWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _goldMid.withOpacity(0.32), width: 1.2),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Icon(icon, color: _goldPrimary, size: 21),
            if (badgeCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: _cardWhite, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showNotificationsSheet() {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.65,
              ),
              decoration: BoxDecoration(
                color: _cardWhite,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                border: Border.all(color: _goldMid.withOpacity(0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const SizedBox(height: 12),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _goldMid.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 4,
                              height: 20,
                              decoration: BoxDecoration(
                                color: _goldPrimary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Notifications',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: _textDark,
                              ),
                            ),
                          ],
                        ),
                        if (_store.notifications.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              _store.markAllNotificationsRead();
                              setModalState(() {});
                            },
                            child: const Text(
                              'Mark all read',
                              style: TextStyle(
                                color: _goldDeep,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: _goldMid.withOpacity(0.2)),
                  if (_store.notifications.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 48,
                        horizontal: 24,
                      ),
                      child: Column(
                        children: <Widget>[
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: _inputCream,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: _goldMid.withOpacity(0.3),
                              ),
                            ),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: _goldPrimary,
                              size: 30,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'No new notifications.',
                            style: TextStyle(
                              color: _goldPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _store.notifications.length,
                        separatorBuilder: (BuildContext _, int __) => Divider(
                          height: 1,
                          color: _goldMid.withOpacity(0.15),
                        ),
                        itemBuilder: (BuildContext context, int index) {
                          final DentistNotificationItem item =
                              _store.notifications[index];
                          return ListTile(
                            onTap: () {
                              item.isRead = true;
                              _store.notifyChange();
                              setModalState(() {});
                            },
                            tileColor: item.isRead
                                ? Colors.transparent
                                : _inputCream,
                            leading: const Icon(
                              Icons.notifications_active_outlined,
                              color: _goldPrimary,
                            ),
                            title: Text(
                              item.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: _textDark,
                              ),
                            ),
                            subtitle: Text(
                              item.message,
                              style: TextStyle(fontSize: 11, color: _textMuted),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openClinicalNoteModal(DentistAppointmentModel patient) {
    HapticFeedback.lightImpact();
    final TextEditingController noteCtrl = TextEditingController(
      text: patient.clinicalNote,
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
              children: <Widget>[
                Row(
                  children: <Widget>[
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
                        'Clinical Note • ${patient.patientName}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: Icon(Icons.close_rounded, color: _textMuted),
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
                    style: TextStyle(
                      color: _textDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      hintText:
                          'Add clinical notes for Riana Jane (synced with Doctor Dashboard)...',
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
                      final String trimmed = noteCtrl.text.trim();
                      _store.updateClinicalNote(patient.id, trimmed);
                      if (trimmed.isNotEmpty) {
                        _store.addNotification(
                          'Clinical Note Saved',
                          'Updated treatment note for ${patient.patientName}.',
                        );
                      }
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

  void _openEditPatientDetailsModal(DentistAppointmentModel patient) {
    HapticFeedback.lightImpact();
    final TextEditingController ageCtrl = TextEditingController(
      text: patient.patientAge == '—' ? '' : patient.patientAge,
    );
    final TextEditingController phoneCtrl = TextEditingController(
      text: patient.patientPhone,
    );
    final TextEditingController medCtrl = TextEditingController(
      text: patient.medicalConditions == 'None'
          ? ''
          : patient.medicalConditions,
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
              children: <Widget>[
                Row(
                  children: <Widget>[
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
                        'Edit Record • ${patient.patientName}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: Icon(Icons.close_rounded, color: _textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildInputLabel('Phone Number'),
                const SizedBox(height: 6),
                _buildModalTextField(
                  phoneCtrl,
                  '09658932859',
                  Icons.phone_outlined,
                ),
                const SizedBox(height: 14),
                _buildInputLabel('Age'),
                const SizedBox(height: 6),
                _buildModalTextField(
                  ageCtrl,
                  'Enter patient age (or leave blank)',
                  Icons.cake_outlined,
                ),
                const SizedBox(height: 14),
                _buildInputLabel('Medical Conditions'),
                const SizedBox(height: 6),
                _buildModalTextField(
                  medCtrl,
                  'None (or specify allergies/conditions)',
                  Icons.medical_information_outlined,
                ),
                const SizedBox(height: 20),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _textMuted,
                          side: BorderSide(color: _goldMid.withOpacity(0.4)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.pop(sheetContext),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          _store.updatePatientRecordDetails(
                            appointmentId: patient.id,
                            age: ageCtrl.text.trim(),
                            phone: phoneCtrl.text.trim(),
                            medicalConditions: medCtrl.text.trim(),
                          );
                          Navigator.pop(sheetContext);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            gradient: _mobileGoldGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Center(
                            child: Text(
                              'Save Record',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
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
        );
      },
    );
  }

  Widget _buildInputLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: _textDark,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildModalTextField(
    TextEditingController ctrl,
    String hint,
    IconData icon,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: _inputCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _goldMid.withOpacity(0.35)),
      ),
      child: TextField(
        controller: ctrl,
        style: TextStyle(
          color: _textDark,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: _goldPrimary, size: 19),
          hintText: hint,
          hintStyle: TextStyle(color: _textMuted, fontSize: 13),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 12,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String q = _searchQuery.toLowerCase();
    final List<DentistAppointmentModel> filteredPatients = _store
        .todaysAppointments
        .where((DentistAppointmentModel p) {
          if (q.isEmpty) return true;
          return p.patientName.toLowerCase().contains(q) ||
              p.patientPhone.contains(_searchQuery) ||
              p.service.toLowerCase().contains(q);
        })
        .toList();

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
                    Row(
                      children: <Widget>[
                        Container(
                          width: 4,
                          height: 16,
                          decoration: BoxDecoration(
                            gradient: _mobileGoldGradient,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Patient Records',
                          style: GoogleFonts.dmSans(
                            color: _textDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(
                        'Search and manage patient clinical histories',
                        style: GoogleFonts.dmSans(
                          color: _textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // ── SEARCH BAR ──
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: _cardWhite,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: _goldMid.withOpacity(0.35)),
                      ),
                      child: Row(
                        children: <Widget>[
                          const SizedBox(width: 14),
                          const Icon(
                            Icons.search_rounded,
                            color: _goldPrimary,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (String val) =>
                                  setState(() => _searchQuery = val.trim()),
                              style: GoogleFonts.dmSans(
                                color: _textDark,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: 'Search patient...',
                                hintStyle: GoogleFonts.dmSans(
                                  color: _textMuted,
                                  fontSize: 12.5,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          if (_searchQuery.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Icon(
                                  Icons.clear_rounded,
                                  color: _textMuted,
                                  size: 17,
                                ),
                              ),
                            )
                          else
                            const SizedBox(width: 14),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (filteredPatients.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 22,
                          horizontal: 16,
                        ),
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
                                Icons.people_outline_rounded,
                                color: _goldPrimary,
                                size: 19,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _store.todaysAppointments.isEmpty
                                  ? 'No patient records yet.'
                                  : 'No matching patient records found.',
                              style: GoogleFonts.dmSans(
                                color: _textDark,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...filteredPatients.map(
                        (DentistAppointmentModel patient) =>
                            _buildPatientRecordCard(patient),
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

  Widget _buildPatientRecordCard(DentistAppointmentModel patient) {
    final bool expanded = !_collapsed.contains(patient.id);
    final String initials = patient.patientName
        .split(' ')
        .where((String e) => e.isNotEmpty)
        .map((String e) => e[0])
        .take(2)
        .join()
        .toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _goldMid.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (expanded) {
                  _collapsed.add(patient.id);
                } else {
                  _collapsed.remove(patient.id);
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: _mobileGoldGradient,
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          patient.patientName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            color: _textDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '1 visit(s) • Last: ${patient.dateText}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            color: _goldPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _textMuted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: expanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _inputCream,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _buildRecordField(
                                'FULL NAME',
                                patient.patientName,
                              ),
                            ),
                            Expanded(
                              child: _buildRecordField(
                                'AGE',
                                patient.patientAge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _buildRecordField(
                                'PHONE',
                                patient.patientPhone,
                              ),
                            ),
                            Expanded(
                              child: _buildRecordField(
                                'MEDICAL CONDITIONS',
                                patient.medicalConditions,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'APPOINTMENT HISTORY',
                    style: GoogleFonts.dmSans(
                      color: _textMuted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _cardWhite,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _goldMid.withOpacity(0.28)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                patient.service,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.dmSans(
                                  color: _textDark,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _inputCream,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Text(
                                patient.confirmationCode,
                                style: GoogleFonts.dmSans(
                                  color: _goldPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 9.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${patient.dateText} • ${patient.timeText} • ₱${patient.estimatedPrice}',
                          style: GoogleFonts.dmSans(
                            color: _goldPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 10.5,
                          ),
                        ),
                        if (patient.clinicalNote.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            'Doctor\'s Note: ${patient.clinicalNote}',
                            style: GoogleFonts.dmSans(
                              color: _textDark,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _pillBtn(
                          'Clinical Note',
                          Icons.edit_note_rounded,
                          () => _openClinicalNoteModal(patient),
                          filled: false,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _pillBtn(
                          'Edit Details',
                          Icons.person_pin_outlined,
                          () => _openEditPatientDetailsModal(patient),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            secondChild: const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _pillBtn(
    String label,
    IconData icon,
    VoidCallback onTap, {
    bool filled = true,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          gradient: filled ? _mobileGoldGradient : null,
          borderRadius: BorderRadius.circular(18),
          border: filled
              ? null
              : Border.all(color: _goldMid.withOpacity(0.55), width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 15, color: filled ? Colors.white : _goldPrimary),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.dmSans(
                color: filled ? Colors.white : _goldPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 8.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(
            color: _textDark,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

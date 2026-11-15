// ignore_for_file: deprecated_member_use, strict_top_level_inference, use_super_parameters

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  final DentistClinicDataStore _store = DentistClinicDataStore.instance;
  String _searchQuery = '';
  bool _isCardExpanded = true;

  // ── LOGIN PAGE TEAL/MINT PALETTE ──
  static const Color _bgApp = Color(0xFFF5FBFA);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8);
  static const Color _goldDeep = Color(0xFF00897B); // Deep Teal
  static const Color _goldMid = Color(0xFF26C6DA); // Cyan
  static const Color _goldShine = Color(0xFF9DF2D6); // Mint
  static const Color _goldPrimary = Color(0xFF00A99D); // Primary Teal
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  LinearGradient get _mobileGoldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: <double>[0.0, 0.35, 0.65, 1.0],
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
            width: 46,
            height: 46,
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
                style: const TextStyle(
                  color: _textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _store.doctorFirstName,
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
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _cardWhite,
          borderRadius: BorderRadius.circular(14),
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
                            const Text(
                              'Notifications',
                              style: TextStyle(
                                fontSize: 19,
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
                                fontSize: 12.5,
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
                              fontSize: 15,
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: _textDark,
                              ),
                            ),
                            subtitle: Text(
                              item.message,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _textMuted,
                              ),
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
      style: const TextStyle(
        color: _textDark,
        fontSize: 12.5,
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
        style: const TextStyle(
          color: _textDark,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: _goldPrimary, size: 19),
          hintText: hint,
          hintStyle: const TextStyle(color: _textMuted, fontSize: 13),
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
    final List<DentistAppointmentModel> filteredPatients = _store
        .todaysAppointments
        .where((DentistAppointmentModel p) {
          if (_searchQuery.isEmpty) {
            return true;
          }
          return p.patientName.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ||
              p.patientPhone.contains(_searchQuery) ||
              p.service.toLowerCase().contains(_searchQuery.toLowerCase());
        })
        .toList();

    return Scaffold(
      backgroundColor: _bgApp,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: <Widget>[
            SliverAppBar(
              backgroundColor: _bgApp,
              pinned: true,
              elevation: 0,
              toolbarHeight: 76,
              automaticallyImplyLeading: Navigator.canPop(context),
              iconTheme: const IconThemeData(color: _textDark),
              titleSpacing: 20,
              title: _buildPatientsTopBar(),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 4,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _goldPrimary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Patient Records',
                          style: TextStyle(
                            color: _textDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 24,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Padding(
                      padding: EdgeInsets.only(left: 14),
                      child: Text(
                        'Search and manage patient clinical histories',
                        style: TextStyle(
                          color: _textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      decoration: BoxDecoration(
                        color: _cardWhite,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _goldMid.withOpacity(0.35),
                          width: 1.2,
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: _goldDeep.withOpacity(0.05),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (String val) =>
                            setState(() => _searchQuery = val.trim()),
                        style: const TextStyle(
                          color: _textDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: _goldPrimary,
                            size: 20,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    color: _textMuted,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          hintText: 'Search patient...',
                          hintStyle: const TextStyle(
                            color: _textMuted,
                            fontSize: 13.5,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (filteredPatients.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: _cardWhite,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: _goldMid.withOpacity(0.3)),
                        ),
                        child: const Center(
                          child: Text(
                            'No matching patient records found.',
                            style: TextStyle(
                              color: _textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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
    final String initials = patient.patientName
        .split(' ')
        .map((String e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        .toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _goldMid.withOpacity(0.35), width: 1.2),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _goldDeep.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _isCardExpanded = !_isCardExpanded);
            },
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: <Color>[_goldDeep, _goldMid, _goldShine],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          patient.patientName,
                          style: const TextStyle(
                            color: _textDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '1 visit(s) • Last: ${patient.dateText}',
                          style: const TextStyle(
                            color: _goldPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isCardExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _textMuted,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _isCardExpanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Divider(height: 1, color: _goldMid.withOpacity(0.2)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _inputCream,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _goldMid.withOpacity(0.25)),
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
                        const SizedBox(height: 14),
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
                  const SizedBox(height: 18),
                  const Text(
                    'APPOINTMENT HISTORY',
                    style: TextStyle(
                      color: _textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _cardWhite,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _goldMid.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              patient.service,
                              style: const TextStyle(
                                color: _textDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _inputCream,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                patient.confirmationCode,
                                style: const TextStyle(
                                  color: _goldPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${patient.dateText} • ${patient.timeText} • ₱${patient.estimatedPrice}',
                          style: const TextStyle(
                            color: _goldPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        if (patient.clinicalNote.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 10),
                          Divider(height: 1, color: _goldMid.withOpacity(0.2)),
                          const SizedBox(height: 8),
                          Text(
                            'Doctor\'s Note: ${patient.clinicalNote}',
                            style: const TextStyle(
                              color: _textDark,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _goldPrimary,
                            side: BorderSide(color: _goldMid.withOpacity(0.55)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.edit_note_rounded, size: 18),
                          label: const Text(
                            'Clinical Note',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          onPressed: () => _openClinicalNoteModal(patient),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _goldPrimary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.person_pin_outlined, size: 17),
                          label: const Text(
                            'Edit Details',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          onPressed: () =>
                              _openEditPatientDetailsModal(patient),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            color: _textMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: _textDark,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

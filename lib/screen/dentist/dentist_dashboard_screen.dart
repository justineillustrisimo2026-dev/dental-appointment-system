// ignore_for_file: deprecated_member_use, strict_top_level_inference, use_super_parameters

import 'dart:async';
import 'package:dentalclinicsystem/screen/dashboard/appointment_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../auth/login_screen.dart';
import 'dentist_calendar_screen.dart';
import 'dentist_patients_screen.dart';
import 'dentist_profile_screen.dart';

// ============================================================================
// DATA MODELS & STORE
// ============================================================================

enum ArrivalStatus { notYetArrived, arrived, inSession, completed, cancelled }

class DentistAppointmentModel {
  final String id;
  final String confirmationCode;
  final String patientName;
  String patientPhone;
  String patientAge;
  String medicalConditions;
  final String service;
  final String dateText;
  final int dayOfMonth;
  final String timeText;
  final String durationText;
  final int estimatedPrice;
  ArrivalStatus status;
  String clinicalNote;
  bool isExpanded;
  bool isSessionActive;
  int sessionSeconds;

  DentistAppointmentModel({
    required this.id,
    required this.confirmationCode,
    required this.patientName,
    required this.patientPhone,
    this.patientAge = '—',
    this.medicalConditions = 'None',
    required this.service,
    required this.dateText,
    this.dayOfMonth = 18,
    required this.timeText,
    this.durationText = '45 mins',
    required this.estimatedPrice,
    this.status = ArrivalStatus.notYetArrived,
    this.clinicalNote = '',
    this.isExpanded = true,
    this.isSessionActive = false,
    this.sessionSeconds = 0,
  });
}

class DentistNotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  bool isRead;

  DentistNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
  });
}

class DentistClinicDataStore extends ChangeNotifier {
  static final DentistClinicDataStore instance =
      DentistClinicDataStore._internal();

  DentistClinicDataStore._internal() {
    AppointmentService.instance.addListener(_syncFromAppointmentService);
  }

  int selectedTabIndex = 0;

  // ── DYNAMIC DENTIST PROFILE ──
  String currentDentistId = 'lerah';
  String doctorFullName = 'Dr. Lerah Mapula';
  String doctorSpecialty = 'Lead Orthodontist & Endodontist';
  String doctorUsername = 'lerah';
  String clinicName = 'Smile Dental Clinic';
  int selectedAvatarPreset = 0;
  Uint8List? profilePhotoBytes; // dentist's own photo (Set Photo)
  bool isDarkMode = false; // dark theme toggle (Profile page)

  Timer? _activeSessionTimer;

  final List<DentistAppointmentModel> todaysAppointments = [];
  final List<DentistAppointmentModel> pendingAppointments = [];
  final List<DentistNotificationItem> notifications = [];

  // ── IMAGE GETTER ──
  String get dentistImagePath {
    if (currentDentistId == 'lerah') return 'assets/lerah.png';
    if (currentDentistId == 'justine') return 'assets/justine.png';
    if (currentDentistId == 'riana') return 'assets/riana.png';
    return 'assets/dentist1.png'; // fallback
  }

  // ── LOGIN FUNCTION ──
  void loginDentist(String id, String name, String specialty) {
    currentDentistId = id;
    doctorFullName = name;
    doctorSpecialty = specialty;
    doctorUsername = id;

    pendingAppointments.clear();
    todaysAppointments.clear();
    notifications.clear();

    _knownReady.clear();
    _syncFromAppointmentService();
    AppointmentService.instance.startDentistSync(
      id,
    ); // polls the API (if enabled)
    notifyListeners();
  }

  // Login email of the current dentist (same accounts as the login screen).
  String get doctorEmail {
    const Map<String, String> emails = <String, String>{
      'lerah': 'lerahmapula@gmail.com',
      'justine': 'justineillustrisimo@gmail.com',
      'riana': 'rianajanepepito@gmail.com',
    };
    return emails[currentDentistId] ?? doctorUsername;
  }

  void setProfilePhoto(Uint8List? bytes) {
    profilePhotoBytes = bytes;
    notifyListeners();
  }

  void setDarkMode(bool value) {
    if (isDarkMode == value) return;
    isDarkMode = value;
    notifyListeners();
  }

  void logoutDentist() {
    AppointmentService.instance.stopSync();
    _activeSessionTimer?.cancel();
  }

  // ── SYNC BOOKINGS TO THE CORRECT DENTIST ──
  // Staff (web dashboard) accept / decline. The dentist only sees:
  //  • pendingAppointments  -> still waiting for staff (read-only)
  //  • todaysAppointments   -> confirmed by staff: start / complete procedure
  final Set<String> _knownReady = <String>{};

  DateTime? _parseDate(dynamic d) {
    if (d is DateTime) return d;
    if (d is String) return DateTime.tryParse(d);
    return null;
  }

  DentistAppointmentModel _toModel(Map<String, dynamic> appt) {
    String dateStr = appt['date']?.toString() ?? 'TBD';
    int dayOfMonth = 1;
    final DateTime? dt = _parseDate(appt['date']);
    if (dt != null) {
      dateStr = DateFormat('MMM d, yyyy').format(dt);
      dayOfMonth = dt.day;
    }
    final String priceStr = appt['price']?.toString() ?? '0';
    final int priceInt =
        int.tryParse(priceStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final String id = appt['id'].toString();
    return DentistAppointmentModel(
      id: id,
      confirmationCode: id,
      patientName: (appt['patientName'] ?? 'Unknown Patient').toString(),
      patientPhone: (appt['patientContact'] ?? '—').toString(),
      patientAge: (appt['patientAge'] ?? '—').toString(),
      service: (appt['service'] ?? 'Service').toString(),
      dateText: dateStr,
      dayOfMonth: dayOfMonth,
      timeText: (appt['time'] ?? '—').toString(),
      durationText: (appt['duration'] ?? '45 mins').toString(),
      estimatedPrice: priceInt,
    );
  }

  void _syncFromAppointmentService() {
    final List<Map<String, dynamic>> incoming = AppointmentService.instance
        .getForDentist(currentDentistId);
    bool changed = false;

    for (final Map<String, dynamic> appt in incoming) {
      final String id = appt['id'].toString();
      final String st = appt['status'].toString();

      if (st == 'pending') {
        if (!pendingAppointments.any((a) => a.id == id)) {
          pendingAppointments.add(_toModel(appt));
          changed = true;
        }
        continue;
      }

      // No longer waiting for staff.
      if (pendingAppointments.any((a) => a.id == id)) {
        pendingAppointments.removeWhere((a) => a.id == id);
        changed = true;
      }

      if (st == 'rejected') {
        if (todaysAppointments.any((a) => a.id == id)) {
          todaysAppointments.removeWhere((a) => a.id == id);
          changed = true;
        }
        continue;
      }

      // upcoming | in_progress | completed  (staff already confirmed)
      DentistAppointmentModel? model;
      for (final DentistAppointmentModel a in todaysAppointments) {
        if (a.id == id) model = a;
      }
      if (model == null) {
        model = _toModel(appt);
        todaysAppointments.add(model);
        changed = true;
      }
      if (_knownReady.add(id) && st == 'upcoming') {
        addNotification(
          'Booking Confirmed by Staff',
          '${model.service} for ${model.patientName} on ${model.dateText} ${model.timeText} is ready.',
        );
      }

      if (st == 'completed' && model.status != ArrivalStatus.completed) {
        model.status = ArrivalStatus.completed;
        model.isSessionActive = false;
        changed = true;
      } else if (st == 'in_progress' && !model.isSessionActive) {
        model.isSessionActive = true;
        model.status = ArrivalStatus.inSession;
        _startTimerFor(model);
        changed = true;
      }
    }

    if (changed) notifyListeners();
  }

  void _startTimerFor(DentistAppointmentModel apt) {
    _activeSessionTimer?.cancel();
    _activeSessionTimer = Timer.periodic(const Duration(seconds: 1), (Timer _) {
      apt.sessionSeconds++;
      notifyListeners();
    });
  }

  // ── ACCEPT / DECLINE: STAFF ONLY ──
  // Dentists can no longer accept or decline bookings. These stay as no-ops
  // so any old call (e.g. from the calendar screen) still compiles.
  void approveAppointment(DentistAppointmentModel apt) {}
  void declineAppointment(DentistAppointmentModel apt) {}

  String get doctorInitials {
    final String clean = doctorFullName.replaceAll('Dr.', '').trim();
    if (clean.isEmpty) return 'DC';
    final List<String> parts = clean
        .split(' ')
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) return 'D${parts[0][0]}'.toUpperCase();
    return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
  }

  String get doctorFirstName {
    final String clean = doctorFullName.replaceAll('Dr.', '').trim();
    final List<String> parts = clean
        .split(' ')
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) return 'Dr. ${parts.first}';
    return doctorFullName;
  }

  String get doctorLastName {
    final String clean = doctorFullName.replaceAll('Dr.', '').trim();
    final List<String> parts = clean
        .split(' ')
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.length > 1) return parts.sublist(1).join(' ');
    return 'Cabahug';
  }

  int get unreadNotificationCount =>
      notifications.where((DentistNotificationItem n) => !n.isRead).length;

  int get completedCount => todaysAppointments
      .where((DentistAppointmentModel a) => a.status == ArrivalStatus.completed)
      .length;

  int get upcomingCount => todaysAppointments
      .where(
        (DentistAppointmentModel a) =>
            a.status != ArrivalStatus.completed &&
            a.status != ArrivalStatus.cancelled,
      )
      .length;

  void setTabIndex(int index) {
    if (selectedTabIndex != index) {
      selectedTabIndex = index;
      notifyListeners();
    }
  }

  void updateDoctorProfile({
    required String fullName,
    required String specialty,
    int? avatarPreset,
  }) {
    doctorFullName = fullName.trim().isEmpty ? doctorFullName : fullName.trim();
    doctorSpecialty = specialty.trim().isEmpty
        ? doctorSpecialty
        : specialty.trim();
    if (avatarPreset != null) selectedAvatarPreset = avatarPreset;
    addNotification(
      'Profile Updated',
      'Saved changes for $doctorFullName ($doctorSpecialty).',
    );
    notifyListeners();
  }

  void addNotification(String title, String message) {
    notifications.insert(
      0,
      DentistNotificationItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        message: message,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (final DentistNotificationItem n in notifications) {
      n.isRead = true;
    }
    notifyListeners();
  }

  void updateClinicalNote(String appointmentId, String note) {
    final int index = todaysAppointments.indexWhere(
      (a) => a.id == appointmentId,
    );
    if (index != -1) {
      todaysAppointments[index].clinicalNote = note;
      notifyListeners();
    }
  }

  void updatePatientRecordDetails({
    required String appointmentId,
    required String age,
    required String phone,
    required String medicalConditions,
  }) {
    final int index = todaysAppointments.indexWhere(
      (a) => a.id == appointmentId,
    );
    if (index != -1) {
      todaysAppointments[index].patientAge = age.isEmpty ? '—' : age;
      todaysAppointments[index].patientPhone = phone;
      todaysAppointments[index].medicalConditions = medicalConditions.isEmpty
          ? 'None'
          : medicalConditions;
      addNotification(
        'Patient Record Updated',
        'Updated clinical profile for ${todaysAppointments[index].patientName}.',
      );
      notifyListeners();
    }
  }

  void cycleArrivalStatus(DentistAppointmentModel apt) {
    if (apt.status == ArrivalStatus.completed) return;
    if (apt.status == ArrivalStatus.notYetArrived) {
      apt.status = ArrivalStatus.arrived;
      addNotification(
        'Patient Checked In',
        '${apt.patientName} has arrived for ${apt.service}.',
      );
    } else if (apt.status == ArrivalStatus.arrived) {
      apt.status = ArrivalStatus.notYetArrived;
      notifyListeners();
    }
  }

  void toggleSession(DentistAppointmentModel apt) {
    if (apt.status == ArrivalStatus.completed) return;

    if (!apt.isSessionActive) {
      AppointmentService.instance.startProcedure(
        apt.id,
        byRole: AppointmentService.roleDentist,
      );
      apt.isSessionActive = true;
      apt.status = ArrivalStatus.inSession;
      addNotification(
        'Session Started',
        'Started ${apt.service} for ${apt.patientName} (${apt.confirmationCode}).',
      );

      _startTimerFor(apt);
    } else {
      AppointmentService.instance.completeProcedure(
        apt.id,
        byRole: AppointmentService.roleDentist,
      );
      apt.isSessionActive = false;
      apt.status = ArrivalStatus.completed;
      _activeSessionTimer?.cancel();
      addNotification(
        'Session Completed',
        'Finished ${apt.service} for ${apt.patientName} in ${formatTimer(apt.sessionSeconds)}.',
      );
    }
    notifyListeners();
  }

  String formatTimer(int totalSeconds) {
    final String mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final String secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void notifyChange() => notifyListeners();
}

// ============================================================================
// SHARED UI COMPONENTS (HEADERS & MODALS) - TEAL/MINT PALETTE
// ============================================================================

class DentistPalette {
  static bool get dark => DentistClinicDataStore.instance.isDarkMode;
  static Color get bg =>
      dark ? const Color(0xFF0A1716) : const Color(0xFFF5FBFA);
  static Color get card =>
      dark ? const Color(0xFF112423) : const Color(0xFFFFFFFF);
  static Color get inner =>
      dark ? const Color(0xFF183230) : const Color(0xFFF1FAF8);
  static Color get text =>
      dark ? const Color(0xFFF1FAF8) : const Color(0xFF0F2E2C);
  static Color get muted =>
      dark ? const Color(0xFF8FB5B0) : const Color(0xFF5E8A86);
}

class DentistSharedHeader extends StatelessWidget {
  final DentistClinicDataStore store;
  const DentistSharedHeader({super.key, required this.store});

  Color get _cardWhite => DentistPalette.card;
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  Color get _textDark => DentistPalette.text;
  Color get _textMuted => DentistPalette.muted;

  LinearGradient get _mobileGoldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: <double>[0.0, 0.35, 0.65, 1.0],
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            store.setTabIndex(3);
          },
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
            child: ClipOval(
              child: store.profilePhotoBytes != null
                  ? Image.memory(
                      store.profilePhotoBytes!,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    )
                  : Image.asset(
                      store.dentistImagePath,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Text(
                          store.doctorInitials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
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
                store.clinicName,
                style: GoogleFonts.dmSans(
                  color: _textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                store.doctorFirstName,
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
        _buildActionBtn(
          icon: Icons.notifications_none_rounded,
          badgeCount: store.unreadNotificationCount,
          onTap: () => showDentistNotificationsSheet(context, store),
        ),
      ],
    );
  }

  void showDentistNotificationsSheet(
    BuildContext context,
    DentistClinicDataStore store,
  ) {
    HapticFeedback.lightImpact();
    final Color cardWhite = DentistPalette.card;
    final Color inputCream = DentistPalette.inner;
    const Color goldDeep = Color(0xFF00897B);
    const Color goldMid = Color(0xFF26C6DA);
    const Color goldPrimary = Color(0xFF00A99D);
    final Color textDark = DentistPalette.text;
    final Color textMuted = DentistPalette.muted;

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close notifications',
      barrierColor: Colors.black.withOpacity(0.35),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder:
          (
            BuildContext dialogContext,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
          ) {
            final double panelWidth =
                (MediaQuery.of(dialogContext).size.width * 0.85).clamp(
                  280.0,
                  380.0,
                );

            return Align(
              alignment: Alignment.centerRight,
              child: Material(
                color: cardWhite,
                elevation: 12,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(28),
                ),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  width: panelWidth,
                  height: double.infinity,
                  child: SafeArea(
                    child: StatefulBuilder(
                      builder: (BuildContext context, StateSetter setModalState) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 18, 8, 12),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 4,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: goldPrimary,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Notifications',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: textDark,
                                      ),
                                    ),
                                  ),
                                  if (store.unreadNotificationCount > 0)
                                    Container(
                                      margin: const EdgeInsets.only(right: 4),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: goldDeep,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${store.unreadNotificationCount}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  IconButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext),
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color: textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (store.notifications.isNotEmpty)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    store.markAllNotificationsRead();
                                    setModalState(() {});
                                  },
                                  child: const Text(
                                    'Mark all read',
                                    style: TextStyle(
                                      color: goldDeep,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ),
                            Divider(height: 1, color: goldMid.withOpacity(0.2)),
                            Expanded(
                              child: store.notifications.isEmpty
                                  ? Center(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            Container(
                                              width: 60,
                                              height: 60,
                                              decoration: BoxDecoration(
                                                color: inputCream,
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                                border: Border.all(
                                                  color: goldMid.withOpacity(
                                                    0.3,
                                                  ),
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons
                                                    .notifications_none_rounded,
                                                color: goldPrimary,
                                                size: 30,
                                              ),
                                            ),
                                            const SizedBox(height: 14),
                                            const Text(
                                              'No new notifications.',
                                              style: TextStyle(
                                                color: goldPrimary,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Real-time patient bookings and session updates will appear here.',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: textMuted,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : ListView.separated(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      itemCount: store.notifications.length,
                                      separatorBuilder:
                                          (BuildContext _, int __) => Divider(
                                            height: 1,
                                            color: goldMid.withOpacity(0.15),
                                          ),
                                      itemBuilder:
                                          (BuildContext context, int index) {
                                            final DentistNotificationItem item =
                                                store.notifications[index];
                                            return ListTile(
                                              onTap: () {
                                                item.isRead = true;
                                                store.notifyChange();
                                                setModalState(() {});
                                              },
                                              tileColor: item.isRead
                                                  ? Colors.transparent
                                                  : inputCream,
                                              leading: Container(
                                                width: 42,
                                                height: 42,
                                                decoration: BoxDecoration(
                                                  color: inputCream,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: goldMid.withOpacity(
                                                      0.3,
                                                    ),
                                                  ),
                                                ),
                                                child: const Icon(
                                                  Icons
                                                      .notifications_active_outlined,
                                                  color: goldPrimary,
                                                  size: 20,
                                                ),
                                              ),
                                              title: Text(
                                                item.title,
                                                style: TextStyle(
                                                  fontWeight: item.isRead
                                                      ? FontWeight.w600
                                                      : FontWeight.w800,
                                                  fontSize: 12.5,
                                                  color: textDark,
                                                ),
                                              ),
                                              subtitle: Text(
                                                item.message,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: textMuted,
                                                ),
                                              ),
                                              trailing: !item.isRead
                                                  ? Container(
                                                      width: 8,
                                                      height: 8,
                                                      decoration:
                                                          const BoxDecoration(
                                                            color: goldPrimary,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                    )
                                                  : null,
                                            );
                                          },
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          },
      transitionBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) {
            return SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            );
          },
    );
  }

  Widget _buildActionBtn({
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
}

void showDentistNotificationsSheet(
  BuildContext context,
  DentistClinicDataStore store,
) {
  HapticFeedback.lightImpact();
  final Color cardWhite = DentistPalette.card;
  final Color inputCream = DentistPalette.inner;
  const Color goldDeep = Color(0xFF00897B);
  const Color goldMid = Color(0xFF26C6DA);
  const Color goldPrimary = Color(0xFF00A99D);
  final Color textDark = DentistPalette.text;
  final Color textMuted = DentistPalette.muted;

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
              color: cardWhite,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(color: goldMid.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(height: 12),
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: goldMid.withOpacity(0.4),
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
                              color: goldPrimary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Notifications',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: textDark,
                            ),
                          ),
                          if (store.unreadNotificationCount > 0) ...<Widget>[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: goldDeep,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${store.unreadNotificationCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (store.notifications.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            store.markAllNotificationsRead();
                            setModalState(() {});
                          },
                          child: const Text(
                            'Mark all read',
                            style: TextStyle(
                              color: goldDeep,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Divider(height: 1, color: goldMid.withOpacity(0.2)),
                if (store.notifications.isEmpty)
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
                            color: inputCream,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: goldMid.withOpacity(0.3)),
                          ),
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: goldPrimary,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'No new notifications.',
                          style: TextStyle(
                            color: goldPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Real-time patient bookings and session updates will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: store.notifications.length,
                      separatorBuilder: (BuildContext _, int __) =>
                          Divider(height: 1, color: goldMid.withOpacity(0.15)),
                      itemBuilder: (BuildContext context, int index) {
                        final DentistNotificationItem item =
                            store.notifications[index];
                        return ListTile(
                          onTap: () {
                            item.isRead = true;
                            store.notifyChange();
                            setModalState(() {});
                          },
                          tileColor: item.isRead
                              ? Colors.transparent
                              : inputCream,
                          leading: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: inputCream,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: goldMid.withOpacity(0.3),
                              ),
                            ),
                            child: const Icon(
                              Icons.notifications_active_outlined,
                              color: goldPrimary,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            item.title,
                            style: TextStyle(
                              fontWeight: item.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                              fontSize: 12.5,
                              color: textDark,
                            ),
                          ),
                          subtitle: Text(
                            item.message,
                            style: TextStyle(fontSize: 11, color: textMuted),
                          ),
                          trailing: !item.isRead
                              ? Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: goldPrimary,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              : null,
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

void showDentistQuickMenuSheet(
  BuildContext context,
  DentistClinicDataStore store,
) {
  HapticFeedback.lightImpact();
  final Color cardWhite = DentistPalette.card;
  final Color inputCream = DentistPalette.inner;
  const Color goldMid = Color(0xFF26C6DA);
  const Color goldPrimary = Color(0xFF00A99D);
  final Color textDark = DentistPalette.text;
  final Color textMuted = DentistPalette.muted;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: cardWhite,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: goldMid.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: goldMid.withOpacity(0.4),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: goldPrimary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  store.doctorFullName,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              tileColor: inputCream,
              leading: const Icon(Icons.home_rounded, color: goldPrimary),
              title: Text(
                'Doctor Dashboard',
                style: TextStyle(fontWeight: FontWeight.w700, color: textDark),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                store.setTabIndex(0);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              tileColor: inputCream,
              leading: const Icon(Icons.people_alt_rounded, color: goldPrimary),
              title: Text(
                'Patient Records',
                style: TextStyle(fontWeight: FontWeight.w700, color: textDark),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                store.setTabIndex(1);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              tileColor: inputCream,
              leading: const Icon(
                Icons.calendar_month_rounded,
                color: goldPrimary,
              ),
              title: Text(
                'My Schedule & Calendar',
                style: TextStyle(fontWeight: FontWeight.w700, color: textDark),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                store.setTabIndex(2);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              tileColor: inputCream,
              leading: const Icon(Icons.person_rounded, color: goldPrimary),
              title: Text(
                'My Profile',
                style: TextStyle(fontWeight: FontWeight.w700, color: textDark),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                store.setTabIndex(3);
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              tileColor: const Color(0xFFFDEDEC),
              leading: const Icon(
                Icons.logout_rounded,
                color: Colors.redAccent,
              ),
              title: const Text(
                'Sign Out',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Colors.redAccent,
                ),
              ),
              subtitle: Text(
                'Return to Smile Art Login',
                style: TextStyle(fontSize: 10.5, color: textMuted),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                store.logoutDentist();
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute<void>(
                    builder: (BuildContext _) => const LoginScreen(),
                  ),
                  (Route<dynamic> route) => false,
                );
              },
            ),
          ],
        ),
      );
    },
  );
}

void showDentistClinicalNoteModal(
  BuildContext context,
  DentistClinicDataStore store,
  DentistAppointmentModel apt,
) {
  HapticFeedback.lightImpact();
  final Color cardWhite = DentistPalette.card;
  final Color inputCream = DentistPalette.inner;
  const Color goldDeep = Color(0xFF00897B);
  const Color goldMid = Color(0xFF26C6DA);
  const Color goldShine = Color(0xFF9DF2D6);
  const Color goldPrimary = Color(0xFF00A99D);
  final Color textDark = DentistPalette.text;
  final Color textMuted = DentistPalette.muted;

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
            color: cardWhite,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: goldMid.withOpacity(0.3)),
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
                      color: goldPrimary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Clinical Note • ${apt.patientName}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: Icon(Icons.close_rounded, color: textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${apt.service} • ${apt.confirmationCode}',
                style: TextStyle(
                  color: textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: inputCream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: goldMid.withOpacity(0.35)),
                ),
                child: TextField(
                  controller: noteCtrl,
                  maxLines: 4,
                  autofocus: true,
                  style: TextStyle(
                    color: textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Add clinical notes...',
                    hintStyle: TextStyle(color: textMuted, fontSize: 13),
                    contentPadding: EdgeInsets.all(16),
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textMuted,
                        side: BorderSide(color: goldMid.withOpacity(0.4)),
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
                        final String trimmed = noteCtrl.text.trim();
                        store.updateClinicalNote(apt.id, trimmed);
                        if (trimmed.isNotEmpty) {
                          store.addNotification(
                            'Clinical Note Saved',
                            'Updated treatment note for ${apt.patientName}.',
                          );
                        }
                        Navigator.pop(sheetContext);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              goldDeep,
                              goldMid,
                              goldShine,
                              goldMid,
                            ],
                            stops: <double>[0.0, 0.35, 0.65, 1.0],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: Text(
                            'Save Note',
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

// ============================================================================
// DOCTOR DASHBOARD SCREEN
// ============================================================================

class DentistDashboardScreen extends StatefulWidget {
  const DentistDashboardScreen({super.key});

  @override
  State<DentistDashboardScreen> createState() => _DentistDashboardScreenState();
}

class _DentistDashboardScreenState extends State<DentistDashboardScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late PageController _heroBannerController;
  int _currentBannerPage = 0;

  // ── AUTO-SLIDING HERO BANNER ──
  Timer? _bannerTimer;
  static const int _bannerCount = 3;

  final StreamController<List<DentistAppointmentModel>> _pendingStream =
      StreamController<List<DentistAppointmentModel>>.broadcast();

  final DentistClinicDataStore _store = DentistClinicDataStore.instance;

  Color get _bgApp => DentistPalette.bg;
  Color get _cardWhite => DentistPalette.card;
  Color get _inputCream => DentistPalette.inner;
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  Color get _textDark => DentistPalette.text;
  Color get _textMuted => DentistPalette.muted;

  LinearGradient get _mobileGoldGradient => const LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF26C6DA), Color(0xFF9DF2D6)],
    stops: <double>[0.0, 0.6, 1.0],
  );

  @override
  void initState() {
    super.initState();
    // start on a page divisible by the banner count so it loops forward forever
    _heroBannerController = PageController(initialPage: 999);
    _startBannerTimer();
    _store.addListener(_onStoreChanged);

    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (!_pendingStream.isClosed) {
        _pendingStream.add(_store.pendingAppointments);
      }
    });

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _fadeController.forward();
  }

  void _startBannerTimer() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (Timer _) {
      if (!mounted || !_heroBannerController.hasClients) return;
      _heroBannerController.nextPage(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _stopBannerTimer() => _bannerTimer?.cancel();

  void _onStoreChanged() {
    if (mounted) {
      setState(() {});
      if (!_pendingStream.isClosed) {
        _pendingStream.add(_store.pendingAppointments);
      }
    }
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _store.removeListener(_onStoreChanged);
    _pendingStream.close();
    _heroBannerController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  String get _greetingText {
    final int hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  // Switches the bottom-nav tab (DentistMainScreen listens to the store).
  void _openTab(int tabIndex) {
    HapticFeedback.selectionClick();
    _store.setTabIndex(tabIndex);
  }

  Future<void> _refreshDashboard() async {
    HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    _pendingStream.add(_store.pendingAppointments);
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Real-time appointments synced.',
          style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 12),
        ),
        backgroundColor: _goldDeep,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgApp,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: _goldDeep,
          backgroundColor: _cardWhite,
          onRefresh: _refreshDashboard,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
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
                    padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildHeroBannerSection(),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _buildMobileStatsRow(),
                        ),
                        const SizedBox(height: 18),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              _buildSectionHeader(
                                title: 'Confirmed Appointments',
                                actionText: 'Patient Records',
                                onActionTap: () => _openTab(1),
                              ),
                              const SizedBox(height: 10),
                              if (_store.todaysAppointments.isEmpty)
                                _buildEmptyBox(
                                  icon: Icons.calendar_today_rounded,
                                  title: 'No confirmed appointments yet.',
                                  subtitle:
                                      'Bookings appear here after the clinic staff confirms them.',
                                )
                              else
                                ..._store.todaysAppointments.map(
                                  (DentistAppointmentModel apt) =>
                                      _buildMobileAppointmentCard(apt),
                                ),
                              const SizedBox(height: 16),
                              _buildSectionHeader(
                                title: 'Awaiting Staff Confirmation',
                                actionText: 'Calendar',
                                onActionTap: () => _openTab(2),
                              ),
                              const SizedBox(height: 10),
                              _buildRealtimePendingMobileCard(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── HERO BANNER (same size & layout as the patient dashboard) ──
  Widget _buildHeroBannerSection() {
    return Column(
      children: <Widget>[
        SizedBox(
          height: 150,
          // pause auto-slide while the user is touching the banner
          child: Listener(
            onPointerDown: (_) => _stopBannerTimer(),
            onPointerUp: (_) => _startBannerTimer(),
            onPointerCancel: (_) => _startBannerTimer(),
            child: PageView.builder(
              controller: _heroBannerController,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (int idx) =>
                  setState(() => _currentBannerPage = idx % _bannerCount),
              itemBuilder: (BuildContext context, int idx) =>
                  _buildBannerCard(idx % _bannerCount),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List<Widget>.generate(_bannerCount, (int index) {
            final bool active = _currentBannerPage == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: active ? 26 : 8,
              height: 8,
              decoration: BoxDecoration(
                gradient: active ? _mobileGoldGradient : null,
                color: active ? null : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  DentistAppointmentModel? get _nextProcedure {
    for (final DentistAppointmentModel a in _store.todaysAppointments) {
      if (a.status != ArrivalStatus.completed &&
          a.status != ArrivalStatus.cancelled) {
        return a;
      }
    }
    return null;
  }

  Widget _buildBannerCard(int index) {
    String tag, title, sub, btnTxt;
    String imagePath = _store.dentistImagePath;
    int targetTab;

    if (index == 0) {
      tag = 'WELCOME';
      title = '$_greetingText\n${_store.doctorFirstName}!';
      sub =
          '${_store.todaysAppointments.length} confirmed • ${_store.pendingAppointments.length} awaiting staff';
      btnTxt = 'Manage Schedule';
      targetTab = 2;
    } else if (index == 1) {
      tag = 'PATIENTS';
      title = 'Patient\nRecords';
      sub = 'Review histories, update notes and contact details.';
      btnTxt = 'Open Records';
      imagePath = 'assets/smile2.png';
      targetTab = 1;
    } else {
      final DentistAppointmentModel? next = _nextProcedure;
      tag = 'UP NEXT';
      title = 'Your Next\nProcedure';
      sub = next == null
          ? 'No procedures queued yet.'
          : '${next.service} • ${next.patientName} at ${next.timeText}';
      btnTxt = 'View Calendar';
      imagePath = 'assets/smile3.png';
      targetTab = 2;
    }

    final double bw = MediaQuery.of(context).size.width - 40;
    final double photoW = bw * 0.34;
    final double textW = bw - 18 - 12 - photoW - 10;
    final double titleSize = (MediaQuery.of(context).size.width / 360 * 15)
        .clamp(13.5, 16.5);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        gradient: _mobileGoldGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _goldDeep.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -50,
            top: -50,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.10),
              ),
            ),
          ),
          Positioned(
            left: -40,
            bottom: -60,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ),
          // framed picture on the right
          Positioned(
            right: 12,
            top: 12,
            bottom: 12,
            width: photoW,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withOpacity(0.85),
                  width: 2.5,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15.5),
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.white24,
                    child: const Center(
                      child: Icon(
                        Icons.medical_services_rounded,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // text + button on the left
          Positioned(
            left: 18,
            top: 0,
            bottom: 0,
            width: textW,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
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
                    tag,
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    color: Colors.white,
                    fontSize: titleSize,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    color: Colors.white.withOpacity(0.88),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openTab(targetTab),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: _goldDeep.withOpacity(0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            btnTxt,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.dmSans(
                              color: _textDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 12,
                          color: _goldPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── STAT CARDS (compact) ──
  Widget _buildMobileStatsRow() {
    return Row(
      children: <Widget>[
        _buildMobileStatCard(
          count: '${_store.pendingAppointments.length}',
          label: 'Pending',
          icon: Icons.access_time_rounded,
          iconBg: const Color(0xFFFFF3E0),
          iconColor: const Color(0xFFE67E22),
          onTap: () => _openTab(2),
        ),
        const SizedBox(width: 8),
        _buildMobileStatCard(
          count: '${_store.upcomingCount}',
          label: 'Upcoming',
          icon: Icons.hourglass_bottom_rounded,
          iconBg: _inputCream,
          iconColor: _goldPrimary,
          onTap: () => _openTab(2),
        ),
        const SizedBox(width: 8),
        _buildMobileStatCard(
          count: '${_store.completedCount}',
          label: 'Completed',
          icon: Icons.check_circle_rounded,
          iconBg: const Color(0xFFE8F8F5),
          iconColor: const Color(0xFF1ABC9C),
          onTap: () => _openTab(1),
        ),
      ],
    );
  }

  Widget _buildMobileStatCard({
    required String count,
    required String label,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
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
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 14),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      count,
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
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String actionText,
    required VoidCallback onActionTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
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
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: _textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onActionTap,
          child: Text(
            actionText,
            style: GoogleFonts.dmSans(
              color: _goldPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyBox({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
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
            child: Icon(icon, color: _goldPrimary, size: 19),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              color: _textDark,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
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

  // ── APPOINTMENT CARD (compact) ──
  Widget _buildMobileAppointmentCard(DentistAppointmentModel apt) {
    final bool done = apt.status == ArrivalStatus.completed;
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  _store.cycleArrivalStatus(apt);
                },
                child: _buildMobileStatusPill(apt.status),
              ),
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
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _inputCream,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.medical_services_rounded,
                  color: _goldPrimary,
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
                    const SizedBox(height: 2),
                    GestureDetector(
                      onTap: () => _openTab(1),
                      child: Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              'Patient: ${apt.patientName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.dmSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: _textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(
                            Icons.open_in_new_rounded,
                            size: 11,
                            color: _goldPrimary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => apt.isExpanded = !apt.isExpanded);
                },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    apt.isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _textMuted,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              const Icon(
                Icons.calendar_today_outlined,
                color: _goldPrimary,
                size: 13,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${apt.dateText} • ${apt.timeText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSans(
                    color: _textDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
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
                  fontWeight: FontWeight.w700,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: apt.isExpanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Column(
              children: <Widget>[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _inputCream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _buildMetaField('Patient', apt.patientName),
                          ),
                          Expanded(
                            child: _buildMetaField('Service', apt.service),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _buildMetaField(
                              'Confirmation',
                              apt.confirmationCode,
                              isGold: true,
                            ),
                          ),
                          Expanded(
                            child: _buildMetaField(
                              'Est. Price',
                              '₱${apt.estimatedPrice}',
                              isGold: true,
                            ),
                          ),
                        ],
                      ),
                      if (apt.clinicalNote.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          'Clinical Note',
                          style: GoogleFonts.dmSans(
                            color: _textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          apt.clinicalNote,
                          style: GoogleFonts.dmSans(
                            color: _textDark,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            secondChild: const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: GestureDetector(
                  onTap: () =>
                      showDentistClinicalNoteModal(context, _store, apt),
                  child: Container(
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(
                        color: _goldMid.withOpacity(0.55),
                        width: 1.2,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        apt.clinicalNote.isEmpty ? 'Note' : 'Edit Note',
                        style: GoogleFonts.dmSans(
                          color: _goldPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: done
                      ? null
                      : () {
                          HapticFeedback.mediumImpact();
                          _store.toggleSession(apt);
                        },
                  child: Container(
                    height: 38,
                    decoration: BoxDecoration(
                      gradient: done ? null : _mobileGoldGradient,
                      color: done ? Colors.grey.shade300 : null,
                      borderRadius: BorderRadius.circular(19),
                    ),
                    child: Center(
                      child: Text(
                        done
                            ? 'Procedure Completed'
                            : apt.isSessionActive
                            ? 'Complete Procedure'
                            : 'Start Procedure',
                        style: GoogleFonts.dmSans(
                          color: done ? _textMuted : Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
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
    );
  }

  Widget _buildMobileStatusPill(ArrivalStatus status) {
    String label = 'Not yet arrived';
    Color bg = const Color(0xFFFFF5EB);
    Color border = const Color(0xFFF5B041);
    Color text = const Color(0xFFD35400);

    switch (status) {
      case ArrivalStatus.notYetArrived:
        break;
      case ArrivalStatus.arrived:
        label = 'Arrived';
        bg = const Color(0xFFE8F8F5);
        border = const Color(0xFF48C9B0);
        text = const Color(0xFF117864);
        break;
      case ArrivalStatus.inSession:
        label = 'In Session';
        bg = _inputCream;
        border = _goldMid;
        text = _goldPrimary;
        break;
      case ArrivalStatus.completed:
        label = 'Completed';
        bg = const Color(0xFFEAF2F8);
        border = const Color(0xFF5DADE2);
        text = const Color(0xFF1B4F72);
        break;
      case ArrivalStatus.cancelled:
        label = 'Cancelled';
        bg = const Color(0xFFFDEDEC);
        border = Colors.redAccent;
        text = Colors.redAccent;
        break;
    }

    if (DentistPalette.dark) {
      bg = border.withOpacity(0.16);
      text = border;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border.withOpacity(0.6)),
      ),
      child: Text(
        label,
        style: GoogleFonts.dmSans(
          color: text,
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildMetaField(String label, String value, {bool isGold = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(
            color: isGold ? _goldPrimary : _textDark,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildRealtimePendingMobileCard() {
    return StreamBuilder<List<DentistAppointmentModel>>(
      stream: _pendingStream.stream,
      initialData: _store.pendingAppointments,
      builder:
          (
            BuildContext context,
            AsyncSnapshot<List<DentistAppointmentModel>> snapshot,
          ) {
            final List<DentistAppointmentModel> pendingList =
                snapshot.data ?? <DentistAppointmentModel>[];

            if (pendingList.isEmpty) {
              return _buildEmptyBox(
                icon: Icons.event_available_rounded,
                title: 'Nothing waiting for staff.',
                subtitle:
                    'New bookings wait for the clinic staff to accept them.',
              );
            }

            return Column(
              children: pendingList.map((DentistAppointmentModel apt) {
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _inputCream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _goldMid.withOpacity(0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              apt.patientName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.dmSans(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: _textDark,
                              ),
                            ),
                          ),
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
                      const SizedBox(height: 4),
                      Text(
                        '${apt.service} • ${apt.dateText} at ${apt.timeText}',
                        style: GoogleFonts.dmSans(
                          color: _textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: DentistPalette.dark
                              ? const Color(0xFFD35400).withOpacity(0.18)
                              : const Color(0xFFFFF5EB),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.hourglass_top_rounded,
                              size: 12,
                              color: Color(0xFFD35400),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Waiting for clinic staff to confirm',
                                style: GoogleFonts.dmSans(
                                  color: const Color(0xFFD35400),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
    );
  }
}

// ignore_for_file: deprecated_member_use, strict_top_level_inference, use_super_parameters

import 'dart:async';
import 'package:dentalclinicsystem/screen/dashboard/appointment_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../auth/login_screen.dart';
import 'dentist_calendar_screen.dart';
import 'dentist_patients_screen.dart';
import 'dentist_profile_screen.dart';
import '../services/appointment_service.dart';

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

    _syncFromAppointmentService();
    notifyListeners();
  }

  // ── SYNC PATIENT BOOKINGS TO THE CORRECT DENTIST ──
  void _syncFromAppointmentService() {
    final incomingAppointments = AppointmentService.instance.getForDentist(
      currentDentistId,
    );
    bool changed = false;

    for (var appt in incomingAppointments) {
      if (appt['status'] == 'pending') {
        if (!pendingAppointments.any((a) => a.confirmationCode == appt['id'])) {
          String dateStr = 'TBD';
          int dayOfMonth = 1;
          if (appt['date'] is DateTime) {
            final dt = appt['date'] as DateTime;
            dateStr = DateFormat('MMM d, yyyy').format(dt);
            dayOfMonth = dt.day;
          }

          final priceStr = appt['price']?.toString() ?? '0';
          final priceInt =
              int.tryParse(priceStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

          pendingAppointments.add(
            DentistAppointmentModel(
              id: appt['id'],
              confirmationCode: appt['id'],
              patientName: appt['patientName'] ?? 'Unknown Patient',
              patientPhone: appt['patientContact'] ?? '—',
              patientAge: appt['patientAge'] ?? '—',
              service: appt['service'] ?? 'Service',
              dateText: dateStr,
              dayOfMonth: dayOfMonth,
              timeText: appt['time'] ?? '—',
              durationText: appt['duration'] ?? '45 mins',
              estimatedPrice: priceInt,
              status: ArrivalStatus.notYetArrived,
            ),
          );
          changed = true;
        }
      }
    }

    if (changed) {
      addNotification(
        'New Booking Request',
        'A new appointment is waiting for your approval.',
      );
      notifyListeners();
    }
  }

  // ── APPROVE & DECLINE ACTIONS ──
  void approveAppointment(DentistAppointmentModel apt) {
    AppointmentService.instance.updateStatus(apt.id, 'approved');
    pendingAppointments.removeWhere((a) => a.id == apt.id);
    todaysAppointments.add(apt);
    addNotification(
      'Appointment Approved',
      'Approved ${apt.service} for ${apt.patientName}.',
    );
    notifyListeners();
  }

  void declineAppointment(DentistAppointmentModel apt) {
    AppointmentService.instance.updateStatus(apt.id, 'declined');
    pendingAppointments.removeWhere((a) => a.id == apt.id);
    addNotification(
      'Appointment Declined',
      'Declined ${apt.service} for ${apt.patientName}.',
    );
    notifyListeners();
  }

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
      apt.isSessionActive = true;
      apt.status = ArrivalStatus.inSession;
      addNotification(
        'Session Started',
        'Started ${apt.service} for ${apt.patientName} (${apt.confirmationCode}).',
      );

      _activeSessionTimer?.cancel();
      _activeSessionTimer = Timer.periodic(const Duration(seconds: 1), (
        Timer _,
      ) {
        apt.sessionSeconds++;
        notifyListeners();
      });
    } else {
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

class DentistSharedHeader extends StatelessWidget {
  final DentistClinicDataStore store;
  const DentistSharedHeader({super.key, required this.store});

  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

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
            child: ClipOval(
              child: Image.asset(
                store.dentistImagePath,
                width: 46,
                height: 46,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Text(
                    store.doctorInitials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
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
                style: const TextStyle(
                  color: _textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                store.doctorFirstName,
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
        _buildActionBtn(
          icon: Icons.notifications_none_rounded,
          badgeCount: store.unreadNotificationCount,
          onTap: () => showDentistNotificationsSheet(context, store),
        ),
      ],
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
}

void showDentistNotificationsSheet(
  BuildContext context,
  DentistClinicDataStore store,
) {
  HapticFeedback.lightImpact();
  const Color cardWhite = Color(0xFFFFFFFF);
  const Color inputCream = Color(0xFFF1FAF8);
  const Color goldDeep = Color(0xFF00897B);
  const Color goldMid = Color(0xFF26C6DA);
  const Color goldPrimary = Color(0xFF00A99D);
  const Color textDark = Color(0xFF0F2E2C);
  const Color textMuted = Color(0xFF5E8A86);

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
                          const Text(
                            'Notifications',
                            style: TextStyle(
                              fontSize: 19,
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
                              fontSize: 12.5,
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
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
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
                              fontSize: 14,
                              color: textDark,
                            ),
                          ),
                          subtitle: Text(
                            item.message,
                            style: const TextStyle(
                              fontSize: 12,
                              color: textMuted,
                            ),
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
  const Color cardWhite = Color(0xFFFFFFFF);
  const Color inputCream = Color(0xFFF1FAF8);
  const Color goldMid = Color(0xFF26C6DA);
  const Color goldPrimary = Color(0xFF00A99D);
  const Color textDark = Color(0xFF0F2E2C);
  const Color textMuted = Color(0xFF5E8A86);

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
                  style: const TextStyle(
                    fontSize: 18,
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
              title: const Text(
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
              title: const Text(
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
              title: const Text(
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
              title: const Text(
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
              subtitle: const Text(
                'Return to Smile Art Login',
                style: TextStyle(fontSize: 11.5, color: textMuted),
              ),
              onTap: () {
                Navigator.pop(sheetContext);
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
  const Color cardWhite = Color(0xFFFFFFFF);
  const Color inputCream = Color(0xFFF1FAF8);
  const Color goldDeep = Color(0xFF00897B);
  const Color goldMid = Color(0xFF26C6DA);
  const Color goldShine = Color(0xFF9DF2D6);
  const Color goldPrimary = Color(0xFF00A99D);
  const Color textDark = Color(0xFF0F2E2C);
  const Color textMuted = Color(0xFF5E8A86);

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
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded, color: textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${apt.service} • ${apt.confirmationCode}',
                style: const TextStyle(
                  color: textMuted,
                  fontSize: 12,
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
                  style: const TextStyle(
                    color: textDark,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: const InputDecoration(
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

  final StreamController<List<DentistAppointmentModel>> _pendingStream =
      StreamController<List<DentistAppointmentModel>>.broadcast();

  final DentistClinicDataStore _store = DentistClinicDataStore.instance;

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
    colors: <Color>[_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: <double>[0.0, 0.35, 0.65, 1.0],
  );

  @override
  void initState() {
    super.initState();
    _heroBannerController = PageController();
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

  void _openTabOrNavigate(int tabIndex, Widget fallbackScreen) {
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
        content: const Text(
          'Real-time appointments synced.',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        backgroundColor: _goldDeep,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgApp,
      body: SafeArea(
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
                  pinned: true,
                  elevation: 0,
                  toolbarHeight: 76,
                  automaticallyImplyLeading: false,
                  titleSpacing: 20,
                  title: DentistSharedHeader(store: _store),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _buildHeroBannerSection(),
                        const SizedBox(height: 22),
                        _buildMobileStatsRow(),
                        const SizedBox(height: 26),
                        _buildSectionHeader(
                          title: "Today's Appointments",
                          actionText: 'Patient Records',
                          onActionTap: () => _openTabOrNavigate(
                            1,
                            const DentistPatientsScreen(),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ── UPDATED: STYLED EMPTY BOX ──
                        if (_store.todaysAppointments.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: _cardWhite,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: _goldMid.withOpacity(0.32),
                                width: 1.2,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: _goldDeep.withOpacity(0.05),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              children: <Widget>[
                                Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: _inputCream,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _goldMid.withOpacity(0.28),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.calendar_today_rounded,
                                    color: _goldPrimary,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No appointments scheduled.',
                                  style: TextStyle(
                                    color: _textDark,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Your schedule for today is clear.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _textMuted,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ..._store.todaysAppointments.map(
                            (DentistAppointmentModel apt) =>
                                _buildMobileAppointmentCard(apt),
                          ),
                        const SizedBox(height: 26),
                        _buildSectionHeader(
                          title: 'Pending Requests',
                          actionText: 'Calendar',
                          onActionTap: () => _openTabOrNavigate(
                            2,
                            const DentistCalendarScreen(),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildRealtimePendingMobileCard(),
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

  Widget _buildHeroBannerSection() {
    return Column(
      children: <Widget>[
        SizedBox(
          height: 196,
          child: PageView(
            controller: _heroBannerController,
            onPageChanged: (int idx) =>
                setState(() => _currentBannerPage = idx),
            children: <Widget>[
              _buildPrimaryHeroSlide(),
              _buildSecondaryHeroSlide(),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List<Widget>.generate(2, (int index) {
            final bool isSelected = _currentBannerPage == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: isSelected ? 24 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: isSelected ? _goldPrimary : _goldMid.withOpacity(0.35),
                borderRadius: BorderRadius.circular(10),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildPrimaryHeroSlide() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: _mobileGoldGradient,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: _goldDeep.withOpacity(0.28),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: <Widget>[
          Positioned(
            right: -25,
            bottom: -25,
            child: Container(
              width: 165,
              height: 165,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.12),
              ),
            ),
          ),

          // ── PATIENT DASHBOARD IMAGE STYLE ──
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: MediaQuery.of(context).size.width * 0.45,
            child: ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(30),
              ),
              child: Image.asset(
                _store.dentistImagePath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.white.withOpacity(0.2),
                  child: const Center(
                    child: Icon(
                      Icons.medical_services_rounded,
                      color: Colors.white54,
                      size: 40,
                    ),
                  ),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 160, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  '$_greetingText\n${_store.doctorFirstName} !',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Welcome back, ${_store.doctorFullName}.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.92),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () =>
                      _openTabOrNavigate(2, const DentistCalendarScreen()),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: _cardWhite,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Text(
                      'Manage Schedule',
                      style: TextStyle(
                        color: _textDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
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

  Widget _buildSecondaryHeroSlide() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: _mobileGoldGradient,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.22),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'REAL-TIME CLINIC SYNC',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "Today's Appointments: ${_store.todaysAppointments.length}",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Pending Requests: ${_store.pendingAppointments.length}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => _openTabOrNavigate(1, const DentistPatientsScreen()),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: _cardWhite,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Text(
                'Open Patient Records',
                style: TextStyle(
                  color: _textDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileStatsRow() {
    return Row(
      children: <Widget>[
        _buildMobileStatCard(
          count: '${_store.pendingAppointments.length}',
          label: 'Pending',
          icon: Icons.access_time_rounded,
          iconBg: const Color(0xFFFFF3E0),
          iconColor: const Color(0xFFE67E22),
          onTap: () => _openTabOrNavigate(2, const DentistCalendarScreen()),
        ),
        const SizedBox(width: 12),
        _buildMobileStatCard(
          count: '${_store.upcomingCount}',
          label: 'Upcoming',
          icon: Icons.hourglass_bottom_rounded,
          iconBg: _inputCream,
          iconColor: _goldPrimary,
          onTap: () => _openTabOrNavigate(2, const DentistCalendarScreen()),
        ),
        const SizedBox(width: 12),
        _buildMobileStatCard(
          count: '${_store.completedCount}',
          label: 'Completed',
          icon: Icons.check_circle_rounded,
          iconBg: const Color(0xFFE8F8F5),
          iconColor: const Color(0xFF1ABC9C),
          onTap: () => _openTabOrNavigate(1, const DentistPatientsScreen()),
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
          decoration: BoxDecoration(
            color: _cardWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _goldMid.withOpacity(0.28), width: 1.2),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: _goldDeep.withOpacity(0.05),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(height: 10),
              Text(
                count,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _textMuted,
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
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _textDark,
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: onActionTap,
          child: Text(
            actionText,
            style: const TextStyle(
              color: _goldPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileAppointmentCard(DentistAppointmentModel apt) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _goldMid.withOpacity(0.32), width: 1.2),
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
            children: <Widget>[
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: _inputCream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _goldMid.withOpacity(0.25)),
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
                  children: <Widget>[
                    Text(
                      apt.service,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () =>
                          _openTabOrNavigate(1, const DentistPatientsScreen()),
                      child: Row(
                        children: <Widget>[
                          Text(
                            'Patient: ${apt.patientName}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _textMuted,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.open_in_new_rounded,
                            size: 13,
                            color: _goldPrimary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => apt.isExpanded = !apt.isExpanded);
                },
                icon: Icon(
                  apt.isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: _textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: _goldMid.withOpacity(0.2)),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _inputCream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_today_outlined,
                  color: _goldPrimary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Date & Time',
                      style: TextStyle(
                        color: _textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${apt.dateText} • ${apt.timeText}',
                      style: const TextStyle(
                        color: _textDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _inputCream,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _goldMid.withOpacity(0.25)),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.timer_outlined,
                      size: 14,
                      color: _textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      apt.isSessionActive
                          ? _store.formatTimer(apt.sessionSeconds)
                          : apt.durationText,
                      style: TextStyle(
                        color: apt.isSessionActive
                            ? Colors.redAccent
                            : _textMuted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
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
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _inputCream,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _goldMid.withOpacity(0.25)),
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
                      const SizedBox(height: 10),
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
                        const SizedBox(height: 10),
                        Divider(height: 1, color: _goldMid.withOpacity(0.2)),
                        const SizedBox(height: 8),
                        const Text(
                          'Clinical Note',
                          style: TextStyle(
                            color: _textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          apt.clinicalNote,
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
              ],
            ),
            secondChild: const SizedBox.shrink(),
          ),
          const SizedBox(height: 18),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _goldPrimary,
                    side: BorderSide(
                      color: _goldMid.withOpacity(0.55),
                      width: 1.2,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () =>
                      showDentistClinicalNoteModal(context, _store, apt),
                  child: Text(
                    apt.clinicalNote.isEmpty ? 'Note' : 'Edit Note',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    _store.toggleSession(apt);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: apt.status == ArrivalStatus.completed
                          ? null
                          : _mobileGoldGradient,
                      color: apt.status == ArrivalStatus.completed
                          ? Colors.grey.shade300
                          : null,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: _goldDeep.withOpacity(0.22),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        apt.status == ArrivalStatus.completed
                            ? 'Session Completed'
                            : apt.isSessionActive
                            ? 'Complete Session'
                            : 'Start Session',
                        style: TextStyle(
                          color: apt.status == ArrivalStatus.completed
                              ? _textMuted
                              : Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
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
        label = 'Not yet arrived';
        bg = const Color(0xFFFFF5EB);
        border = const Color(0xFFF5B041);
        text = const Color(0xFFD35400);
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border.withOpacity(0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: text,
          fontWeight: FontWeight.w800,
          fontSize: 12,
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
          style: const TextStyle(
            color: _textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: isGold ? _goldPrimary : _textDark,
            fontSize: 13,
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

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _cardWhite,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _goldMid.withOpacity(0.32),
                  width: 1.2,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: _goldDeep.withOpacity(0.05),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: pendingList.isEmpty
                  ? Column(
                      children: <Widget>[
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: _inputCream,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _goldMid.withOpacity(0.28),
                            ),
                          ),
                          child: const Icon(
                            Icons.event_available_rounded,
                            color: _goldPrimary,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No pending appointments.',
                          style: TextStyle(
                            color: _textDark,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'New patient bookings will appear here in real time.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _textMuted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: pendingList.map((DentistAppointmentModel apt) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _inputCream,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: _goldMid.withOpacity(0.5),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    apt.patientName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      color: _textDark,
                                    ),
                                  ),
                                  Text(
                                    '₱${apt.estimatedPrice}',
                                    style: const TextStyle(
                                      color: _goldPrimary,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${apt.service} • ${apt.dateText} at ${apt.timeText}',
                                style: const TextStyle(
                                  color: _textMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          _store.declineAppointment(apt),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.redAccent,
                                        side: const BorderSide(
                                          color: Colors.redAccent,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      child: const Text('Decline'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: FilledButton(
                                      onPressed: () =>
                                          _store.approveAppointment(apt),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _goldPrimary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      child: const Text('Approve'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            );
          },
    );
  }
}

import 'package:flutter/foundation.dart';

import 'notification_service.dart';
import 'payment_api.dart';

/// One in-app notification shown in the patient's bell panel.
class AppNotification {
  AppNotification({
    required this.id,
    required this.patientKey,
    required this.type,
    required this.title,
    required this.body,
    required this.time,
    this.appointmentId,
    this.read = false,
  });

  final String id;
  final String patientKey;

  /// submitted | confirmed | declined | refunded | refund_failed | completed
  final String type;
  final String title;
  final String body;
  final DateTime time;
  final String? appointmentId;
  bool read;
}

class AppointmentService extends ChangeNotifier {
  AppointmentService._privateConstructor();
  static final AppointmentService instance =
      AppointmentService._privateConstructor();

  // ── Roles ────────────────────────────────────────────────────────────
  static const String roleStaff = 'staff';
  static const String roleDentist = 'dentist';

  final List<Map<String, dynamic>> _appointments = [];
  final List<AppNotification> _notifications = [];

  // ── Queries ──────────────────────────────────────────────────────────
  List<Map<String, dynamic>> getForDentist(String dentistId) =>
      _appointments.where((a) => a['dentistId'] == dentistId).toList();

  List<Map<String, dynamic>> getForPatient(String patientName) =>
      _appointments.where((a) => _patientKey(a) == patientName).toList();

  /// Staff see every booking in the clinic (newest first).
  List<Map<String, dynamic>> get all => _appointments.reversed.toList();

  List<Map<String, dynamic>> get pending =>
      all.where((a) => a['status'] == 'pending').toList();

  String _patientKey(Map<String, dynamic> a) =>
      (a['patientAccount'] ?? a['patientName'] ?? '').toString();

  Map<String, dynamic>? _find(String id) {
    final i = _appointments.indexWhere((a) => a['id'] == id);
    return i == -1 ? null : _appointments[i];
  }

  // ── Patient: submit booking ──────────────────────────────────────────
  void addAppointment(Map<String, dynamic> appointmentData) {
    appointmentData['id'] = DateTime.now().millisecondsSinceEpoch.toString();
    appointmentData['status'] = 'pending';
    _appointments.add(appointmentData);

    _notify(
      appointmentData,
      type: 'submitted',
      title: 'Booking received 📨',
      body:
          '${appointmentData['service'] ?? 'Your appointment'} is waiting for '
          'the clinic staff to confirm it.',
      push: false,
    );
    notifyListeners();
  }

  // ── Staff only: accept / decline ─────────────────────────────────────
  /// Only clinic STAFF may confirm a booking. Dentists get `false`.
  bool confirmBooking(
    String id, {
    required String byRole,
    String byName = 'Clinic staff',
  }) {
    if (byRole != roleStaff) return false;
    final a = _find(id);
    if (a == null || a['status'] != 'pending') return false;

    a['status'] = 'upcoming';
    a['handledBy'] = byName;
    _notify(
      a,
      type: 'confirmed',
      title: 'Appointment confirmed ✅',
      body:
          '${a['service'] ?? 'Your appointment'} on ${a['date'] ?? ''} '
          '${a['time'] ?? ''} was confirmed by $byName.',
    );
    notifyListeners();
    return true;
  }

  /// Only clinic STAFF may decline a booking. Triggers the automatic refund.
  bool declineBooking(
    String id, {
    required String byRole,
    String byName = 'Clinic staff',
    String reason = '',
  }) {
    if (byRole != roleStaff) return false;
    final a = _find(id);
    if (a == null || a['status'] != 'pending') return false;

    a['status'] = 'rejected';
    a['handledBy'] = byName;
    if (reason.isNotEmpty) a['declineReason'] = reason;
    final bool willRefund =
        a['checkoutId'] != null && a['paymentStatus'] == 'paid';
    _notify(
      a,
      type: 'declined',
      title: 'Booking declined',
      body:
          '${a['service'] ?? 'Your booking'} could not be accepted'
          '${reason.isEmpty ? '' : ': $reason'}.'
          '${willRefund ? ' Your down payment is being refunded.' : ''}',
    );
    if (willRefund) _refund(a);
    notifyListeners();
    return true;
  }

  /// Generic entry point. Accept/decline = staff only; completing a visit
  /// may be done by staff or the treating dentist.
  bool updateStatus(String id, String newStatus, {String byRole = ''}) {
    switch (newStatus) {
      case 'upcoming':
        return confirmBooking(id, byRole: byRole);
      case 'rejected':
        return declineBooking(id, byRole: byRole);
      case 'completed':
        if (byRole != roleStaff && byRole != roleDentist) return false;
        final a = _find(id);
        if (a == null || a['status'] != 'upcoming') return false;
        a['status'] = 'completed';
        _notify(
          a,
          type: 'completed',
          title: 'Visit completed 🦷',
          body:
              'Thank you for visiting Smile Art Dental Clinic. '
              'See your record in History.',
        );
        notifyListeners();
        return true;
    }
    return false;
  }

  // ── Refunds ──────────────────────────────────────────────────────────
  Future<void> _refund(Map<String, dynamic> appt) async {
    final String? checkoutId = appt['checkoutId'] as String?;
    if (checkoutId == null || appt['paymentStatus'] != 'paid') return;
    appt['paymentStatus'] = 'refunding';
    notifyListeners();
    try {
      final Map<String, dynamic> r = await PaymentApi.refund(checkoutId);
      appt['refundStatus'] = r['refundStatus'];
      appt['paymentStatus'] = 'refunded';
      _notify(
        appt,
        type: 'refunded',
        title: 'Refund sent 💸',
        body:
            'Your down payment for ${appt['service'] ?? 'the booking'} '
            'was refunded to your account.',
      );
    } catch (e) {
      appt['paymentStatus'] = 'refund_failed';
      appt['refundError'] = e.toString();
      _notify(
        appt,
        type: 'refund_failed',
        title: 'Refund needs attention ⚠️',
        body: 'The clinic will retry your refund. No action needed from you.',
      );
    }
    notifyListeners();
  }

  Future<void> retryRefund(String id) async {
    final a = _find(id);
    if (a == null) return;
    a['paymentStatus'] = 'paid';
    await _refund(a);
  }

  // ── Notifications ────────────────────────────────────────────────────
  void _notify(
    Map<String, dynamic> a, {
    required String type,
    required String title,
    required String body,
    bool push = true,
  }) {
    _notifications.add(
      AppNotification(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        patientKey: _patientKey(a),
        type: type,
        title: title,
        body: body,
        time: DateTime.now(),
        appointmentId: a['id']?.toString(),
      ),
    );
    if (push) {
      // Phone notification (mobile only; silently ignored on web / on error).
      NotificationService.showNow(title: title, body: body);
    }
  }

  /// Newest first.
  List<AppNotification> notificationsFor(String patientKey) => _notifications
      .where((n) => n.patientKey == patientKey)
      .toList()
      .reversed
      .toList();

  int unreadCount(String patientKey) =>
      _notifications.where((n) => n.patientKey == patientKey && !n.read).length;

  void markAllRead(String patientKey) {
    bool changed = false;
    for (final n in _notifications) {
      if (n.patientKey == patientKey && !n.read) {
        n.read = true;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void clearNotifications(String patientKey) {
    _notifications.removeWhere((n) => n.patientKey == patientKey);
    notifyListeners();
  }

  void startProcedure(String id, {required String byRole}) {}

  void completeProcedure(String id, {required String byRole}) {}

  void startDentistSync(String id) {}

  void stopSync() {}
}

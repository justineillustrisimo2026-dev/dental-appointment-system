// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'app_theme.dart';
import 'notification_service.dart';
import 'ui_helpers.dart';

/// Appointment alarms.
///
/// 1. A REAL notification is scheduled with the phone's operating system, so
///    it rings even if the app is closed or the phone is locked
///    (see notification_service.dart).
/// 2. If the app happens to be open when the alarm time comes, the full-screen
///    ringing dialog below is shown instead (and the system notification is
///    removed so the patient is not alerted twice).
class AppointmentAlarmCenter {
  static final Map<String, Timer> _timers = <String, Timer>{};
  static Timer? _loop;
  static Timer? _loopStop;

  static const Duration snoozeDuration = Duration(minutes: 5);

  /// Stop everything (for example when the patient logs out).
  static void cancelAll() {
    for (final Timer t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    _stopRinging();
    NotificationService.cancelAll();
  }

  /// Cancel one appointment's alarm (call this when it is cancelled or declined).
  static void cancel(String appointmentKey) {
    _timers.remove(appointmentKey)?.cancel();
    NotificationService.cancel(appointmentKey);
  }

  /// Schedule the reminder [leadMinutes] before the appointment.
  /// Returns the time the alarm will ring, or null if nothing was scheduled.
  static Future<DateTime?> scheduleAlarm({
    required BuildContext context,
    required String appointmentKey,
    required String serviceName,
    required String dentistName,
    required DateTime appointmentDateTime,
    required String displayTime,
    required int leadMinutes,
    required bool isDarkMode,
  }) async {
    final DateTime now = DateTime.now();

    DateTime ringAt = appointmentDateTime.subtract(
      Duration(minutes: leadMinutes),
    );
    // Chosen lead time has already passed (e.g. booked for later today):
    // fall back to 10 minutes before the appointment.
    if (!ringAt.isAfter(now)) {
      ringAt = appointmentDateTime.subtract(const Duration(minutes: 10));
    }
    if (!ringAt.isAfter(now)) return null; // too late to remind

    await _schedule(
      context: context,
      key: appointmentKey,
      service: serviceName,
      dentist: dentistName,
      appointmentDateTime: appointmentDateTime,
      displayTime: displayTime,
      ringAt: ringAt,
      dk: isDarkMode,
    );
    return ringAt;
  }

  static Future<void> _schedule({
    required BuildContext context,
    required String key,
    required String service,
    required String dentist,
    required DateTime appointmentDateTime,
    required String displayTime,
    required DateTime ringAt,
    required bool dk,
  }) async {
    _timers[key]?.cancel();

    // 1) real alarm from the operating system (works with the app closed)
    await NotificationService.schedule(
      key: key,
      title: 'Appointment reminder',
      body:
          '$service with $dentist • '
          '${DateFormat('EEE, MMM d').format(appointmentDateTime)} at '
          '$displayTime. Please arrive 10 minutes early.',
      when: ringAt,
    );

    // 2) in-app alarm while the app is open (also the only alarm on web)
    _timers[key] = Timer(ringAt.difference(DateTime.now()), () {
      if (!context.mounted) return; // app/screen gone: the system alarm rings
      NotificationService.cancel(key); // avoid a double alert
      _ring(
        context,
        key,
        service,
        dentist,
        appointmentDateTime,
        displayTime,
        dk,
      );
    });
  }

  static void _stopRinging() {
    _loop?.cancel();
    _loopStop?.cancel();
    _loop = null;
    _loopStop = null;
  }

  static void _ring(
    BuildContext context,
    String key,
    String service,
    String dentist,
    DateTime dt,
    String displayTime,
    bool dk,
  ) {
    void buzz() {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    }

    _stopRinging();
    buzz();
    _loop = Timer.periodic(const Duration(milliseconds: 900), (_) => buzz());
    // like a real alarm, stop making noise after one minute
    _loopStop = Timer(const Duration(minutes: 1), _stopRinging);

    final Color ink = AppTheme.txt(dk),
        muted = AppTheme.txtMuted(dk),
        bdr = AppTheme.bdr(dk);
    final Color inner = AppTheme.innerSurface(dk);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dc) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: boxDec(
            c: AppTheme.cardBg(dk),
            r: 28,
            b: kGold,
            bw: 2,
            s: <BoxShadow>[
              BoxShadow(
                color: kGold.withOpacity(0.35),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 76,
                height: 76,
                decoration: boxDec(
                  g: AppTheme.goldGradient,
                  shape: BoxShape.circle,
                  s: <BoxShadow>[
                    BoxShadow(
                      color: kGold.withOpacity(0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.alarm_on_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: boxDec(c: kGold.withOpacity(0.12), r: 20),
                child: Text(
                  "APPOINTMENT REMINDER",
                  style: tStyle(10.5, 9, c: kGold, ls: 1.1),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                service,
                textAlign: TextAlign.center,
                style: tStyle(21, 9, c: ink),
              ),
              const SizedBox(height: 4),
              Text(
                dentist,
                textAlign: TextAlign.center,
                style: tStyle(14, 7, c: muted),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: boxDec(c: inner, b: bdr),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(
                      Icons.event_available_rounded,
                      color: kGold,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        "${DateFormat('EEE, MMM d, yyyy').format(dt)} • $displayTime",
                        style: tStyle(13, 8, c: ink),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Please arrive 10 minutes early for your dental appointment.",
                textAlign: TextAlign.center,
                style: tStyle(12, 5, c: muted),
              ),
              const SizedBox(height: 22),
              Row(
                children: <Widget>[
                  Expanded(
                    child: goldBtn(
                      "Snooze 5 min",
                      () {
                        _stopRinging();
                        Navigator.pop(dc);
                        // only snooze if the appointment is still ahead
                        final DateTime again = DateTime.now().add(
                          snoozeDuration,
                        );
                        if (again.isBefore(dt)) {
                          _schedule(
                            context: context,
                            key: key,
                            service: service,
                            dentist: dentist,
                            appointmentDateTime: dt,
                            displayTime: displayTime,
                            ringAt: again,
                            dk: dk,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Reminder snoozed for 5 minutes.",
                                style: tStyle(14, 7),
                              ),
                              backgroundColor: kGold,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                      filled: false,
                      fill: inner,
                      fg: ink,
                      border: bdr,
                      h: 48,
                      r: 14,
                      fs: 13.5,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: goldBtn(
                      "I'm Ready",
                      () {
                        _stopRinging();
                        Navigator.pop(dc);
                      },
                      h: 48,
                      r: 14,
                      fs: 13.5,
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
}

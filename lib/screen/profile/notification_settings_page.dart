// ignore_for_file: deprecated_member_use

import 'package:dentalclinicsystem/screen/dashboard/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_settings.dart';
import 'notification_service.dart';
import 'profile_ui.dart';

/// Notification Settings page (sits inside the profile tab so the
/// dashboard header + bottom navigation stay visible).
class NotificationSettingsPage extends StatelessWidget {
  final bool isDark;
  final VoidCallback onBack;
  const NotificationSettingsPage({
    super.key,
    required this.isDark,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final PTheme th = PTheme(isDark);
    final AppSettings st = AppSettings.instance;
    String t(String k) => st.t(k);

    Widget tile(
      IconData icon,
      String title,
      String sub,
      bool value,
      ValueChanged<bool> onChanged, {
      bool enabled = true,
    }) => Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            pIconTile(th, icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.dmSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: th.ink,
                    ),
                  ),
                  Text(
                    sub,
                    style: GoogleFonts.dmSans(fontSize: 11, color: th.muted),
                  ),
                ],
              ),
            ),
            Switch(
              value: value,
              activeColor: Colors.white,
              activeTrackColor: PTheme.primary,
              inactiveTrackColor: isDark
                  ? Colors.grey.shade800
                  : Colors.grey.shade300,
              onChanged: enabled
                  ? (v) {
                      HapticFeedback.selectionClick();
                      onChanged(v);
                    }
                  : null,
            ),
          ],
        ),
      ),
    );

    return ListenableBuilder(
      listenable: st,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SubPageHeader(
            theme: th,
            title: t('notifSettings'),
            subtitle: t('notifSub'),
            onBack: onBack,
          ),
          const SizedBox(height: 18),
          PCard(
            theme: th,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                tile(
                  Icons.notifications_active_rounded,
                  t('pushNotifications'),
                  t('pushSub'),
                  st.pushEnabled,
                  (v) async {
                    st.setPush(v);
                    if (v) await NotificationService.requestPermissions();
                  },
                ),
                Divider(height: 1, color: th.bdr, indent: 66),
                tile(
                  Icons.event_available_rounded,
                  t('bookingUpdates'),
                  t('bookingUpdatesSub'),
                  st.bookingUpdates,
                  st.setBookingUpdates,
                  enabled: st.pushEnabled,
                ),
                Divider(height: 1, color: th.bdr, indent: 66),
                tile(
                  Icons.alarm_rounded,
                  t('reminders'),
                  t('remindersSub'),
                  st.reminders,
                  st.setReminders,
                  enabled: st.pushEnabled,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () async {
              if (!st.allowBookingPush) {
                pSnack(context, t('enablePushFirst'));
                return;
              }
              await NotificationService.requestPermissions();
              await NotificationService.showNow(
                title: t('testTitle'),
                body: t('testBody'),
              );
              if (context.mounted) pSnack(context, t('testSent'), ok: true);
            },
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: th.cardBg,
                borderRadius: BorderRadius.circular(23),
                border: Border.all(color: th.bdr),
                boxShadow: th.shadow,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.send_rounded,
                    size: 16,
                    color: PTheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t('sendTest'),
                    style: GoogleFonts.dmSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: th.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

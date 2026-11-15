// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/login_screen.dart';
import 'dentist_dashboard_screen.dart';
import 'dentist_patients_screen.dart';
import 'dentist_calendar_screen.dart';

class DentistProfileScreen extends StatefulWidget {
  const DentistProfileScreen({super.key});

  @override
  State<DentistProfileScreen> createState() => _DentistProfileScreenState();
}

class _DentistProfileScreenState extends State<DentistProfileScreen> {
  final DentistClinicDataStore _store = DentistClinicDataStore.instance;

  // ── LOGIN PAGE TEAL/MINT PALETTE ──
  static const Color _bgApp = Color(0xFFF5FBFA);
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFF1FAF8);
  static const Color _goldDeep = Color(0xFF00897B); // Deep Teal
  static const Color _goldMid = Color(0xFF26C6DA); // Cyan
  static const Color _goldShine = Color(0xFF9DF2D6); // Mint
  static const Color _goldPrimary = Color(0xFF00A99D); // Teal
  static const Color _textDark = Color(0xFF0F2E2C);
  static const Color _textMuted = Color(0xFF5E8A86);

  LinearGradient get _mobileGoldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  // ── DYNAMIC GETTERS READING FROM STORE ──
  String get _doctorInitials {
    final clean = _store.doctorFullName.replaceAll('Dr.', '').trim();
    if (clean.isEmpty) return 'DC';
    final parts = clean.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return 'D${parts[0][0]}'.toUpperCase();
    }
    return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
  }

  String get _doctorFirstName {
    final clean = _store.doctorFullName.replaceAll('Dr.', '').trim();
    final parts = clean.split(' ').where((p) => p.isNotEmpty).toList();
    return parts.isNotEmpty ? 'Dr. ${parts.first}' : _store.doctorFullName;
  }

  String get _doctorLastName {
    final clean = _store.doctorFullName.replaceAll('Dr.', '').trim();
    final parts = clean.split(' ').where((p) => p.isNotEmpty).toList();
    return parts.length > 1 ? parts.sublist(1).join(' ') : 'Cabahug';
  }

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
                children: [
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
                            const Text(
                              'Notifications',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: _textDark,
                              ),
                            ),
                            if (_store.unreadNotificationCount > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _goldDeep,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_store.unreadNotificationCount}',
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
                        children: [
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
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: _goldMid.withOpacity(0.15),
                        ),
                        itemBuilder: (context, index) {
                          final item = _store.notifications[index];
                          return ListTile(
                            onTap: () {
                              item.isRead = true;
                              _store.notifyChange();
                              setModalState(() {});
                            },
                            tileColor: item.isRead
                                ? Colors.transparent
                                : _inputCream,
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: _inputCream,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _goldMid.withOpacity(0.3),
                                ),
                              ),
                              child: const Icon(
                                Icons.notifications_active_outlined,
                                color: _goldPrimary,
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

  void _openEditProfileDialog() {
    HapticFeedback.lightImpact();
    final nameCtrl = TextEditingController(text: _store.doctorFullName);
    final roleCtrl = TextEditingController(text: _store.doctorSpecialty);
    int tempPreset = _store.selectedAvatarPreset;

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 22),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFE0F7FA), Color(0xFFFFFFFF)],
                    stops: [0.0, 0.45],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: _goldMid.withOpacity(0.45),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Edit Profile',
                          style: TextStyle(
                            color: _textDark,
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: _mobileGoldGradient,
                          border: Border.all(color: _cardWhite, width: 3),
                        ),
                        child: Center(
                          child: tempPreset == 1
                              ? const Icon(
                                  Icons.medical_services_rounded,
                                  color: Colors.white,
                                  size: 34,
                                )
                              : tempPreset == 2
                              ? const Icon(
                                  Icons.verified_user_rounded,
                                  color: Colors.white,
                                  size: 34,
                                )
                              : Text(
                                  _doctorInitials,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 24,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _goldPrimary,
                          side: const BorderSide(color: _goldPrimary),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setDialogState(() {
                            tempPreset = (tempPreset + 1) % 3;
                          });
                        },
                        child: const Text(
                          'UPLOAD PHOTO',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _buildEditField(
                        label: 'Name',
                        controller: nameCtrl,
                        icon: Icons.person_rounded,
                      ),
                      const SizedBox(height: 14),
                      _buildEditField(
                        label: 'Specialty / Role',
                        controller: roleCtrl,
                        icon: Icons.medical_services_rounded,
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _goldPrimary,
                                side: BorderSide(
                                  color: _goldMid.withOpacity(0.45),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text(
                                'CANCEL',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _goldPrimary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                _store.updateDoctorProfile(
                                  fullName: nameCtrl.text.trim(),
                                  specialty: roleCtrl.text.trim(),
                                  avatarPreset: tempPreset,
                                );
                                Navigator.pop(dialogContext);
                                ScaffoldMessenger.of(this.context).showSnackBar(
                                  SnackBar(
                                    content: const Text(
                                      'Doctor profile updated successfully.',
                                    ),
                                    backgroundColor: _goldDeep,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                );
                              },
                              child: const Text(
                                'SAVE',
                                style: TextStyle(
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
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEditField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _textMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: _cardWhite,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _goldMid.withOpacity(0.45)),
          ),
          child: TextField(
            controller: controller,
            style: const TextStyle(
              color: _textDark,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, color: _goldPrimary, size: 20),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 14,
                horizontal: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileTopBar() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: _mobileGoldGradient,
            border: Border.all(color: _cardWhite, width: 2),
            boxShadow: [
              BoxShadow(
                color: _goldDeep.withOpacity(0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: _store.selectedAvatarPreset == 1
                ? const Icon(
                    Icons.medical_services_rounded,
                    color: Colors.white,
                    size: 22,
                  )
                : _store.selectedAvatarPreset == 2
                ? const Icon(
                    Icons.verified_user_rounded,
                    color: Colors.white,
                    size: 22,
                  )
                : Text(
                    _doctorInitials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      letterSpacing: 0.5,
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
                _doctorFirstName,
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
          children: [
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

  @override
  Widget build(BuildContext context) {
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
              automaticallyImplyLeading: false,
              titleSpacing: 20,
              title: _buildProfileTopBar(),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'My Profile',
                      style: TextStyle(
                        color: _textDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Manage personal information',
                      style: TextStyle(
                        color: _textMuted,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: _cardWhite,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: _goldMid.withOpacity(0.32),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _goldDeep.withOpacity(0.06),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: _mobileGoldGradient,
                              border: Border.all(color: _goldShine, width: 3.5),
                              boxShadow: [
                                BoxShadow(
                                  color: _goldDeep.withOpacity(0.25),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Center(
                              child: _store.selectedAvatarPreset == 1
                                  ? const Icon(
                                      Icons.medical_services_rounded,
                                      color: Colors.white,
                                      size: 46,
                                    )
                                  : _store.selectedAvatarPreset == 2
                                  ? const Icon(
                                      Icons.verified_user_rounded,
                                      color: Colors.white,
                                      size: 46,
                                    )
                                  : Text(
                                      _doctorInitials,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 34,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            _store.doctorFullName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _textDark,
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _inputCream,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _goldMid.withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              _store.doctorSpecialty,
                              style: const TextStyle(
                                color: _goldPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _store.selectedAvatarPreset =
                                          (_store.selectedAvatarPreset + 1) % 3;
                                      _store.notifyChange();
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _inputCream,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: _goldMid.withOpacity(0.35),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.camera_alt_rounded,
                                          color: _textDark,
                                          size: 18,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Set Photo',
                                          style: TextStyle(
                                            color: _textDark,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  onTap: _openEditProfileDialog,
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _goldPrimary,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _goldDeep.withOpacity(0.25),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.edit_rounded,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          'Edit Profile',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    _buildSectionTitle('Personal Details'),
                    const SizedBox(height: 12),
                    Container(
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
                          _buildDetailTile(
                            icon: Icons.person_rounded,
                            label: 'First Name',
                            value: _doctorFirstName,
                          ),
                          Divider(
                            height: 1,
                            indent: 20,
                            endIndent: 20,
                            color: _goldMid.withOpacity(0.18),
                          ),
                          _buildDetailTile(
                            icon: Icons.person_outline_rounded,
                            label: 'Last Name',
                            value: _doctorLastName,
                          ),
                          Divider(
                            height: 1,
                            indent: 20,
                            endIndent: 20,
                            color: _goldMid.withOpacity(0.18),
                          ),
                          _buildDetailTile(
                            icon: Icons.medical_services_outlined,
                            label: 'Specialty / Role',
                            value: _store.doctorSpecialty,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    _buildSectionTitle('Account Settings'),
                    const SizedBox(height: 12),
                    Container(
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
                          _buildDetailTile(
                            icon: Icons.alternate_email_rounded,
                            label: 'Username',
                            value: _store.doctorUsername,
                          ),
                          Divider(
                            height: 1,
                            indent: 20,
                            endIndent: 20,
                            color: _goldMid.withOpacity(0.18),
                          ),
                          _buildDetailTile(
                            icon: Icons.local_hospital_outlined,
                            label: 'Clinic Branch',
                            value: 'Smile Art Dental Clinic',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(
                            color: Colors.redAccent.withOpacity(0.5),
                            width: 1.3,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 20),
                        label: const Text(
                          'Sign Out',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                            (route) => false,
                          );
                        },
                      ),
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

  Widget _buildSectionTitle(String title) {
    return Row(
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
        Text(
          title,
          style: const TextStyle(
            color: _textDark,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _inputCream,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: _textMuted, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: _textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.lock_outline_rounded,
            color: _textMuted.withOpacity(0.6),
            size: 18,
          ),
        ],
      ),
    );
  }
}

// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import 'about_clinic_screen.dart';
import 'app_settings.dart';
import 'change_password_page.dart';
import 'notification_settings_page.dart';
import 'profile_ui.dart';
import 'terms_page.dart';

// ── NETWORK IMPORTS ──
import 'package:http/http.dart' as http;
import 'dart:convert';

// ── API (change to your real base URL / Swagger endpoints) ──
const String _kApiBase = kApiBase;

class ProfileScreen extends StatefulWidget {
  final String patientName, firstName, lastName, contactNo;

  final Uint8List? profileImageBytes;
  final Function(Uint8List?)? onImageChanged;
  final Function(bool)? onThemeChanged;

  const ProfileScreen({
    super.key,
    required this.patientName,
    required this.firstName,
    required this.lastName,
    required this.contactNo,
    this.profileImageBytes,
    this.onImageChanged,
    this.onThemeChanged,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  bool _isEditing = false;
  String? _sub; // null = main profile, else 'password' | 'notif' | 'terms'
  bool _isSaving = false; // Tracks API request status
  late bool _isDarkMode;

  late TextEditingController _usernameCtrl, _contactCtrl;

  AppSettings get _st => AppSettings.instance;
  String _t(String k) => _st.t(k);
  void _onSettings() {
    if (mounted) setState(() {});
  }

  Uint8List? _profileImageBytes;
  final ImagePicker _picker = ImagePicker();

  // ── LOCAL PALETTE (MINT / TEAL / CYAN) ──
  static const Color _goldPrimary = Color(0xFF00A99D); // primary teal
  static const Color _goldMid = Color(0xFF26C6DA); // fresh cyan
  static const Color _goldDeep = Color(0xFF00897B); // deep teal
  static const Color _goldShine = Color(0xFF9DF2D6); // mint shine

  bool get isDark => _isDarkMode;
  Color get bg => isDark ? const Color(0xFF0A1716) : const Color(0xFFF5FBFA);
  Color get cardBg => isDark ? const Color(0xFF112423) : Colors.white;
  Color get innerSurface =>
      isDark ? const Color(0xFF183230) : const Color(0xFFF1FAF8);
  Color get ink => isDark ? const Color(0xFFF1FAF8) : const Color(0xFF0F2E2C);
  Color get inkMuted =>
      isDark ? const Color(0xFF8FB5B0) : const Color(0xFF5E8A86);
  Color get bdr =>
      isDark ? const Color(0xFF1F3F3C) : _goldMid.withOpacity(0.20);

  LinearGradient get goldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  // same gradient as the LOG IN button
  LinearGradient get buttonGradient => const LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF26C6DA), Color(0xFF9DF2D6)],
    stops: <double>[0.0, 0.6, 1.0],
  );

  static const LinearGradient _barGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF6FDDBF)],
  );

  List<BoxShadow> get _shadow => [
    BoxShadow(
      color: isDark
          ? Colors.black.withOpacity(0.25)
          : const Color(0xFF12A9BE).withOpacity(0.08),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  String get _initials {
    final String f = widget.firstName.trim();
    final String l = widget.lastName.trim();
    return '${f.isEmpty ? '' : f[0]}${l.isEmpty ? '' : l[0]}'.toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    _isDarkMode = false;
    _profileImageBytes = widget.profileImageBytes;

    _usernameCtrl = TextEditingController(text: widget.patientName);
    _contactCtrl = TextEditingController(text: widget.contactNo);
    _st.addListener(_onSettings);
  }

  @override
  void dispose() {
    _st.removeListener(_onSettings);
    _usernameCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        if (!mounted) return;
        setState(() => _profileImageBytes = bytes);
        widget.onImageChanged?.call(bytes);
        HapticFeedback.mediumImpact();
        _snack(_t('photoUpdated'), ok: true);
      }
    } catch (_) {
      _snack(_t('photoError'));
    }
  }

  void _snack(String msg, {bool ok = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: ok
              ? Colors.green.shade600
              : Colors.redAccent.shade200,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _openAboutClinic() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AboutClinicScreen(isDarkMode: isDark)),
    );
  }

  // ── HTTP UPDATE LOGIC (PUT /Patient) ──
  Future<void> _updateProfile() async {
    if (_usernameCtrl.text.trim().isEmpty || _contactCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('fieldsEmpty'), style: GoogleFonts.dmSans()),
          backgroundColor: Colors.redAccent.shade200,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    HapticFeedback.lightImpact();

    try {
      final url = Uri.parse('$_kApiBase/Patient');

      final response = await http.put(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          // Make sure these property names perfectly match your C# Patient DTO!
          "patientName": widget.patientName,
          "username": _usernameCtrl.text.trim(),
          "contactNumber": _contactCtrl.text.trim(),
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 204) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t('profileUpdated'),
              style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_t('updateFailed')} ${response.statusCode}',
              style: GoogleFonts.dmSans(),
            ),
            backgroundColor: Colors.redAccent.shade200,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('connError'), style: GoogleFonts.dmSans()),
          backgroundColor: Colors.redAccent.shade200,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Same offset the dashboard home feed uses: status bar + 70px app bar.
    // Keeps the title from hiding behind the dashboard's top bar.
    final double topGap = pTopGap(context);

    return PopScope(
      // system back returns from a sub-page to the profile first
      canPop: _sub == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _sub != null) setState(() => _sub = null);
      },
      child: Theme(
        data: Theme.of(
          context,
        ).copyWith(brightness: isDark ? Brightness.dark : Brightness.light),
        child: Scaffold(
          backgroundColor: bg,
          body: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 250,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _goldPrimary.withOpacity(isDark ? 0.15 : 0.08),
                        bg.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
              ListView(
                key: ValueKey<String?>(_sub), // resets scroll to top per page
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(
                  top: topGap,
                  // leave room for the save bar only while editing
                  bottom: _isEditing ? 110 : 28,
                  left: 20,
                  right: 20,
                ),
                children: _sub != null
                    ? [_subPage()]
                    : [
                        _buildHeader(),
                        const SizedBox(height: 18),
                        _buildHeroCard(),
                        const SizedBox(height: 22),

                        _sectionLabel(_t('personalDetails')),
                        const SizedBox(height: 10),
                        _buildCard([
                          _row(
                            Icons.person_rounded,
                            _t('firstName'),
                            widget.firstName,
                            true,
                          ),
                          Divider(height: 1, color: bdr, indent: 66),
                          _row(
                            Icons.person_outline_rounded,
                            _t('lastName'),
                            widget.lastName,
                            true,
                          ),
                        ]),
                        const SizedBox(height: 22),

                        _sectionLabel(_t('accountSettings')),
                        const SizedBox(height: 10),
                        _buildCard([
                          _editRow(
                            Icons.alternate_email_rounded,
                            _t('username'),
                            _usernameCtrl,
                          ),
                          Divider(height: 1, color: bdr, indent: 66),
                          _editRow(
                            Icons.phone_rounded,
                            _t('contactNumber'),
                            _contactCtrl,
                            TextInputType.phone,
                          ),
                          Divider(height: 1, color: bdr, indent: 66),
                          _navRow(
                            Icons.lock_reset_rounded,
                            _t('changePassword'),
                            _t('changePasswordSub'),
                            () => setState(() => _sub = 'password'),
                          ),
                        ]),
                        const SizedBox(height: 22),

                        _sectionLabel(_t('preferences')),
                        const SizedBox(height: 10),
                        _buildCard([
                          _navRow(
                            Icons.notifications_rounded,
                            _t('notifSettings'),
                            _t('notifSub'),
                            () => setState(() => _sub = 'notif'),
                          ),
                          Divider(height: 1, color: bdr, indent: 66),
                          _darkModeToggle(),
                        ]),
                        const SizedBox(height: 22),

                        _sectionLabel(_t('aboutApp')),
                        const SizedBox(height: 10),
                        _buildCard([
                          _row(
                            Icons.info_outline_rounded,
                            _t('appVersion'),
                            '$kAppVersion (${_t('build')} $kAppBuild)',
                            false,
                          ),
                          Divider(height: 1, color: bdr, indent: 66),
                          _navRow(
                            Icons.local_hospital_rounded,
                            _t('aboutClinic'),
                            _t('aboutClinicSub'),
                            _openAboutClinic,
                          ),
                          Divider(height: 1, color: bdr, indent: 66),
                          _navRow(
                            Icons.description_outlined,
                            _t('terms'),
                            _t('termsSub'),
                            () => setState(() => _sub = 'terms'),
                          ),
                        ]),
                      ],
              ),
              if (_isEditing && _sub == null) _buildSaveBar(),
            ],
          ),
        ),
      ),
    );
  }

  // Sub-pages render INSIDE this tab, so the dashboard's header and
  // bottom navigation bar stay on screen.
  Widget _subPage() {
    void back() => setState(() => _sub = null);
    switch (_sub) {
      case 'password':
        return ChangePasswordPage(
          isDark: isDark,
          username: _usernameCtrl.text.trim(),
          onBack: back,
        );
      case 'notif':
        return NotificationSettingsPage(isDark: isDark, onBack: back);
      default:
        return TermsPage(isDark: isDark, onBack: back);
    }
  }

  // ── PAGE TITLE (wraps instead of being cut) ──
  Widget _buildHeader() => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        width: 4,
        height: 38,
        decoration: BoxDecoration(
          gradient: _barGradient,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _t('myProfile'),
              softWrap: true,
              style: GoogleFonts.dmSans(
                color: ink,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _t('manageInfo'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(
                color: inkMuted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _buildHeroCard() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: bdr),
      boxShadow: _shadow,
    ),
    child: Column(
      children: [
        // avatar with gradient ring
        Container(
          width: 92,
          height: 92,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: buttonGradient,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF12A9BE).withOpacity(0.3),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(shape: BoxShape.circle, color: cardBg),
            child: ClipOval(
              child: _profileImageBytes != null
                  ? Image.memory(
                      _profileImageBytes!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    )
                  : Container(
                      decoration: BoxDecoration(gradient: goldGradient),
                      child: Center(
                        child: Text(
                          _initials,
                          style: GoogleFonts.dmSans(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${widget.firstName} ${widget.lastName}'.trim(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.dmSans(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: ink,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _goldPrimary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _goldPrimary.withOpacity(0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified_rounded, size: 12, color: _goldPrimary),
              const SizedBox(width: 4),
              Text(
                _t('verifiedPatient'),
                style: GoogleFonts.dmSans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: _goldPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: innerSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: bdr),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.camera_alt_rounded, color: ink, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        _t('setPhoto'),
                        style: GoogleFonts.dmSans(
                          color: ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isEditing = true);
                },
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: buttonGradient,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF12A9BE).withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.edit_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _t('editProfile'),
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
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
  );

  Widget _buildCard(List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: bdr),
      boxShadow: _shadow,
    ),
    child: Column(children: children),
  );

  Widget _darkModeToggle() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: innerSurface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            color: _goldPrimary,
            size: 19,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _t('darkMode'),
                style: GoogleFonts.dmSans(
                  fontSize: 13.5,
                  color: ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                _t('darkModeSub'),
                style: GoogleFonts.dmSans(fontSize: 11, color: inkMuted),
              ),
            ],
          ),
        ),
        Switch(
          value: _isDarkMode,
          activeColor: Colors.white,
          activeTrackColor: _goldPrimary,
          inactiveTrackColor: isDark
              ? Colors.grey.shade800
              : Colors.grey.shade300,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            setState(() => _isDarkMode = v);
            if (widget.onThemeChanged != null) widget.onThemeChanged!(v);
          },
        ),
      ],
    ),
  );

  Widget _buildSaveBar() => Positioned(
    bottom: 0,
    left: 0,
    right: 0,
    child: Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.4 : 0.08),
            offset: const Offset(0, -5),
            blurRadius: 14,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                // Revert changes if they cancel
                _usernameCtrl.text = widget.patientName;
                _contactCtrl.text = widget.contactNo;
                setState(() => _isEditing = false);
              },
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  color: innerSurface,
                  borderRadius: BorderRadius.circular(27),
                  border: Border.all(color: bdr),
                ),
                child: Center(
                  child: Text(
                    _t('cancel'),
                    style: GoogleFonts.dmSans(
                      color: inkMuted,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: _isSaving ? null : _updateProfile,
              child: Container(
                height: 54,
                decoration: BoxDecoration(
                  gradient: buttonGradient,
                  borderRadius: BorderRadius.circular(27),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF12A9BE).withOpacity(0.38),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Center(
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          _t('saveChanges'),
                          style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            letterSpacing: 2,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  // same section title style as the dashboard
  Widget _sectionLabel(String t) => Row(
    mainAxisSize: MainAxisSize.min,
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
        t,
        style: GoogleFonts.dmSans(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: ink,
        ),
      ),
    ],
  );

  Widget _iconTile(IconData i) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: innerSurface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(i, color: _goldPrimary, size: 19),
  );

  Widget _navRow(IconData i, String title, String sub, VoidCallback onTap) =>
      InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              _iconTile(i),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        fontSize: 13.5,
                        color: ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(fontSize: 11, color: inkMuted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: inkMuted, size: 22),
            ],
          ),
        ),
      );

  Widget _row(IconData i, String l, String v, bool f) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        _iconTile(i),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                v,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                  color: ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        if (f)
          Icon(
            Icons.lock_outline_rounded,
            size: 16,
            color: inkMuted.withOpacity(0.5),
          ),
      ],
    ),
  );

  Widget _editRow(
    IconData i,
    String l,
    TextEditingController c, [
    TextInputType t = TextInputType.text,
  ]) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        _iconTile(i),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l,
                style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              _isEditing
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: innerSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _goldMid.withOpacity(0.5)),
                      ),
                      child: TextField(
                        controller: c,
                        keyboardType: t,
                        style: GoogleFonts.dmSans(
                          color: ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 9),
                        ),
                      ),
                    )
                  : Text(
                      c.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        color: ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ],
          ),
        ),
      ],
    ),
  );
}

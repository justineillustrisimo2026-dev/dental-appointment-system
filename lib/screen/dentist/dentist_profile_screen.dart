// ignore_for_file: deprecated_member_use

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../auth/login_screen.dart';
import 'dentist_dashboard_screen.dart';

class DentistProfileScreen extends StatefulWidget {
  const DentistProfileScreen({super.key});

  @override
  State<DentistProfileScreen> createState() => _DentistProfileScreenState();
}

class _DentistProfileScreenState extends State<DentistProfileScreen> {
  // getter (not a field) so it also survives a hot reload
  DentistClinicDataStore get _store => DentistClinicDataStore.instance;
  final ImagePicker _picker = ImagePicker();

  // ── THEME (light / dark) ──
  Color get _bgApp => DentistPalette.bg;
  Color get _cardWhite => DentistPalette.card;
  Color get _inputCream => DentistPalette.inner;
  Color get _textDark => DentistPalette.text;
  Color get _textMuted => DentistPalette.muted;
  static const Color _goldDeep = Color(0xFF00897B);
  static const Color _goldMid = Color(0xFF26C6DA);
  static const Color _goldShine = Color(0xFF9DF2D6);
  static const Color _goldPrimary = Color(0xFF00A99D);

  LinearGradient get _gradient => const LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[Color(0xFF0E8F9A), Color(0xFF26C6DA), Color(0xFF9DF2D6)],
    stops: <double>[0.0, 0.6, 1.0],
  );

  String get _doctorInitials {
    final clean = _store.doctorFullName.replaceAll('Dr.', '').trim();
    if (clean.isEmpty) return 'DC';
    final parts = clean.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return 'D${parts[0][0]}'.toUpperCase();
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
    return parts.length > 1 ? parts.sublist(1).join(' ') : '—';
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

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: GoogleFonts.dmSans(
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: Colors.white,
            ),
          ),
          backgroundColor: error ? Colors.redAccent.shade200 : _goldDeep,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      );
  }

  // ── SET PHOTO (gallery / camera / remove) ──
  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final XFile? img = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (img == null) return; // user cancelled
      final bytes = await img.readAsBytes();
      if (!mounted) return;
      _store.setProfilePhoto(bytes);
      HapticFeedback.mediumImpact();
      _snack('Profile photo updated.');
    } catch (_) {
      _snack(
        'Could not open the photo picker. Please allow photo access and try again.',
        error: true,
      );
    }
  }

  void _showPhotoOptions() {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        Widget option(
          IconData icon,
          String label,
          VoidCallback onTap, {
          Color? color,
        }) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Navigator.pop(sheetContext);
              onTap();
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _inputCream,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: <Widget>[
                  Icon(icon, color: color ?? _goldPrimary, size: 19),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: GoogleFonts.dmSans(
                      color: color ?? _textDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Container(
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            12 + MediaQuery.of(sheetContext).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: _cardWhite,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: _goldMid.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              option(
                Icons.photo_library_rounded,
                'Choose from gallery',
                () => _pickPhoto(ImageSource.gallery),
              ),
              if (!kIsWeb)
                option(
                  Icons.photo_camera_rounded,
                  'Take a photo',
                  () => _pickPhoto(ImageSource.camera),
                ),
              if (_store.profilePhotoBytes != null)
                option(
                  Icons.delete_outline_rounded,
                  'Remove photo',
                  () {
                    _store.setProfilePhoto(null);
                    _snack('Profile photo removed.');
                  },
                  color: Colors.redAccent,
                ),
            ],
          ),
        );
      },
    );
  }

  // ── AVATAR (photo if set, otherwise initials) ──
  Widget _avatar(double size, double fontSize) {
    final bytes = _store.profilePhotoBytes;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: _gradient,
        border: Border.all(color: _goldShine, width: 2.5),
      ),
      child: ClipOval(
        child: bytes != null
            ? Image.memory(bytes, width: size, height: size, fit: BoxFit.cover)
            : Center(
                child: Text(
                  _doctorInitials,
                  style: GoogleFonts.dmSans(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: fontSize,
                  ),
                ),
              ),
      ),
    );
  }

  // ── EDIT PROFILE DIALOG ──
  void _openEditProfileDialog() {
    HapticFeedback.lightImpact();
    final nameCtrl = TextEditingController(text: _store.doctorFullName);
    final roleCtrl = TextEditingController(text: _store.doctorSpecialty);

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _cardWhite,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _goldMid.withOpacity(0.4)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Edit Profile',
                    style: GoogleFonts.dmSans(
                      color: _textDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _editField('Name', nameCtrl, Icons.person_rounded),
                  const SizedBox(height: 10),
                  _editField(
                    'Specialty / Role',
                    roleCtrl,
                    Icons.medical_services_rounded,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(dialogContext),
                          child: Container(
                            height: 42,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(21),
                              border: Border.all(
                                color: _goldMid.withOpacity(0.5),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                'CANCEL',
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
                        child: GestureDetector(
                          onTap: () {
                            _store.updateDoctorProfile(
                              fullName: nameCtrl.text.trim(),
                              specialty: roleCtrl.text.trim(),
                            );
                            Navigator.pop(dialogContext);
                            _snack('Doctor profile updated successfully.');
                          },
                          child: Container(
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: _gradient,
                              borderRadius: BorderRadius.circular(21),
                            ),
                            child: Center(
                              child: Text(
                                'SAVE',
                                style: GoogleFonts.dmSans(
                                  color: Colors.white,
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
            ),
          ),
        );
      },
    );
  }

  Widget _editField(String label, TextEditingController c, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: GoogleFonts.dmSans(
            color: _textMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: _inputCream,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _goldMid.withOpacity(0.4)),
          ),
          child: Row(
            children: <Widget>[
              const SizedBox(width: 10),
              Icon(icon, color: _goldPrimary, size: 17),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: c,
                  style: GoogleFonts.dmSans(
                    color: _textDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── BUILD ──
  @override
  Widget build(BuildContext context) {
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
                    _sectionTitle('My Profile'),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Text(
                        'Manage personal information',
                        style: GoogleFonts.dmSans(
                          color: _textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _heroCard(),
                    const SizedBox(height: 16),
                    _sectionTitle('Personal Details'),
                    const SizedBox(height: 8),
                    _card(<Widget>[
                      _tile(
                        Icons.person_rounded,
                        'First Name',
                        _doctorFirstName,
                      ),
                      _divider(),
                      _tile(
                        Icons.person_outline_rounded,
                        'Last Name',
                        _doctorLastName,
                      ),
                      _divider(),
                      _tile(
                        Icons.medical_services_outlined,
                        'Specialty / Role',
                        _store.doctorSpecialty,
                      ),
                    ]),
                    const SizedBox(height: 16),
                    _sectionTitle('Account Settings'),
                    const SizedBox(height: 8),
                    _card(<Widget>[
                      _tile(Icons.email_outlined, 'Email', _store.doctorEmail),
                      _divider(),
                      _tile(
                        Icons.local_hospital_outlined,
                        'Clinic Branch',
                        'Smile Art Dental Clinic',
                      ),
                    ]),
                    const SizedBox(height: 16),
                    _sectionTitle('General Settings'),
                    const SizedBox(height: 8),
                    _card(<Widget>[_darkModeToggle()]),
                    const SizedBox(height: 18),
                    GestureDetector(
                      onTap: _confirmSignOut,
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(23),
                          border: Border.all(
                            color: Colors.redAccent.withOpacity(0.5),
                            width: 1.3,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            const Icon(
                              Icons.logout_rounded,
                              color: Colors.redAccent,
                              size: 17,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'SIGN OUT',
                              style: GoogleFonts.dmSans(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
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
          ],
        ),
      ),
    );
  }

  void _confirmSignOut() {
    HapticFeedback.lightImpact();
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _cardWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _goldMid.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Sign out?',
                style: GoogleFonts.dmSans(
                  color: _textDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'You will return to the Smile Art login.',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(color: _textMuted, fontSize: 11),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(dialogContext),
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: _inputCream,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.dmSans(
                              color: _textDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pop(dialogContext);
                        _store.logoutDentist();
                        _store.setTabIndex(0);
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const LoginScreen(),
                          ),
                          (route) => false,
                        );
                      },
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Text(
                            'Sign Out',
                            style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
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
      ),
    );
  }

  Widget _heroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _goldMid.withOpacity(0.3)),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              _avatar(64, 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _store.doctorFullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSans(
                        color: _textDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _goldPrimary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _store.doctorSpecialty,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          color: _goldPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 9.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: GestureDetector(
                  onTap: _showPhotoOptions,
                  child: Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: _inputCream,
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(color: _goldMid.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.camera_alt_rounded,
                          color: _textDark,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Set Photo',
                          style: GoogleFonts.dmSans(
                            color: _textDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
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
                  onTap: _openEditProfileDialog,
                  child: Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: _goldPrimary,
                      borderRadius: BorderRadius.circular(19),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Icon(
                          Icons.edit_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Edit Profile',
                          style: GoogleFonts.dmSans(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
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
  }

  Widget _sectionTitle(String t) => Row(
    children: <Widget>[
      Container(
        width: 4,
        height: 16,
        decoration: BoxDecoration(
          gradient: _gradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        t,
        style: GoogleFonts.dmSans(
          color: _textDark,
          fontWeight: FontWeight.w900,
          fontSize: 15,
        ),
      ),
    ],
  );

  Widget _card(List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: _cardWhite,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _goldMid.withOpacity(0.3)),
    ),
    child: Column(children: children),
  );

  Widget _divider() =>
      Divider(height: 1, indent: 54, color: _goldMid.withOpacity(0.18));

  Widget _iconTile(IconData i) => Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
      color: _inputCream,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(i, color: _textMuted, size: 16),
  );

  Widget _tile(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Row(
      children: <Widget>[
        _iconTile(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: GoogleFonts.dmSans(color: _textMuted, fontSize: 10),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                  color: _textDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.lock_outline_rounded,
          color: _textMuted.withOpacity(0.55),
          size: 14,
        ),
      ],
    ),
  );

  Widget _darkModeToggle() {
    final dark = _store.isDarkMode;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: <Widget>[
          _iconTile(dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Dark Mode',
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    color: _textDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Switch to dark theme',
                  style: GoogleFonts.dmSans(fontSize: 10, color: _textMuted),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.8,
            child: Switch(
              value: dark,
              activeColor: Colors.white,
              activeTrackColor: _goldPrimary,
              inactiveTrackColor: dark
                  ? Colors.grey.shade800
                  : Colors.grey.shade300,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                _store.setDarkMode(v);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ignore_for_file: deprecated_member_use

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import 'app_settings.dart';
import 'profile_ui.dart';

/// Change Password page. Built to sit INSIDE the profile tab, so the
/// dashboard's top header and bottom navigation bar stay visible.
class ChangePasswordPage extends StatefulWidget {
  final bool isDark;
  final String username;
  final VoidCallback onBack;
  const ChangePasswordPage({
    super.key,
    required this.isDark,
    required this.username,
    required this.onBack,
  });

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final TextEditingController _cur = TextEditingController();
  final TextEditingController _new = TextEditingController();
  final TextEditingController _cf = TextEditingController();
  bool _sCur = false, _sNew = false, _sCf = false, _busy = false;
  String? _error;

  PTheme get _th => PTheme(widget.isDark);
  String _t(String k) => AppSettings.instance.t(k);

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _cf.dispose();
    super.dispose();
  }

  // ── PASSWORD RULES (each one is shown live in the checklist) ──
  static const List<String> _common = [
    'password',
    '12345678',
    'qwerty',
    'abc12345',
    'iloveyou',
    '11111111',
    'admin123',
    'welcome',
    'letmein',
    'smileart',
  ];

  List<_Rule> _rules(String v) => [
    _Rule('At least 8 characters (12+ is stronger)', v.length >= 8),
    _Rule('No more than 64 characters', v.isNotEmpty && v.length <= 64),
    _Rule('One uppercase letter (A–Z)', RegExp(r'[A-Z]').hasMatch(v)),
    _Rule('One lowercase letter (a–z)', RegExp(r'[a-z]').hasMatch(v)),
    _Rule('One number (0–9)', RegExp(r'[0-9]').hasMatch(v)),
    _Rule(
      'One special character (! @ # \$ % ^ & * ...)',
      RegExp(r'[^A-Za-z0-9\s]').hasMatch(v),
    ),
    _Rule('No spaces', v.isNotEmpty && !v.contains(RegExp(r'\s'))),
    _Rule(
      'No 3 identical characters in a row (e.g. aaa, 111)',
      v.isNotEmpty && !RegExp(r'(.)\1\1').hasMatch(v),
    ),
    _Rule(
      'Not a common password (e.g. password, qwerty)',
      v.isNotEmpty && !_common.any((c) => v.toLowerCase().contains(c)),
    ),
    _Rule(
      'Must not contain your username',
      v.isNotEmpty &&
          (widget.username.length < 3 ||
              !v.toLowerCase().contains(widget.username.toLowerCase())),
    ),
  ];

  bool _allOk(String v) => _rules(v).every((r) => r.ok);

  /// 0..4 → Weak, Fair, Good, Strong (based on rules met + length).
  int _score(String v) {
    if (v.isEmpty) return 0;
    final int met = _rules(v).where((r) => r.ok).length;
    int sc = met <= 4 ? 1 : (met <= 7 ? 2 : (met <= 9 ? 3 : 4));
    if (!_allOk(v) && sc > 3) sc = 3;
    if (v.length < 8 && sc > 1) sc = 1;
    if (_allOk(v) && v.length >= 12) sc = 4;
    return sc;
  }

  Future<void> _submit() async {
    final String c = _cur.text, n = _new.text, f = _cf.text;
    String? err;
    if (c.isEmpty) {
      err = _t('pwEnterCurrent');
    } else if (!_allOk(n)) {
      err = 'Your new password does not meet all the requirements below.';
    } else if (n == c) {
      err = _t('pwSame');
    } else if (n != f) {
      err = _t('pwMismatch');
    }
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // ⚠ Match this endpoint + field names to your Swagger.
      final response = await http.put(
        Uri.parse('$kApiBase/Patient/ChangePassword'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': widget.username,
          'currentPassword': c,
          'newPassword': n,
        }),
      );
      if (!mounted) return;
      if (response.statusCode == 200 || response.statusCode == 204) {
        pSnack(context, _t('passwordChanged'), ok: true);
        widget.onBack();
      } else if (response.statusCode == 400 || response.statusCode == 401) {
        setState(() {
          _busy = false;
          _error = _t('pwWrong');
        });
      } else {
        setState(() {
          _busy = false;
          _error = '${_t('updateFailed')} ${response.statusCode}';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _t('connError');
      });
    }
  }

  Widget _field(
    String label,
    TextEditingController c,
    bool show,
    VoidCallback toggle,
  ) {
    final PTheme th = _th;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: th.inner,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: th.bdr),
        ),
        child: TextField(
          controller: c,
          obscureText: !show,
          onChanged: (_) => setState(() => _error = null),
          style: GoogleFonts.dmSans(
            color: th.ink,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
          decoration: InputDecoration(
            border: InputBorder.none,
            labelText: label,
            labelStyle: GoogleFonts.dmSans(color: th.muted, fontSize: 12.5),
            prefixIcon: const Icon(
              Icons.lock_outline_rounded,
              color: PTheme.primary,
              size: 19,
            ),
            suffixIcon: IconButton(
              onPressed: toggle,
              icon: Icon(
                show ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                color: th.muted,
                size: 19,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rule(_Rule r) {
    final PTheme th = _th;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              r.ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              size: 15,
              color: r.ok ? PTheme.primary : th.muted,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              r.label,
              style: GoogleFonts.dmSans(
                fontSize: 11.5,
                height: 1.3,
                fontWeight: r.ok ? FontWeight.w800 : FontWeight.w600,
                color: r.ok ? PTheme.primary : th.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _meter(String v) {
    final PTheme th = _th;
    final int sc = _score(v);
    const List<String> names = ['', 'Weak', 'Fair', 'Good', 'Strong'];
    const List<Color> cols = [
      Colors.transparent,
      Color(0xFFE53935),
      Color(0xFFFB8C00),
      Color(0xFF26C6DA),
      Color(0xFF00A99D),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (int i = 1; i <= 4; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= sc ? cols[sc] : th.inner,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: th.bdr),
                  ),
                ),
              ),
              if (i < 4) const SizedBox(width: 5),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          v.isEmpty ? 'Password strength' : 'Password strength: ${names[sc]}',
          style: GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: v.isEmpty ? th.muted : cols[sc],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final PTheme th = _th;
    final String n = _new.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SubPageHeader(
          theme: th,
          title: _t('changePassword'),
          subtitle: _t('changePasswordSub'),
          onBack: widget.onBack,
        ),
        const SizedBox(height: 18),
        PCard(
          theme: th,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(
                _t('currentPassword'),
                _cur,
                _sCur,
                () => setState(() => _sCur = !_sCur),
              ),
              _field(
                _t('newPassword'),
                _new,
                _sNew,
                () => setState(() => _sNew = !_sNew),
              ),
              _field(
                _t('confirmPassword'),
                _cf,
                _sCf,
                () => setState(() => _sCf = !_sCf),
              ),
              _meter(n),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                decoration: BoxDecoration(
                  color: th.inner,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: th.bdr),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your new password must have:',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: th.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final _Rule r in _rules(n)) _rule(r),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: GoogleFonts.dmSans(
                    fontSize: 12,
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              GestureDetector(
                onTap: _busy ? null : _submit,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: th.button,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF12A9BE).withOpacity(0.3),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            _t('updatePassword'),
                            style: GoogleFonts.dmSans(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              letterSpacing: 1.5,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Rule {
  final String label;
  final bool ok;
  const _Rule(this.label, this.ok);
}

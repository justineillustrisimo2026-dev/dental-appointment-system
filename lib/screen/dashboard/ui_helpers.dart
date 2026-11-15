import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'app_theme.dart';

// ══════════════════════════════════════════════════════════════════════════
// SHARED UI HELPERS (text style, box decoration, gold button, money, input field)
// ══════════════════════════════════════════════════════════════════════════
const Color kGold = AppTheme.goldPrimary;

/// Weight is 1–9 (1 = w100 … 9 = w900).
TextStyle tStyle(
  double s,
  int w, {
  Color? c,
  double? h,
  double? ls,
  TextDecoration? d,
}) => GoogleFonts.dmSans(
  fontSize: s,
  fontWeight: FontWeight.values[w - 1],
  color: c,
  height: h,
  letterSpacing: ls,
  decoration: d,
);

BoxDecoration boxDec({
  Color? c,
  double r = 16,
  Color? b,
  double bw = 1,
  List<BoxShadow>? s,
  Gradient? g,
  BoxShape shape = BoxShape.rectangle,
}) => BoxDecoration(
  color: c,
  gradient: g,
  shape: shape,
  borderRadius: shape == BoxShape.circle ? null : BorderRadius.circular(r),
  border: b == null ? null : Border.all(color: b, width: bw),
  boxShadow: s,
);

String peso(num v) => '₱${NumberFormat('#,##0').format(v)}';

Widget goldBtn(
  String label,
  VoidCallback? onTap, {
  IconData? icon,
  bool filled = true,
  Color? fill,
  Color? fg,
  Color? border,
  double h = 60,
  double r = 18,
  double fs = 16,
  List<BoxShadow>? s,
}) => GestureDetector(
  onTap: onTap,
  child: Container(
    height: h,
    decoration: boxDec(
      g: filled ? AppTheme.goldGradient : null,
      c: filled ? null : fill,
      r: r,
      b: border,
      s: s,
    ),
    child: Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, color: filled ? Colors.white : fg, size: 24),
            const SizedBox(width: 10),
          ],
          Text(label, style: tStyle(fs, 8, c: filled ? Colors.white : fg)),
        ],
      ),
    ),
  ),
);

Widget inputField(
  bool dk,
  String label,
  IconData icon,
  TextEditingController ctrl, {
  TextInputType kb = TextInputType.text,
  List<TextInputFormatter>? f,
  String? hint,
  VoidCallback? onChanged,
  bool obscure = false,
}) {
  final Color muted = AppTheme.txtMuted(dk);
  return Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    decoration: boxDec(c: AppTheme.innerSurface(dk), b: AppTheme.bdr(dk)),
    child: Row(
      children: <Widget>[
        Icon(icon, color: muted, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: ctrl,
            keyboardType: kb,
            inputFormatters: f,
            obscureText: obscure,
            onChanged: (_) => onChanged?.call(),
            style: tStyle(15, 6, c: AppTheme.inputTxt(dk)),
            decoration: InputDecoration(
              border: InputBorder.none,
              labelText: label,
              labelStyle: tStyle(12, 4, c: muted),
              floatingLabelBehavior: FloatingLabelBehavior.auto,
              hintText: hint,
              hintStyle: tStyle(14, 4, c: muted.withOpacity(0.5)),
            ),
          ),
        ),
      ],
    ),
  );
}

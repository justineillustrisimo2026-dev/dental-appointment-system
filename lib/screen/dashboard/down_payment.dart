// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';

import 'app_theme.dart';
import 'ui_helpers.dart';

// ══════════════════════════════════════════════════════════════════════════
// DOWN PAYMENT SETTINGS  (manual GCash — staff verify every payment)
// ══════════════════════════════════════════════════════════════════════════
const double kDownPaymentRate = 0.30; // 30% down payment
const int kMinDownPayment = 100; // minimum down payment in pesos

/// How long the patient has to send proof after opening the payment sheet.
const Duration kProofWindow = Duration(minutes: 15);

// ── CLINIC GCASH QR ── add this image to assets/ and pubspec.yaml ──
const String kGcashQrAsset = 'assets/gcashqr.jpg';

class PayMethod {
  final String id, name, hint;
  final IconData icon;
  const PayMethod(this.id, this.name, this.hint, this.icon);
}

// GCash is the only payment method.
const List<PayMethod> kPayMethods = <PayMethod>[
  PayMethod(
    "gcash",
    "GCash",
    "Send the down payment, then upload your receipt",
    Icons.account_balance_wallet_rounded,
  ),
];

// ══════════════════════════════════════════════════════════════════════════
// PAYMENT SHEET (manual GCash)
//   1. shows the clinic's GCash QR / number, the exact amount and a code
//   2. patient pays in their own GCash app
//   3. patient enters the GCash reference number + uploads the receipt
//   4. booking goes to staff as "verifying" (slot is held meanwhile)
// Pops with the receipt map when proof is submitted, or null if closed /
// the 15 minutes ran out.
// ══════════════════════════════════════════════════════════════════════════
class PaymentSheet extends StatefulWidget {
  final PayMethod method;
  final int amount;
  final String service, serviceId, payer, contact;
  final bool dk;

  /// GCash reference numbers already used by other bookings (digits only).
  final Set<String> usedRefs;

  /// Returns false if the chosen time slot was taken while the patient paid.
  final bool Function()? slotStillFree;

  const PaymentSheet({
    required this.method,
    required this.amount,
    required this.service,
    required this.serviceId,
    required this.payer,
    required this.contact,
    required this.dk,
    this.usedRefs = const <String>{},
    this.slotStillFree,
  });

  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  final TextEditingController _refCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  late final String _code = 'SA-${10000 + Random().nextInt(90000)}';

  late DateTime _deadline = DateTime.now().add(kProofWindow);
  Timer? _tick;
  Duration _left = kProofWindow;
  Uint8List? _proof;
  String? _err;

  bool get _expired => _left <= Duration.zero;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _update());
  }

  @override
  void dispose() {
    _tick?.cancel();
    _refCtrl.dispose();
    super.dispose();
  }

  void _update() {
    final Duration left = _deadline.difference(DateTime.now());
    if (!mounted) return;
    setState(() => _left = left < Duration.zero ? Duration.zero : left);
  }

  void _restart() {
    HapticFeedback.selectionClick();
    setState(() {
      _deadline = DateTime.now().add(kProofWindow);
      _left = kProofWindow;
      _err = null;
    });
  }

  String get _mmss {
    final int m = _left.inMinutes, s = _left.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get _digits => _refCtrl.text.replaceAll(RegExp(r'\D'), '');
  bool get _refOk => _digits.length >= 10 && _digits.length <= 16;
  bool get _canSubmit => !_expired && _refOk && _proof != null;

  bool _saving = false;
  String? _saveMsg; // shown inside the sheet (snackbars hide behind it)
  bool _saveOk = false;

  Future<void> _saveQr() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveMsg = null;
    });
    bool ok = false;
    String msg = '';
    try {
      final ByteData d = await rootBundle.load(kGcashQrAsset);
      if (!await Gal.hasAccess()) {
        if (!await Gal.requestAccess()) {
          throw 'Photo access was denied. Allow it in Settings > Apps > Smile Art > Permissions.';
        }
      }
      await Gal.putImageBytes(d.buffer.asUint8List());
      ok = true;
      msg = 'Saved! Open GCash > Scan QR > Upload from gallery.';
      HapticFeedback.selectionClick();
    } on GalException catch (e) {
      msg = 'Could not save: ${e.type.message}';
    } on FlutterError {
      msg =
          'QR image not found. Add assets/gcashqr.jpg and list it in pubspec.yaml.';
    } catch (e) {
      msg = 'Could not save: $e';
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveOk = ok;
      _saveMsg = msg;
    });
  }

  Future<void> _pickProof() async {
    try {
      final XFile? f = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 1400,
      );
      if (f == null) return;
      final Uint8List b = await f.readAsBytes();
      if (!mounted) return;
      setState(() {
        _proof = b;
        _err = null;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _err = "Could not open your photos. Please allow photo access.",
        );
      }
    }
  }

  void _submit() {
    if (_expired) return;
    if (!_refOk) {
      setState(
        () => _err = "Enter the reference number from your GCash receipt.",
      );
      return;
    }
    if (_proof == null) {
      setState(() => _err = "Upload a screenshot of your GCash receipt.");
      return;
    }
    if (widget.usedRefs.contains(_digits)) {
      setState(
        () => _err =
            "This reference number was already used for another booking.",
      );
      return;
    }
    if (widget.slotStillFree != null && !widget.slotStillFree!()) {
      setState(
        () => _err =
            "Sorry, this time slot was just taken by another patient. If you already sent the payment, please contact the clinic with your reference number.",
      );
      return;
    }
    HapticFeedback.mediumImpact();
    Navigator.pop(context, <String, dynamic>{
      'status': 'verifying',
      'ref': _digits,
      'paymentId': null,
      'checkoutId': null,
      'method': widget.method.name,
      'amount': widget.amount,
      'paidAt': DateTime.now(),
      'proof': _proof,
      'code': _code,
    });
  }

  // ── small UI helpers ──
  Widget _card(Widget child, {Color? border, EdgeInsets? pad}) => Container(
    width: double.infinity,
    padding: pad ?? const EdgeInsets.all(14),
    decoration: boxDec(
      c: AppTheme.innerSurface(widget.dk),
      r: 16,
      b: border ?? AppTheme.bdr(widget.dk),
    ),
    child: child,
  );

  Widget _stepRow(int n, String text) {
    final Color ink = AppTheme.txt(widget.dk);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.only(top: 1),
            decoration: boxDec(
              g: AppTheme.goldGradient,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text("$n", style: tStyle(10.5, 9, c: Colors.white)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: tStyle(11.5, 6, c: ink, h: 1.4)),
          ),
        ],
      ),
    );
  }

  Widget _qr() {
    final Color muted = AppTheme.txtMuted(widget.dk);
    return Container(
      width: 170,
      height: 170,
      padding: const EdgeInsets.all(8),
      decoration: boxDec(c: Colors.white, r: 16, b: AppTheme.bdr(widget.dk)),
      child: Image.asset(
        kGcashQrAsset,
        fit: BoxFit.contain,
        errorBuilder: (BuildContext c, Object e, StackTrace? s) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.qr_code_2_rounded, size: 64, color: muted),
            const SizedBox(height: 6),
            Text(
              "Add assets/gcashqr.jpg",
              textAlign: TextAlign.center,
              style: tStyle(10.5, 6, c: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool dk = widget.dk;
    final Color ink = AppTheme.txt(dk),
        muted = AppTheme.txtMuted(dk),
        bdr = AppTheme.bdr(dk);
    final double frac = (_left.inSeconds / kProofWindow.inSeconds).clamp(
      0.0,
      1.0,
    );
    final bool urgent = _left.inSeconds <= 60;
    final Color timerColor = urgent ? Colors.redAccent.shade200 : kGold;

    return PopScope(
      canPop: true,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.94,
        ),
        decoration: BoxDecoration(
          color: AppTheme.cardBg(dk),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 18,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: boxDec(c: bdr, r: 2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: boxDec(g: AppTheme.goldGradient, r: 14),
                    child: Icon(
                      widget.method.icon,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text("Pay with GCash", style: tStyle(16.5, 9, c: ink)),
                        Text(
                          widget.service,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tStyle(11.5, 6, c: muted),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.close_rounded, color: muted),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (_expired)
                _card(
                  Column(
                    children: <Widget>[
                      Icon(
                        Icons.timer_off_rounded,
                        size: 40,
                        color: Colors.redAccent.shade200,
                      ),
                      const SizedBox(height: 10),
                      Text("Time's up", style: tStyle(16, 9, c: ink)),
                      const SizedBox(height: 6),
                      Text(
                        "You have ${kProofWindow.inMinutes} minutes to send your proof, and that time ran out. If you already paid, tap Start again and send your proof right away.",
                        textAlign: TextAlign.center,
                        style: tStyle(12, 5, c: muted, h: 1.5),
                      ),
                      const SizedBox(height: 14),
                      goldBtn(
                        "Start again",
                        _restart,
                        icon: Icons.refresh_rounded,
                        h: 50,
                        r: 14,
                        fs: 14,
                      ),
                    ],
                  ),
                )
              else ...<Widget>[
                // ── countdown ──
                _card(
                  Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.timer_outlined,
                            size: 18,
                            color: timerColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "Send your proof within",
                              style: tStyle(12, 7, c: ink),
                            ),
                          ),
                          Text(_mmss, style: tStyle(17, 9, c: timerColor)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: frac,
                          minHeight: 5,
                          backgroundColor: bdr,
                          valueColor: AlwaysStoppedAnimation<Color>(timerColor),
                        ),
                      ),
                    ],
                  ),
                  border: urgent ? Colors.redAccent.shade200 : null,
                ),
                const SizedBox(height: 12),

                // ── amount ──
                _card(
                  Column(
                    children: <Widget>[
                      Text(
                        "DOWN PAYMENT (${(kDownPaymentRate * 100).round()}%)",
                        style: tStyle(10.5, 9, c: kGold, ls: 1.1),
                      ),
                      const SizedBox(height: 4),
                      Text(peso(widget.amount), style: tStyle(30, 9, c: ink)),
                      const SizedBox(height: 2),
                      Text(
                        "Send exactly this amount",
                        style: tStyle(11, 6, c: muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── how to pay ──
                _card(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text("How to pay", style: tStyle(13, 9, c: ink)),
                      const SizedBox(height: 10),
                      _stepRow(1, "Tap Save QR to photos below."),
                      _stepRow(
                        2,
                        "Open GCash, tap Scan QR, then Upload from gallery and choose the saved QR.",
                      ),
                      _stepRow(3, "Send exactly ${peso(widget.amount)}."),
                      _stepRow(
                        4,
                        "Come back here, enter the reference number and upload your receipt.",
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── clinic QR ──
                _card(
                  Column(
                    children: <Widget>[
                      Center(child: _qr()),
                      const SizedBox(height: 14),
                      GestureDetector(
                        onTap: _saveQr,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: boxDec(c: kGold.withOpacity(0.1), r: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              _saving
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: kGold,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.download_rounded,
                                      size: 18,
                                      color: kGold,
                                    ),
                              const SizedBox(width: 8),
                              Text(
                                "Save QR to photos",
                                style: tStyle(12.5, 8, c: kGold),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_saveMsg != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            _saveMsg!,
                            textAlign: TextAlign.center,
                            style: tStyle(
                              11,
                              7,
                              c: _saveOk ? kGold : Colors.redAccent.shade200,
                              h: 1.4,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // ── proof ──
                Text("Your proof of payment", style: tStyle(13, 9, c: ink)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 2, 10, 2),
                  decoration: boxDec(
                    c: AppTheme.innerSurface(dk),
                    r: 14,
                    b: bdr,
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.confirmation_number_outlined,
                        size: 18,
                        color: kGold,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _refCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() => _err = null),
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9 ]'),
                            ),
                            LengthLimitingTextInputFormatter(20),
                          ],
                          style: tStyle(13, 7, c: ink),
                          decoration: InputDecoration(
                            hintText: "GCash reference number",
                            hintStyle: tStyle(12, 4, c: muted),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      if (_refOk)
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: kGold,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _pickProof,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: boxDec(
                      c: AppTheme.innerSurface(dk),
                      r: 14,
                      b: _proof != null ? kGold : bdr,
                      bw: _proof != null ? 1.5 : 1,
                    ),
                    child: _proof == null
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Icon(
                                Icons.upload_file_rounded,
                                size: 20,
                                color: kGold,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Upload receipt screenshot",
                                style: tStyle(12.5, 8, c: kGold),
                              ),
                            ],
                          )
                        : Row(
                            children: <Widget>[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                  _proof!,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      "Receipt attached",
                                      style: tStyle(12.5, 8, c: ink),
                                    ),
                                    Text(
                                      "Tap to change",
                                      style: tStyle(10.5, 5, c: muted),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => setState(() => _proof = null),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                if (_err != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      _err!,
                      style: tStyle(
                        11.5,
                        7,
                        c: Colors.redAccent.shade200,
                        h: 1.4,
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                Opacity(
                  opacity: _canSubmit ? 1 : 0.5,
                  child: goldBtn(
                    "Submit proof",
                    _submit,
                    icon: Icons.send_rounded,
                    h: 54,
                    r: 16,
                    fs: 15,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.verified_user_outlined, size: 14, color: muted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "Your slot is held while our staff verify your payment. Wrong or fake proof will be rejected.",
                        style: tStyle(10.5, 5, c: muted, h: 1.45),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

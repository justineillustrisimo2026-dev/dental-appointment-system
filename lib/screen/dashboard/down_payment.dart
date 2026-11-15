// ignore_for_file: deprecated_member_use

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'app_theme.dart';
import 'ui_helpers.dart';

// ══════════════════════════════════════════════════════════════════════════
// DOWN PAYMENT SETTINGS & MODELS
// ══════════════════════════════════════════════════════════════════════════
const double kDownPaymentRate = 0.20; // 20% down payment
const int kMinDownPayment = 100; // minimum down payment in pesos

class PayMethod {
  final String id, name, hint;
  final IconData icon;
  const PayMethod(this.id, this.name, this.hint, this.icon);
}

const List<PayMethod> kPayMethods = <PayMethod>[
  PayMethod(
    "gcash",
    "GCash",
    "Pay with your GCash wallet",
    Icons.account_balance_wallet_rounded,
  ),
  PayMethod(
    "maya",
    "Maya",
    "Pay with your Maya wallet",
    Icons.account_balance_wallet_outlined,
  ),
  PayMethod(
    "card",
    "Credit / Debit Card",
    "Visa, Mastercard",
    Icons.credit_card_rounded,
  ),
];

// ══════════════════════════════════════════════════════════════════════════
// PAYMENT GATEWAY
// Single integration point. Replace the body of `charge` with a real call
// (e.g. PayMongo / Xendit / Maya Business) made through YOUR backend, which
// holds the secret key and returns the payment reference / status.
// ══════════════════════════════════════════════════════════════════════════
class PaymentGateway {
  static Future<Map<String, dynamic>> charge({
    required String methodId,
    required String methodName,
    required int amount,
    required String payer,
    required String service,
  }) async {
    await Future<void>.delayed(const Duration(seconds: 2));
    final DateTime now = DateTime.now();
    return <String, dynamic>{
      'status': 'paid',
      'ref':
          'DP-${DateFormat('yyMMdd').format(now)}-${100000 + Random().nextInt(900000)}',
      'method': methodName,
      'amount': amount,
      'paidAt': now,
    };
  }
}

// ── Input formatters / validators for card entry ──
class _GroupFmt extends TextInputFormatter {
  final List<int> groups;
  final String sep;
  const _GroupFmt(this.groups, this.sep);
  @override
  TextEditingValue formatEditUpdate(TextEditingValue o, TextEditingValue n) {
    final String d = n.text.replaceAll(RegExp(r'\D'), '');
    final StringBuffer b = StringBuffer();
    int i = 0;
    for (final int len in groups) {
      if (i >= d.length) break;
      if (i > 0) b.write(sep);
      b.write(d.substring(i, min(i + len, d.length)));
      i += len;
    }
    final String s = b.toString();
    return TextEditingValue(
      text: s,
      selection: TextSelection.collapsed(offset: s.length),
    );
  }
}

bool _luhn(String n) {
  if (n.length != 16) return false;
  int sum = 0;
  for (int i = 0; i < n.length; i++) {
    int d = int.parse(n[n.length - 1 - i]);
    if (i.isOdd) {
      d *= 2;
      if (d > 9) d -= 9;
    }
    sum += d;
  }
  return sum % 10 == 0;
}

bool _expOk(String s) {
  final List<String> p = s.split('/');
  if (p.length != 2 || p[1].length != 2) return false;
  final int? m = int.tryParse(p[0]), y = int.tryParse(p[1]);
  if (m == null || y == null || m < 1 || m > 12) return false;
  return DateTime(2000 + y, m + 1).isAfter(DateTime.now());
}

// ══════════════════════════════════════════════════════════════════════════
// PAYMENT BOTTOM SHEET (details -> OTP for e-wallets -> processing -> result)
// Pops with the receipt map on success, or null if cancelled.
// ══════════════════════════════════════════════════════════════════════════
class PaymentSheet extends StatefulWidget {
  final PayMethod method;
  final int amount;
  final String service, payer;
  final bool dk;
  const PaymentSheet({
    required this.method,
    required this.amount,
    required this.service,
    required this.payer,
    required this.dk,
  });
  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  int _stage = 0; // 0 details, 1 OTP, 2 processing
  String? _otp, _err;
  int _tries = 0;
  final TextEditingController _mobile = TextEditingController(),
      _code = TextEditingController(),
      _card = TextEditingController(),
      _exp = TextEditingController(),
      _cvv = TextEditingController(),
      _holder = TextEditingController();

  bool get _isCard => widget.method.id == 'card';
  bool get _formOk => _isCard
      ? _luhn(_card.text.replaceAll(' ', '')) &&
            _expOk(_exp.text) &&
            _cvv.text.length == 3 &&
            _holder.text.trim().length > 2
      : _mobile.text.length == 11 && _mobile.text.startsWith('09');
  bool get _ready =>
      _stage == 0 ? _formOk : _stage == 1 && _code.text.length == 6;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _mobile,
      _code,
      _card,
      _exp,
      _cvv,
      _holder,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pay() async {
    setState(() {
      _stage = 2;
      _err = null;
    });
    try {
      final Map<String, dynamic> r = await PaymentGateway.charge(
        methodId: widget.method.id,
        methodName: widget.method.name,
        amount: widget.amount,
        payer: widget.payer,
        service: widget.service,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.pop(context, r);
    } catch (_) {
      if (mounted)
        setState(() {
          _stage = 0;
          _err = "Payment failed. You were not charged. Please try again.";
        });
    }
  }

  void _onAction() {
    HapticFeedback.mediumImpact();
    if (_stage == 0 && !_isCard) {
      // Send a one-time code to the wallet's registered number.
      // In production the gateway sends this by SMS / app approval.
      _otp = (100000 + Random().nextInt(900000)).toString();
      _tries = 0;
      _code.clear();
      setState(() {
        _stage = 1;
        _err = null;
      });
    } else if (_stage == 1) {
      if (_code.text == _otp) {
        _pay();
      } else if (++_tries >= 3) {
        setState(() {
          _stage = 0;
          _err = "Too many incorrect codes. Please start again.";
        });
      } else {
        setState(() => _err = "Incorrect code. ${3 - _tries} attempt(s) left.");
      }
    } else {
      _pay();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool dk = widget.dk;
    final Color ink = AppTheme.txt(dk),
        muted = AppTheme.txtMuted(dk),
        bdr = AppTheme.bdr(dk);
    final List<TextInputFormatter> digits = <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
    ];
    final bool busy = _stage == 2;

    return PopScope(
      canPop: !busy,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardBg(dk),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          16,
          24,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(width: 40, height: 4, decoration: boxDec(c: bdr, r: 2)),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: boxDec(g: AppTheme.goldGradient, r: 14),
                    child: Icon(
                      widget.method.icon,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          "Pay with ${widget.method.name}",
                          style: tStyle(17, 8, c: ink),
                        ),
                        Text(widget.service, style: tStyle(12, 6, c: muted)),
                      ],
                    ),
                  ),
                  if (!busy)
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(Icons.close_rounded, color: muted),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: boxDec(c: AppTheme.innerSurface(dk), r: 16, b: bdr),
                child: Column(
                  children: <Widget>[
                    Text(
                      "DOWN PAYMENT",
                      style: tStyle(10.5, 9, c: kGold, ls: 1.1),
                    ),
                    const SizedBox(height: 4),
                    Text(peso(widget.amount), style: tStyle(30, 9, c: ink)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (busy)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Column(
                    children: <Widget>[
                      const CircularProgressIndicator(color: kGold),
                      const SizedBox(height: 18),
                      Text(
                        "Processing your payment...",
                        style: tStyle(14, 7, c: ink),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Please don't close this screen.",
                        style: tStyle(12, 5, c: muted),
                      ),
                    ],
                  ),
                )
              else ...<Widget>[
                if (_stage == 0 && _isCard) ...<Widget>[
                  inputField(
                    dk,
                    "Card Number",
                    Icons.credit_card_rounded,
                    _card,
                    kb: TextInputType.number,
                    f: <TextInputFormatter>[
                      const _GroupFmt(<int>[4, 4, 4, 4], ' '),
                    ],
                    hint: "0000 0000 0000 0000",
                    onChanged: () => setState(() {}),
                  ),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: inputField(
                          dk,
                          "Expiry (MM/YY)",
                          Icons.event_rounded,
                          _exp,
                          kb: TextInputType.number,
                          f: <TextInputFormatter>[
                            const _GroupFmt(<int>[2, 2], '/'),
                          ],
                          onChanged: () => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: inputField(
                          dk,
                          "CVV",
                          Icons.lock_outline_rounded,
                          _cvv,
                          kb: TextInputType.number,
                          obscure: true,
                          f: <TextInputFormatter>[
                            ...digits,
                            LengthLimitingTextInputFormatter(3),
                          ],
                          onChanged: () => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  inputField(
                    dk,
                    "Name on Card",
                    Icons.person_outline_rounded,
                    _holder,
                    f: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[a-zA-Z\s\-\.]'),
                      ),
                    ],
                    onChanged: () => setState(() {}),
                  ),
                ],
                if (_stage == 0 && !_isCard)
                  inputField(
                    dk,
                    "${widget.method.name} Mobile Number",
                    Icons.phone_outlined,
                    _mobile,
                    kb: TextInputType.phone,
                    hint: "e.g., 09123456789",
                    f: <TextInputFormatter>[
                      ...digits,
                      LengthLimitingTextInputFormatter(11),
                    ],
                    onChanged: () => setState(() {}),
                  ),
                if (_stage == 1) ...<Widget>[
                  Text(
                    "Enter the 6-digit code sent to ${_mobile.text}.",
                    textAlign: TextAlign.center,
                    style: tStyle(13, 6, c: muted),
                  ),
                  const SizedBox(height: 12),
                  inputField(
                    dk,
                    "One-Time Code",
                    Icons.sms_outlined,
                    _code,
                    kb: TextInputType.number,
                    f: <TextInputFormatter>[
                      ...digits,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    onChanged: () => setState(() {}),
                  ),
                  // DEMO ONLY: remove when a real SMS/approval gateway is connected.
                  Text(
                    "Demo mode — your code is $_otp",
                    style: tStyle(11.5, 7, c: kGold),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_err != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _err!,
                      textAlign: TextAlign.center,
                      style: tStyle(12, 7, c: Colors.redAccent.shade200),
                    ),
                  ),
                AnimatedOpacity(
                  opacity: _ready ? 1 : 0.45,
                  duration: const Duration(milliseconds: 200),
                  child: goldBtn(
                    _stage == 0 && !_isCard
                        ? "Send Code"
                        : "Pay ${peso(widget.amount)}",
                    _ready ? _onAction : null,
                    icon: _stage == 0 && !_isCard
                        ? Icons.sms_rounded
                        : Icons.lock_rounded,
                    h: 56,
                    r: 16,
                    fs: 15,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(Icons.verified_user_outlined, size: 14, color: muted),
                    const SizedBox(width: 6),
                    Text(
                      "Secure, encrypted payment",
                      style: tStyle(11.5, 6, c: muted),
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

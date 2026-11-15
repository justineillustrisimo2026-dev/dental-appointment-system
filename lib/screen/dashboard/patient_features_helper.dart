// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DownpaymentResult {
  final String paymentMethod;
  final String referenceNumber;
  final int totalAmount;
  final int downpaymentPaid;
  final int remainingBalance;

  DownpaymentResult({
    required this.paymentMethod,
    required this.referenceNumber,
    required this.totalAmount,
    required this.downpaymentPaid,
    required this.remainingBalance,
  });
}

class PatientFeaturesHelper {
  static const Color _cardWhite = Color(0xFFFFFFFF);
  static const Color _inputCream = Color(0xFFFAF6EE);
  static const Color _goldDeep = Color(0xFFB88A44);
  static const Color _goldMid = Color(0xFFD4AF37);
  static const Color _goldShine = Color(0xFFF0D86C);
  static const Color _goldPrimary = Color(0xFFB59410);
  static const Color _textDark = Color(0xFF2C2410);
  static const Color _textMuted = Color(0xFF8A7A5A);

  static LinearGradient get _goldGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_goldDeep, _goldMid, _goldShine, _goldMid],
    stops: [0.0, 0.35, 0.65, 1.0],
  );

  // ==========================================================================
  // 1. DOWNPAYMENT CHECKOUT MODAL (30% REQUIRED DEPOSIT)
  // ==========================================================================

  static Future<DownpaymentResult?> showDownpaymentModal(
    BuildContext context, {
    required String serviceName,
    required String doctorName,
    required String dateTimeText,
    required int totalPrice,
  }) async {
    final int downpayment = (totalPrice * 0.30).round(); // 30% Downpayment
    final int remaining = totalPrice - downpayment;

    String selectedMethod = 'GCash';
    final TextEditingController accountCtrl = TextEditingController();
    bool isProcessing = false;

    return showModalBottomSheet<DownpaymentResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _cardWhite,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  border: Border.all(color: _goldMid.withOpacity(0.35)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: _goldMid.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 22,
                            decoration: BoxDecoration(
                              color: _goldPrimary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Appointment Downpayment',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: _textDark,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetContext, null),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: _textMuted,
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        'A 30% downpayment is required to secure your slot.',
                        style: TextStyle(
                          color: _textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Breakdown Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _inputCream,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: _goldMid.withOpacity(0.3)),
                        ),
                        child: Column(
                          children: [
                            _buildRow('Service', serviceName, isBold: true),
                            const SizedBox(height: 6),
                            _buildRow('Dentist', doctorName),
                            const SizedBox(height: 6),
                            _buildRow('Schedule', dateTimeText),
                            Divider(
                              height: 20,
                              color: _goldMid.withOpacity(0.25),
                            ),
                            _buildRow('Total Service Fee', '₱$totalPrice'),
                            const SizedBox(height: 6),
                            _buildRow(
                              'Required Downpayment (30%)',
                              '₱$downpayment',
                              valueColor: _goldPrimary,
                              isBold: true,
                            ),
                            const SizedBox(height: 6),
                            _buildRow(
                              'Remaining Clinic Balance',
                              '₱$remaining',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Payment Method Selector
                      const Text(
                        'Select Payment Method',
                        style: TextStyle(
                          color: _textDark,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: ['GCash', 'Maya', 'Card'].map((
                          String method,
                        ) {
                          final bool isSelected = selectedMethod == method;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setModalState(() => selectedMethod = method);
                              },
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected ? _inputCream : _cardWhite,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isSelected
                                        ? _goldPrimary
                                        : _goldMid.withOpacity(0.3),
                                    width: isSelected ? 1.6 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      method == 'Card'
                                          ? Icons.credit_card_rounded
                                          : Icons
                                                .account_balance_wallet_rounded,
                                      color: isSelected
                                          ? _goldPrimary
                                          : _textMuted,
                                      size: 20,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      method,
                                      style: TextStyle(
                                        color: isSelected
                                            ? _goldPrimary
                                            : _textMuted,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // Account / Mobile Number Input
                      Container(
                        decoration: BoxDecoration(
                          color: _inputCream,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _goldMid.withOpacity(0.35)),
                        ),
                        child: TextField(
                          controller: accountCtrl,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(
                            color: _textDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.phone_android_rounded,
                              color: _goldPrimary,
                              size: 19,
                            ),
                            hintText: selectedMethod == 'Card'
                                ? 'Enter last 4 digits of card'
                                : 'Enter $selectedMethod mobile number (09XXXXXXXXX)',
                            hintStyle: const TextStyle(
                              color: _textMuted,
                              fontSize: 12.5,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Pay Downpayment Button
                      GestureDetector(
                        onTap: isProcessing
                            ? null
                            : () async {
                                HapticFeedback.mediumImpact();
                                setModalState(() => isProcessing = true);
                                await Future<void>.delayed(
                                  const Duration(seconds: 1),
                                );
                                final String refNo =
                                    'SA-PAY-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
                                if (sheetContext.mounted) {
                                  Navigator.pop(
                                    sheetContext,
                                    DownpaymentResult(
                                      paymentMethod: selectedMethod,
                                      referenceNumber: refNo,
                                      totalAmount: totalPrice,
                                      downpaymentPaid: downpayment,
                                      remainingBalance: remaining,
                                    ),
                                  );
                                }
                              },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: _goldGradient,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: _goldDeep.withOpacity(0.3),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Center(
                            child: isProcessing
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Text(
                                    'PAY ₱$downpayment DOWNPAYMENT',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13.5,
                                      letterSpacing: 1,
                                    ),
                                  ),
                          ),
                        ),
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

  static Widget _buildRow(
    String label,
    String value, {
    Color valueColor = _textDark,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _textMuted,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // 2. PATIENT APPOINTMENT ALARM & REMINDER ENGINE
  // ==========================================================================

  static void scheduleAppointmentAlarm(
    BuildContext context, {
    required String serviceName,
    required String doctorName,
    required String dateTimeText,
    int delaySeconds =
        5, // Default 5 seconds so you can demo it live to your instructor!
  }) {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: _goldDeep,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            const Icon(Icons.alarm_on_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Alarm set! Reminder will ring in $delaySeconds seconds for demo.',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    Timer(Duration(seconds: delaySeconds), () {
      if (!context.mounted) return;
      _triggerRingingAlarmDialog(
        context,
        serviceName: serviceName,
        doctorName: doctorName,
        dateTimeText: dateTimeText,
      );
    });
  }

  static void _triggerRingingAlarmDialog(
    BuildContext context, {
    required String serviceName,
    required String doctorName,
    required String dateTimeText,
  }) {
    // Vibrate & play system alert sound repeatedly while open
    Timer? vibrationTimer = Timer.periodic(const Duration(milliseconds: 900), (
      _,
    ) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    });

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _cardWhite,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: _goldMid, width: 2),
              boxShadow: [
                BoxShadow(
                  color: _goldDeep.withOpacity(0.35),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _goldGradient,
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'APPOINTMENT REMINDER',
                  style: TextStyle(
                    color: _goldPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  serviceName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _textDark,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  doctorName,
                  style: const TextStyle(
                    color: _textMuted,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _inputCream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _goldMid.withOpacity(0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.access_time_filled_rounded,
                        color: _goldPrimary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          dateTimeText,
                          style: const TextStyle(
                            color: _textDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _textMuted,
                          side: BorderSide(color: _goldMid.withOpacity(0.5)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          vibrationTimer.cancel();
                          Navigator.pop(dialogContext);
                          // Snooze for 10 seconds
                          scheduleAppointmentAlarm(
                            context,
                            serviceName: serviceName,
                            doctorName: doctorName,
                            dateTimeText: dateTimeText,
                            delaySeconds: 10,
                          );
                        },
                        child: const Text(
                          'Snooze',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _goldPrimary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          vibrationTimer.cancel();
                          Navigator.pop(dialogContext);
                        },
                        child: const Text(
                          'Dismiss',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

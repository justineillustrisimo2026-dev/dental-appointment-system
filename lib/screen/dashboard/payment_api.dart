import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Address of your payment backend (the folder "backend").
/// Use the https address of your deployed server, e.g.
/// https://smile-art-payments.onrender.com   (no trailing slash)
/// You can also pass it when running:  flutter run --dart-define=API_BASE=https://...
const String kApiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://YOUR-BACKEND.onrender.com',
);

class PaymentApiException implements Exception {
  final String message;
  PaymentApiException(this.message);
  @override
  String toString() => message;
}

/// Talks to YOUR backend only. The PayMongo secret key never touches the app.
class PaymentApi {
  static Future<Map<String, dynamic>> _call(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final Uri uri = Uri.parse('$kApiBase$path');
    final Map<String, String> headers = <String, String>{
      'Content-Type': 'application/json',
    };
    try {
      final http.Response r = method == 'GET'
          ? await http.get(uri, headers: headers)
          : await http.post(
              uri,
              headers: headers,
              body: jsonEncode(body ?? <String, dynamic>{}),
            );
      final dynamic j = r.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(r.body);
      if (r.statusCode >= 400) {
        throw PaymentApiException(
          (j is Map && j['error'] != null)
              ? j['error'].toString()
              : 'Payment server error (${r.statusCode}).',
        );
      }
      return Map<String, dynamic>.from(j as Map);
    } on PaymentApiException {
      rethrow;
    } on TimeoutException {
      throw PaymentApiException(
        'The payment server did not respond. Check your internet.',
      );
    } catch (_) {
      throw PaymentApiException(
        'Could not reach the payment server. Check your internet.',
      );
    }
  }

  /// -> { checkoutId, checkoutUrl, amount, ref }
  static Future<Map<String, dynamic>> createCheckout({
    required String serviceId,
    required String method, // gcash | maya | card
    required String payer,
    required String contact,
  }) => _call('POST', '/api/payments/checkout', <String, dynamic>{
    'serviceId': serviceId,
    'method': method,
    'payer': payer,
    'contact': contact,
  });

  /// -> { status: pending|paid|expired|cancelled, paymentId, amount, paidAt, refundStatus }
  static Future<Map<String, dynamic>> status(String checkoutId) =>
      _call('GET', '/api/payments/$checkoutId');

  static Future<void> cancel(String checkoutId) async {
    try {
      await _call('POST', '/api/payments/$checkoutId/cancel');
    } catch (_) {}
  }

  /// Full refund of the down payment (used when the dentist declines).
  static Future<Map<String, dynamic>> refund(String checkoutId) => _call(
    'POST',
    '/api/payments/refund',
    <String, dynamic>{'checkoutId': checkoutId},
  );
}

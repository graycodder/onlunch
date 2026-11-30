import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/constants.dart';
import '../models/payment_response.dart';

class PaymentVerificationService {
  static final PaymentVerificationService _instance = PaymentVerificationService._internal();
  factory PaymentVerificationService() => _instance;
  PaymentVerificationService._internal();

  /// Verifies order payment status directly with Cashfree backend proxy
  /// GET https://us-central1-rfproducts-e76ce.cloudfunctions.net/verifyCashfreeOrder?order_id={orderId}&mode={mode}
  Future<PaymentVerificationResponse> verifyOrderPayment(
    String orderId, {
    String mode = 'PRODUCTION',
    int maxAttempts = 3,
    Duration delayBetweenAttempts = const Duration(seconds: 2),
  }) async {
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        debugPrint('PaymentVerificationService: Verifying order $orderId (mode: $mode, attempt $attempt/$maxAttempts)...');
        final uri = Uri.parse(AppConstants.verifyCashfreeOrderUrl).replace(
          queryParameters: {
            'order_id': orderId,
            'mode': mode.toUpperCase(),
          },
        );

        final response = await http
            .get(uri)
            .timeout(const Duration(seconds: 10));

        debugPrint('PaymentVerificationService GET response (${response.statusCode}): ${response.body}');

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final status = (data['order_status'] ?? data['status'] ?? 'UNKNOWN').toString().toUpperCase();
          final cfOrderId = data['cf_order_id']?.toString();

          if (status == 'PAID' || status == 'SUCCESS') {
            return PaymentVerificationResponse(
              success: true,
              orderId: orderId,
              status: status,
              referenceId: cfOrderId,
              paymentMessage: 'Payment verified successfully.',
            );
          }

          // If still ACTIVE and we have more attempts, wait and retry
          if (status == 'ACTIVE' && attempt < maxAttempts) {
            await Future.delayed(delayBetweenAttempts);
            continue;
          }

          return PaymentVerificationResponse(
            success: false,
            orderId: orderId,
            status: status,
            referenceId: cfOrderId,
            paymentMessage: 'Payment status is currently $status.',
          );
        } else {
          // Fallback to POST if GET returned error
          try {
            final postRes = await http
                .post(
                  Uri.parse(AppConstants.verifyCashfreeOrderUrl),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode({'order_id': orderId, 'mode': mode.toUpperCase()}),
                )
                .timeout(const Duration(seconds: 10));
            if (postRes.statusCode == 200) {
              final data = jsonDecode(postRes.body) as Map<String, dynamic>;
              final status = (data['order_status'] ?? data['status'] ?? 'UNKNOWN').toString().toUpperCase();
              final cfOrderId = data['cf_order_id']?.toString();
              if (status == 'PAID' || status == 'SUCCESS') {
                return PaymentVerificationResponse(
                  success: true,
                  orderId: orderId,
                  status: status,
                  referenceId: cfOrderId,
                  paymentMessage: 'Payment verified successfully.',
                );
              }
            }
          } catch (_) {}
          debugPrint('PaymentVerificationService non-200 status: ${response.statusCode}');
        }
      } catch (e) {
        debugPrint('PaymentVerificationService exception on attempt $attempt: $e');
      }

      if (attempt < maxAttempts) {
        await Future.delayed(delayBetweenAttempts);
      }
    }

    return PaymentVerificationResponse(
      success: false,
      orderId: orderId,
      status: 'VERIFICATION_FAILED',
      paymentMessage: 'Could not connect to payment verification service.',
    );
  }
}

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_cashfree_pg_sdk/api/cferrorresponse/cferrorresponse.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfdropcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpayment/cfwebcheckoutpayment.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfpaymentgateway/cfpaymentgatewayservice.dart';
import 'package:flutter_cashfree_pg_sdk/api/cfsession/cfsession.dart';
import 'package:flutter_cashfree_pg_sdk/api/cftheme/cftheme.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfenums.dart';
import 'package:flutter_cashfree_pg_sdk/utils/cfexceptions.dart';
import 'package:http/http.dart' as http;
import '../config/constants.dart';
import '../models/corporate_lunch_order.dart';
import '../models/payment_response.dart';
import 'firebase_service.dart';
import 'lunch_ordering_service.dart';
import 'payment_verification_service.dart';

class CashfreePaymentService {
  static final CashfreePaymentService _instance = CashfreePaymentService._internal();
  factory CashfreePaymentService() => _instance;
  CashfreePaymentService._internal();

  final PaymentVerificationService _verificationService = PaymentVerificationService();
  final FirebaseService _fb = FirebaseService();

  /// Creates Cashfree order session via Cloud Functions proxy matching rinusfoods.com contract:
  /// POST https://us-central1-rfproducts-e76ce.cloudfunctions.net/createCashfreeOrder
  /// Body:
  /// ```json
  /// {
  ///   "mode": "PRODUCTION" or "SANDBOX",
  ///   "payload": {
  ///     "order_id": "RL-...",
  ///     "order_amount": 160.00,
  ///     "order_currency": "INR",
  ///     "customer_details": {
  ///       "customer_id": "user_...",
  ///       "customer_name": "Name",
  ///       "customer_email": "customer@rinusfoods.com",
  ///       "customer_phone": "9876543210"
  ///     },
  ///     "order_note": "OneLunch Order from Rinus Food Products"
  ///   }
  /// }
  /// ```
  Future<CashfreeSessionResponse> createPaymentSession({
    required String orderId,
    required double orderAmount,
    required String customerId,
    required String customerPhone,
    required String customerName,
    required String customerEmail,
    String mode = 'PRODUCTION',
    int retryCount = 0,
  }) async {
    if (retryCount > 2) {
      return CashfreeSessionResponse.failure(
        'Could not create a unique payment session after multiple attempts. Please try again later.',
      );
    }
    try {
      final cleanPhone = customerPhone.replaceAll(RegExp(r'\D'), '');
      final formattedPhone = cleanPhone.length > 10
          ? cleanPhone.substring(cleanPhone.length - 10)
          : (cleanPhone.isNotEmpty ? cleanPhone : '9999999999');

      final effectiveMode = mode.trim().toUpperCase() == 'SANDBOX' ? 'SANDBOX' : 'PRODUCTION';
      final effectiveCustId = customerId.isNotEmpty ? customerId : 'user_$formattedPhone';
      final effectiveEmail = customerEmail.isNotEmpty ? customerEmail : 'customer@rinusfoods.com';

      final body = {
        'mode': effectiveMode,
        'payload': {
          'order_id': orderId,
          'order_amount': orderAmount,
          'order_currency': 'INR',
          'customer_details': {
            'customer_id': effectiveCustId,
            'customer_name': customerName.isNotEmpty ? customerName : 'Customer',
            'customer_email': effectiveEmail,
            'customer_phone': formattedPhone,
          },
          'order_note': 'OneLunch Order from Rinus Food Products',
        },
      };

      debugPrint('Cashfree createPaymentSession request: ${jsonEncode(body)}');

      final response = await http
          .post(
            Uri.parse(AppConstants.createCashfreeOrderUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('Cashfree createPaymentSession response (${response.statusCode}): ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final sessionId = data['payment_session_id'] ?? data['paymentSessionId'];
        final cfOrderId = data['cf_order_id']?.toString();

        if (sessionId == null || sessionId.toString().isEmpty) {
          return CashfreeSessionResponse.failure(
            'Received empty payment session ID from gateway.',
          );
        }

        // Write corporateLunchPayments/{paymentId} in RTDB
        final paymentId = 'PAY-$orderId';
        final now = DateTime.now().toIso8601String();
        try {
          await _fb.paymentsRef.child(paymentId).set({
            'paymentId': paymentId,
            'orderId': orderId,
            'cashfreeOrderId': cfOrderId ?? '',
            'amount': orderAmount,
            'currency': 'INR',
            'gateway': 'CASHFREE',
            'environment': effectiveMode,
            'status': 'PENDING',
            'createdAt': now,
            'updatedAt': now,
          });
        } catch (e) {
          debugPrint('Error writing corporateLunchPayments on session create: $e');
        }

        return CashfreeSessionResponse.success(
          orderId: orderId,
          paymentSessionId: sessionId.toString(),
          cfOrderId: cfOrderId,
        );
      } else if (response.statusCode == 409) {
        // order_already_exists — generate fresh unique ID and retry
        debugPrint('Cashfree 409: order $orderId already exists. Generating fresh ID and retrying...');
        final datePart = orderId.contains('-') ? (orderId.split('-').length > 1 ? orderId.split('-')[1] : '') : '';
        final tsStr = DateTime.now().millisecondsSinceEpoch.toString();
        final tsSuffix = tsStr.substring(tsStr.length - 8);
        final rand = (100 + (DateTime.now().microsecond % 900)).toString();
        final freshOrderId = datePart.isNotEmpty ? 'RL-$datePart-$tsSuffix$rand' : 'RL-$tsSuffix$rand';

        return await createPaymentSession(
          orderId: freshOrderId,
          orderAmount: orderAmount,
          customerId: customerId,
          customerPhone: customerPhone,
          customerName: customerName,
          customerEmail: customerEmail,
          mode: effectiveMode,
          retryCount: retryCount + 1,
        );
      } else {
        String msg = 'Gateway Error (${response.statusCode})';
        try {
          final errData = jsonDecode(response.body);
          if (errData is Map && errData['message'] != null) {
            msg = errData['message'];
          }
        } catch (_) {}
        return CashfreeSessionResponse.failure(msg);
      }
    } catch (e) {
      debugPrint('Cashfree createPaymentSession exception: $e');
      return CashfreeSessionResponse.failure(e.toString());
    }
  }

  /// Initiates Cashfree Payment Gateway checkout via official Flutter SDK
  Future<void> startCheckout({
    required String orderId,
    required String paymentSessionId,
    String environment = 'PRODUCTION',
    required void Function(String orderId) onVerify,
    required void Function(CFErrorResponse error, String failedOrderId) onError,
  }) async {
    try {
      final cfService = CFPaymentGatewayService();

      // 1. Register Callbacks
      cfService.setCallback(
        (String verifiedOrderId) {
          debugPrint('Cashfree SDK callback verifyPayment: $verifiedOrderId');
          onVerify(verifiedOrderId);
        },
        (CFErrorResponse errorResponse, String failedOrderId) {
          debugPrint('Cashfree SDK callback onError: ${errorResponse.getMessage()} [${errorResponse.getCode()}] for $failedOrderId');
          onError(errorResponse, failedOrderId);
        },
      );

      // 2. Configure Environment
      final env = environment.trim().toUpperCase() == 'SANDBOX'
          ? CFEnvironment.SANDBOX
          : CFEnvironment.PRODUCTION;

      // 3. Construct Session
      final session = CFSessionBuilder()
          .setEnvironment(env)
          .setOrderId(orderId)
          .setPaymentSessionId(paymentSessionId)
          .build();

      // 4. Construct Brand Theme
      final theme = CFThemeBuilder()
          .setButtonBackgroundColor('#075B25')
          .setButtonTextColor('#FFFFFF')
          .setPrimaryTextColor('#075B25')
          .build();

      // 5. Build Drop Checkout Payment (with safe fallback)
      CFPayment payment;
      try {
        payment = CFDropCheckoutPaymentBuilder()
            .setSession(session)
            .setTheme(theme)
            .build();
      } catch (_) {
        payment = CFWebCheckoutPaymentBuilder()
            .setSession(session)
            .setTheme(theme)
            .build();
      }

      // 6. Launch Payment Gateway
      debugPrint('Launching Cashfree doPayment for order $orderId on $env...');
      cfService.doPayment(payment);
    } on CFException catch (cfe) {
      debugPrint('Cashfree SDK CFException: ${cfe.message}');
      onError(CFErrorResponse('FAILED', cfe.message, 'SDK_EXCEPTION', 'ERROR'), orderId);
    } catch (e) {
      debugPrint('Cashfree SDK generic exception: $e');
      onError(CFErrorResponse('FAILED', e.toString(), 'GENERIC_EXCEPTION', 'ERROR'), orderId);
    }
  }

  /// Verifies order payment status via backend GET proxy and updates RTDB
  Future<bool> verifyAndFinalizePayment({
    required CorporateLunchOrder order,
    String? referenceId,
    String mode = 'PRODUCTION',
  }) async {
    final verification = await _verificationService.verifyOrderPayment(
      order.orderId,
      mode: mode,
    );

    if (verification.isPaid) {
      final effectiveRef = verification.referenceId ?? referenceId ?? 'CF_VERIFIED';
      await handlePaymentSuccess(
        orderId: order.orderId,
        paymentId: order.paymentId,
        referenceId: effectiveRef,
      );
      return true;
    } else {
      await handlePaymentFailure(
        orderId: order.orderId,
        paymentId: order.paymentId,
        failureReason: verification.paymentMessage ?? 'Payment status was ${verification.status}',
      );
      return false;
    }
  }

  /// Records payment success in corporateLunchPayments and marks order as CONFIRMED in RTDB
  Future<void> handlePaymentSuccess({
    required String orderId,
    required String paymentId,
    String? referenceId,
  }) async {
    final now = DateTime.now().toIso8601String();

    // 1. Update corporateLunchOrders/{orderId}
    await _fb.orderRef(orderId).update({
      'paymentStatus': 'PAID',
      'orderStatus': 'CONFIRMED',
      'updatedAt': now,
    });

    // 2. Update corporateLunchPayments/{paymentId}
    await _fb.paymentsRef.child(paymentId).update({
      'status': 'SUCCESS',
      'paidAt': now,
      'updatedAt': now,
      ...?referenceId != null ? {'referenceId': referenceId} : null,
    });

    // 3. Update aggregated delivery and audit log
    try {
      final snap = await _fb.orderRef(orderId).get();
      if (snap.exists && snap.value != null) {
        final orderMap = Map<dynamic, dynamic>.from(snap.value as Map);
        final order = CorporateLunchOrder.fromMap(orderId, orderMap);

        // Audit log
        await _fb.auditLogsRef.push().set({
          'action': 'ORDER_CONFIRMED',
          'orderId': orderId,
          'orderSource': 'ONELUNCH_APP',
          'customerMobile': order.customerMobile,
          'totalAmount': order.totalAmount,
          'paymentMethod': 'CASHFREE',
          'timestamp': now,
        });

        // Delivery sync
        final cps = await LunchOrderingService()
            .streamCollectionPoints(corporateId: order.corporateId)
            .first;
        if (cps.isNotEmpty) {
          final matchCp = cps.firstWhere(
            (c) => c.collectionPointId == order.collectionPointId,
            orElse: () => cps.first,
          );
          await LunchOrderingService().updateAggregatedDelivery(order, matchCp);
        }
      }
    } catch (e) {
      debugPrint('Error syncing delivery/audit in handlePaymentSuccess: $e');
    }
  }

  /// Records payment failure in corporateLunchPayments and marks order as FAILED in RTDB
  Future<void> handlePaymentFailure({
    required String orderId,
    required String paymentId,
    required String failureReason,
  }) async {
    final now = DateTime.now().toIso8601String();

    try {
      // 1. Update corporateLunchOrders/{orderId}
      await _fb.orderRef(orderId).update({
        'paymentStatus': 'FAILED',
        'updatedAt': now,
      });

      // 2. Update corporateLunchPayments/{paymentId}
      await _fb.paymentsRef.child(paymentId).update({
        'status': 'FAILED',
        'failureReason': failureReason,
        'updatedAt': now,
      });
    } catch (e) {
      debugPrint('Error in handlePaymentFailure: $e');
    }
  }
}

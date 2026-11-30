import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/constants.dart';
import '../../models/corporate_lunch_order.dart';
import '../../models/corporate_lunch_settings.dart';
import '../../services/cashfree_payment_service.dart';
import '../../services/firebase_service.dart';
import 'payment_failed_screen.dart';
import 'payment_success_screen.dart';

class PaymentProcessingScreen extends StatefulWidget {
  final CorporateLunchOrder order;
  final CorporateLunchSettings settings;

  const PaymentProcessingScreen({
    super.key,
    required this.order,
    required this.settings,
  });

  static Future<void> start(
    BuildContext context, {
    required CorporateLunchOrder order,
    required CorporateLunchSettings settings,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaymentProcessingScreen(
          order: order,
          settings: settings,
        ),
      ),
    );
  }

  @override
  State<PaymentProcessingScreen> createState() => _PaymentProcessingScreenState();
}

class _PaymentProcessingScreenState extends State<PaymentProcessingScreen> {
  String _statusText = 'Initializing secure payment...';
  bool _isGatewayOpen = false;
  StreamSubscription<DatabaseEvent>? _orderSubscription;
  late CorporateLunchOrder _activeOrder;

  @override
  void initState() {
    super.initState();
    _activeOrder = widget.order;
    _attachOrderRealtimeListener(_activeOrder.orderId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initiatePayment();
    });
  }

  /// Realtime RTDB listener on corporateLunchOrders/{orderId}
  /// If backend cashfreeWebhook updates paymentStatus to "PAID" and orderStatus to "CONFIRMED",
  /// the app immediately reflects it and confirms the order.
  void _attachOrderRealtimeListener(String orderId) {
    _orderSubscription?.cancel();
    _orderSubscription = FirebaseService().orderRef(orderId).onValue.listen((event) {
      if (!mounted) return;
      if (event.snapshot.exists && event.snapshot.value != null) {
        final data = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
        final pStatus = data['paymentStatus']?.toString().toUpperCase();
        final oStatus = data['orderStatus']?.toString().toUpperCase();

        if (pStatus == 'PAID' && oStatus == 'CONFIRMED') {
          debugPrint('RTDB Webhook confirmed payment for order: $orderId');
          _orderSubscription?.cancel();
          _navigateToSuccess();
        }
      }
    });
  }

  void _initiatePayment() async {
    final order = _activeOrder;
    final settings = widget.settings;
    final mode = settings.cashfreeEnvironment;

    setState(() {
      _statusText = 'Creating payment session...';
    });

    // 1. Create Cashfree Payment Session via Cloud Functions proxy
    final sessionRes = await CashfreePaymentService().createPaymentSession(
      orderId: order.orderId,
      orderAmount: order.totalAmount,
      customerId: order.customerId,
      customerPhone: order.customerMobile,
      customerName: order.customerName,
      customerEmail: order.customerEmail,
      mode: mode,
    );

    if (!mounted) return;

    if (!sessionRes.success || sessionRes.paymentSessionId == null) {
      final err = sessionRes.errorMessage ?? 'Could not initialize payment gateway.';
      await CashfreePaymentService().handlePaymentFailure(
        orderId: order.orderId,
        paymentId: order.paymentId,
        failureReason: err,
      );
      _navigateToFailed(err);
      return;
    }

    final effectiveOrderId = sessionRes.orderId ?? order.orderId;
    if (effectiveOrderId != order.orderId) {
      _attachOrderRealtimeListener(effectiveOrderId);
    }

    final effectiveOrder = CorporateLunchOrder(
      orderId: effectiveOrderId,
      orderSource: order.orderSource,
      deviceDetails: order.deviceDetails,
      orderItemsType: order.orderItemsType,
      customerId: order.customerId,
      customerName: order.customerName,
      customerMobile: order.customerMobile,
      customerEmail: order.customerEmail,
      corporateId: order.corporateId,
      corporateName: order.corporateName,
      collectionPointId: order.collectionPointId,
      collectionPointName: order.collectionPointName,
      lunchDate: order.lunchDate,
      deliveryDate: order.deliveryDate,
      bookingType: order.bookingType,
      paidQuantity: order.paidQuantity,
      mealQuantity: order.mealQuantity,
      freeQuantity: order.freeQuantity,
      totalQuantity: order.totalQuantity,
      unitPrice: order.unitPrice,
      mealSubtotal: order.mealSubtotal,
      addonQuantity: order.addonQuantity,
      addonSubtotal: order.addonSubtotal,
      discount: order.discount,
      totalAmount: order.totalAmount,
      mealItems: order.mealItems,
      addonItems: order.addonItems,
      paymentId: 'PAY-$effectiveOrderId',
      paymentMethod: order.paymentMethod,
      paymentMode: order.paymentMode,
      paymentStatus: order.paymentStatus,
      orderStatus: order.orderStatus,
      deliveryStatus: order.deliveryStatus,
      meal: order.meal,
      createdAt: order.createdAt,
      updatedAt: order.updatedAt,
    );
    _activeOrder = effectiveOrder;

    setState(() {
      _statusText = 'Opening Cashfree Gateway...';
      _isGatewayOpen = true;
    });

    // 2. Launch Cashfree Drop / Web Checkout via Flutter SDK
    await CashfreePaymentService().startCheckout(
      orderId: effectiveOrderId,
      paymentSessionId: sessionRes.paymentSessionId!,
      environment: mode,
      onVerify: (verifiedOrderId) async {
        if (!mounted) return;
        setState(() {
          _statusText = 'Verifying payment with bank...';
          _isGatewayOpen = false;
        });

        final verified = await CashfreePaymentService().verifyAndFinalizePayment(
          order: effectiveOrder,
          referenceId: verifiedOrderId,
          mode: mode,
        );

        if (!mounted) return;

        if (verified) {
          _orderSubscription?.cancel();
          _navigateToSuccess();
        } else {
          _navigateToFailed(
            'Payment could not be verified with gateway. You can retry or switch to COD.',
          );
        }
      },
      onError: (errorResponse, failedOrderId) async {
        if (!mounted) return;
        setState(() => _isGatewayOpen = false);

        final reason = errorResponse.getMessage()?.trim() ?? 'Payment was cancelled or failed.';
        await CashfreePaymentService().handlePaymentFailure(
          orderId: failedOrderId,
          paymentId: 'PAY-$failedOrderId',
          failureReason: reason,
        );

        if (!mounted) return;
        _navigateToFailed(reason);
      },
    );
  }

  void _navigateToSuccess() {
    _orderSubscription?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PaymentSuccessScreen(order: _activeOrder),
      ),
    );
  }

  void _navigateToFailed(String errorMessage) {
    _orderSubscription?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PaymentFailedScreen(
          order: _activeOrder,
          settings: widget.settings,
          errorMessage: errorMessage,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _orderSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isGatewayOpen,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated Glowing Container
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryGreen.withOpacity(0.12),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                Text(
                  'Processing Payment',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),

                Text(
                  _statusText,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Text(
                    'Order #${_activeOrder.orderId} • ₹${_activeOrder.totalAmount.toStringAsFixed(0)}',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Text(
                  'Please do not close the app or tap the back button.',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

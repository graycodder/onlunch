import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/constants.dart';
import '../../models/corporate_lunch_order.dart';
import '../../models/corporate_lunch_settings.dart';
import '../../services/firebase_service.dart';
import '../../services/lunch_ordering_service.dart';
import 'payment_processing_screen.dart';
import 'payment_success_screen.dart';

class PaymentFailedScreen extends StatefulWidget {
  final CorporateLunchOrder order;
  final CorporateLunchSettings settings;
  final String errorMessage;

  const PaymentFailedScreen({
    super.key,
    required this.order,
    required this.settings,
    required this.errorMessage,
  });

  @override
  State<PaymentFailedScreen> createState() => _PaymentFailedScreenState();
}

class _PaymentFailedScreenState extends State<PaymentFailedScreen> {
  bool _isSwitchingToCod = false;

  void _onSwitchToCod() async {
    setState(() => _isSwitchingToCod = true);
    try {
      final now = DateTime.now().toIso8601String();
      final order = widget.order;
      final settings = widget.settings;
      final paymentId = order.paymentId;

      final codOrder = CorporateLunchOrder(
        orderId: order.orderId,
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
        paymentId: paymentId,
        paymentMethod: 'COD',
        paymentMode: 'COD',
        paymentStatus: 'PENDING',
        orderStatus: 'CONFIRMED',
        deliveryStatus: 'UNASSIGNED',
        meal: order.meal,
        createdAt: order.createdAt.isNotEmpty ? order.createdAt : now,
        updatedAt: now,
      );

      // 1. Commit CONFIRMED COD order to RTDB
      await LunchOrderingService().commitOrderToDatabase(codOrder);

      // 2. Write corporateLunchPayments/{paymentId} with gateway COD
      try {
        await FirebaseService().paymentsRef.child(paymentId).set({
          'paymentId': paymentId,
          'orderId': order.orderId,
          'gateway': 'COD',
          'cashfreeOrderId': 'cod_${order.orderId}',
          'status': 'PENDING',
          'amount': order.totalAmount,
          'currency': 'INR',
          'environment': settings.cashfreeEnvironment,
          'createdAt': now,
          'updatedAt': now,
        });
      } catch (e) {
        debugPrint('Error writing COD corporateLunchPayments: $e');
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaymentSuccessScreen(order: codOrder),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSwitchingToCod = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to place COD order: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final settings = widget.settings;
    final canCod = settings.enableCodPayment;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              children: [
                const Spacer(),

                // Warning Icon
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.nonVegRed.withOpacity(0.4), width: 2),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.nonVegRed,
                      size: 48,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                Text(
                  'Payment Incomplete',
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),

                Text(
                  'Order #${order.orderId}',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),

                // Friendly message card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    children: [
                      Text(
                        widget.errorMessage.isNotEmpty
                            ? widget.errorMessage
                            : 'Payment was cancelled or could not be completed.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.nonVegRed,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Because lunch meals are prepaid, this order was not placed and no funds were deducted. Unpaid orders are not saved.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Action 1: Retry Online Payment
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // Generate a fresh orderId so Cashfree never sees a duplicate (HTTP 409)
                      final freshOrderId = LunchOrderingService().generateOrderId(order.lunchDate);
                      final freshPaymentId = 'PAY-$freshOrderId';
                      final retryOrder = CorporateLunchOrder(
                        orderId: freshOrderId,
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
                        paymentId: freshPaymentId,
                        paymentMethod: 'CASHFREE',
                        paymentMode: 'CASHFREE',
                        paymentStatus: 'PENDING',
                        orderStatus: 'PENDING_PAYMENT',
                        deliveryStatus: 'UNASSIGNED',
                        meal: order.meal,
                        createdAt: DateTime.now().toIso8601String(),
                        updatedAt: DateTime.now().toIso8601String(),
                      );
                      // 1. Save new order attempt to RTDB
                      FirebaseService().orderRef(freshOrderId).set(retryOrder.toMap());

                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => PaymentProcessingScreen(
                            order: retryOrder,
                            settings: settings,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(
                      'Retry Online Payment (₹${order.totalAmount.toStringAsFixed(0)})',
                      style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Action 2: Switch to COD (ONLY if enabled by admin in corporateLunchSettings)
                if (canCod) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isSwitchingToCod ? null : _onSwitchToCod,
                      icon: _isSwitchingToCod
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.payments_outlined, color: AppColors.logoOrange),
                      label: Text(
                        'Place as Pay on Delivery (COD)',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.logoOrange,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.logoOrange, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Action 3: Return to Home
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    child: Text(
                      'Back to Lunch Menu',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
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

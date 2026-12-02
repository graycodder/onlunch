import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../config/constants.dart';
import '../../../models/corporate_lunch_order.dart';
import '../../../providers/lunch_order_provider.dart';
import '../../../services/auth_service.dart';
import '../../payment/payment_processing_screen.dart';

class OrderSummaryBottomSheet extends StatefulWidget {
  final LunchOrderProvider provider;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final Function(CorporateLunchOrder order) onOrderPlaced;

  const OrderSummaryBottomSheet({
    super.key,
    required this.provider,
    required this.customerName,
    required this.customerPhone,
    this.customerEmail = '',
    required this.onOrderPlaced,
  });

  static void show(
    BuildContext context, {
    required LunchOrderProvider provider,
    required String customerName,
    required String customerPhone,
    String customerEmail = '',
    required Function(CorporateLunchOrder order) onOrderPlaced,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OrderSummaryBottomSheet(
        provider: provider,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        onOrderPlaced: onOrderPlaced,
      ),
    );
  }

  @override
  State<OrderSummaryBottomSheet> createState() =>
      _OrderSummaryBottomSheetState();
}

class _OrderSummaryBottomSheetState extends State<OrderSummaryBottomSheet> {
  String _selectedPaymentMethod = 'CASHFREE'; // "CASHFREE" | "COD"
  bool _isProcessing = false;
  String? _errorMessage;

  void _onCheckout() async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    final provider = widget.provider;
    final isCod = _selectedPaymentMethod == 'COD';

    // Ensure phone is never empty — fallback to Firebase Auth phone
    String safePhone = widget.customerPhone;
    if (safePhone.isEmpty) {
      safePhone = AuthService.cleanIndianMobile(
        AuthService().currentUser?.phoneNumber ?? '',
      );
    }
    if (safePhone.isEmpty) {
      setState(() {
        _isProcessing = false;
        _errorMessage = 'Phone number not found. Please update your profile.';
      });
      return;
    }

    final order = await provider.placeOrder(
      customerId: 'user_$safePhone',
      customerName: widget.customerName.isNotEmpty
          ? widget.customerName
          : 'Customer',
      customerMobile: safePhone,
      customerEmail: widget.customerEmail,
      paymentMethod: _selectedPaymentMethod,
    );

    if (order == null) {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = provider.errorMessage ?? 'Failed to place order';
      });
      return;
    }

    if (isCod) {
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onOrderPlaced(order);
    } else {
      if (!mounted) return;
      Navigator.of(context).pop();
      PaymentProcessingScreen.start(
        context,
        order: order,
        settings: provider.settings,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final pricing = provider.currentPricing;
    final settings = provider.settings;
    final corp = provider.selectedCorporate;
    final cp = provider.selectedCollectionPoint;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Order Breakdown',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          Text(
            'Delivery to ${corp?.companyName ?? ''} • ${cp?.name ?? ''}',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),

          // Itemized Line Items
          if (pricing.mealItems.isNotEmpty) ...[
            ...pricing.mealItems.map(
              (m) => _buildSummaryRow(
                label:
                    '${m.quantity}x ${m.name} @ ₹${m.unitPrice.toStringAsFixed(0)}',
                value: '₹${m.totalPrice.toStringAsFixed(0)}',
              ),
            ),
          ] else if (pricing.orderItemsType == 'ADDONS_ONLY') ...[
            _buildSummaryRow(
              label: 'Base Meals',
              value: 'None (Add-ons Only)',
              valueColor: AppColors.textSecondary,
            ),
          ],

          if (pricing.addonItems.isNotEmpty) ...[
            ...pricing.addonItems.map(
              (a) => _buildSummaryRow(
                label:
                    '${a.quantity}x ${a.name} @ ₹${a.price.toStringAsFixed(0)}',
                value: '+₹${a.totalPrice.toStringAsFixed(0)}',
                isAccent: true,
              ),
            ),
          ],

          if (pricing.freeQuantity > 0)
            _buildSummaryRow(
              label: 'Free Promo Meals (20+1 Offer)',
              value: '+${pricing.freeQuantity} FREE',
              valueColor: AppColors.vegGreen,
            ),

          if (pricing.discount > 0)
            _buildSummaryRow(
              label: 'Special Discount',
              value: '-₹${pricing.discount.toStringAsFixed(0)}',
              valueColor: AppColors.vegGreen,
            ),

          _buildSummaryRow(
            label: 'Delivery Fee',
            value: 'FREE (Corporate Drop-Off)',
            valueColor: AppColors.primaryGreen,
          ),

          const SizedBox(height: 8),
          const Divider(),
          const SizedBox(height: 8),

          // Grand Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Payable Amount',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    '${pricing.totalQuantity} total item${pricing.totalQuantity == 1 ? "" : "s"} for ${provider.selectedLunchDate}',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              Text(
                '₹${pricing.totalAmount.toStringAsFixed(0)}',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryGreen,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Payment Method Selector
          Text(
            'Select Payment Method',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),

          Row(
            children: [
              if (settings.enableCashfreePayment)
                Expanded(
                  child: _buildPaymentMethodTile(
                    title: 'Online Pay',
                    subtitle: 'UPI / Cards',
                    icon: Icons.credit_card_rounded,
                    isSelected: _selectedPaymentMethod == 'CASHFREE',
                    onTap: () =>
                        setState(() => _selectedPaymentMethod = 'CASHFREE'),
                  ),
                ),
              if (settings.enableCashfreePayment && settings.enableCodPayment)
                const SizedBox(width: 10),
              if (settings.enableCodPayment)
                Expanded(
                  child: _buildPaymentMethodTile(
                    title: 'Cash on Delivery',
                    subtitle: 'Pay at Desk',
                    icon: Icons.payments_outlined,
                    isSelected: _selectedPaymentMethod == 'COD',
                    onTap: () => setState(() => _selectedPaymentMethod = 'COD'),
                  ),
                ),
            ],
          ),

          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: AppColors.nonVegRed,
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Pay Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : _onCheckout,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: _isProcessing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text(
                      _selectedPaymentMethod == 'COD'
                          ? 'Confirm COD Order • ₹${pricing.totalAmount.toStringAsFixed(0)}'
                          : 'Pay with Cashfree • ₹${pricing.totalAmount.toStringAsFixed(0)}',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow({
    required String label,
    required String value,
    Color? valueColor,
    bool isAccent = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: isAccent ? AppColors.textDark : AppColors.textSecondary,
              fontWeight: isAccent ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: valueColor ?? AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.shade50 : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primaryGreen : AppColors.borderLight,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected
                  ? AppColors.primaryGreen
                  : AppColors.textSecondary,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? AppColors.primaryGreen
                          : AppColors.textDark,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/constants.dart';
import 'legal_shared.dart';

class RefundsCancellationsScreen extends StatelessWidget {
  const RefundsCancellationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LegalScaffold(
      title: 'Refunds & Cancellations',
      children: [
        const LegalIdentificationBanner(
          subtitle: 'Order Cancellation & Refund Policy',
          extraChildren: [
            BannerMetaRow(label: 'Operator', value: LegalInfo.businessName),
            BannerMetaRow(label: 'Customer Help Desk', value: LegalInfo.supportPhoneDisplay),
            BannerMetaRow(label: 'Support Email', value: LegalInfo.supportEmail),
          ],
        ),

        // 1. Cancellation Request Window
        LegalSectionCard(
          title: '1. Cancellation Request Window (1 Day)',
          icon: Icons.event_busy_rounded,
          child: Text(
            'Cancellations are only considered if requested within 1 day of placing the order, and cannot be accepted once the order has been dispatched or is out for delivery.',
            style: legalBodyStyle(),
          ),
        ),

        // 2. Perishable Items Exception
        LegalSectionCard(
          title: '2. Perishable Items Exception',
          icon: Icons.lunch_dining_rounded,
          iconColor: AppColors.logoOrange,
          child: Text(
            'Cancellation requests are not accepted for perishable food and lunch items after dispatch, unless the delivered food quality is established to be unsatisfactory.',
            style: legalBodyStyle(),
          ),
        ),

        // 3. Damaged or Defective Items
        LegalSectionCard(
          title: '3. Damaged or Defective Items (1 Day)',
          icon: Icons.report_problem_rounded,
          iconColor: AppColors.warningOrange,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Please report any food quality, packaging damage, or order mismatch issues within 1 day of receipt to our support team at ${LegalInfo.supportPhoneDisplay} or ${LegalInfo.supportEmail}.',
                style: legalBodyStyle(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.call_rounded, size: 16, color: AppColors.primaryGreen),
                    label: Text(
                      'Call ${LegalInfo.supportPhoneDisplay}',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    backgroundColor: AppColors.surfaceMuted,
                    side: const BorderSide(color: AppColors.borderLight),
                    onPressed: () => launchLegalUri(
                      context,
                      Uri(scheme: 'tel', path: LegalInfo.supportPhoneDial),
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.email_rounded, size: 16, color: AppColors.logoOrange),
                    label: Text(
                      'Email Support',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    backgroundColor: AppColors.surfaceMuted,
                    side: const BorderSide(color: AppColors.borderLight),
                    onPressed: () => launchLegalUri(
                      context,
                      Uri(
                        scheme: 'mailto',
                        path: LegalInfo.supportEmail,
                        queryParameters: {'subject': 'OneLunch Order Issue / Refund Request'},
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 4. General Refund Processing Time
        LegalSectionCard(
          title: '4. General Refund Processing Time (7 Days)',
          icon: Icons.schedule_rounded,
          child: Text(
            'Approved general refunds are processed within 7 days to the original mode of payment.',
            style: legalBodyStyle(),
          ),
        ),

        // 5. Weekly Corporate Meal Booking Cancellations & Refunds
        LegalSectionCard(
          title: '5. Weekly Corporate Meal Booking Cancellations & Refunds',
          icon: Icons.date_range_rounded,
          iconColor: AppColors.primaryGreen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LegalBulletItem(
                lead: 'Future Dates Only:',
                text:
                    'Customers who book meals weekly can cancel and request a refund for future delivery dates only (current date and past date orders cannot be cancelled or refunded).',
              ),
              const LegalBulletItem(
                lead: 'Help Desk Contact:',
                text:
                    'Contact the Customer Help Desk at ${LegalInfo.supportPhoneDisplay} to request cancellation of eligible future weekly meal bookings.',
              ),
              const LegalBulletItem(
                lead: 'Refund Timeline & Service Charge:',
                text:
                    'Approved weekly booking refunds are credited within 3 business days, with a standard 20% service charge deducted from the refunded meal amount.',
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.logoCream,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.logoGold.withOpacity(0.7)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.logoOrange),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Weekly booking cancellations apply to future delivery dates only (3 business days credit • 20% service charge deduction).',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

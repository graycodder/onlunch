import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/constants.dart';
import 'legal_shared.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LegalScaffold(
      title: 'Privacy Policy',
      children: [
        // Highlighted App & Developer Identification Banner
        LegalIdentificationBanner(
          subtitle: 'App & Developer Identification',
          extraChildren: [
            const BannerMetaRow(label: 'App Name', value: LegalInfo.appName),
            const BannerMetaRow(
              label: 'Developer / Legal Entity',
              value: '${LegalInfo.businessName} (Sole Proprietor: ${LegalInfo.proprietor})',
            ),
            const BannerMetaRow(label: 'Website Platform', value: LegalInfo.websiteUrl),
            const BannerMetaRow(label: 'Support Email', value: LegalInfo.supportEmail),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => launchLegalUri(
                  context,
                  Uri.parse(LegalInfo.privacyPolicyUrl),
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(
                  'View Online Policy',
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.logoGold,
                  foregroundColor: AppColors.darkGreen,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),

        // 1. Introduction
        LegalSectionCard(
          title: '1. Introduction',
          icon: Icons.privacy_tip_rounded,
          child: Text(
            'This Privacy Policy explains how ${LegalInfo.businessName} (owned and operated by sole proprietor ${LegalInfo.proprietor}) collects, uses, shares, and protects your personal data through the ${LegalInfo.appName} mobile application and our website ${LegalInfo.websiteUrl} in compliance with applicable Indian data protection laws, including the Information Technology Act, 2000 and related rules.',
            style: legalBodyStyle(),
          ),
        ),

        // 2. Information Collection
        const LegalSectionCard(
          title: '2. Information Collection',
          icon: Icons.folder_shared_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LegalBulletItem(
                lead: 'Contact & Account Details:',
                text:
                    'Full name, mobile number, email ID, corporate/office name, and designated delivery collection point.',
              ),
              LegalBulletItem(
                lead: 'Order & Payment Details:',
                text:
                    'Meal selections, order history, and payment transaction references processed securely via Cashfree Payments. We do not store debit/credit card numbers, CVV, or UPI PINs.',
              ),
              LegalBulletItem(
                lead: 'Device & Technical Information:',
                text:
                    'Device model, operating system version, app version, and IP address used strictly for order verification, fraud prevention, and customer support.',
              ),
            ],
          ),
        ),

        // 3. Usage of Personal Data
        const LegalSectionCard(
          title: '3. Usage of Personal Data',
          icon: Icons.settings_suggest_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LegalBulletItem(text: 'Fulfilling daily and weekly corporate lunch orders.'),
              LegalBulletItem(text: 'Processing online and Cash on Delivery (COD) payments and refunds.'),
              LegalBulletItem(text: 'Coordinating timely meal deliveries to your office collection point.'),
              LegalBulletItem(text: 'Providing customer support, troubleshooting technical issues, and preventing fraudulent transactions.'),
            ],
          ),
        ),

        // 4. Sharing of Personal Data
        LegalSectionCard(
          title: '4. Sharing of Personal Data',
          icon: Icons.share_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'We never sell your personal data. Information is shared strictly on a need-to-know basis with:',
                style: legalBodyStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              const LegalBulletItem(
                lead: 'Google Firebase:',
                text: 'Secure cloud authentication, database storage, and notifications.',
              ),
              const LegalBulletItem(
                lead: 'Cashfree Payments:',
                text: 'Authorized payment gateway processing online UPI/card/netbanking transactions.',
              ),
              const LegalBulletItem(
                lead: 'Delivery Personnel:',
                text: 'Customer name, phone number, and office collection point strictly for completing delivery.',
              ),
              const LegalBulletItem(
                lead: 'Legal Authorities:',
                text: 'When required by applicable law, court order, or government regulation.',
              ),
            ],
          ),
        ),

        // 5. Security Precautions, Data Retention & Account Deletion
        LegalSectionCard(
          title: '5. Security, Data Retention & Account Deletion',
          icon: Icons.security_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'All data transmitted between the ${LegalInfo.appName} app, ${LegalInfo.websiteUrl}, and our cloud servers is protected using industry-standard HTTPS/TLS encryption. We retain order and transaction records only as long as necessary to fulfill services and comply with statutory tax/accounting obligations.',
                style: legalBodyStyle(),
              ),
              const SizedBox(height: 8),
              Text(
                'You may request account and personal data deletion at any time via app settings or by emailing ${LegalInfo.supportEmail}.',
                style: legalBodyStyle(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),

        // 6. Children's Privacy
        LegalSectionCard(
          title: "6. Children's Privacy",
          icon: Icons.child_care_rounded,
          child: Text(
            'Our services and the ${LegalInfo.appName} application are intended for working professionals and corporate users and are not directed to individuals under 18 years of age. We do not knowingly collect personal information from minors.',
            style: legalBodyStyle(),
          ),
        ),

        // 7. Your Rights & Consent Withdrawal
        LegalSectionCard(
          title: '7. Your Rights & Consent Withdrawal',
          icon: Icons.fact_check_rounded,
          child: Text(
            'You have the right to access and update your profile information or withdraw consent for personal data processing at any time by contacting our Grievance Officer using the contact details below. Note that withdrawing consent may limit our ability to process active lunch orders.',
            style: legalBodyStyle(),
          ),
        ),

        // 8. Grievance Officer & Developer Contact
        LegalSectionCard(
          title: '8. Grievance Officer & Developer Contact',
          icon: Icons.contact_mail_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LegalBulletItem(lead: 'App Name:', text: LegalInfo.appName),
              const LegalBulletItem(
                lead: 'Developer / Legal Entity:',
                text: '${LegalInfo.businessName} (Proprietor: ${LegalInfo.proprietor})',
              ),
              const LegalBulletItem(lead: 'Address:', text: LegalInfo.grievanceAddress),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.phone_rounded, size: 16, color: AppColors.primaryGreen),
                    label: Text(
                      '${LegalInfo.supportPhoneDisplay} (${LegalInfo.grievanceHours})',
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500),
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
                      LegalInfo.supportEmail,
                      style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                    backgroundColor: AppColors.surfaceMuted,
                    side: const BorderSide(color: AppColors.borderLight),
                    onPressed: () => launchLegalUri(
                      context,
                      Uri(scheme: 'mailto', path: LegalInfo.supportEmail),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

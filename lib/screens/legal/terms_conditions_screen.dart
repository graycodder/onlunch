import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/constants.dart';
import 'legal_shared.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  static const List<({String title, String body})> _terms = [
    (
      title: '1. Account Responsibility',
      body:
          'You agree to provide true, accurate, current, and complete information during registration and while placing orders on ${LegalInfo.appName}, and you are solely responsible for all activities conducted through your registered account.',
    ),
    (
      title: '2. Warranty Disclaimer',
      body:
          'Neither we nor any third parties provide any warranty or guarantee as to the accuracy, timeliness, performance, completeness, or suitability of the information and services offered through this platform for any particular purpose, to the fullest extent permitted by law.',
    ),
    (
      title: '3. Risk & Discretion',
      body:
          'Your use of the ${LegalInfo.appName} mobile application and ${LegalInfo.websiteUrl} is entirely at your own risk and discretion. You are responsible for ensuring that any meals or services ordered meet your specific dietary and office requirements.',
    ),
    (
      title: '4. Intellectual Property',
      body:
          'All content, branding, trademarks, logos, layouts, graphics, and software included in the ${LegalInfo.appName} mobile app and web platform are proprietary to ${LegalInfo.businessName}. You may not claim any intellectual property rights or reproduce them without prior written permission.',
    ),
    (
      title: '5. Unauthorized Use',
      body:
          'Unauthorized use, reverse engineering, scraping, or misuse of the platform or its services may give rise to a claim for damages and/or constitute a criminal offense under applicable laws.',
    ),
    (
      title: '6. Charges & Payments',
      body:
          'You agree to pay all applicable meal charges, add-on prices, taxes, and service fees associated with orders placed through your account using Cashfree Payments or Cash on Delivery (COD) where enabled.',
    ),
    (
      title: '7. Lawful Conduct',
      body:
          'You agree not to use the ${LegalInfo.appName} platform or services for any purpose that is unlawful, illegal, fraudulent, or prohibited by these Terms & Conditions or applicable Indian or local laws.',
    ),
    (
      title: '8. Third-Party Links',
      body:
          'The platform may contain links to third-party services such as payment gateways or store portals. Once you navigate to external sites, you are governed by the terms of use and privacy policies of those third parties.',
    ),
    (
      title: '9. Binding Contract',
      body:
          'By initiating a meal order or payment transaction on the ${LegalInfo.appName} platform, you enter into a legally binding and enforceable contract with ${LegalInfo.businessName} for the supply of the ordered items.',
    ),
    (
      title: '10. Indemnification',
      body:
          'You agree to indemnify and hold harmless ${LegalInfo.businessName}, its proprietor, affiliates, and delivery partners from any claims, demands, penalties, or actions arising out of your breach of these Terms or violation of any law or third-party rights.',
    ),
    (
      title: '11. Force Majeure',
      body:
          '${LegalInfo.businessName} shall not be liable for any failure or delay in performance or meal delivery resulting from events beyond reasonable control, including natural disasters, severe weather, strikes, public restrictions, or technical outages.',
    ),
    (
      title: '12. Governing Law',
      body:
          'These Terms & Conditions and any dispute or claim arising out of or in connection with them shall be governed by and construed strictly in accordance with the laws of India.',
    ),
    (
      title: '13. Jurisdiction',
      body:
          'All disputes arising out of or in connection with these Terms shall be subject to the exclusive jurisdiction of the courts in Ernakulam, Kerala.',
    ),
    (
      title: '14. Communication',
      body:
          'All concerns, queries, or communications relating to these Terms must be sent using the official contact details provided in the app: ${LegalInfo.supportEmail} or ${LegalInfo.supportPhoneDisplay}.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LegalScaffold(
      title: 'Terms & Conditions',
      children: [
        const LegalIdentificationBanner(
          subtitle: 'Official Terms of Use',
          extraChildren: [
            BannerMetaRow(
              label: 'Owner & Operator',
              value: '${LegalInfo.businessName} (Sole Proprietor: ${LegalInfo.proprietor})',
            ),
            BannerMetaRow(label: 'Platforms', value: '${LegalInfo.appName} App & ${LegalInfo.websiteUrl}'),
          ],
        ),

        // Electronic Record Notice
        LegalSectionCard(
          title: 'Electronic Record Notice',
          icon: Icons.description_rounded,
          child: Text(
            'This document is an electronic record published in accordance with the Information Technology Act, 2000 and Rule 3(1) of the Information Technology (Intermediaries Guidelines) Rules, 2011, applicable to ${LegalInfo.websiteUrl} and the ${LegalInfo.appName} mobile application.',
            style: legalBodyStyle(),
          ),
        ),

        // Platform Ownership
        LegalSectionCard(
          title: 'Platform Ownership',
          icon: Icons.storefront_rounded,
          child: Text(
            'The ${LegalInfo.appName} mobile application and ${LegalInfo.websiteUrl} are owned and operated by ${LegalInfo.businessName} (Sole Proprietor: ${LegalInfo.proprietor}), with its registered office at ${LegalInfo.shortOfficeAddress}.',
            style: legalBodyStyle(),
          ),
        ),

        // Key Terms 1-14
        LegalSectionCard(
          title: 'Key Terms of Use (1–14)',
          icon: Icons.gavel_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _terms.map((term) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      term.title,
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(term.body, style: legalBodyStyle()),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

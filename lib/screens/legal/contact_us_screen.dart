import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/constants.dart';
import 'legal_shared.dart';

class ContactUsScreen extends StatelessWidget {
  const ContactUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LegalScaffold(
      title: 'Contact Us',
      children: [
        const LegalIdentificationBanner(
          subtitle: 'Customer Support & Official Entity Details',
          extraChildren: [
            BannerMetaRow(label: 'Business Name', value: LegalInfo.businessName),
            BannerMetaRow(label: 'App Name', value: LegalInfo.appName),
            BannerMetaRow(label: 'Proprietor / Owner', value: LegalInfo.proprietor),
          ],
        ),

        // Quick Tappable Support Actions
        LegalSectionCard(
          title: 'Customer Support',
          icon: Icons.support_agent_rounded,
          child: Column(
            children: [
              _ContactActionTile(
                icon: Icons.phone_in_talk_rounded,
                iconBg: AppColors.primaryGreen.withOpacity(0.1),
                iconColor: AppColors.primaryGreen,
                label: 'Customer Support Phone',
                value: LegalInfo.supportPhoneDisplay,
                helperText: 'Tap to call',
                onTap: () => launchLegalUri(
                  context,
                  Uri(scheme: 'tel', path: LegalInfo.supportPhoneDial),
                  fallbackMessage: 'Please dial ${LegalInfo.supportPhoneDisplay}',
                ),
              ),
              const Divider(height: 22, color: AppColors.borderLight),
              _ContactActionTile(
                icon: Icons.email_rounded,
                iconBg: AppColors.logoOrange.withOpacity(0.12),
                iconColor: AppColors.logoOrange,
                label: 'Official Email',
                value: LegalInfo.supportEmail,
                helperText: 'Tap to email',
                onTap: () => launchLegalUri(
                  context,
                  Uri(
                    scheme: 'mailto',
                    path: LegalInfo.supportEmail,
                    queryParameters: {'subject': 'OneLunch App Support'},
                  ),
                  fallbackMessage: 'Please email ${LegalInfo.supportEmail}',
                ),
              ),
              const Divider(height: 22, color: AppColors.borderLight),
              _ContactActionTile(
                icon: Icons.language_rounded,
                iconBg: AppColors.accentGreen.withOpacity(0.15),
                iconColor: AppColors.primaryGreen,
                label: 'Official Website',
                value: LegalInfo.websiteUrl,
                helperText: 'Tap to visit',
                onTap: () => launchLegalUri(
                  context,
                  Uri.parse(LegalInfo.websiteUrl),
                ),
              ),
            ],
          ),
        ),

        // Registered Office & Business Hours
        LegalSectionCard(
          title: 'Office & Business Hours',
          icon: Icons.location_on_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoBlock(
                label: 'Registered Office Address',
                value: LegalInfo.registeredAddress,
                icon: Icons.apartment_rounded,
              ),
              const SizedBox(height: 14),
              const _InfoBlock(
                label: 'Business Hours',
                value: LegalInfo.businessHours,
                icon: Icons.access_time_filled_rounded,
              ),
            ],
          ),
        ),

        // Official Registrations Card
        LegalSectionCard(
          title: 'Official Registrations',
          icon: Icons.verified_rounded,
          iconColor: AppColors.logoGoldDeep,
          child: Column(
            children: [
              _RegistrationBadge(
                title: 'MSME Udyam Registration',
                code: LegalInfo.udyamNumber,
                icon: Icons.business_center_rounded,
              ),
              const SizedBox(height: 10),
              _RegistrationBadge(
                title: 'FSSAI License',
                code: LegalInfo.fssaiLicense,
                icon: Icons.restaurant_menu_rounded,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ContactActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final String helperText;
  final VoidCallback onTap;

  const _ContactActionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.helperText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Text(
                helperText,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoBlock({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primaryGreen),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(value, style: legalBodyStyle()),
            ],
          ),
        ),
      ],
    );
  }
}

class _RegistrationBadge extends StatelessWidget {
  final String title;
  final String code;
  final IconData icon;

  const _RegistrationBadge({
    required this.title,
    required this.code,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.logoCream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.logoGold.withOpacity(0.7)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.logoGoldDeep),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  code,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/constants.dart';
import 'contact_us_screen.dart';
import 'privacy_policy_screen.dart';
import 'refunds_cancellations_screen.dart';
import 'terms_conditions_screen.dart';

class LegalMenuItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final WidgetBuilder builder;

  const LegalMenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.builder,
  });
}

/// Single source of truth for the four Legal, Policies & Support entries.
final List<LegalMenuItem> legalMenuItems = [
  LegalMenuItem(
    title: 'Contact Us',
    subtitle: 'Customer support phone, email & registered office',
    icon: Icons.support_agent_rounded,
    iconColor: AppColors.primaryGreen,
    builder: (_) => const ContactUsScreen(),
  ),
  LegalMenuItem(
    title: 'Privacy Policy',
    subtitle: 'Data collection, usage, sharing & account deletion',
    icon: Icons.privacy_tip_rounded,
    iconColor: AppColors.primaryGreen,
    builder: (_) => const PrivacyPolicyScreen(),
  ),
  LegalMenuItem(
    title: 'Terms & Conditions',
    subtitle: 'Official platform terms of use (IT Act, 2000)',
    icon: Icons.gavel_rounded,
    iconColor: AppColors.logoGoldDeep,
    builder: (_) => const TermsConditionsScreen(),
  ),
  LegalMenuItem(
    title: 'Refunds & Cancellations',
    subtitle: 'Daily & weekly meal cancellation and refund rules',
    icon: Icons.currency_rupee_rounded,
    iconColor: AppColors.logoOrange,
    builder: (_) => const RefundsCancellationsScreen(),
  ),
];

/// Material 3 card section displaying the 4 Legal, Policies & Support entries (used in ProfileScreen).
class LegalSupportProfileSection extends StatelessWidget {
  const LegalSupportProfileSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Legal, Policies & Support',
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Column(
            children: List.generate(legalMenuItems.length, (index) {
              final item = legalMenuItems[index];
              final isLast = index == legalMenuItems.length - 1;
              return Column(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: item.iconColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, color: item.iconColor, size: 20),
                    ),
                    title: Text(
                      item.title,
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                    subtitle: Text(
                      item.subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: item.builder),
                      );
                    },
                  ),
                  if (!isLast)
                    const Divider(height: 1, indent: 56, endIndent: 14, color: AppColors.borderLight),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}

/// Drawer section displaying the 4 Legal, Policies & Support entries.
class LegalSupportDrawerSection extends StatelessWidget {
  const LegalSupportDrawerSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 16),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Text(
            'LEGAL, POLICIES & SUPPORT',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        ...legalMenuItems.map(
          (item) => ListTile(
            dense: true,
            leading: Icon(item.icon, color: item.iconColor, size: 21),
            title: Text(
              item.title,
              style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w500),
            ),
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(builder: item.builder),
              );
            },
          ),
        ),
      ],
    );
  }
}

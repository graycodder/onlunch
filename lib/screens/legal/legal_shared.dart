import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/constants.dart';

/// Official Rinus Food Products & OneLunch legal, support, and regulatory details.
class LegalInfo {
  static const String appName = 'OneLunch';
  static const String businessName = 'Rinus Food Products';
  static const String proprietor = 'Mary Pauly';
  static const String supportPhoneDisplay = '+91 9995226139';
  static const String supportPhoneDial = '+919995226139';
  static const String supportEmail = 'rinusfoodproducts@gmail.com';
  static const String websiteUrl = 'https://rinusfoods.com';
  static const String privacyPolicyUrl = 'https://rinusfoods.com/privacy-policy';
  static const String registeredAddress =
      '19/B, Kattikattu House, Chellanam P O, Palluruthy, Near St Sebastians Church, Kochi, Ernakulam, Kerala - 682008';
  static const String shortOfficeAddress =
      '19/B, Kattikattu House, Chellanam P O, Palluruthy, Kochi, Ernakulam, Kerala - 682008';
  static const String grievanceAddress =
      '19/B, Kattikattu House, Chellanam P O, Palluruthy, Kochi - 682008, Kerala, India';
  static const String businessHours = 'Monday to Saturday: 9:00 AM - 6:00 PM IST';
  static const String grievanceHours = 'Mon - Fri: 9:00 - 18:00';
  static const String udyamNumber = 'UDYAM-KL-02-0167236';
  static const String fssaiLicense = '21325185001095';
}

/// Launches a tel:, mailto:, or https: URI safely with a user-friendly fallback snackbar.
Future<void> launchLegalUri(
  BuildContext context,
  Uri uri, {
  String? fallbackMessage,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            fallbackMessage ?? 'Unable to open ${uri.toString()} on this device.',
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
    }
  } catch (_) {
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          fallbackMessage ?? 'Unable to open ${uri.toString()} on this device.',
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }
}

/// Shared Scaffold layout matching OneLunch Material 3 theme.
class LegalScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const LegalScaffold({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppColors.primaryGreen,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Clean Material 3 card for policy/legal sections.
class LegalSectionCard extends StatelessWidget {
  final String? title;
  final IconData? icon;
  final Color? iconColor;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const LegalSectionCard({
    super.key,
    this.title,
    this.icon,
    this.iconColor,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.cardBg,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: (iconColor ?? AppColors.primaryGreen).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        icon,
                        size: 18,
                        color: iconColor ?? AppColors.primaryGreen,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      title!,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Highlighted brand & developer identification banner.
class LegalIdentificationBanner extends StatelessWidget {
  final String subtitle;
  final List<Widget>? extraChildren;

  const LegalIdentificationBanner({
    super.key,
    required this.subtitle,
    this.extraChildren,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryGreen, AppColors.darkGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.logoGold.withOpacity(0.5), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGreen.withOpacity(0.18),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.logoGold, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/rinus_logo_badge.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.verified_user_rounded,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LegalInfo.appName,
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.logoGold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (extraChildren != null && extraChildren!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(color: Colors.white.withOpacity(0.2), height: 1),
            const SizedBox(height: 12),
            ...extraChildren!,
          ],
        ],
      ),
    );
  }
}

/// Key-value row used inside dark identification banners.
class BannerMetaRow extends StatelessWidget {
  final String label;
  final String value;

  const BannerMetaRow({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: RichText(
        text: TextSpan(
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            height: 1.45,
            color: Colors.white.withOpacity(0.92),
          ),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.logoGold,
              ),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

/// Readable body paragraph style for legal documents.
TextStyle legalBodyStyle({Color color = AppColors.textDark, FontWeight fontWeight = FontWeight.normal}) {
  return GoogleFonts.poppins(
    fontSize: 13,
    height: 1.6,
    color: color,
    fontWeight: fontWeight,
  );
}

/// Clean bullet point row with optional bold prefix.
class LegalBulletItem extends StatelessWidget {
  final String? lead;
  final String text;
  final Color bulletColor;

  const LegalBulletItem({
    super.key,
    this.lead,
    required this.text,
    this.bulletColor = AppColors.primaryGreen,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: bulletColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: legalBodyStyle(),
                children: [
                  if (lead != null)
                    TextSpan(
                      text: '$lead ',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  TextSpan(text: text),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

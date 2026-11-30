import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/constants.dart';
import '../../models/corporate_lunch_settings.dart';
import '../../services/force_update_service.dart';

class ForceUpdateScreen extends StatelessWidget {
  final CorporateLunchSettings settings;
  final String currentVersion;
  final int currentBuildNumber;

  const ForceUpdateScreen({
    super.key,
    required this.settings,
    required this.currentVersion,
    required this.currentBuildNumber,
  });

  Future<void> _launchStore(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    String storeUrl = '';
    try {
      if (Platform.isIOS) {
        storeUrl = settings.oneLunchIosStoreUrl.trim();
      } else {
        storeUrl = settings.oneLunchAndroidStoreUrl.trim();
        if (storeUrl.isEmpty) {
          final pkg = await ForceUpdateService().getPackageInfo();
          storeUrl = 'https://play.google.com/store/apps/details?id=${pkg.packageName}';
        }
      }

      if (storeUrl.isNotEmpty) {
        final uri = Uri.parse(storeUrl);
        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched) {
          _showFallback(messenger);
        }
      } else {
        _showFallback(messenger);
      }
    } catch (_) {
      _showFallback(messenger);
    }
  }

  void _showFallback(ScaffoldMessengerState? messenger) {
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          'Please open Google Play Store / App Store to download the latest OneLunch update.',
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = settings.oneLunchUpdateTitle.isNotEmpty
        ? settings.oneLunchUpdateTitle
        : 'Update Required';
    final message = settings.oneLunchUpdateMessage.isNotEmpty
        ? settings.oneLunchUpdateMessage
        : 'A new version of OneLunch is available. Please update the app to continue ordering.';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.darkGreen,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: [
                const Spacer(),

                // Animated/Styled App Icon Badge
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withOpacity(0.4),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.logoGold, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'assets/images/rinus_logo_badge.png',
                        width: 64,
                        height: 64,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.system_update_rounded,
                          size: 48,
                          color: AppColors.logoGold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Title
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),

                // Description
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    height: 1.5,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
                const SizedBox(height: 24),

                // Version comparison pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.15)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Installed: v$currentVersion',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.logoGold),
                      const SizedBox(width: 10),
                      Text(
                        'Latest: v${settings.oneLunchLatestVersion}',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.logoGold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Update Now Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => _launchStore(context),
                    icon: const Icon(Icons.download_rounded, color: AppColors.darkGreen),
                    label: Text(
                      'Update Now',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkGreen,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.logoGold,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

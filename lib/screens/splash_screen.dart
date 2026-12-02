import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/constants.dart';
import '../models/corporate_lunch_settings.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import '../services/force_update_service.dart';
import '../services/push_notification_service.dart';
import 'auth/phone_login_screen.dart';
import 'force_update/force_update_screen.dart';
import 'home/daily_order_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );

    _animController.forward();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await FirebaseService().initialize();

    // Check mandatory force update on launch (wrapped in try-catch for offline resilience)
    try {
      final snap = await FirebaseService().settingsRef.get().timeout(const Duration(seconds: 4));
      if (snap.exists && snap.value != null) {
        final map = Map<dynamic, dynamic>.from(snap.value as Map);
        final settings = CorporateLunchSettings.fromMap(map);

        if (settings.oneLunchForceUpdateEnabled && settings.oneLunchForceUpdateRequired) {
          final pkg = await ForceUpdateService().getPackageInfo();
          final currentBuild = int.tryParse(pkg.buildNumber) ?? 1;
          final needsByBuild = currentBuild < settings.oneLunchMinBuildNumber;
          final needsBySemver =
              ForceUpdateService.compareSemver(pkg.version, settings.oneLunchMinVersion) < 0;

          if (needsByBuild || needsBySemver) {
            if (!mounted) return;
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => ForceUpdateScreen(
                  settings: settings,
                  currentVersion: pkg.version,
                  currentBuildNumber: currentBuild,
                ),
              ),
            );
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('Splash force update check exception (safe fallback): $e');
    }

    await Future.delayed(const Duration(milliseconds: 1400));

    final cachedUser = await AuthService().getCachedUserProfile();
    if (!mounted) return;

    if (cachedUser != null && cachedUser['phone'] != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DailyOrderScreen()),
      );
      final pendingDest = PushNotificationService().consumePendingDestinationUrl();
      if (pendingDest != null && pendingDest.isNotEmpty) {
        final lower = pendingDest.toLowerCase();
        if (lower != '/' &&
            lower != '/corporate-lunch' &&
            lower != '/corporate-lunch/order') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            PushNotificationService().navigateToDestination(pendingDest);
          });
        }
      }
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
      );
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkGreen,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Rinus Emblem Logo
                Container(
                  width: 124,
                  height: 124,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Image.asset(
                      'assets/images/rinus_logo_badge.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.lunch_dining_rounded,
                        size: 64,
                        color: AppColors.logoGold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Brand Name
                Text(
                  AppConstants.appName,
                  style: GoogleFonts.poppins(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),

                // Tagline & Company
                Text(
                  'By ${AppConstants.companyName}',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.logoGold,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 8),

                Text(
                  'Corporate Lunch Ordering System',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 48),
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.logoGold),
                  strokeWidth: 2.5,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


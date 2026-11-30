import 'dart:async';
import 'dart:io';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/constants.dart';
import '../models/corporate_lunch_settings.dart';
import 'firebase_service.dart';

class ForceUpdateService with WidgetsBindingObserver {
  static final ForceUpdateService _instance = ForceUpdateService._internal();
  factory ForceUpdateService() => _instance;
  ForceUpdateService._internal();

  final FirebaseService _fb = FirebaseService();
  StreamSubscription<DatabaseEvent>? _settingsSubscription;
  GlobalKey<NavigatorState>? _navigatorKey;

  PackageInfo? _cachedPackageInfo;
  bool _isDialogOpen = false;
  bool _softUpdateDismissedThisSession = false;

  /// Compare two semantic versions. Returns:
  ///   < 0 if v1 < v2 (needs update)
  ///   0 if v1 == v2
  ///   > 0 if v1 > v2
  static int compareSemver(String v1, String v2) {
    String clean(String v) =>
        v.trim().replaceAll(RegExp(r'^v', caseSensitive: false), '').split('+').first;

    final parts1 = clean(v1).split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final parts2 = clean(v2).split('.').map((e) => int.tryParse(e) ?? 0).toList();

    final maxLen = parts1.length > parts2.length ? parts1.length : parts2.length;
    for (int i = 0; i < maxLen; i++) {
      final p1 = i < parts1.length ? parts1[i] : 0;
      final p2 = i < parts2.length ? parts2[i] : 0;
      if (p1 != p2) {
        return p1.compareTo(p2);
      }
    }
    return 0;
  }

  /// Read installed package info
  Future<PackageInfo> getPackageInfo() async {
    if (_cachedPackageInfo != null) return _cachedPackageInfo!;
    try {
      _cachedPackageInfo = await PackageInfo.fromPlatform();
    } catch (e) {
      debugPrint('Failed to read package info: $e');
      _cachedPackageInfo = PackageInfo(
        appName: AppConstants.appName,
        packageName: 'com.rinusfood.onelunch',
        version: '1.0.2',
        buildNumber: '3',
      );
    }
    return _cachedPackageInfo!;
  }

  /// Initialize real-time listener and app lifecycle observer
  void initialize(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
    WidgetsBinding.instance.removeObserver(this);
    WidgetsBinding.instance.addObserver(this);

    _settingsSubscription?.cancel();
    _settingsSubscription = _fb.settingsRef.onValue.listen(
      (event) {
        if (!event.snapshot.exists || event.snapshot.value == null) return;
        try {
          final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
          final settings = CorporateLunchSettings.fromMap(map);
          _evaluateUpdate(settings);
        } catch (e) {
          debugPrint('Error parsing settings in ForceUpdateService: $e');
        }
      },
      onError: (e) {
        debugPrint('Error in ForceUpdateService settings subscription: $e');
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Re-check update requirement when app resumes from background
      checkOnce();
    }
  }

  /// Manual one-time check
  Future<void> checkOnce() async {
    try {
      final snap = await _fb.settingsRef.get();
      if (snap.exists && snap.value != null) {
        final map = Map<dynamic, dynamic>.from(snap.value as Map);
        final settings = CorporateLunchSettings.fromMap(map);
        await _evaluateUpdate(settings);
      }
    } catch (e) {
      debugPrint('ForceUpdateService checkOnce exception (handled gracefully): $e');
    }
  }

  /// Core evaluation of RTDB settings vs installed version
  Future<void> _evaluateUpdate(CorporateLunchSettings settings) async {
    final pkg = await getPackageInfo();
    final currentBuild = int.tryParse(pkg.buildNumber) ?? 1;
    final currentVersion = pkg.version;

    final currentNavContext = _navigatorKey?.currentContext;
    if (currentNavContext == null || !currentNavContext.mounted) return;

    if (!settings.oneLunchForceUpdateEnabled) {
      if (_isDialogOpen) {
        Navigator.of(currentNavContext, rootNavigator: true).pop();
        _isDialogOpen = false;
      }
      return;
    }

    final needsUpdateByBuild = currentBuild < settings.oneLunchMinBuildNumber;
    final needsUpdateBySemver = compareSemver(currentVersion, settings.oneLunchMinVersion) < 0;
    final needsUpdate = needsUpdateByBuild || needsUpdateBySemver;

    if (!needsUpdate) {
      return;
    }

    final isMandatory = settings.oneLunchForceUpdateRequired;

    // For optional update, skip if user dismissed it during this session
    if (!isMandatory && _softUpdateDismissedThisSession) {
      return;
    }

    // Don't stack dialogs if already visible
    if (_isDialogOpen) {
      return;
    }

    _showUpdateDialog(
      context: currentNavContext,
      settings: settings,
      currentVersion: currentVersion,
      currentBuild: currentBuild,
      isMandatory: isMandatory,
    );
  }

  void _showUpdateDialog({
    required BuildContext context,
    required CorporateLunchSettings settings,
    required String currentVersion,
    required int currentBuild,
    required bool isMandatory,
  }) {
    _isDialogOpen = true;

    showDialog(
      context: context,
      barrierDismissible: !isMandatory,
      builder: (dialogContext) {
        return PopScope(
          canPop: !isMandatory,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon Header
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: isMandatory
                        ? AppColors.primaryGreen.withOpacity(0.12)
                        : Colors.amber.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      isMandatory
                          ? Icons.system_update_rounded
                          : Icons.new_releases_outlined,
                      size: 40,
                      color: isMandatory
                          ? AppColors.primaryGreen
                          : Colors.amber.shade800,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Title
                Text(
                  settings.oneLunchUpdateTitle.isNotEmpty
                      ? settings.oneLunchUpdateTitle
                      : 'Update Available',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),

                // Message
                Text(
                  settings.oneLunchUpdateMessage.isNotEmpty
                      ? settings.oneLunchUpdateMessage
                      : 'A new version of OneLunch is available. Please update the app to continue ordering.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),

                // Version Badge Card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Installed: v$currentVersion',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.primaryGreen),
                      const SizedBox(width: 8),
                      Text(
                        'Latest: v${settings.oneLunchLatestVersion}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Primary "Update Now" Action Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      final messenger = ScaffoldMessenger.maybeOf(dialogContext);
                      _launchStoreUrl(messenger, settings);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Update Now',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                // Optional "Later" Button
                if (!isMandatory) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: TextButton(
                      onPressed: () {
                        _softUpdateDismissedThisSession = true;
                        Navigator.of(dialogContext).pop();
                      },
                      child: Text(
                        'Later',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ).then((_) {
      _isDialogOpen = false;
    });
  }

  Future<void> _launchStoreUrl(ScaffoldMessengerState? messenger, CorporateLunchSettings settings) async {
    String storeUrl = '';
    try {
      if (Platform.isIOS) {
        storeUrl = settings.oneLunchIosStoreUrl.trim();
      } else {
        storeUrl = settings.oneLunchAndroidStoreUrl.trim();
        if (storeUrl.isEmpty) {
          final pkg = await getPackageInfo();
          storeUrl = 'https://play.google.com/store/apps/details?id=${pkg.packageName}';
        }
      }

      if (storeUrl.isNotEmpty) {
        final uri = Uri.parse(storeUrl);
        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched) {
          _showFallbackError(messenger);
        }
      } else {
        _showFallbackError(messenger);
      }
    } catch (e) {
      debugPrint('Error launching store url: $e');
      _showFallbackError(messenger);
    }
  }

  void _showFallbackError(ScaffoldMessengerState? messenger) {
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          'Please open Google Play Store / App Store to download the latest OneLunch update.',
          style: GoogleFonts.poppins(fontSize: 12),
        ),
        backgroundColor: AppColors.primaryGreen,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settingsSubscription?.cancel();
  }
}

import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/lunch_order_provider.dart';
import '../screens/corporate_enquiry/corporate_enquiry_screen.dart';
import '../screens/home/daily_order_screen.dart';
import '../screens/legal/contact_us_screen.dart';
import '../screens/legal/privacy_policy_screen.dart';
import '../screens/legal/refunds_cancellations_screen.dart';
import '../screens/legal/terms_conditions_screen.dart';
import '../screens/orders/my_orders_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/weekly/weekly_booking_screen.dart';
import 'auth_service.dart';
import 'firebase_service.dart';

/// Top-level background FCM handler. Must remain top-level and annotated for AOT tree-shaking.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseService().initialize();
  await PushNotificationService.ensureLocalNotificationsInitialized();

  // When backend sends a notification+data payload, Android OS automatically displays
  // the banner via android.notification.channelId. If a data-only push arrives, show it locally.
  if (message.notification == null && message.data.isNotEmpty) {
    await PushNotificationService().showLocalNotificationFromMessage(message);
  }
}

/// Configuration for one of OneLunch's three custom-sound Android notification channels.
class PushChannelConfig {
  final String id;
  final String name;
  final String description;
  final String soundResource;

  const PushChannelConfig({
    required this.id,
    required this.name,
    required this.description,
    required this.soundResource,
  });

  AndroidNotificationChannel toAndroidChannel() {
    return AndroidNotificationChannel(
      id,
      name,
      description: description,
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(soundResource),
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.notification,
    );
  }
}

class PushNotificationService {
  static final PushNotificationService _instance = PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  static const String _prefSubId = 'onelunch_push_subscription_id';
  static const String _prefSubCreatedAt = 'onelunch_push_created_at';
  static const String _prefPushEnabled = 'onelunch_push_enabled';

  static const PushChannelConfig channelOrderLunch = PushChannelConfig(
    id: 'channel_order_lunch',
    name: "Order Tomorrow's Lunch",
    description: "Daily reminders to order tomorrow's corporate lunch",
    soundResource: 'sound_order_lunch',
  );

  static const PushChannelConfig channelLunchArrived = PushChannelConfig(
    id: 'channel_lunch_arrived',
    name: 'Lunch Arrival Alerts',
    description: 'Notifications when your lunch delivery arrives or is on the way',
    soundResource: 'sound_lunch_arrived',
  );

  static const PushChannelConfig channelSeasonalOffer = PushChannelConfig(
    id: 'channel_seasonal_offer',
    name: 'Seasonal Offers & Specials',
    description: 'Promotions, festive menus, and special OneLunch offers',
    soundResource: 'sound_seasonal_offer',
  );

  static const List<PushChannelConfig> allChannels = [
    channelOrderLunch,
    channelLunchArrived,
    channelSeasonalOffer,
  ];

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static bool _localPluginInitialized = false;

  GlobalKey<NavigatorState>? _navigatorKey;
  bool _fcmListenersAttached = false;
  String? _pendingDestinationUrl;

  String? get pendingDestinationUrl => _pendingDestinationUrl;

  /// Clears and returns any cold-start destination URL queued from a notification tap.
  String? consumePendingDestinationUrl() {
    final url = _pendingDestinationUrl;
    _pendingDestinationUrl = null;
    return url;
  }

  /// Initializes flutter_local_notifications and ensures the 3 custom-sound Android channels exist.
  static Future<void> ensureLocalNotificationsInitialized({
    DidReceiveNotificationResponseCallback? onTap,
  }) async {
    if (!_localPluginInitialized) {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: onTap,
      );
      _localPluginInitialized = true;
    }

    final androidImpl = _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      for (final channel in allChannels) {
        await androidImpl.createNotificationChannel(channel.toAndroidChannel());
      }
    }
  }

  /// Full startup initialization: channels, OS permissions, foreground/tap handlers, and token sync.
  Future<void> initialize(GlobalKey<NavigatorState> navigatorKey) async {
    _navigatorKey = navigatorKey;

    try {
      await ensureLocalNotificationsInitialized(
        onTap: _handleLocalNotificationTap,
      );

      await _requestPermissions();

      // Ensure iOS shows foreground banners with sound as well
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      if (!_fcmListenersAttached) {
        _fcmListenersAttached = true;

        FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
        FirebaseMessaging.onMessageOpenedApp.listen(_handleRemoteNotificationTap);
        FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
          debugPrint('FCM token refreshed');
          await syncCachedUserSubscription(tokenOverride: newToken);
        });
      }

      // Check cold-start notification tap (FCM + Local Notifications)
      final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        final dest = _extractDestinationUrl(initialMessage.data);
        if (dest != null && dest.isNotEmpty) {
          _pendingDestinationUrl = dest;
        }
      } else {
        final launchDetails = await _localNotifications.getNotificationAppLaunchDetails();
        if (launchDetails != null &&
            launchDetails.didNotificationLaunchApp &&
            launchDetails.notificationResponse != null) {
          final dest = _extractDestinationFromPayload(
            launchDetails.notificationResponse!.payload,
          );
          if (dest != null && dest.isNotEmpty) {
            _pendingDestinationUrl = dest;
          }
        }
      }

      // Sync current token for cached user (if already logged in)
      await syncCachedUserSubscription();
    } catch (e) {
      debugPrint('PushNotificationService initialize error: $e');
    }
  }

  Future<void> _requestPermissions() async {
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      final androidImpl = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Notification permission request error: $e');
    }
  }

  /// Resolves the matching Android channel config from `message.data['channelId']`,
  /// `message.notification?.android?.channelId`, or `message.data['type']`.
  static PushChannelConfig resolveChannelConfig(RemoteMessage message) {
    final explicitChannel = (message.data['channelId'] ??
            message.data['channel_id'] ??
            message.notification?.android?.channelId ??
            '')
        .toString()
        .trim();

    for (final cfg in allChannels) {
      if (cfg.id == explicitChannel) {
        return cfg;
      }
    }

    final type = (message.data['type'] ?? message.data['notificationType'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    if (type.contains('arrived') ||
        type.contains('arrival') ||
        type.contains('deliver')) {
      return channelLunchArrived;
    }

    if (type.contains('offer') ||
        type.contains('special') ||
        type.contains('promo') ||
        type.contains('season')) {
      return channelSeasonalOffer;
    }

    if (type.contains('order') ||
        type.contains('tomorrow') ||
        type.contains('remind') ||
        type.contains('lunch')) {
      return channelOrderLunch;
    }

    return channelOrderLunch;
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final enabled = await isNotificationsEnabled();
    if (!enabled) return;
    await showLocalNotificationFromMessage(message);
  }

  /// Displays a local notification using the custom-sound Android channel for [message].
  Future<void> showLocalNotificationFromMessage(RemoteMessage message) async {
    final title = message.notification?.title ?? message.data['title']?.toString() ?? 'OneLunch';
    final body = message.notification?.body ?? message.data['body']?.toString() ?? '';
    if (title.isEmpty && body.isEmpty) return;

    final cfg = resolveChannelConfig(message);
    final notificationId = message.messageId?.hashCode ??
        DateTime.now().millisecondsSinceEpoch.remainder(0x7fffffff);

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        cfg.id,
        cfg.name,
        channelDescription: cfg.description,
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(cfg.soundResource),
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
      ),
    );

    await _localNotifications.show(
      id: notificationId,
      title: title,
      body: body,
      notificationDetails: details,
      payload: jsonEncode(message.data),
    );
  }

  void _handleRemoteNotificationTap(RemoteMessage message) {
    final dest = _extractDestinationUrl(message.data);
    navigateToDestination(dest);
  }

  void _handleLocalNotificationTap(NotificationResponse response) {
    final dest = _extractDestinationFromPayload(response.payload);
    navigateToDestination(dest);
  }

  String? _extractDestinationFromPayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        return _extractDestinationUrl(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  String? _extractDestinationUrl(Map<String, dynamic> data) {
    final raw = data['destinationUrl'] ?? data['destination_url'] ?? data['route'];
    if (raw == null) return null;
    final val = raw.toString().trim();
    return val.isEmpty ? null : val;
  }

  /// Navigates to the OneLunch screen matching [destinationUrl] from `message.data['destinationUrl']`.
  Future<void> navigateToDestination(String? destinationUrl) async {
    if (destinationUrl == null || destinationUrl.trim().isEmpty) return;
    final nav = _navigatorKey?.currentState;
    if (nav == null) {
      _pendingDestinationUrl = destinationUrl;
      return;
    }

    final normalized = destinationUrl.trim().toLowerCase();
    final profile = await AuthService().getCachedUserProfile();
    final phone = (profile?['phone'] ?? '').toString();
    final name = (profile?['name'] ?? 'Colleague').toString();
    final email = (profile?['email'] ?? '').toString();

    if (normalized.contains('weekly')) {
      nav.push(
        MaterialPageRoute(
          builder: (_) => WeeklyBookingScreen(
            provider: LunchOrderProvider(),
            customerName: name,
            customerPhone: phone,
            customerEmail: email,
          ),
        ),
      );
      return;
    }

    if (normalized.contains('orders') || normalized.contains('my-orders')) {
      nav.push(
        MaterialPageRoute(
          builder: (_) => MyOrdersScreen(customerMobile: phone),
        ),
      );
      return;
    }

    if (normalized.contains('profile') || normalized.contains('settings')) {
      nav.push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
      return;
    }

    if (normalized.contains('enquiry')) {
      nav.push(MaterialPageRoute(builder: (_) => const CorporateEnquiryScreen()));
      return;
    }

    if (normalized.contains('contact')) {
      nav.push(MaterialPageRoute(builder: (_) => const ContactUsScreen()));
      return;
    }

    if (normalized.contains('privacy')) {
      nav.push(MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()));
      return;
    }

    if (normalized.contains('terms')) {
      nav.push(MaterialPageRoute(builder: (_) => const TermsConditionsScreen()));
      return;
    }

    if (normalized.contains('refund')) {
      nav.push(MaterialPageRoute(builder: (_) => const RefundsCancellationsScreen()));
      return;
    }

    // Default for '/corporate-lunch/order', '/corporate-lunch', '/'
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DailyOrderScreen()),
      (route) => false,
    );
  }

  /// Reads whether notifications are enabled in user preferences (defaults to true).
  Future<bool> isNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefPushEnabled) ?? true;
  }

  /// Toggles notification subscription status in local preferences & RTDB `pushSubscriptions/{id}`.
  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefPushEnabled, enabled);

    final subId = prefs.getString(_prefSubId);
    if (subId != null && subId.isNotEmpty) {
      final nowUtc = DateTime.now().toUtc().toIso8601String();
      try {
        await FirebaseService().pushSubscriptionsRef.child(subId).update({
          'status': enabled ? 'SUBSCRIBED' : 'UNSUBSCRIBED',
          'updatedAt': nowUtc,
          'lastActiveAt': nowUtc,
        });
      } catch (e) {
        debugPrint('Failed updating push status: $e');
      }
    }

    if (enabled) {
      await syncCachedUserSubscription();
    }
  }

  /// Syncs cached user's FCM token & metadata to `pushSubscriptions/{subscriptionId}`.
  Future<void> syncCachedUserSubscription({String? tokenOverride}) async {
    final profile = await AuthService().getCachedUserProfile();
    final phone = (profile?['phone'] ?? '').toString();
    final name = (profile?['name'] ?? '').toString();

    await registerSubscription(
      phone: phone,
      customerName: name,
      token: tokenOverride,
    );
  }

  /// Registers or updates the FCM push subscription in RTDB under `pushSubscriptions/{subscriptionId}`
  /// matching the `sendPushCampaign` backend contract.
  Future<void> registerSubscription({
    required String phone,
    required String customerName,
    String? token,
  }) async {
    try {
      final cleanPhone = AuthService.cleanIndianMobile(phone);
      final fcmToken = (token != null && token.isNotEmpty)
          ? token
          : await FirebaseMessaging.instance.getToken();

      if (fcmToken == null || fcmToken.isEmpty) {
        debugPrint('FCM token not available yet; skipping RTDB pushSubscriptions write');
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      String? subId = prefs.getString(_prefSubId);
      if (subId == null || subId.isEmpty) {
        final suffix = cleanPhone.isNotEmpty
            ? cleanPhone
            : DateTime.now().millisecondsSinceEpoch.toString();
        subId = 'onelunch_${suffix}_${DateTime.now().millisecondsSinceEpoch}';
        await prefs.setString(_prefSubId, subId);
      }

      final nowUtc = DateTime.now().toUtc().toIso8601String();
      String? createdAt = prefs.getString(_prefSubCreatedAt);
      if (createdAt == null || createdAt.isEmpty) {
        createdAt = nowUtc;
        await prefs.setString(_prefSubCreatedAt, createdAt);
      }

      final isEnabled = prefs.getBool(_prefPushEnabled) ?? true;
      final platformName = Platform.isIOS ? 'iOS' : 'Android';
      final userAgent =
          'OneLunchApp ($platformName ${Platform.operatingSystemVersion}; ${Platform.localHostname})';

      await FirebaseService().pushSubscriptionsRef.child(subId).set({
        'subscriptionId': subId,
        'token': fcmToken,
        'status': isEnabled ? 'SUBSCRIBED' : 'UNSUBSCRIBED',
        'userId': FirebaseService().auth.currentUser?.uid ?? '',
        'customerMobile': cleanPhone,
        'customerName': customerName,
        'device': {
          'platform': platformName,
          'userAgent': userAgent,
          'language': 'en',
        },
        'createdAt': createdAt,
        'updatedAt': nowUtc,
        'lastActiveAt': nowUtc,
      });
      debugPrint('Push subscription synced ($subId) for $cleanPhone');
    } catch (e) {
      debugPrint('Push subscription registration error: $e');
    }
  }
}

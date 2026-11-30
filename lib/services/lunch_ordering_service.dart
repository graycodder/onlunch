import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/corporate_lunch_settings.dart';
import '../models/corporate_models.dart';
import '../models/meal_option.dart';
import '../models/corporate_lunch_order.dart';
import 'firebase_service.dart';

class TimezoneHelper {
  /// Always calculate based on Asia/Kolkata (UTC + 05:30)
  static DateTime getKolkataNow() {
    return DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
  }

  /// Checks if ordering for tomorrow is closed (past cutoff, e.g. "20:00")
  static bool isTomorrowOrderingClosed(String cutoffTimeStr) {
    final now = getKolkataNow();
    final parts = cutoffTimeStr.split(':');
    final cutoffHour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 20 : 20;
    final cutoffMin = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;

    final cutoffToday = DateTime(
      now.year,
      now.month,
      now.day,
      cutoffHour,
      cutoffMin,
    );
    return now.isAfter(cutoffToday);
  }

  /// Returns the earliest eligible lunch date (YYYY-MM-DD)
  static String getDefaultLunchDate(String cutoffTimeStr) {
    final now = getKolkataNow();
    DateTime targetDate = now.add(const Duration(days: 1));
    if (isTomorrowOrderingClosed(cutoffTimeStr)) {
      targetDate = now.add(const Duration(days: 2));
    }
    return DateFormat('yyyy-MM-dd').format(targetDate);
  }
}

class PricingCalculationResult {
  final double unitPrice;
  final double mealSubtotal;
  final int totalMealQuantity;
  final int totalAddonQuantity;
  final double addonSubtotal;
  final double discount;
  final int paidQuantity;
  final int freeQuantity;
  final int totalQuantity;
  final double totalAmount;
  final String
  orderItemsType; // "MEALS_ONLY" | "MEALS_AND_ADDONS" | "ADDONS_ONLY"
  final List<MealOrderItem> mealItems;
  final List<AddonOrderItem> addonItems;

  PricingCalculationResult({
    required this.unitPrice,
    required this.mealSubtotal,
    required this.totalMealQuantity,
    required this.totalAddonQuantity,
    required this.addonSubtotal,
    required this.discount,
    required this.paidQuantity,
    required this.freeQuantity,
    required this.totalQuantity,
    required this.totalAmount,
    required this.orderItemsType,
    required this.mealItems,
    required this.addonItems,
  });

  // Backward compatibility getters
  double get addOnPrice => totalMealQuantity > 0
      ? (addonSubtotal / totalMealQuantity)
      : addonSubtotal;
  double get discountPerMeal =>
      totalMealQuantity > 0 ? (discount / totalMealQuantity) : discount;
}

class LunchOrderingService {
  static final LunchOrderingService _instance =
      LunchOrderingService._internal();
  factory LunchOrderingService() => _instance;
  LunchOrderingService._internal();

  final FirebaseService _fb = FirebaseService();
  static const String _prefKeyLocalOrders = 'onelunch_offline_orders';

  // -------------------------------------------------------------
  // DEVICE DETAILS HELPER
  // -------------------------------------------------------------
  Future<Map<String, dynamic>> getDeviceDetails() async {
    String ipAddress = 'UNKNOWN';
    try {
      final res = await http
          .get(Uri.parse('https://api.ipify.org?format=json'))
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        ipAddress = data['ip'] ?? 'UNKNOWN';
      }
    } catch (_) {}

    String platformName = 'Android';
    try {
      if (Platform.isAndroid) {
        platformName = 'Android';
      } else if (Platform.isIOS) {
        platformName = 'iOS';
      } else {
        platformName = Platform.operatingSystem;
      }
    } catch (_) {}

    return {
      'ipAddress': ipAddress,
      'platform': platformName,
      'deviceModel': Platform.localHostname,
      'os': Platform.operatingSystemVersion,
      'appVersion': '1.0.3+4',
      'networkType': 'WIFI/MOBILE',
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  // -------------------------------------------------------------
  // 1. REALTIME STREAMS
  // -------------------------------------------------------------

  /// Stream of CorporateLunchSettings from corporateLunchSettings
  Stream<CorporateLunchSettings> streamSettings() {
    return _fb.settingsRef.onValue.map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return CorporateLunchSettings();
      }
      final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
      return CorporateLunchSettings.fromMap(map);
    });
  }

  /// Stream of Meal Options from lunchMealOptions
  Stream<List<LunchMealOption>> streamMealOptions() {
    return _fb.mealOptionsRef.onValue.map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return [];
      }
      final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
      final List<LunchMealOption> list = [];
      map.forEach((key, val) {
        if (val is Map) {
          list.add(LunchMealOption.fromMap(key.toString(), val));
        }
      });
      list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    });
  }

  /// Stream of Corporates from corporates
  Stream<List<Corporate>> streamCorporates() {
    return _fb.corporatesRef.onValue.map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return [];
      }
      final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
      final List<Corporate> list = [];
      map.forEach((key, val) {
        if (val is Map) {
          final c = Corporate.fromMap(key.toString(), val);
          if (c.status == 'ACTIVE') {
            list.add(c);
          }
        }
      });
      return list;
    });
  }

  /// Stream of Collection Points from collectionPoints
  Stream<List<CollectionPoint>> streamCollectionPoints({String? corporateId}) {
    return _fb.collectionPointsRef.onValue.map((event) {
      if (!event.snapshot.exists || event.snapshot.value == null) {
        return [];
      }
      final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
      final List<CollectionPoint> list = [];
      map.forEach((key, val) {
        if (val is Map) {
          final cp = CollectionPoint.fromMap(key.toString(), val);
          if (cp.active &&
              (corporateId == null || cp.corporateId == corporateId)) {
            list.add(cp);
          }
        }
      });
      return list;
    });
  }

  /// Stream of customer orders from corporateLunchOrders filtered by mobile
  Stream<List<CorporateLunchOrder>> streamCustomerOrders(String mobile) {
    final clean = mobile.replaceAll(RegExp(r'\D'), '');
    final phone = clean.startsWith('91') && clean.length > 10
        ? clean.substring(2)
        : clean;

    return _fb.ordersRef
        .orderByChild('customerMobile')
        .equalTo(phone)
        .onValue
        .map((event) {
          final List<CorporateLunchOrder> orders = [];
          if (event.snapshot.exists && event.snapshot.value != null) {
            final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
            map.forEach((key, val) {
              if (val is Map) {
                orders.add(CorporateLunchOrder.fromMap(key.toString(), val));
              }
            });
            orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          }
          return orders;
        });
  }

  // -------------------------------------------------------------
  // 2. PRICING & PROMOTION CALCULATION
  // -------------------------------------------------------------

  PricingCalculationResult calculatePricing({
    required CorporateLunchSettings settings,
    bool includeMeal = true,
    Map<String, int> mealQuantities = const {},
    List<LunchMealOption> baseMealOptions = const [],
    Map<String, int> addonQuantities = const {},
    List<LunchMealOption> allAddonOptions = const [],
    // Legacy support for single-selection / weekly booking
    String? mealType,
    List<LunchMealOption>? selectedAddons,
    int? paidQuantity,
  }) {
    final List<MealOrderItem> mealItems = [];
    int totalMealQuantity = 0;
    double mealSubtotal = 0.0;

    if (includeMeal) {
      if (mealQuantities.isNotEmpty && baseMealOptions.isNotEmpty) {
        for (final option in baseMealOptions) {
          final qty = mealQuantities[option.optionId] ?? 0;
          if (qty > 0) {
            double price = option.price;
            if (price <= 0) {
              final isVeg =
                  option.name.toLowerCase().contains('veg') &&
                  !option.name.toLowerCase().contains('non');
              price = isVeg
                  ? (settings.vegLunchPrice ?? settings.corporateLunchPrice)
                  : (settings.nonVegLunchPrice ?? settings.corporateLunchPrice);
            }
            final itemTotal = qty * price;
            totalMealQuantity += qty;
            mealSubtotal += itemTotal;

            String mType = 'VEG';
            final lower = option.name.toLowerCase();
            if (lower.contains('biriyani') || lower.contains('biryani')) {
              mType = 'BIRIYANI';
            } else if (lower.contains('non-veg') ||
                lower.contains('non veg') ||
                option.optionId.contains('nonveg')) {
              mType = 'NON_VEG';
            }

            mealItems.add(
              MealOrderItem(
                optionId: option.optionId,
                name: option.name,
                mealType: option.mealType ?? mType,
                quantity: qty,
                unitPrice: price,
                totalPrice: itemTotal,
              ),
            );
          }
        }
      } else if (mealType != null && (paidQuantity ?? 0) > 0) {
        // Fallback for weekly booking / legacy
        final price = mealType == 'VEG'
            ? (settings.vegLunchPrice ?? settings.corporateLunchPrice)
            : (settings.nonVegLunchPrice ?? settings.corporateLunchPrice);
        totalMealQuantity = paidQuantity!;
        mealSubtotal = totalMealQuantity * price;
        mealItems.add(
          MealOrderItem(
            optionId: mealType == 'VEG' ? 'opt_veg' : 'opt_nonveg',
            name: mealType == 'VEG' ? 'Veg Meal' : 'Non-Veg Meal',
            mealType: mealType,
            quantity: totalMealQuantity,
            unitPrice: price,
            totalPrice: mealSubtotal,
          ),
        );
      }
    }

    // Add-on calculation
    final List<AddonOrderItem> addonItems = [];
    int totalAddonQuantity = 0;
    double addonSubtotal = 0.0;

    if (addonQuantities.isNotEmpty && allAddonOptions.isNotEmpty) {
      for (final option in allAddonOptions) {
        final qty = addonQuantities[option.optionId] ?? 0;
        if (qty > 0) {
          final itemTotal = qty * option.price;
          totalAddonQuantity += qty;
          addonSubtotal += itemTotal;
          addonItems.add(
            AddonOrderItem(
              id: option.optionId,
              name: option.name,
              category: option.category.name,
              price: option.price,
              quantity: qty,
              totalPrice: itemTotal,
              imageUrl: option.imageUrl ?? option.imageBase64,
            ),
          );
        }
      }
    } else if (selectedAddons != null && selectedAddons.isNotEmpty) {
      // Legacy fallback
      for (final addon in selectedAddons) {
        totalAddonQuantity += 1;
        addonSubtotal += addon.price;
        addonItems.add(
          AddonOrderItem(
            id: addon.optionId,
            name: addon.name,
            category: addon.category.name,
            price: addon.price,
            quantity: 1,
            totalPrice: addon.price,
            imageUrl: addon.imageUrl ?? addon.imageBase64,
          ),
        );
      }
    }

    // Determine orderItemsType
    final String orderItemsType;
    if (!includeMeal || totalMealQuantity == 0) {
      orderItemsType = 'ADDONS_ONLY';
    } else if (addonItems.isNotEmpty) {
      orderItemsType = 'MEALS_AND_ADDONS';
    } else {
      orderItemsType = 'MEALS_ONLY';
    }

    final int calcPaidQuantity = orderItemsType == 'ADDONS_ONLY'
        ? 0
        : totalMealQuantity;

    // Promotion (Free Meals)
    int freeQuantity = 0;
    if (settings.promotionEnabled &&
        settings.promotionBuyQuantity > 0 &&
        orderItemsType != 'ADDONS_ONLY') {
      freeQuantity =
          (totalMealQuantity ~/ settings.promotionBuyQuantity) *
          settings.promotionFreeQuantity;
    }
    final int totalQuantity = calcPaidQuantity > 0
        ? (calcPaidQuantity + freeQuantity)
        : totalAddonQuantity;

    // Introductory Discount Engine
    double discount = 0.0;
    final hasNonVegMeal = mealItems.any((m) => m.mealType == 'NON_VEG');
    if (settings.introductoryOfferEnabled &&
        hasNonVegMeal &&
        addonSubtotal > 0 &&
        totalMealQuantity > 0) {
      final nonVegCount = mealItems
          .where((m) => m.mealType == 'NON_VEG')
          .fold<int>(0, (sum, m) => sum + m.quantity);
      final targetIntroPrice = settings.introductoryOfferPrice ?? 80.0;
      final avgMealPrice = mealSubtotal / totalMealQuantity;
      final avgAddonPerMeal = addonSubtotal / totalMealQuantity;
      final fullMenuPrice = avgMealPrice + avgAddonPerMeal;
      final calcDiscount = max(0.0, fullMenuPrice - targetIntroPrice);
      final maxDisc = settings.introductoryMaxDiscount ?? 0.0;
      final discPerMeal = (maxDisc > 0)
          ? min(calcDiscount, maxDisc)
          : calcDiscount;
      discount = discPerMeal * nonVegCount;
    }

    final double unitPrice = calcPaidQuantity > 0
        ? (mealSubtotal / calcPaidQuantity).roundToDouble()
        : 0.0;
    final double totalAmount = max(
      0.0,
      (orderItemsType == 'ADDONS_ONLY' ? 0.0 : mealSubtotal) +
          addonSubtotal -
          discount,
    );

    return PricingCalculationResult(
      unitPrice: unitPrice,
      mealSubtotal: orderItemsType == 'ADDONS_ONLY' ? 0.0 : mealSubtotal,
      totalMealQuantity: totalMealQuantity,
      totalAddonQuantity: totalAddonQuantity,
      addonSubtotal: addonSubtotal,
      discount: discount,
      paidQuantity: calcPaidQuantity,
      freeQuantity: freeQuantity,
      totalQuantity: totalQuantity,
      totalAmount: totalAmount,
      orderItemsType: orderItemsType,
      mealItems: mealItems,
      addonItems: addonItems,
    );
  }

  // -------------------------------------------------------------
  // 3. ORDER ID GENERATOR
  // -------------------------------------------------------------

  String generateOrderId(String lunchDate) {
    final datePart = lunchDate.replaceAll('-', '');
    // Use millisecond timestamp (last 8 digits) + 3-digit random for guaranteed uniqueness
    final tsStr = DateTime.now().millisecondsSinceEpoch.toString();
    final tsSuffix = tsStr.substring(tsStr.length - 8);
    final rand = (100 + Random().nextInt(900)).toString();
    return "RL-$datePart-$tsSuffix$rand";
  }

  String generateWeeklyBookingId(String firstDate) {
    final datePart = firstDate.replaceAll('-', '');
    final tsStr = DateTime.now().millisecondsSinceEpoch.toString();
    final tsSuffix = tsStr.substring(tsStr.length - 8);
    final rand = (100 + Random().nextInt(900)).toString();
    return "WB-$datePart-$tsSuffix$rand";
  }

  // -------------------------------------------------------------
  // 4. PLACE DAILY ORDER & DATABASE COMMIT
  // -------------------------------------------------------------

  /// Prepares a CorporateLunchOrder object with all calculations & metadata
  Future<CorporateLunchOrder> prepareDailyOrder({
    required String customerId,
    required String customerName,
    required String customerMobile,
    required String customerEmail,
    required Corporate corporate,
    required CollectionPoint collectionPoint,
    required String lunchDate,
    required MealSelectionSnapshot meal,
    required PricingCalculationResult pricing,
    required String paymentMethod, // "CASHFREE" | "COD"
    String? orderId,
  }) async {
    final now = DateTime.now().toIso8601String();
    final effectiveOrderId = orderId ?? generateOrderId(lunchDate);
    final paymentId = "PAY-$effectiveOrderId";
    final deviceDetails = await getDeviceDetails();

    final isCod = paymentMethod == 'COD';

    return CorporateLunchOrder(
      orderId: effectiveOrderId,
      orderSource: 'ONELUNCH_APP',
      deviceDetails: deviceDetails,
      orderItemsType: pricing.orderItemsType,
      customerId: customerId,
      customerName: customerName,
      customerMobile: customerMobile,
      customerEmail: customerEmail,
      corporateId: corporate.corporateId,
      corporateName: corporate.companyName,
      collectionPointId: collectionPoint.collectionPointId,
      collectionPointName: collectionPoint.name,
      lunchDate: lunchDate,
      deliveryDate: lunchDate,
      bookingType: 'daily',
      paidQuantity: pricing.paidQuantity,
      mealQuantity: pricing.totalMealQuantity,
      freeQuantity: pricing.freeQuantity,
      totalQuantity: pricing.totalQuantity,
      unitPrice: pricing.unitPrice,
      mealSubtotal: pricing.mealSubtotal,
      addonQuantity: pricing.totalAddonQuantity,
      addonSubtotal: pricing.addonSubtotal,
      discount: pricing.discount,
      totalAmount: pricing.totalAmount,
      mealItems: pricing.mealItems,
      addonItems: pricing.addonItems,
      paymentId: paymentId,
      paymentMethod: paymentMethod,
      paymentMode: paymentMethod,
      paymentStatus: isCod ? 'PENDING' : 'PAID',
      orderStatus: 'CONFIRMED',
      deliveryStatus: 'UNASSIGNED',
      meal: meal,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Commits a confirmed/verified order to Firebase RTDB and synchronizes delivery
  Future<void> commitOrderToDatabase(
    CorporateLunchOrder order, {
    String? referenceId,
  }) async {
    final now = DateTime.now().toIso8601String();

    // 1. Write order to corporateLunchOrders/{orderId}
    await _fb.orderRef(order.orderId).set(order.toMap());

    // 2. Audit in corporateLunchPayments if online payment
    if (order.paymentMethod == 'CASHFREE') {
      try {
        await _fb.paymentsRef.child(order.paymentId).set({
          'paymentId': order.paymentId,
          'orderId': order.orderId,
          'customerId': order.customerId,
          'customerMobile': order.customerMobile,
          'amount': order.totalAmount,
          'paymentMethod': 'CASHFREE',
          'paymentStatus': 'PAID',
          'referenceId': referenceId ?? 'CF_VERIFIED',
          'createdAt': now,
          'updatedAt': now,
        });
      } catch (_) {}
    }

    // 3. Audit log in auditLogs
    try {
      await _fb.auditLogsRef.push().set({
        'action': 'ORDER_CONFIRMED',
        'orderId': order.orderId,
        'orderSource': 'ONELUNCH_APP',
        'customerMobile': order.customerMobile,
        'totalAmount': order.totalAmount,
        'paymentMethod': order.paymentMethod,
        'timestamp': now,
      });
    } catch (_) {}

    // 4. Synchronize with corporateLunchDeliveries
    try {
      final cps = await streamCollectionPoints(corporateId: order.corporateId)
          .first;
      if (cps.isNotEmpty) {
        final matchCp = cps.firstWhere(
          (c) => c.collectionPointId == order.collectionPointId,
          orElse: () => cps.first,
        );
        await updateAggregatedDelivery(order, matchCp);
      }
    } catch (_) {}

    // 5. Cache locally as offline fallback
    await _cacheOrderLocally(order);
  }

  /// Creates and saves initial daily order to RTDB conforming to web admin schema
  Future<CorporateLunchOrder> createDailyOrder({
    required String customerId,
    required String customerName,
    required String customerMobile,
    required String customerEmail,
    required Corporate corporate,
    required CollectionPoint collectionPoint,
    required String lunchDate,
    required MealSelectionSnapshot meal,
    required PricingCalculationResult pricing,
    required String paymentMethod, // "CASHFREE" | "COD"
    required String paymentStatus, // "PENDING"
    required String orderStatus, // "PENDING_PAYMENT" | "CONFIRMED"
    String? orderId,
    String cashfreeEnv = 'PRODUCTION',
  }) async {
    final now = DateTime.now().toIso8601String();
    final effectiveOrderId = orderId ?? generateOrderId(lunchDate);
    final paymentId = "PAY-$effectiveOrderId";
    final deviceDetails = await getDeviceDetails();

    final isCod = paymentMethod == 'COD';
    final effectiveOrderStatus = isCod ? 'CONFIRMED' : 'PENDING_PAYMENT';
    final effectivePaymentStatus = 'PENDING';

    final order = CorporateLunchOrder(
      orderId: effectiveOrderId,
      orderSource: 'ONELUNCH_APP',
      deviceDetails: deviceDetails,
      orderItemsType: pricing.orderItemsType,
      customerId: customerId,
      customerName: customerName,
      customerMobile: customerMobile,
      customerEmail: customerEmail,
      corporateId: corporate.corporateId,
      corporateName: corporate.companyName,
      collectionPointId: collectionPoint.collectionPointId,
      collectionPointName: collectionPoint.name,
      lunchDate: lunchDate,
      deliveryDate: lunchDate,
      bookingType: 'daily',
      paidQuantity: pricing.paidQuantity,
      mealQuantity: pricing.totalMealQuantity,
      freeQuantity: pricing.freeQuantity,
      totalQuantity: pricing.totalQuantity,
      unitPrice: pricing.unitPrice,
      mealSubtotal: pricing.mealSubtotal,
      addonQuantity: pricing.totalAddonQuantity,
      addonSubtotal: pricing.addonSubtotal,
      discount: pricing.discount,
      totalAmount: pricing.totalAmount,
      mealItems: pricing.mealItems,
      addonItems: pricing.addonItems,
      paymentId: paymentId,
      paymentMethod: paymentMethod,
      paymentMode: paymentMethod,
      paymentStatus: effectivePaymentStatus,
      orderStatus: effectiveOrderStatus,
      deliveryStatus: 'UNASSIGNED',
      meal: meal,
      createdAt: now,
      updatedAt: now,
    );

    // 1. Write Initial Order to RTDB corporateLunchOrders/{orderId}
    await _fb.orderRef(order.orderId).set(order.toMap());

    // 2. If COD, write initial record in corporateLunchPayments/{paymentId} & update deliveries
    if (isCod) {
      try {
        await _fb.paymentsRef.child(paymentId).set({
          'paymentId': paymentId,
          'orderId': order.orderId,
          'gateway': 'COD',
          'cashfreeOrderId': 'cod_${order.orderId}',
          'status': 'PENDING',
          'amount': order.totalAmount,
          'currency': 'INR',
          'environment': cashfreeEnv,
          'createdAt': now,
          'updatedAt': now,
        });
      } catch (e) {
        debugPrint('Error writing COD corporateLunchPayments: $e');
      }

      // Synchronize with corporateLunchDeliveries
      try {
        await updateAggregatedDelivery(order, collectionPoint);
      } catch (e) {
        debugPrint('Error updating delivery for COD: $e');
      }
    }

    // Cache locally as offline fallback
    await _cacheOrderLocally(order);

    return order;
  }

  // -------------------------------------------------------------
  // 5. AGGREGATED DELIVERY SYNCHRONIZATION
  // -------------------------------------------------------------

  Future<void> updateAggregatedDelivery(
    CorporateLunchOrder order,
    CollectionPoint cp,
  ) async {
    final deliveryId =
        "DEL-${order.lunchDate.replaceAll('-', '')}-${order.collectionPointId}";
    final delRef = _fb.deliveryRef(deliveryId);

    try {
      final snap = await delRef.get();
      final now = DateTime.now().toIso8601String();

      if (snap.exists && snap.value != null) {
        final data = Map<String, dynamic>.from(snap.value as Map);
        List<dynamic> trackedIds = List<dynamic>.from(
          data['trackedOrderIds'] ?? [],
        );
        if (trackedIds.contains(order.orderId)) {
          return; // Prevent double-counting!
        }

        trackedIds.add(order.orderId);
        await delRef.update({
          'totalOrders': (data['totalOrders'] ?? 0) + 1,
          'totalPaidMeals': (data['totalPaidMeals'] ?? 0) + order.paidQuantity,
          'totalFreeMeals': (data['totalFreeMeals'] ?? 0) + order.freeQuantity,
          'totalMeals': (data['totalMeals'] ?? 0) + order.totalQuantity,
          'updatedAt': now,
          'trackedOrderIds': trackedIds,
        });
      } else {
        await delRef.set({
          'deliveryId': deliveryId,
          'lunchDate': order.lunchDate,
          'corporateId': order.corporateId,
          'corporateName': order.corporateName,
          'collectionPointId': order.collectionPointId,
          'collectionPointName': order.collectionPointName,
          'contactPerson': cp.name,
          'contactMobile': order.customerMobile,
          'address': cp.address,
          'deliveryTime': cp.deliveryTime,
          'totalOrders': 1,
          'totalPaidMeals': order.paidQuantity,
          'totalFreeMeals': order.freeQuantity,
          'totalMeals': order.totalQuantity,
          'status': 'UNASSIGNED',
          'verificationPin': cp.verificationPin,
          'createdAt': now,
          'updatedAt': now,
          'trackedOrderIds': [order.orderId],
        });
      }
    } catch (e) {
      debugPrint('Error updating aggregated delivery: $e');
    }
  }

  // -------------------------------------------------------------
  // 6. SWITCH PENDING ORDER TO COD
  // -------------------------------------------------------------

  Future<void> switchOrderToCod(String orderId, CollectionPoint cp) async {
    final now = DateTime.now().toIso8601String();
    final snap = await _fb.orderRef(orderId).get();
    if (!snap.exists || snap.value == null) return;

    final data = Map<String, dynamic>.from(snap.value as Map);
    final order = CorporateLunchOrder.fromMap(orderId, data);

    await _fb.orderRef(orderId).update({
      'paymentMethod': 'COD',
      'paymentMode': 'COD',
      'paymentStatus': 'PENDING',
      'orderStatus': 'CONFIRMED',
      'updatedAt': now,
    });

    await updateAggregatedDelivery(order, cp);
  }

  // -------------------------------------------------------------
  // 7. CORPORATE ENQUIRY SUBMISSION
  // -------------------------------------------------------------

  Future<void> submitCorporateEnquiry({
    required String companyName,
    required String contactPerson,
    required String mobile,
    required String email,
    required String officeLocation,
    required int employeeCount,
    required int expectedDailyMeals,
    String message = '',
  }) async {
    final now = DateTime.now().toIso8601String();
    await _fb.enquiriesRef.push().set({
      'companyName': companyName,
      'contactPerson': contactPerson,
      'mobile': mobile,
      'email': email,
      'officeLocation': officeLocation,
      'employeeCount': employeeCount,
      'expectedDailyMeals': expectedDailyMeals,
      'message': message,
      'status': 'NEW',
      'createdAt': now,
    });
  }

  // -------------------------------------------------------------
  // 8. LOCAL OFFLINE CACHE
  // -------------------------------------------------------------

  Future<void> _cacheOrderLocally(CorporateLunchOrder order) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      List<String> list = prefs.getStringList(_prefKeyLocalOrders) ?? [];
      list.insert(0, jsonEncode(order.toMap()));
      if (list.length > 50) list = list.sublist(0, 50);
      await prefs.setStringList(_prefKeyLocalOrders, list);
    } catch (_) {}
  }

  Future<List<CorporateLunchOrder>> getOfflineOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_prefKeyLocalOrders) ?? [];
      return list.map((str) {
        final map = jsonDecode(str) as Map;
        return CorporateLunchOrder.fromMap(map['orderId'] ?? '', map);
      }).toList();
    } catch (_) {
      return [];
    }
  }
}

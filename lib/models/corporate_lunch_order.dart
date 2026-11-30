import 'meal_option.dart';

class CorporateLunchOrder {
  final String orderId; // e.g. "RL-20261114-1234"
  final String orderSource; // "ONELUNCH_APP"
  final Map<String, dynamic>? deviceDetails;
  final String orderItemsType; // "MEALS_ONLY" | "MEALS_AND_ADDONS" | "ADDONS_ONLY"
  final String customerId; // "user_{phone}"
  final String customerName;
  final String customerMobile;
  final String customerEmail;
  final String corporateId;
  final String corporateName;
  final String collectionPointId;
  final String collectionPointName;
  final String lunchDate; // "YYYY-MM-DD"
  final String deliveryDate; // "YYYY-MM-DD"
  final String bookingType; // "daily" | "weekly"
  final int paidQuantity;
  final int mealQuantity;
  final int freeQuantity;
  final int totalQuantity;
  final double unitPrice;
  final double mealSubtotal;
  final int addonQuantity;
  final double addonSubtotal;
  final double discount;
  final double totalAmount;
  final List<MealOrderItem> mealItems;
  final List<AddonOrderItem> addonItems;
  final String paymentId; // "PAY-{orderId}"
  final String paymentMethod; // "CASHFREE" | "COD"
  final String paymentMode;
  final String paymentStatus; // "PENDING" | "PAID" | "FAILED" | "REFUNDED"
  final String orderStatus; // "PENDING_PAYMENT" | "CONFIRMED" | "CANCELLED"
  final String deliveryStatus; // "UNASSIGNED" | "ASSIGNED" | "OUT_FOR_DELIVERY" | "ARRIVED" | "DELIVERED"
  final MealSelectionSnapshot meal;
  final String createdAt;
  final String updatedAt;

  CorporateLunchOrder({
    required this.orderId,
    this.orderSource = 'ONELUNCH_APP',
    this.deviceDetails,
    this.orderItemsType = 'MEALS_ONLY',
    required this.customerId,
    required this.customerName,
    required this.customerMobile,
    required this.customerEmail,
    required this.corporateId,
    required this.corporateName,
    required this.collectionPointId,
    required this.collectionPointName,
    required this.lunchDate,
    required this.deliveryDate,
    this.bookingType = 'daily',
    required this.paidQuantity,
    int? mealQuantity,
    required this.freeQuantity,
    required this.totalQuantity,
    required this.unitPrice,
    double? mealSubtotal,
    int? addonQuantity,
    double? addonSubtotal,
    required this.discount,
    required this.totalAmount,
    this.mealItems = const [],
    this.addonItems = const [],
    required this.paymentId,
    required this.paymentMethod,
    required this.paymentMode,
    required this.paymentStatus,
    required this.orderStatus,
    this.deliveryStatus = 'UNASSIGNED',
    required this.meal,
    required this.createdAt,
    required this.updatedAt,
  })  : mealQuantity = mealQuantity ?? paidQuantity,
        mealSubtotal = mealSubtotal ?? (unitPrice * paidQuantity),
        addonQuantity = addonQuantity ?? 0,
        addonSubtotal = addonSubtotal ?? 0.0;

  Map<String, dynamic> toMap() => {
    'orderId': orderId,
    'orderSource': orderSource,
    if (deviceDetails != null) 'deviceDetails': deviceDetails,
    'orderItemsType': orderItemsType,
    'customerId': customerId,
    'customerName': customerName,
    'customerMobile': customerMobile,
    'customerEmail': customerEmail,
    'corporateId': corporateId,
    'corporateName': corporateName,
    'collectionPointId': collectionPointId,
    'collectionPointName': collectionPointName,
    'lunchDate': lunchDate,
    'deliveryDate': deliveryDate,
    'bookingType': bookingType,
    'paidQuantity': paidQuantity,
    'mealQuantity': mealQuantity,
    'freeQuantity': freeQuantity,
    'totalQuantity': totalQuantity,
    'unitPrice': unitPrice,
    'mealSubtotal': mealSubtotal,
    'addonQuantity': addonQuantity,
    'addonSubtotal': addonSubtotal,
    'discount': discount,
    'totalAmount': totalAmount,
    'mealItems': mealItems.map((e) => e.toMap()).toList(),
    'addonItems': addonItems.map((e) => e.toMap()).toList(),
    'paymentId': paymentId,
    'paymentMethod': paymentMethod,
    'paymentMode': paymentMode,
    'paymentStatus': paymentStatus,
    'orderStatus': orderStatus,
    'deliveryStatus': deliveryStatus,
    'meal': meal.toMap(),
    'createdBy': {
      'type': 'CUSTOMER',
      'userId': customerId,
    },
    'auditHistory': [
      {
        'action': 'ORDER_CREATED',
        'newValue': 'Customer placed $paymentMethod order for $totalQuantity items via onelunch App',
        'changedBy': customerName,
        'changedAt': createdAt,
      }
    ],
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  factory CorporateLunchOrder.fromMap(String id, Map<dynamic, dynamic> map) {
    final paid = (map['paidQuantity'] as num?)?.toInt() ?? 1;
    final unitP = (map['unitPrice'] as num?)?.toDouble() ?? 80.0;
    return CorporateLunchOrder(
      orderId: id,
      orderSource: map['orderSource'] ?? 'ONELUNCH_APP',
      deviceDetails: map['deviceDetails'] != null
          ? Map<String, dynamic>.from(map['deviceDetails'] as Map)
          : null,
      orderItemsType: map['orderItemsType'] ?? 'MEALS_ONLY',
      customerId: map['customerId'] ?? '',
      customerName: map['customerName'] ?? '',
      customerMobile: map['customerMobile'] ?? '',
      customerEmail: map['customerEmail'] ?? '',
      corporateId: map['corporateId'] ?? '',
      corporateName: map['corporateName'] ?? '',
      collectionPointId: map['collectionPointId'] ?? '',
      collectionPointName: map['collectionPointName'] ?? '',
      lunchDate: map['lunchDate'] ?? '',
      deliveryDate: map['deliveryDate'] ?? map['lunchDate'] ?? '',
      bookingType: map['bookingType'] ?? 'daily',
      paidQuantity: paid,
      mealQuantity: (map['mealQuantity'] as num?)?.toInt() ?? paid,
      freeQuantity: (map['freeQuantity'] as num?)?.toInt() ?? 0,
      totalQuantity: (map['totalQuantity'] as num?)?.toInt() ?? paid,
      unitPrice: unitP,
      mealSubtotal: (map['mealSubtotal'] as num?)?.toDouble() ?? (unitP * paid),
      addonQuantity: (map['addonQuantity'] as num?)?.toInt() ?? 0,
      addonSubtotal: (map['addonSubtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 80.0,
      mealItems: (map['mealItems'] as List?)
          ?.map((e) => MealOrderItem.fromMap(Map<dynamic, dynamic>.from(e as Map)))
          .toList() ?? [],
      addonItems: (map['addonItems'] as List?)
          ?.map((e) => AddonOrderItem.fromMap(Map<dynamic, dynamic>.from(e as Map)))
          .toList() ?? [],
      paymentId: map['paymentId'] ?? 'PAY-$id',
      paymentMethod: map['paymentMethod'] ?? 'CASHFREE',
      paymentMode: map['paymentMode'] ?? map['paymentMethod'] ?? 'CASHFREE',
      paymentStatus: map['paymentStatus'] ?? 'PENDING',
      orderStatus: map['orderStatus'] ?? 'PENDING_PAYMENT',
      deliveryStatus: map['deliveryStatus'] ?? 'UNASSIGNED',
      meal: MealSelectionSnapshot.fromMap(map['meal'] as Map?),
      createdAt: map['createdAt'] ?? '',
      updatedAt: map['updatedAt'] ?? '',
    );
  }
}


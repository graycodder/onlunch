// ignore_for_file: constant_identifier_names

enum MealCategory { MEAL_TYPE, GRAVY, FRY, CURRY, ADDON }

class LunchMealOption {
  final String optionId;
  final MealCategory category;
  final String name;
  final String? description;
  final bool active;
  final int sortOrder;
  final double price;
  final String? imageUrl;
  final String? imageBase64;
  final String? mealType; // "VEG" | "NON_VEG" | "BIRIYANI"

  LunchMealOption({
    required this.optionId,
    required this.category,
    required this.name,
    this.description,
    required this.active,
    required this.sortOrder,
    required this.price,
    this.imageUrl,
    this.imageBase64,
    this.mealType,
  });

  factory LunchMealOption.fromMap(String key, Map<dynamic, dynamic> map) {
    return LunchMealOption(
      optionId: key,
      category: MealCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => MealCategory.ADDON,
      ),
      name: map['name'] ?? '',
      description: map['description'],
      active: map['active'] ?? true,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      imageUrl: map['imageUrl'] as String?,
      imageBase64: map['imageBase64'] as String?,
      mealType: map['mealType'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'category': category.name,
    'name': name,
    if (description != null) 'description': description,
    'active': active,
    'sortOrder': sortOrder,
    'price': price,
    if (imageUrl != null) 'imageUrl': imageUrl,
    if (imageBase64 != null) 'imageBase64': imageBase64,
    if (mealType != null) 'mealType': mealType,
  };
}

class MealOrderItem {
  final String optionId;
  final String name;
  final String mealType; // "VEG" | "NON_VEG" | "BIRIYANI"
  final int quantity;
  final double unitPrice;
  final double totalPrice;

  MealOrderItem({
    required this.optionId,
    required this.name,
    required this.mealType,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  Map<String, dynamic> toMap() => {
    'optionId': optionId,
    'name': name,
    'mealType': mealType,
    'quantity': quantity,
    'unitPrice': unitPrice,
    'totalPrice': totalPrice,
  };

  factory MealOrderItem.fromMap(Map<dynamic, dynamic> map) => MealOrderItem(
    optionId: map['optionId'] ?? '',
    name: map['name'] ?? '',
    mealType: map['mealType'] ?? 'VEG',
    quantity: (map['quantity'] as num?)?.toInt() ?? 1,
    unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0.0,
    totalPrice: (map['totalPrice'] as num?)?.toDouble() ?? 0.0,
  );
}

class AddonOrderItem {
  final String id;
  final String name;
  final String category; // "FRY" | "CURRY" | "ADDON"
  final double price;
  final int quantity;
  final double totalPrice;
  final String? imageUrl;

  AddonOrderItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.quantity,
    required this.totalPrice,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'category': category,
    'price': price,
    'quantity': quantity,
    'totalPrice': totalPrice,
    'imageUrl': imageUrl ?? '',
  };

  factory AddonOrderItem.fromMap(Map<dynamic, dynamic> map) => AddonOrderItem(
    id: map['id'] ?? '',
    name: map['name'] ?? '',
    category: map['category'] ?? 'ADDON',
    price: (map['price'] as num?)?.toDouble() ?? 0.0,
    quantity: (map['quantity'] as num?)?.toInt() ?? 1,
    totalPrice: (map['totalPrice'] as num?)?.toDouble() ?? 0.0,
    imageUrl: map['imageUrl'] as String?,
  );
}

class MealSelectionSnapshot {
  final String mealType; // "VEG" | "NON_VEG" | "BIRIYANI" | "ADDONS_ONLY"
  final String mealTypeName;
  final String? baseMealOptionId;
  final String? riceQuantity; // "REGULAR" | "LESS"
  final String? riceQuantityName;
  final String? gravyId;
  final String? gravyName;
  final String? fryId;
  final String? fryName;
  final String? curryId;
  final String? curryName;
  final List<MealOrderItem>? mealItems;
  final List<Map<String, dynamic>>? customAddons;

  MealSelectionSnapshot({
    required this.mealType,
    required this.mealTypeName,
    this.baseMealOptionId,
    this.riceQuantity,
    this.riceQuantityName,
    this.gravyId,
    this.gravyName,
    this.fryId,
    this.fryName,
    this.curryId,
    this.curryName,
    this.mealItems,
    this.customAddons,
  });

  Map<String, dynamic> toMap() => {
    'mealType': mealType,
    'mealTypeName': mealTypeName,
    'baseMealOptionId': baseMealOptionId ?? '',
    if (riceQuantity != null) 'riceQuantity': riceQuantity,
    if (riceQuantityName != null) 'riceQuantityName': riceQuantityName,
    'gravyId': gravyId ?? '',
    'gravyName': gravyName ?? '',
    'fryId': fryId ?? '',
    'fryName': fryName ?? '',
    'curryId': curryId ?? '',
    'curryName': curryName ?? '',
    if (mealItems != null) 'mealItems': mealItems!.map((e) => e.toMap()).toList(),
    'customAddons': customAddons ?? [],
  };

  factory MealSelectionSnapshot.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return MealSelectionSnapshot(mealType: 'VEG', mealTypeName: 'Standard Veg');
    return MealSelectionSnapshot(
      mealType: map['mealType'] ?? 'VEG',
      mealTypeName: map['mealTypeName'] ?? 'Standard Veg',
      baseMealOptionId: map['baseMealOptionId'],
      riceQuantity: map['riceQuantity'],
      riceQuantityName: map['riceQuantityName'],
      gravyId: map['gravyId'],
      gravyName: map['gravyName'],
      fryId: map['fryId'],
      fryName: map['fryName'],
      curryId: map['curryId'],
      curryName: map['curryName'],
      mealItems: (map['mealItems'] as List?)
          ?.map((e) => MealOrderItem.fromMap(Map<dynamic, dynamic>.from(e as Map)))
          .toList(),
      customAddons: (map['customAddons'] as List?)
          ?.map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
    );
  }
}

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/corporate_lunch_settings.dart';
import '../models/corporate_models.dart';
import '../models/meal_option.dart';
import '../models/corporate_lunch_order.dart';
import '../services/lunch_ordering_service.dart';

class LunchOrderProvider extends ChangeNotifier {
  final LunchOrderingService _service = LunchOrderingService();

  // Master Data
  CorporateLunchSettings _settings = CorporateLunchSettings();
  List<LunchMealOption> _allMealOptions = [];
  List<Corporate> _corporates = [];
  List<CollectionPoint> _collectionPoints = [];
  List<CorporateLunchOrder> _customerOrders = [];

  // Active Selection State
  Corporate? _selectedCorporate;
  CollectionPoint? _selectedCollectionPoint;
  String _selectedLunchDate = '';

  // Feature 3: Meals vs Add-ons toggle
  bool _includeMeal = true;

  // Feature 2: Multi-meal quantity steppers (optionId -> qty)
  final Map<String, int> _mealQuantities = {};

  // Feature 3: Multi-addon quantity steppers (optionId -> qty)
  final Map<String, int> _addonQuantities = {};

  // Rice Portion & Gravy Selection (conditional)
  String _riceQuantity = 'REGULAR'; // "REGULAR" | "LESS"
  String? _selectedGravyId;
  String? _selectedFryId;
  String? _selectedCurryId;

  bool _isLoading = false;
  String? _errorMessage;

  // Stream Subscriptions
  StreamSubscription? _settingsSub;
  StreamSubscription? _optionsSub;
  StreamSubscription? _corpsSub;
  StreamSubscription? _cpsSub;
  StreamSubscription? _ordersSub;

  // Getters
  CorporateLunchSettings get settings => _settings;
  List<LunchMealOption> get allMealOptions => _allMealOptions;
  List<Corporate> get corporates => _corporates;
  List<CollectionPoint> get collectionPoints => _collectionPoints;
  List<CorporateLunchOrder> get customerOrders => _customerOrders;

  Corporate? get selectedCorporate => _selectedCorporate;
  CollectionPoint? get selectedCollectionPoint => _selectedCollectionPoint;
  String get selectedLunchDate => _selectedLunchDate;
  bool get includeMeal => _includeMeal;
  Map<String, int> get mealQuantities => Map.unmodifiable(_mealQuantities);
  Map<String, int> get addonQuantities => Map.unmodifiable(_addonQuantities);
  String get riceQuantity => _riceQuantity;
  String? get selectedGravyId => _selectedGravyId;
  String? get selectedFryId => _selectedFryId;
  String? get selectedCurryId => _selectedCurryId;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // Dynamic Base Meal Options (category == MEAL_TYPE)
  List<LunchMealOption> get baseMealOptions => _allMealOptions
      .where((o) => o.category == MealCategory.MEAL_TYPE && o.active)
      .toList()
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  // Gravy Options
  List<LunchMealOption> get gravyOptions => _allMealOptions
      .where((o) => o.category == MealCategory.GRAVY && o.active)
      .toList()
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  // Add-on Options (FRY, CURRY, ADDON)
  List<LunchMealOption> get allAddonOptions => _allMealOptions
      .where((o) =>
          (o.category == MealCategory.ADDON ||
              o.category == MealCategory.FRY ||
              o.category == MealCategory.CURRY) &&
          o.active)
      .toList()
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  // Legacy list getters for safety
  List<LunchMealOption> get fryOptions => _allMealOptions
      .where((o) => o.category == MealCategory.FRY && o.active)
      .toList();
  List<LunchMealOption> get curryOptions => _allMealOptions
      .where((o) => o.category == MealCategory.CURRY && o.active)
      .toList();
  List<LunchMealOption> get addonOptions => allAddonOptions;
  Set<String> get selectedAddonIds => _addonQuantities.keys.toSet();

  // Quantities & Status Calculations
  int get totalMealQuantity => _includeMeal
      ? _mealQuantities.values.fold(0, (sum, q) => sum + q)
      : 0;

  int get totalAddonCount =>
      _addonQuantities.values.fold(0, (sum, q) => sum + q);

  int get paidQuantity => totalMealQuantity;

  /// Check if Biriyani or non-Biriyani is selected
  bool get hasNonBiriyaniMealSelected {
    if (!_includeMeal) return false;
    for (final meal in baseMealOptions) {
      final qty = _mealQuantities[meal.optionId] ?? 0;
      if (qty > 0) {
        final isBiriyani = meal.mealType == 'BIRIYANI' ||
            meal.name.toLowerCase().contains('biriyani') ||
            meal.name.toLowerCase().contains('biryani');
        if (!isBiriyani) return true;
      }
    }
    return false;
  }

  /// Primary meal type string for backwards compatibility
  String get mealType {
    if (!_includeMeal || totalMealQuantity == 0) return 'ADDONS_ONLY';
    for (final m in baseMealOptions) {
      final qty = _mealQuantities[m.optionId] ?? 0;
      if (qty > 0) {
        final lower = m.name.toLowerCase();
        if (lower.contains('biriyani') || lower.contains('biryani')) return 'BIRIYANI';
        if (lower.contains('non') || m.optionId.contains('nonveg')) return 'NON_VEG';
      }
    }
    return 'VEG';
  }

  // Pricing Calculation
  PricingCalculationResult get currentPricing {
    return _service.calculatePricing(
      settings: _settings,
      includeMeal: _includeMeal,
      mealQuantities: _mealQuantities,
      baseMealOptions: baseMealOptions,
      addonQuantities: _addonQuantities,
      allAddonOptions: allAddonOptions,
    );
  }

  LunchOrderProvider() {
    _initStreams();
  }

  void _initStreams() {
    _settingsSub = _service.streamSettings().listen((s) {
      _settings = s;
      if (_selectedLunchDate.isEmpty) {
        _selectedLunchDate = TimezoneHelper.getDefaultLunchDate(s.lunchOrderCutoffTime);
      }
      notifyListeners();
    });

    _optionsSub = _service.streamMealOptions().listen((opts) {
      _allMealOptions = opts;
      // Initialize first base meal option with quantity 1 if uninitialized
      if (_mealQuantities.isEmpty) {
        final meals = opts
            .where((o) => o.category == MealCategory.MEAL_TYPE && o.active)
            .toList();
        if (meals.isNotEmpty) {
          _mealQuantities[meals.first.optionId] = 1;
        }
      }
      notifyListeners();
    });

    _corpsSub = _service.streamCorporates().listen((corps) {
      _corporates = corps;
      if (_selectedCorporate == null && corps.isNotEmpty) {
        _selectedCorporate = corps.first;
        _listenCollectionPoints(corps.first.corporateId);
      }
      notifyListeners();
    });
  }

  void _listenCollectionPoints(String corporateId) {
    _cpsSub?.cancel();
    _cpsSub = _service.streamCollectionPoints(corporateId: corporateId).listen((cps) {
      _collectionPoints = cps;
      if (cps.isNotEmpty && (_selectedCollectionPoint == null || _selectedCollectionPoint!.corporateId != corporateId)) {
        _selectedCollectionPoint = cps.first;
      }
      notifyListeners();
    });
  }

  void listenCustomerOrders(String mobile) {
    _ordersSub?.cancel();
    _ordersSub = _service.streamCustomerOrders(mobile).listen((orders) {
      _customerOrders = orders;
      notifyListeners();
    });
  }

  // Setters & Actions
  void setCorporate(Corporate corp) {
    _selectedCorporate = corp;
    _listenCollectionPoints(corp.corporateId);
    notifyListeners();
  }

  void setCollectionPoint(CollectionPoint cp) {
    _selectedCollectionPoint = cp;
    notifyListeners();
  }

  void setLunchDate(String date) {
    _selectedLunchDate = date;
    notifyListeners();
  }

  void setIncludeMeal(bool val) {
    _includeMeal = val;
    notifyListeners();
  }

  void setMealQuantity(String optionId, int qty) {
    if (qty < 0) return;
    _mealQuantities[optionId] = qty;
    notifyListeners();
  }

  void setAddonQuantity(String optionId, int qty) {
    if (qty < 0) return;
    if (qty == 0) {
      _addonQuantities.remove(optionId);
    } else {
      _addonQuantities[optionId] = qty;
    }
    notifyListeners();
  }

  // Legacy helper
  void setMealType(String type) {
    for (final key in _mealQuantities.keys.toList()) {
      _mealQuantities[key] = 0;
    }
    final target = baseMealOptions.firstWhere(
      (m) => type == 'VEG'
          ? (!m.name.toLowerCase().contains('non') && !m.name.toLowerCase().contains('biryani') && !m.name.toLowerCase().contains('biriyani'))
          : (m.name.toLowerCase().contains('non') || m.optionId.contains('nonveg')),
      orElse: () => baseMealOptions.isNotEmpty ? baseMealOptions.first : LunchMealOption(optionId: 'opt_veg', category: MealCategory.MEAL_TYPE, name: 'Veg Meal', active: true, sortOrder: 1, price: 80),
    );
    _mealQuantities[target.optionId] = 1;
    notifyListeners();
  }

  void setRiceQuantity(String portion) {
    _riceQuantity = portion;
    notifyListeners();
  }

  void setGravy(String? id) {
    _selectedGravyId = id;
    notifyListeners();
  }

  void setFry(String? id) {
    _selectedFryId = id;
    notifyListeners();
  }

  void setCurry(String? id) {
    _selectedCurryId = id;
    notifyListeners();
  }

  void toggleAddon(String id) {
    final cur = _addonQuantities[id] ?? 0;
    if (cur > 0) {
      _addonQuantities.remove(id);
    } else {
      _addonQuantities[id] = 1;
    }
    notifyListeners();
  }

  void setPaidQuantity(int qty) {
    if (qty >= 1 && qty <= 200) {
      if (baseMealOptions.isNotEmpty) {
        final primaryId = baseMealOptions.first.optionId;
        _mealQuantities[primaryId] = qty;
      }
      notifyListeners();
    }
  }

  MealSelectionSnapshot buildSnapshot() {
    final pricing = currentPricing;
    final mealItems = pricing.mealItems;
    final addonItems = pricing.addonItems;

    String primaryMealType = 'VEG';
    String summaryName = 'Meal';
    String baseOptionId = '';

    if (pricing.orderItemsType == 'ADDONS_ONLY') {
      primaryMealType = 'ADDONS_ONLY';
      summaryName = 'Add-ons Only';
    } else if (mealItems.isNotEmpty) {
      MealOrderItem primary = mealItems.first;
      for (final m in mealItems) {
        if (m.quantity > primary.quantity) primary = m;
      }
      primaryMealType = primary.mealType;
      baseOptionId = primary.optionId;
      summaryName = mealItems.map((m) => '${m.quantity}x ${m.name}').join(', ');
    }

    final showRiceAndGravy = _includeMeal && hasNonBiriyaniMealSelected && totalMealQuantity > 0;
    final gravy = gravyOptions.firstWhere(
      (e) => e.optionId == _selectedGravyId,
      orElse: () => LunchMealOption(
        optionId: '',
        category: MealCategory.GRAVY,
        name: 'Default Gravy',
        active: true,
        sortOrder: 0,
        price: 0,
      ),
    );

    return MealSelectionSnapshot(
      mealType: primaryMealType,
      mealTypeName: summaryName,
      baseMealOptionId: baseOptionId,
      riceQuantity: showRiceAndGravy ? _riceQuantity : null,
      riceQuantityName: showRiceAndGravy ? (_riceQuantity == 'REGULAR' ? 'Regular Rice' : 'Less Rice') : null,
      gravyId: showRiceAndGravy ? (_selectedGravyId ?? '') : '',
      gravyName: showRiceAndGravy ? (_selectedGravyId != null ? gravy.name : '') : '',
      fryId: '',
      fryName: 'None',
      curryId: '',
      curryName: 'Default',
      mealItems: mealItems,
      customAddons: addonItems.map((a) => a.toMap()).toList(),
    );
  }

  Future<CorporateLunchOrder?> placeOrder({
    required String customerId,
    required String customerName,
    required String customerMobile,
    required String customerEmail,
    required String paymentMethod, // "CASHFREE" | "COD"
  }) async {
    if (_selectedCorporate == null || _selectedCollectionPoint == null) {
      _errorMessage = 'Please select a company and collection point.';
      notifyListeners();
      return null;
    }

    final pricing = currentPricing;
    if (pricing.paidQuantity <= 0 && pricing.addonItems.isEmpty) {
      _errorMessage = 'Please select at least one meal or add-on.';
      notifyListeners();
      return null;
    }

    final isCod = paymentMethod == 'COD';
    if (isCod && !_settings.enableCodPayment) {
      _errorMessage = 'Cash on Delivery is currently disabled by Admin.';
      notifyListeners();
      return null;
    }

    if (!isCod && !_settings.enableCashfreePayment) {
      _errorMessage = 'Online payment via Cashfree is currently disabled by Admin.';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final snapshot = buildSnapshot();

      // Create and save initial order in RTDB
      // For COD: orderStatus is CONFIRMED, paymentStatus is PENDING
      // For CASHFREE: orderStatus is PENDING_PAYMENT, paymentStatus is PENDING
      final order = await _service.createDailyOrder(
        customerId: customerId,
        customerName: customerName,
        customerMobile: customerMobile,
        customerEmail: customerEmail,
        corporate: _selectedCorporate!,
        collectionPoint: _selectedCollectionPoint!,
        lunchDate: _selectedLunchDate,
        meal: snapshot,
        pricing: pricing,
        paymentMethod: paymentMethod,
        paymentStatus: 'PENDING',
        orderStatus: isCod ? 'CONFIRMED' : 'PENDING_PAYMENT',
        cashfreeEnv: _settings.cashfreeEnvironment,
      );

      _isLoading = false;
      notifyListeners();
      return order;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> switchOrderToCod(String orderId) async {
    if (_selectedCollectionPoint == null) return;
    await _service.switchOrderToCod(orderId, _selectedCollectionPoint!);
  }

  @override
  void dispose() {
    _settingsSub?.cancel();
    _optionsSub?.cancel();
    _corpsSub?.cancel();
    _cpsSub?.cancel();
    _ordersSub?.cancel();
    super.dispose();
  }
}


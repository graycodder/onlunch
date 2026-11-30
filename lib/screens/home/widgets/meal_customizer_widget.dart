import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../config/constants.dart';
import '../../../models/meal_option.dart';
import '../../../providers/lunch_order_provider.dart';

class MealCustomizerWidget extends StatelessWidget {
  final LunchOrderProvider provider;

  const MealCustomizerWidget({
    super.key,
    required this.provider,
  });

  @override
  Widget build(BuildContext context) {
    final settings = provider.settings;
    final pricing = provider.currentPricing;
    final includeMeal = provider.includeMeal;
    final baseMeals = provider.baseMealOptions;
    final addOns = provider.allAddonOptions;
    final hasNonBiriyani = provider.hasNonBiriyaniMealSelected;
    final totalMeals = provider.totalMealQuantity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. "INCLUDE FULL LUNCH MEAL BOXES" TOGGLE
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: includeMeal ? AppColors.primaryGreen.withOpacity(0.3) : AppColors.borderLight,
              width: includeMeal ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: includeMeal ? Colors.green.shade50 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.lunch_dining_rounded,
                  color: includeMeal ? AppColors.primaryGreen : AppColors.textSecondary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Include Full Lunch Meal Boxes',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      includeMeal
                          ? 'Includes rice, standard curries & chosen meal'
                          : 'Order stand-alone add-ons & curries only',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: includeMeal,
                activeColor: AppColors.primaryGreen,
                onChanged: (val) => provider.setIncludeMeal(val),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 2. STANDALONE ADD-ONS ONLY BANNER
        if (!includeMeal) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, color: Colors.orange, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Add-ons Only Mode: Base meals, rice portions, and gravies are omitted. Only selected curries, fries, and sides will be delivered.',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: Colors.brown.shade800,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 3. DYNAMIC BASE MEALS (when includeMeal == true)
        if (includeMeal) ...[
          Text(
            'Choose Base Meals',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Select quantities for each meal type in your order',
            style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),

          if (baseMeals.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Center(
                child: Text(
                  'Loading available meals...',
                  style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...baseMeals.map((meal) {
              final qty = provider.mealQuantities[meal.optionId] ?? 0;
              final isSelected = qty > 0;
              final isVeg = meal.mealType == 'VEG' ||
                  (!meal.name.toLowerCase().contains('non') &&
                      !meal.name.toLowerCase().contains('chicken') &&
                      !meal.name.toLowerCase().contains('fish') &&
                      !meal.name.toLowerCase().contains('beef') &&
                      !meal.name.toLowerCase().contains('mutton') &&
                      !meal.name.toLowerCase().contains('egg'));
              final isBiriyani = meal.mealType == 'BIRIYANI' ||
                  meal.name.toLowerCase().contains('biriyani') ||
                  meal.name.toLowerCase().contains('biryani');

              double price = meal.price;
              if (price <= 0) {
                price = isVeg
                    ? (settings.vegLunchPrice ?? settings.corporateLunchPrice)
                    : (settings.nonVegLunchPrice ?? settings.corporateLunchPrice);
              }

              final isNonVegMeal = meal.optionId == 'opt_nonveg' ||
                  meal.mealType == 'NON_VEG' ||
                  meal.name.toLowerCase().contains('non-veg');
              final specialNonVeg = isNonVegMeal &&
                  settings.todaySpecialNonVegItem != null &&
                  settings.todaySpecialNonVegItem!.trim().isNotEmpty
                  ? settings.todaySpecialNonVegItem!.trim()
                  : null;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.green.shade50.withOpacity(0.5) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryGreen : AppColors.borderLight,
                    width: isSelected ? 1.8 : 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.02),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Meal Image or Indicator Icon
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 52,
                        height: 52,
                        color: Colors.grey.shade100,
                        child: _buildItemImage(
                          meal.imageBase64,
                          meal.imageUrl,
                          fallback: Center(
                            child: _buildDietaryBadge(isVeg: isVeg, isBiriyani: isBiriyani),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Meal Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _buildDietaryBadge(isVeg: isVeg, isBiriyani: isBiriyani, mini: true),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  meal.name,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDark,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '₹${price.toStringAsFixed(0)}',
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          if (specialNonVeg != null) ...[
                            const SizedBox(height: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.nonVegRed.withOpacity(0.3)),
                              ),
                              child: Text(
                                "Today's Special: $specialNonVeg",
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.nonVegRed,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ] else if (meal.description != null && meal.description!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              meal.description!,
                              style: GoogleFonts.poppins(fontSize: 10.5, color: AppColors.textSecondary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Stepper (- / qty / +)
                    _buildQuantityStepper(
                      quantity: qty,
                      onIncrement: () => provider.setMealQuantity(meal.optionId, qty + 1),
                      onDecrement: () => provider.setMealQuantity(meal.optionId, qty > 0 ? qty - 1 : 0),
                    ),
                  ],
                ),
              );
            }),

          // Promotion Badge (20+1 Free)
          if (settings.promotionEnabled && totalMeals > 0) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.logoGold.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.logoGold),
              ),
              child: Row(
                children: [
                  const Icon(Icons.celebration_rounded, color: AppColors.logoOrange, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pricing.freeQuantity > 0
                          ? 'Order ${settings.promotionBuyQuantity} Meals, Get ${settings.promotionFreeQuantity} Free! 🎉 You unlocked ${pricing.freeQuantity} free meal(s)!'
                          : 'Order ${settings.promotionBuyQuantity} Meals, Get ${settings.promotionFreeQuantity} Free! Add ${settings.promotionBuyQuantity - (totalMeals % settings.promotionBuyQuantity)} more to unlock!',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // 4. CONDITIONAL RICE PORTION & GRAVY SELECTION
          // ONLY when at least one non-Biriyani meal is selected AND totalMealQuantity > 0
          if (hasNonBiriyani && totalMeals > 0) ...[
            const SizedBox(height: 22),

            // Rice Portion (Regular vs Less)
            Text(
              'Rice Portion',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildChoiceChip(
                  label: 'Regular Rice (Standard)',
                  isSelected: provider.riceQuantity == 'REGULAR',
                  onTap: () => provider.setRiceQuantity('REGULAR'),
                ),
                const SizedBox(width: 10),
                _buildChoiceChip(
                  label: 'Less Rice (Light)',
                  isSelected: provider.riceQuantity == 'LESS',
                  onTap: () => provider.setRiceQuantity('LESS'),
                ),
              ],
            ),

            // Gravy Selection
            if (provider.gravyOptions.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Gravy / Chaaru',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: provider.gravyOptions.map((gravy) {
                  final isSel = provider.selectedGravyId == gravy.optionId;
                  return _buildChoiceChip(
                    label: gravy.name + (gravy.price > 0 ? ' (+₹${gravy.price.toInt()})' : ''),
                    isSelected: isSel,
                    onTap: () => provider.setGravy(gravy.optionId),
                  );
                }).toList(),
              ),
            ],
          ],
        ],

        // 5. ADD-ONS, CURRIES & FRIES LIST (category in ["FRY", "CURRY", "ADDON"])
        if (addOns.isNotEmpty) ...[
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Add-ons, Curries & Fries',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              if (provider.totalAddonCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primaryGreen, width: 1),
                  ),
                  child: Text(
                    '${provider.totalAddonCount} selected',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Order extra sides or multiple portions of your favorites',
            style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),

          ...addOns.map((addon) {
            final qty = provider.addonQuantities[addon.optionId] ?? 0;
            final isSelected = qty > 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? Colors.green.shade50.withOpacity(0.4) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppColors.primaryGreen : AppColors.borderLight,
                  width: isSelected ? 1.5 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.015),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Image thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 48,
                      height: 48,
                      color: Colors.grey.shade100,
                      child: _buildItemImage(
                        addon.imageBase64,
                        addon.imageUrl,
                        fallback: Center(
                          child: Icon(
                            addon.category == MealCategory.FRY
                                ? Icons.set_meal_rounded
                                : (addon.category == MealCategory.CURRY
                                    ? Icons.soup_kitchen_rounded
                                    : Icons.restaurant_menu_rounded),
                            color: AppColors.primaryGreen,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Add-on info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          addon.name,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              '+₹${addon.price.toStringAsFixed(0)}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                            if (addon.category != MealCategory.ADDON) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  addon.category.name,
                                  style: GoogleFonts.poppins(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Stepper or Add button
                  if (qty == 0)
                    InkWell(
                      onTap: () => provider.setAddonQuantity(addon.optionId, 1),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.primaryGreen, width: 1.5),
                        ),
                        child: Text(
                          'ADD +',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ),
                    )
                  else
                    _buildQuantityStepper(
                      quantity: qty,
                      onIncrement: () => provider.setAddonQuantity(addon.optionId, qty + 1),
                      onDecrement: () => provider.setAddonQuantity(addon.optionId, qty - 1),
                      compact: true,
                    ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildDietaryBadge({required bool isVeg, bool isBiriyani = false, bool mini = false}) {
    if (isBiriyani) {
      return Container(
        width: mini ? 14 : 20,
        height: mini ? 14 : 20,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.orange.shade800, width: 1.5),
        ),
        child: Center(
          child: Icon(Icons.star_rounded, size: mini ? 8 : 12, color: Colors.orange.shade800),
        ),
      );
    }
    final color = isVeg ? AppColors.vegGreen : AppColors.nonVegRed;
    return Container(
      width: mini ? 14 : 20,
      height: mini ? 14 : 20,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Center(
        child: Icon(Icons.circle, size: mini ? 6 : 9, color: color),
      ),
    );
  }

  Widget _buildItemImage(String? imageBase64, String? imageUrl, {required Widget fallback}) {
    if (imageBase64 != null && imageBase64.trim().isNotEmpty) {
      try {
        String clean = imageBase64.trim();
        if (clean.contains(',')) {
          clean = clean.substring(clean.indexOf(',') + 1);
        }
        final bytes = base64Decode(clean);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback,
        );
      } catch (_) {}
    }
    if (imageUrl != null && imageUrl.trim().isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl.trim(),
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(color: Colors.grey.shade100),
        errorWidget: (_, __, ___) => fallback,
      );
    }
    return fallback;
  }

  Widget _buildQuantityStepper({
    required int quantity,
    required VoidCallback onIncrement,
    required VoidCallback onDecrement,
    bool compact = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: quantity > 0 ? AppColors.primaryGreen : AppColors.borderLight,
          width: 1.2,
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 4, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: quantity > 0 ? onDecrement : null,
            padding: EdgeInsets.all(compact ? 2 : 4),
            constraints: const BoxConstraints(),
            icon: Icon(
              Icons.remove,
              color: quantity > 0 ? AppColors.primaryGreen : Colors.grey.shade400,
              size: compact ? 18 : 20,
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8),
            child: Text(
              '$quantity',
              style: GoogleFonts.poppins(
                fontSize: compact ? 13 : 14,
                fontWeight: FontWeight.bold,
                color: quantity > 0 ? AppColors.textDark : AppColors.textSecondary,
              ),
            ),
          ),
          IconButton(
            onPressed: onIncrement,
            padding: EdgeInsets.all(compact ? 2 : 4),
            constraints: const BoxConstraints(),
            icon: Icon(
              Icons.add,
              color: AppColors.primaryGreen,
              size: compact ? 18 : 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryGreen : AppColors.borderLight,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textDark,
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/controller/global_controllers/snackbar_message_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_menu_selection_edit_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_portal_banner.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/menu_item_card.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

/// Page for editing menu selection responses
/// UI matches the Traxx menu selection page for consistency
class GuestMenuSelectionEditPage extends StatefulWidget {
  const GuestMenuSelectionEditPage({super.key});

  @override
  State<GuestMenuSelectionEditPage> createState() =>
      _GuestMenuSelectionEditPageState();
}

class _GuestMenuSelectionEditPageState
    extends State<GuestMenuSelectionEditPage> {
  late final GuestMenuSelectionEditController controller;
  late final SnackbarMessageController snackbarController;
  final ScrollController _pageCtrl = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  // Local search filter
  final _searchQuery = ''.obs;

  @override
  void initState() {
    super.initState();
    controller = Get.put(GuestMenuSelectionEditController());
    snackbarController = Get.find<SnackbarMessageController>();

    // Get guestId from navigation extra and initialize controller ONCE
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
      final guestId = extra?['guestId'] as String?;
      controller.initialize(guestId: guestId);
    });
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handlePreferenceChange(
    MenuPreferenceChangeResult result,
  ) async {
    if (!mounted) return;

    if (result.removedAnySelections) {
      final removedPreview = result.removedItemNames.take(3).join(', ');
      final removedSuffix = result.removedItemNames.length > 3
          ? ' and ${result.removedItemNames.length - 3} more'
          : '';

      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              'Menu Updated',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            content: Text(
              'Your diet preference or allergens changed the available menu. '
              '${result.removedItemNames.length} selected item(s) were removed'
              '${removedPreview.isEmpty ? '' : ': $removedPreview$removedSuffix'}. '
              'Please review the menu and save again once you are happy with the updated selections.',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.secondary,
                height: 1.5,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Review Menu',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryAccent,
                  ),
                ),
              ),
            ],
          );
        },
      );
      return;
    }

    if (result.preferencesChanged) {
      snackbarController.showInfoMessage(
        'Menu items were refreshed for the updated diet preference/allergens. Review your selections before saving.',
      );
    }
  }

  /// Filtered menu items based on diet preference, allergens, and search query
  List filteredItemsForCategory(String category) {
    // Start with filtered items (diet preference + allergens applied)
    final items = controller.filteredMenuItemsByCategory[category] ?? [];
    final query = _searchQuery.value.toLowerCase().trim();
    if (query.isEmpty) return items;
    return items.where((item) {
      return item.name.toLowerCase().contains(query) ||
          (item.description?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.of(context).size.width < 700;
    final outerVPad = isPhone ? 10.0 : 14.0;
    final outerHPad = isPhone ? 12.0 : 16.0;

    return Stack(
      children: [
        // Page background
        const Positioned.fill(child: ColoredBox(color: gfBackground)),

        // Main scroll view
        Scrollbar(
          controller: _pageCtrl,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _pageCtrl,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.symmetric(
                horizontal: outerHPad, vertical: outerVPad),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ColoredBox(
                    color: gfBackground,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isPhone ? 16 : 40,
                        isPhone ? 16 : 22,
                        isPhone ? 16 : 40,
                        isPhone ? 14 : 18,
                      ),
                      child: Obx(() {
                        if (controller.isLoading.value) {
                          return Center(
                            child: Padding(
                              padding: EdgeInsets.all(60.0),
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: AppColors.primaryAccent,
                              ),
                            ),
                          );
                        }

                        if (controller.menuItems.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(40.0),
                              child: Text(
                                'No menu items available',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ),
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GuestPortalBanner(
                              isPhone: isPhone,
                              title: 'Menu Selection',
                              subtitle:
                                  'Update your menu and dietary preferences for this invitation.',
                              chipLabel: 'Edit Menu',
                              chipIcon: Icons.restaurant_menu_outlined,
                            ),
                            const SizedBox(height: 16),

                            // Header card
                            _buildHeaderCard(),
                            const SizedBox(height: 14),

                            // Diet Preference card
                            _buildDietPreferenceCard(),
                            const SizedBox(height: 14),

                            // Allergens card
                            _buildAllergensCard(),
                            const SizedBox(height: 10),
                            _buildPreferenceNotice(),
                            const SizedBox(height: 14),

                            // Search and filters
                            _buildSearchFilters(),
                            const SizedBox(height: 14),

                            // Menu items by category
                            _buildMenuList(),

                            const SizedBox(height: 24),

                            // Action buttons
                            _buildActionButtons(context),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Saving overlay
        Obx(() {
          if (!controller.isSaving.value) return const SizedBox.shrink();
          return Positioned.fill(
            child: Container(
              color: AppColors.surfaceCard.withValues(alpha: 0.35),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.primaryAccent,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildHeaderCard() {
    return Card(
      color: Colors.white,
      elevation: 3,
      shadowColor: AppColors.black.withValues(alpha: 0.08),
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 6,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryAccent],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Update Your Selections',
                        style: GoogleFonts.poppins(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    // Selection counter pill
                    Obx(() => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                AppColors.primaryAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.primaryAccent
                                  .withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: AppColors.primaryAccent,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${controller.selectedMenuItemIds.length} selected',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryAccent,
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Select the items you want for the event menu.',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchFilters() {
    return Card(
      color: Colors.white,
      elevation: 2,
      shadowColor: AppColors.black.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: (v) => _searchQuery.value = v,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.primary,
              ),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search, color: AppColors.secondary),
                hintText: 'Search dish name...',
                hintStyle: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey.shade400,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: kAccent, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Spacer(),
                TextButton(
                  onPressed: () {
                    _searchController.clear();
                    _searchQuery.value = '';
                  },
                  child: Text(
                    'Clear',
                    style: GoogleFonts.poppins(
                      color: AppColors.primaryAccent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuList() {
    return Obx(() {
      final categories = controller.filteredCategories;

      if (categories.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Text(
              controller.menuItems.isEmpty
                  ? 'No menu items available'
                  : 'No items match your filters',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.secondary,
              ),
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final category in categories) ...[
            _buildCategorySection(category),
            const SizedBox(height: 16),
          ],
        ],
      );
    });
  }

  Widget _buildCategorySection(String category) {
    return Obx(() {
      final items = filteredItemsForCategory(category);

      if (items.isEmpty) {
        return const SizedBox.shrink();
      }

      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category header
              Row(
                children: [
                  Icon(
                    _getCategoryIcon(category),
                    color: AppColors.primaryAccent,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      category,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Text(
                    '${items.length} items',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Items in this category
              for (final item in items)
                Obx(() => MenuItemCard(
                      key: ValueKey('menu_item_${item.menuItemId}'),
                      item: item,
                      selected: controller.isMenuItemSelected(item.menuItemId!),
                      onTap: () => controller.toggleMenuItem(item.menuItemId!),
                    )),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Obx(() => SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed:
                    controller.isSaving.value ? null : () => context.pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.secondary,
                  elevation: 2,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: AppColors.borderSubtle),
                  ),
                  textStyle: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Cancel'),
              ),
            )),
        const SizedBox(width: 12),
        Obx(() => SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: controller.isSaving.value
                    ? null
                    : () async {
                        final success = await controller.saveResponses();
                        if (context.mounted && success) {
                          snackbarController.showSuccessMessage(
                              'Menu selection saved successfully');
                          if (context.mounted) {
                            context.pop();
                          }
                        } else if (context.mounted) {
                          snackbarController
                              .showErrorMessage('Error saving menu selection');
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryAccent,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  textStyle: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: controller.isSaving.value
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save Changes'),
              ),
            )),
      ],
    );
  }

  IconData _getCategoryIcon(String category) {
    final categoryLower = category.toLowerCase();
    if (categoryLower.contains('appetizer') ||
        categoryLower.contains('starter')) {
      return Icons.local_dining;
    } else if (categoryLower.contains('main') ||
        categoryLower.contains('entree')) {
      return Icons.restaurant;
    } else if (categoryLower.contains('dessert') ||
        categoryLower.contains('sweet')) {
      return Icons.cake;
    } else if (categoryLower.contains('drink') ||
        categoryLower.contains('beverage')) {
      return Icons.local_cafe;
    } else if (categoryLower.contains('salad')) {
      return Icons.eco;
    }
    return Icons.fastfood;
  }

  Widget _buildDietPreferenceCard() {
    return Obx(() {
      final selected = controller.dietPref.value;

      Widget chip(DietPreference p, IconData icon) {
        final isSel = selected == p;

        return ChoiceChip(
          selected: isSel,
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSel ? Colors.white : AppColors.primaryAccent,
              ),
              const SizedBox(width: 8),
              Text(p.label),
            ],
          ),
          labelStyle: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            color: isSel ? Colors.white : AppColors.primaryAccent,
          ),
          selectedColor: AppColors.primaryAccent,
          backgroundColor: Colors.white,
          side: BorderSide(
              color: AppColors.primaryAccent.withValues(alpha: 0.35)),
          onSelected: (_) async {
            final result = controller.setDietPreference(p);
            await _handlePreferenceChange(result);
          },
        );
      }

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Diet preference',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose what you eat — we will show matching dishes only.',
              style:
                  GoogleFonts.poppins(fontSize: 12, color: AppColors.secondary),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                chip(
                    DietPreference.veg, Icons.circle), // or any icon you prefer
                chip(DietPreference.nonVeg, Icons.restaurant_rounded),
                chip(DietPreference.vegan, Icons.eco_rounded),
                chip(DietPreference.all, Icons.all_inclusive_rounded),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildAllergensCard() {
    String labelForAllergen(String k) {
      switch (k) {
        case 'tree_nuts':
          return 'Tree nuts';
        case 'shellfish':
          return 'Shellfish';
        default:
          return k[0].toUpperCase() + k.substring(1);
      }
    }

    return Obx(() {
      final selected = controller.selectedAllergens;

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Allergens',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Select allergens to hide dishes containing them.',
              style:
                  GoogleFonts.poppins(fontSize: 12, color: AppColors.secondary),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: GuestMenuSelectionEditController.allergenOptions
                  .map((allergen) {
                final isSel = selected.contains(allergen);
                return FilterChip(
                  selected: isSel,
                  label: Text(labelForAllergen(allergen)),
                  labelStyle: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: isSel ? Colors.white : AppColors.primary,
                  ),
                  selectedColor: Colors.red.shade400,
                  backgroundColor: Colors.white,
                  checkmarkColor: Colors.white,
                  side: BorderSide(
                    color: isSel ? Colors.red.shade400 : kBorder,
                  ),
                  onSelected: (_) async {
                    final result = controller.toggleAllergen(allergen);
                    await _handlePreferenceChange(result);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildPreferenceNotice() {
    return Obx(() {
      if (!controller.hasDietaryPreferenceChanges) {
        return const SizedBox.shrink();
      }

      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primaryAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primaryAccent.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              color: AppColors.primaryAccent,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Your updated diet preference or allergens may change the available menu items. Review the list below, then save to update your backend selection.',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.secondary,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

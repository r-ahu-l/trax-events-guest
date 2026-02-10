import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/controller/global_controllers/snackbar_message_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_menu_selection_edit_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/menu_item_card.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/models/menu_item.dart';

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
        // Purple background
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
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(60.0),
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: kGfPurple,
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
                                  color: kTextBody,
                                ),
                              ),
                            ),
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Title
                            Text(
                              'Menu Selection',
                              style: GoogleFonts.poppins(
                                fontSize: isPhone ? 26 : 32,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Header card
                            _buildHeaderCard(),
                            const SizedBox(height: 14),

                            // Diet Preference card
                            _buildDietPreferenceCard(),
                            const SizedBox(height: 14),

                            // Allergens card
                            _buildAllergensCard(),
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
              color: gfBackground.withOpacity(0.35),
              child: const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: kGfPurple,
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
      shadowColor: Colors.black.withOpacity(0.08),
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 6,
            decoration: const BoxDecoration(
              color: kGfPurple,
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
                          color: kTextDark,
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
                            color: kGfPurple.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: kGfPurple.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: kGfPurple,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${controller.selectedMenuItemIds.length} selected',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: kGfPurple,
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
                    color: kTextBody,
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
      shadowColor: Colors.black.withOpacity(0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kBorder),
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
                color: kTextDark,
              ),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, color: kTextBody),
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
                      color: kGfPurple,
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
                color: kTextBody,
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
          border: Border.all(color: kBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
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
                    color: kGfPurple,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      category,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: kTextDark,
                      ),
                    ),
                  ),
                  Text(
                    '${items.length} items',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: kTextBody,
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
                  foregroundColor: kTextBody,
                  elevation: 2,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: kBorder),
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
                  backgroundColor: kGfPurple,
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
              Icon(icon, size: 16, color: isSel ? Colors.white : kGfPurple),
              const SizedBox(width: 8),
              Text(p.label),
            ],
          ),
          labelStyle: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            color: isSel ? Colors.white : kGfPurple,
          ),
          selectedColor: kGfPurple,
          backgroundColor: Colors.white,
          side: BorderSide(color: kGfPurple.withOpacity(0.35)),
          onSelected: (_) => controller.setDietPreference(p),
        );
      }

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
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
                color: kTextDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Choose what you eat — we will show matching dishes only.',
              style: GoogleFonts.poppins(fontSize: 12, color: kTextBody),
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
          border: Border.all(color: kBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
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
                color: kTextDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Select allergens to hide dishes containing them.',
              style: GoogleFonts.poppins(fontSize: 12, color: kTextBody),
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
                    color: isSel ? Colors.white : kTextDark,
                  ),
                  selectedColor: Colors.red.shade400,
                  backgroundColor: Colors.white,
                  checkmarkColor: Colors.white,
                  side: BorderSide(
                    color: isSel ? Colors.red.shade400 : kBorder,
                  ),
                  onSelected: (_) => controller.toggleAllergen(allergen),
                );
              }).toList(),
            ),
          ],
        ),
      );
    });
  }
}

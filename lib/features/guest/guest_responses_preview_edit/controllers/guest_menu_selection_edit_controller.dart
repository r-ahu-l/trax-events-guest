import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Diet preference options
enum DietPreference {
  veg,
  nonVeg,
  both;

  String get label {
    switch (this) {
      case DietPreference.veg:
        return 'Veg';
      case DietPreference.nonVeg:
        return 'Non-Veg';
      case DietPreference.both:
        return 'Both';
    }
  }
}

/// Controller for editing menu selection responses
class GuestMenuSelectionEditController extends GetxController {
  final isLoading = false.obs;
  final isSaving = false.obs;

  // Session controller
  final _guestSession = Get.find<GuestSessionController>();

  // 🆕 Guest ID for editing (can be main guest or companion)
  String? _editingGuestId;

  // Flag to prevent re-initialization
  bool _isInitialized = false;

  // 🆕 Diet preference filter
  final dietPref = Rxn<DietPreference>();

  // 🆕 Selected allergens
  final selectedAllergens = <String>[].obs;

  // Available allergen options
  static const List<String> allergenOptions = [
    'gluten',
    'dairy',
    'eggs',
    'peanuts',
    'tree_nuts',
    'soy',
    'shellfish',
    'fish',
  ];

  // 🆕 Current response - now gets from session using guestId
  MenuSelectionResponseModel? get menuSelectionResponse {
    final guestId = _editingGuestId ?? _guestSession.guest.value?.guestId;
    if (guestId == null) return null;
    return _guestSession.getMenuResponseForGuest(guestId);
  }

  // Available menu items
  final menuItems = <MenuItem>[].obs;

  // Selected menu item IDs
  final selectedMenuItemIds = <String>[].obs;

  /// 🆕 Initialize with optional guestId (for companion editing)
  void initialize({String? guestId}) {
    // Check if we're editing a different guest
    final isDifferentGuest =
        _editingGuestId != null && _editingGuestId != guestId;

    // Prevent re-initialization on widget rebuilds for the SAME guest
    if (_isInitialized && !isDifferentGuest) {
      print('⚠️ Controller already initialized for same guest, skipping...');
      return;
    }

    // If different guest, clear previous state
    if (isDifferentGuest) {
      print('🔄 Switching to different guest, clearing state...');
      _clearState();
    }

    _editingGuestId = guestId;
    _isInitialized = true;
    _loadMenuItems();
  }

  /// Clear all state when switching guests
  void _clearState() {
    menuItems.clear();
    selectedMenuItemIds.clear();
    dietPref.value = null;
    selectedAllergens.clear();
    isLoading.value = false;
    isSaving.value = false;
  }

  /// Set diet preference
  void setDietPreference(DietPreference pref) {
    dietPref.value = pref;
  }

  /// Toggle allergen selection
  void toggleAllergen(String allergen) {
    if (selectedAllergens.contains(allergen)) {
      selectedAllergens.remove(allergen);
    } else {
      selectedAllergens.add(allergen);
    }
  }

  /// Check if an allergen is selected
  bool isAllergenSelected(String allergen) {
    return selectedAllergens.contains(allergen);
  }

  /// Get filtered menu items based on diet preference and allergens
  List<MenuItem> get filteredMenuItems {
    var items = menuItems.toList();

    // Filter by diet preference
    if (dietPref.value != null && dietPref.value != DietPreference.both) {
      items = items.where((item) {
        if (dietPref.value == DietPreference.veg) {
          return item.foodType == FoodType.veg;
        } else if (dietPref.value == DietPreference.nonVeg) {
          return item.foodType == FoodType.nonVeg;
        }
        return true;
      }).toList();
    }

    // Note: Allergen filtering would go here if MenuItem model had allergens field
    // For now, allergen selection is UI only

    return items;
  }

  /// Get filtered menu items grouped by category
  Map<String, List<MenuItem>> get filteredMenuItemsByCategory {
    final grouped = <String, List<MenuItem>>{};
    for (final item in filteredMenuItems) {
      final category = item.category;
      if (!grouped.containsKey(category)) {
        grouped[category] = [];
      }
      grouped[category]!.add(item);
    }
    return grouped;
  }

  /// Get list of categories (for filtered items)
  List<String> get filteredCategories {
    return filteredMenuItemsByCategory.keys.toList()..sort();
  }

  /// Load menu items from Firestore
  Future<void> _loadMenuItems() async {
    try {
      isLoading.value = true;

      final event = _guestSession.event.value;
      if (event == null || event.selectedMenuItemIds == null) {
        print('⚠️ No menu items configured for this event');
        return;
      }

      print(
          '📋 Loading ${event.selectedMenuItemIds!.length} menu items for event');

      // Fetch menu items
      final menuItemsSnapshot = await FirebaseFirestore.instance
          .collection('menu_items')
          .where(FieldPath.documentId, whereIn: event.selectedMenuItemIds)
          .where('isDisabled', isEqualTo: false)
          .get();

      menuItems.value = menuItemsSnapshot.docs
          .map((doc) => MenuItem.fromFirestore(doc.data(), doc.id))
          .toList();

      print('✅ Loaded ${menuItems.length} menu items');

      // Initialize selected IDs from current response
      if (menuSelectionResponse != null) {
        selectedMenuItemIds.value =
            List.from(menuSelectionResponse!.selectedMenuItemIds);
        print(
            '📝 Initialized with ${selectedMenuItemIds.length} selected items');
      }
    } catch (e) {
      print('❌ Error loading menu items: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Toggle menu item selection
  void toggleMenuItem(String menuItemId) {
    if (selectedMenuItemIds.contains(menuItemId)) {
      selectedMenuItemIds.remove(menuItemId);
    } else {
      selectedMenuItemIds.add(menuItemId);
    }
    print('📝 Selected items: ${selectedMenuItemIds.length}');
  }

  /// Check if a menu item is selected
  bool isMenuItemSelected(String menuItemId) {
    return selectedMenuItemIds.contains(menuItemId);
  }

  /// Save menu selection responses
  Future<bool> saveResponses() async {
    try {
      isSaving.value = true;

      // Create updated response
      final updatedResponse = menuSelectionResponse!.copyWith(
        selectedMenuItemIds: selectedMenuItemIds,
      );

      // Update in session controller (which will save to Firestore)
      await _guestSession.updateMenuSelectionResponse(updatedResponse);

      print('✅ Menu selection responses saved successfully');
      return true;
    } catch (e) {
      print('❌ Error saving menu selection responses: $e');
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Cancel editing and go back
  void cancel(BuildContext context) {
    context.pop();
  }

  /// Get menu items grouped by category
  Map<String, List<MenuItem>> get menuItemsByCategory {
    final grouped = <String, List<MenuItem>>{};
    for (final item in menuItems) {
      final category = item.category;
      if (!grouped.containsKey(category)) {
        grouped[category] = [];
      }
      grouped[category]!.add(item);
    }
    return grouped;
  }

  /// Get list of categories
  List<String> get categories {
    return menuItemsByCategory.keys.toList()..sort();
  }

  @override
  void onClose() {
    // Clear state when controller is disposed
    _clearState();
    _isInitialized = false;
    _editingGuestId = null;
    super.onClose();
  }
}

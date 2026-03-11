import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';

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
  DietPreference _initialDietPref = DietPreference.all;
  List<String> _initialAllergens = const <String>[];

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

  String? get _effectiveGuestId {
    return _editingGuestId ??
        _guestSession.effectiveGuestId(_guestSession.guest.value);
  }

  // 🆕 Current response - now gets from session using guestId
  MenuSelectionResponseModel? get menuSelectionResponse {
    final guestId = _effectiveGuestId;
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
    // BUT reload if menu items are empty (might have been cleared)
    if (_isInitialized && !isDifferentGuest && menuItems.isNotEmpty) {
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
    _initialDietPref = DietPreference.all;
    _initialAllergens = const <String>[];
    isLoading.value = false;
    isSaving.value = false;
  }

  /// Set diet preference
  MenuPreferenceChangeResult setDietPreference(DietPreference pref) {
    if (dietPref.value == pref) {
      return const MenuPreferenceChangeResult();
    }

    dietPref.value = pref;
    return _syncSelectionsWithActiveFilters();
  }

  /// Toggle allergen selection
  MenuPreferenceChangeResult toggleAllergen(String allergen) {
    if (selectedAllergens.contains(allergen)) {
      selectedAllergens.remove(allergen);
    } else {
      selectedAllergens.add(allergen);
    }

    return _syncSelectionsWithActiveFilters();
  }

  /// Check if an allergen is selected
  bool isAllergenSelected(String allergen) {
    return selectedAllergens.contains(allergen);
  }

  /// Get filtered menu items based on diet preference and allergens
  List<MenuItem> get filteredMenuItems {
    var items = menuItems.toList();

    final pref = dietPref.value ?? DietPreference.all;

    if (pref != DietPreference.all) {
      items = items.where((item) {
        final ft = item.foodType;

        if (pref == DietPreference.veg) {
          return ft == FoodType.veg;
        }

        if (pref == DietPreference.nonVeg) {
          return ft == FoodType.nonVeg;
        }

        if (pref == DietPreference.vegan) {
          return ft == FoodType.vegan;
        }

        return true;
      }).toList();
    }

    if (selectedAllergens.isNotEmpty) {
      final blockedAllergens = selectedAllergens
          .map(MenuSelectionResponseModel.normalizeAllergenKey)
          .whereType<String>()
          .toSet();

      items = items.where((item) {
        if (item.allergens.isEmpty) return true;
        return item.allergens.every((allergen) => !blockedAllergens.contains(allergen));
      }).toList();
    }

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

  /// Load menu items from Cloud Function
  Future<void> _loadMenuItems() async {
    try {
      isLoading.value = true;

      final invitationId = _guestSession.currentInvitationId;
      final token = _guestSession.currentToken;

      if (invitationId == null || token == null) {
        print('⚠️ Missing invitation credentials');
        return;
      }

      print('📋 Loading menu items via cloud function...');

      // Use cloud function to fetch menu items (handles groups + ungrouped)
      final cloudFunctions = Get.find<CloudFunctionsService>();
      final result = await cloudFunctions.getSelectedMenuItemsForInvitation(
        invitationId: invitationId,
        token: token,
      );

      // Parse ungrouped items
      final rawItems = (result['items'] as List?) ?? [];
      final ungroupedItems = rawItems.whereType<Map>().map((x) {
        final data = Map<String, dynamic>.from(x);
        return _menuItemFromCloudFunction(data);
      }).toList();

      // Parse grouped items (extract items from groups)
      final rawGroups = (result['groups'] as List?) ?? [];
      final groupedItems = <MenuItem>[];
      for (final group in rawGroups.whereType<Map>()) {
        final groupItems = (group['items'] as List?) ?? [];
        for (final item in groupItems.whereType<Map>()) {
          final data = Map<String, dynamic>.from(item);
          groupedItems.add(_menuItemFromCloudFunction(data));
        }
      }

      // Combine all items (deduped by menuItemId)
      final allItemsMap = <String, MenuItem>{};
      for (final item in [...ungroupedItems, ...groupedItems]) {
        final itemId = item.menuItemId ?? '';
        if (itemId.isNotEmpty) {
          allItemsMap[itemId] = item;
        }
      }
      menuItems.value = allItemsMap.values.toList();

      print('✅ Loaded ${menuItems.length} menu items');

      // Initialize selected IDs from current response
      if (menuSelectionResponse != null) {
        final response = menuSelectionResponse!;
        final responseDiet = DietPreferenceX.fromDb(response.dietPreference);

        dietPref.value = responseDiet;
        _initialDietPref = responseDiet;

        final responseAllergens = response.allergens
            .map(MenuSelectionResponseModel.normalizeAllergenKey)
            .whereType<String>()
            .toList();
        selectedAllergens.assignAll(responseAllergens);
        _initialAllergens = List<String>.from(responseAllergens);

        selectedMenuItemIds.value =
            List.from(response.selectedMenuItemIds);
        print(
            '📝 Initialized with ${selectedMenuItemIds.length} selected items');
      } else {
        dietPref.value = DietPreference.all;
        _initialDietPref = DietPreference.all;
        selectedAllergens.clear();
        _initialAllergens = const <String>[];
      }
    } catch (e) {
      print('❌ Error loading menu items: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Convert cloud function data to MenuItem
  MenuItem _menuItemFromCloudFunction(Map<String, dynamic> data) {
    final ftRaw = (data['foodType'] ?? '').toString().trim().toLowerCase();
    final norm =
        ftRaw.replaceAll('_', '').replaceAll('-', '').replaceAll(' ', '');

    FoodType? parsedFoodType;
    if (norm == 'vegan' || norm == 'plantbased') {
      parsedFoodType = FoodType.vegan;
    } else if (norm == 'veg' || norm == 'vegetarian') {
      parsedFoodType = FoodType.veg;
    } else if (norm == 'nonveg' ||
        norm == 'nonvegetarian' ||
        norm.startsWith('non')) {
      parsedFoodType = FoodType.nonVeg;
    }

    // Cloud function uses 'id' while Firestore uses 'menuItemId'
    final id = (data['id'] ?? data['menuItemId'] ?? '').toString();
    final category =
        (data['categoryLabel'] ?? data['category'] ?? 'Other').toString();

    return MenuItem(
      menuItemId: id,
      menuId: data['menuId'] as String?,
      organisationId: data['organisationId'] as String?,
      name: data['name'] as String? ?? '',
      category: category,
      description: data['description'] as String?,
      imagePath: data['imagePath'] as String?,
      imageUrl: data['imageUrl'] as String?,
      price: data['price'] != null ? (data['price'] as num).toDouble() : null,
      isDisabled: data['isDisabled'] as bool? ?? false,
      foodType: parsedFoodType,
      allergens: _normalizeAllergens(data['allergens']),
    );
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

      final currentResponse = menuSelectionResponse;
      if (currentResponse == null) {
        print('❌ No existing menu selection response found');
        return false;
      }

      // Create updated response
      final updatedResponse = currentResponse.copyWith(
        selectedMenuItemIds: List<String>.from(selectedMenuItemIds),
        dietPreference: (dietPref.value ?? DietPreference.all).dbValue,
        allergens: List<String>.from(selectedAllergens),
      );

      // Update in session controller (which will save to Firestore)
      await _guestSession.updateMenuSelectionResponse(updatedResponse);

      _initialDietPref = dietPref.value ?? DietPreference.all;
      _initialAllergens = List<String>.from(selectedAllergens);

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

  bool get hasDietaryPreferenceChanges {
    final currentDiet = dietPref.value ?? DietPreference.all;
    final currentAllergens = selectedAllergens.toList()..sort();
    final initialAllergens = _initialAllergens.toList()..sort();

    if (currentDiet != _initialDietPref) return true;
    if (currentAllergens.length != initialAllergens.length) return true;

    for (var i = 0; i < currentAllergens.length; i++) {
      if (currentAllergens[i] != initialAllergens[i]) return true;
    }

    return false;
  }

  MenuPreferenceChangeResult _syncSelectionsWithActiveFilters() {
    final removedItemNames = <String>[];
    final visibleIds = filteredMenuItems
        .map((item) => item.menuItemId)
        .whereType<String>()
        .toSet();

    selectedMenuItemIds.removeWhere((itemId) {
      final shouldRemove = !visibleIds.contains(itemId);
      if (!shouldRemove) return false;

      for (final item in menuItems) {
        if (item.menuItemId == itemId) {
          removedItemNames.add(item.name);
          break;
        }
      }

      return true;
    });

    return MenuPreferenceChangeResult(
      preferencesChanged: hasDietaryPreferenceChanges,
      removedItemNames: removedItemNames,
    );
  }

  List<String> _normalizeAllergens(dynamic raw) {
    final values = <String>[];

    void addValue(dynamic value) {
      final normalized =
          MenuSelectionResponseModel.normalizeAllergenKey(value?.toString());
      if (normalized != null && !values.contains(normalized)) {
        values.add(normalized);
      }
    }

    if (raw is List) {
      for (final value in raw) {
        addValue(value);
      }
    } else if (raw is String) {
      for (final value in raw.split(',')) {
        addValue(value);
      }
    } else if (raw is Map) {
      raw.forEach((key, value) {
        if (value == true) addValue(key);
      });
    }

    return values;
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

class MenuPreferenceChangeResult {
  final bool preferencesChanged;
  final List<String> removedItemNames;

  const MenuPreferenceChangeResult({
    this.preferencesChanged = false,
    this.removedItemNames = const <String>[],
  });

  bool get removedAnySelections => removedItemNames.isNotEmpty;
}

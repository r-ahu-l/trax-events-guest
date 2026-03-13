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

  String? _editingGuestId;

  bool _isInitialized = false;
  DietPreference _initialDietPref = DietPreference.all;
  List<String> _initialAllergens = const <String>[];

  final dietPref = Rxn<DietPreference>();
  final selectedAllergens = <String>[].obs;
  final menuGroups = <MenuSelectionEditGroup>[].obs;
  final ungroupedMenuItemIds = <String>{}.obs;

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

  MenuSelectionResponseModel? get menuSelectionResponse {
    final guestId = _effectiveGuestId;
    if (guestId == null) return null;
    return _guestSession.getMenuResponseForGuest(guestId);
  }

  final menuItems = <MenuItem>[].obs;
  final selectedMenuItemIds = <String>[].obs;

  void initialize({String? guestId}) {
    final isDifferentGuest =
        _editingGuestId != null && _editingGuestId != guestId;

    if (_isInitialized && !isDifferentGuest && menuItems.isNotEmpty) {
      debugPrint('⚠️ Controller already initialized for same guest, skipping...');
      return;
    }

    if (isDifferentGuest) {
      debugPrint('🔄 Switching to different guest, clearing state...');
      _clearState();
    }

    _editingGuestId = guestId;
    _isInitialized = true;
    _loadMenuItems();
  }

  void _clearState() {
    menuItems.clear();
    menuGroups.clear();
    ungroupedMenuItemIds.clear();
    selectedMenuItemIds.clear();
    dietPref.value = null;
    selectedAllergens.clear();
    _initialDietPref = DietPreference.all;
    _initialAllergens = const <String>[];
    isLoading.value = false;
    isSaving.value = false;
  }

  MenuPreferenceChangeResult setDietPreference(DietPreference pref) {
    if (dietPref.value == pref) {
      return const MenuPreferenceChangeResult();
    }

    dietPref.value = pref;
    return _syncSelectionsWithActiveFilters();
  }

  MenuPreferenceChangeResult toggleAllergen(String allergen) {
    if (selectedAllergens.contains(allergen)) {
      selectedAllergens.remove(allergen);
    } else {
      selectedAllergens.add(allergen);
    }

    return _syncSelectionsWithActiveFilters();
  }

  bool isAllergenSelected(String allergen) {
    return selectedAllergens.contains(allergen);
  }

  List<MenuItem> get filteredMenuItems {
    return _applyActiveFilters(menuItems);
  }

  List<MenuItem> get ungroupedMenuItems {
    return menuItems
        .where((item) => ungroupedMenuItemIds.contains(item.menuItemId))
        .toList();
  }

  List<MenuItem> get filteredUngroupedMenuItems {
    return _applyActiveFilters(ungroupedMenuItems);
  }

  List<MenuSelectionEditGroup> get filteredMenuGroups {
    return menuGroups
        .map((group) => group.copyWith(items: _applyActiveFilters(group.items)))
        .where((group) => group.items.isNotEmpty)
        .toList();
  }

  Map<String, List<MenuItem>> get filteredMenuItemsByCategory {
    return _groupItemsByCategory(filteredUngroupedMenuItems);
  }

  List<String> get filteredCategories {
    return filteredMenuItemsByCategory.keys.toList()..sort();
  }

  List<MenuSelectionEditGroup> get overLimitGroups {
    return menuGroups
        .where((group) => selectedCountForGroup(group.groupId) > group.maxPick)
        .toList();
  }

  String? get selectionValidationMessage {
    if (overLimitGroups.isEmpty) return null;

    final group = overLimitGroups.first;
    final selectedCount = selectedCountForGroup(group.groupId);
    final itemLabel = group.maxPick == 1 ? 'item' : 'items';
    return 'Reduce "${group.name}" to ${group.maxPick} $itemLabel or fewer. '
        'You currently have $selectedCount selected.';
  }

  List<MenuItem> _applyActiveFilters(Iterable<MenuItem> sourceItems) {
    var items = sourceItems.toList();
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
        return item.allergens
            .every((allergen) => !blockedAllergens.contains(allergen));
      }).toList();
    }

    return items;
  }

  Map<String, List<MenuItem>> _groupItemsByCategory(
      Iterable<MenuItem> sourceItems) {
    final grouped = <String, List<MenuItem>>{};
    for (final item in sourceItems) {
      final category = item.category;
      if (!grouped.containsKey(category)) {
        grouped[category] = [];
      }
      grouped[category]!.add(item);
    }
    return grouped;
  }

  Future<void> _loadMenuItems() async {
    try {
      isLoading.value = true;

      final invitationId = _guestSession.currentInvitationId;
      final token = _guestSession.currentToken;

      if (invitationId == null || token == null) {
        debugPrint('⚠️ Missing invitation credentials');
        return;
      }

      debugPrint('📋 Loading menu items via cloud function...');

      final cloudFunctions = Get.find<CloudFunctionsService>();
      final result = await cloudFunctions.getSelectedMenuItemsForInvitation(
        invitationId: invitationId,
        token: token,
      );

      final rawItems = (result['items'] as List?) ?? [];
      final ungroupedItems = rawItems.whereType<Map>().map((x) {
        final data = Map<String, dynamic>.from(x);
        return _menuItemFromCloudFunction(data);
      }).toList();

      final rawGroups = (result['groups'] as List?) ?? [];
      final parsedGroups = <MenuSelectionEditGroup>[];
      final groupedItems = <MenuItem>[];
      for (final group in rawGroups.whereType<Map>()) {
        final groupData = Map<String, dynamic>.from(group);
        final groupItems = (group['items'] as List?) ?? [];
        final parsedItems = <MenuItem>[];

        for (final item in groupItems.whereType<Map>()) {
          final data = Map<String, dynamic>.from(item);
          final parsedItem = _menuItemFromCloudFunction(data);
          groupedItems.add(parsedItem);
          parsedItems.add(parsedItem);
        }

        if (parsedItems.isEmpty) {
          continue;
        }

        parsedGroups.add(
          MenuSelectionEditGroup(
            groupId: (groupData['groupId'] ?? '').toString(),
            name: (groupData['name'] ?? 'Menu Group').toString(),
            maxPick: (groupData['maxPick'] is num)
                ? (groupData['maxPick'] as num).toInt().clamp(1, 999)
                : 1,
            categoryKey: (groupData['categoryKey'] ?? '').toString(),
            categoryLabel: (groupData['categoryLabel'] ?? '').toString(),
            items: parsedItems,
          ),
        );
      }

      final allItemsMap = <String, MenuItem>{};
      for (final item in [...ungroupedItems, ...groupedItems]) {
        final itemId = item.menuItemId ?? '';
        if (itemId.isNotEmpty) {
          allItemsMap[itemId] = item;
        }
      }
      menuItems.assignAll(allItemsMap.values);
      menuGroups.assignAll(parsedGroups);
      ungroupedMenuItemIds
        ..clear()
        ..addAll(
          ungroupedItems
              .map((item) => item.menuItemId)
              .whereType<String>()
              .where((id) => id.isNotEmpty),
        );

      debugPrint('✅ Loaded ${menuItems.length} menu items');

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

        selectedMenuItemIds.assignAll(
          response.selectedMenuItemIds
              .where((id) => allItemsMap.containsKey(id))
              .toSet(),
        );
        debugPrint(
            '📝 Initialized with ${selectedMenuItemIds.length} selected items');
      } else {
        dietPref.value = DietPreference.all;
        _initialDietPref = DietPreference.all;
        selectedAllergens.clear();
        _initialAllergens = const <String>[];
        selectedMenuItemIds.clear();
      }
    } catch (e) {
      debugPrint('❌ Error loading menu items: $e');
    } finally {
      isLoading.value = false;
    }
  }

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

  MenuItemToggleResult toggleMenuItem(String menuItemId) {
    if (selectedMenuItemIds.contains(menuItemId)) {
      selectedMenuItemIds.remove(menuItemId);
      debugPrint('📝 Selected items: ${selectedMenuItemIds.length}');
      return const MenuItemToggleResult(changed: true);
    }

    final group = groupForItem(menuItemId);
    if (group == null) {
      selectedMenuItemIds.add(menuItemId);
      debugPrint('📝 Selected items: ${selectedMenuItemIds.length}');
      return const MenuItemToggleResult(changed: true);
    }

    final selectedInGroup = selectedIdsForGroup(group.groupId);
    if (group.maxPick <= 1) {
      if (selectedInGroup.isNotEmpty) {
        selectedMenuItemIds.removeWhere(selectedInGroup.contains);
      }
      selectedMenuItemIds.add(menuItemId);
      debugPrint('📝 Selected items: ${selectedMenuItemIds.length}');
      return MenuItemToggleResult(
        changed: true,
        replacedSelection: selectedInGroup.isNotEmpty,
      );
    }

    if (selectedInGroup.length >= group.maxPick) {
      return MenuItemToggleResult(
        blockedByMaxPick: true,
        message:
            'You can select up to ${group.maxPick} items in "${group.name}".',
      );
    }

    selectedMenuItemIds.add(menuItemId);
    debugPrint('📝 Selected items: ${selectedMenuItemIds.length}');
    return const MenuItemToggleResult(changed: true);
  }

  bool isMenuItemSelected(String menuItemId) {
    return selectedMenuItemIds.contains(menuItemId);
  }

  MenuSelectionEditGroup? groupForItem(String menuItemId) {
    return menuGroups.firstWhereOrNull(
      (group) => group.itemIds.contains(menuItemId),
    );
  }

  List<String> selectedIdsForGroup(String groupId) {
    final group = menuGroups.firstWhereOrNull((x) => x.groupId == groupId);
    if (group == null) return const <String>[];

    return group.itemIds
        .where(selectedMenuItemIds.contains)
        .toList(growable: false);
  }

  int selectedCountForGroup(String groupId) {
    return selectedIdsForGroup(groupId).length;
  }

  bool canSelectMenuItem(String menuItemId) {
    final group = groupForItem(menuItemId);
    if (group == null) return true;
    if (group.maxPick <= 1) return true;
    if (isMenuItemSelected(menuItemId)) return true;
    return selectedCountForGroup(group.groupId) < group.maxPick;
  }

  Future<SaveMenuSelectionResult> saveResponses() async {
    try {
      final validationMessage = selectionValidationMessage;
      if (validationMessage != null) {
        return SaveMenuSelectionResult(
          success: false,
          error: validationMessage,
        );
      }

      isSaving.value = true;

      final currentResponse = menuSelectionResponse;
      if (currentResponse == null) {
        debugPrint('❌ No existing menu selection response found');
        return const SaveMenuSelectionResult(
          success: false,
          error: 'No existing menu selection response found.',
        );
      }

      final updatedResponse = currentResponse.copyWith(
        selectedMenuItemIds: List<String>.from(selectedMenuItemIds),
        dietPreference: (dietPref.value ?? DietPreference.all).dbValue,
        allergens: List<String>.from(selectedAllergens),
      );

      final didUpdate =
          await _guestSession.updateMenuSelectionResponse(updatedResponse);
      if (!didUpdate) {
        return const SaveMenuSelectionResult(
          success: false,
          error: 'Error saving menu selection.',
        );
      }

      _initialDietPref = dietPref.value ?? DietPreference.all;
      _initialAllergens = List<String>.from(selectedAllergens);

      debugPrint('✅ Menu selection responses saved successfully');
      return const SaveMenuSelectionResult(success: true);
    } catch (e) {
      debugPrint('❌ Error saving menu selection responses: $e');
      return SaveMenuSelectionResult(
        success: false,
        error: 'Error saving menu selection: $e',
      );
    } finally {
      isSaving.value = false;
    }
  }

  void cancel(BuildContext context) {
    context.pop();
  }

  Map<String, List<MenuItem>> get menuItemsByCategory {
    return _groupItemsByCategory(menuItems);
  }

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
    _clearState();
    _isInitialized = false;
    _editingGuestId = null;
    super.onClose();
  }
}

class MenuSelectionEditGroup {
  final String groupId;
  final String name;
  final int maxPick;
  final String categoryKey;
  final String categoryLabel;
  final List<MenuItem> items;

  const MenuSelectionEditGroup({
    required this.groupId,
    required this.name,
    required this.maxPick,
    required this.categoryKey,
    required this.categoryLabel,
    required this.items,
  });

  List<String> get itemIds => items
      .map((item) => item.menuItemId)
      .whereType<String>()
      .where((id) => id.isNotEmpty)
      .toList(growable: false);

  String get displayCategoryLabel {
    if (categoryLabel.trim().isNotEmpty) return categoryLabel.trim();
    if (items.isNotEmpty) return items.first.category;
    return 'Menu Group';
  }

  MenuSelectionEditGroup copyWith({
    String? groupId,
    String? name,
    int? maxPick,
    String? categoryKey,
    String? categoryLabel,
    List<MenuItem>? items,
  }) {
    return MenuSelectionEditGroup(
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      maxPick: maxPick ?? this.maxPick,
      categoryKey: categoryKey ?? this.categoryKey,
      categoryLabel: categoryLabel ?? this.categoryLabel,
      items: items ?? this.items,
    );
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

class MenuItemToggleResult {
  final bool changed;
  final bool blockedByMaxPick;
  final bool replacedSelection;
  final String? message;

  const MenuItemToggleResult({
    this.changed = false,
    this.blockedByMaxPick = false,
    this.replacedSelection = false,
    this.message,
  });
}

class SaveMenuSelectionResult {
  final bool success;
  final String? error;

  const SaveMenuSelectionResult({
    required this.success,
    this.error,
  });
}

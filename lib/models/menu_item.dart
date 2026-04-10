import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';

enum FoodType { veg, nonVeg, vegan }

extension FoodTypeExt on FoodType {
  String label() {
    switch (this) {
      case FoodType.veg:
        return 'Veg';
      case FoodType.nonVeg:
        return 'Non-Veg';
      case FoodType.vegan:
        return 'Vegan';
    }
  }

  String get dbValue {
    switch (this) {
      case FoodType.veg:
        return 'veg';
      case FoodType.nonVeg:
        return 'non_veg';
      case FoodType.vegan:
        return 'vegan';
    }
  }
}

enum DietPreference { all, veg, nonVeg, vegan }

extension DietPreferenceX on DietPreference {
  String get dbValue {
    switch (this) {
      case DietPreference.all:
        return 'all';
      case DietPreference.veg:
        return 'veg';
      case DietPreference.nonVeg:
        return 'non_veg';
      case DietPreference.vegan:
        return 'vegan';
    }
  }

  String get label {
    switch (this) {
      case DietPreference.all:
        return 'All';
      case DietPreference.veg:
        return 'Veg';
      case DietPreference.nonVeg:
        return 'Non-Veg';
      case DietPreference.vegan:
        return 'Vegan';
    }
  }

  static DietPreference fromDb(String? v) {
    final s = (v ?? '').trim().toLowerCase();
    final norm = s.replaceAll('_', '').replaceAll('-', '').replaceAll(' ', '');

    if (norm == 'vegan' || norm == 'plantbased') return DietPreference.vegan;
    if (norm == 'veg' || norm == 'vegetarian') return DietPreference.veg;
    if (norm.startsWith('non') || norm == 'nonveg' || norm == 'nonvegetarian') {
      return DietPreference.nonVeg;
    }

    // legacy -> all
    if (norm == 'both' ||
        norm == 'nopreference' ||
        norm == 'all' ||
        norm.isEmpty) {
      return DietPreference.all;
    }

    return DietPreference.all;
  }
}

class MenuItem {
  final String? menuItemId; // Firestore doc id
  final String? menuId; // Links to menus/{menuId}
  final String? organisationId;

  final String name;
  final String
      category; // Changed from MenuCategory enum to String to support custom categories

  final String? description;
  final String? imagePath;
  final String? imageUrl;

  /// NEW: price of the item (optional)
  final double? price;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  final bool isDisabled;
  final FoodType? foodType;
  final List<String> allergens;

  MenuItem({
    this.menuItemId,
    this.menuId,
    this.organisationId,
    required this.name,
    required this.category,
    this.description,
    this.imagePath,
    this.imageUrl,
    this.price,
    this.createdAt,
    this.updatedAt,
    this.isDisabled = false,
    this.foodType,
    this.allergens = const <String>[],
  });

  Map<String, dynamic> toFirestoreCreate() {
    return {
      'menuItemId': menuItemId,
      'menuId': menuId,
      'organisationId': organisationId,
      'name': name,
      'category': category, // Now already a string
      'description': description,
      'imagePath': imagePath,
      'imageUrl': imageUrl,
      'price': price,
      'isDisabled': isDisabled,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'foodType': foodType?.dbValue,
      'allergens': allergens,
    };
  }

  Map<String, dynamic> toFirestoreUpdate() {
    return {
      'menuItemId': menuItemId,
      'menuId': menuId,
      'organisationId': organisationId,
      'name': name,
      'category': category, // Now already a string
      'description': description,
      'imagePath': imagePath,
      'imageUrl': imageUrl,
      'price': price,
      'isDisabled': isDisabled,
      'updatedAt': FieldValue.serverTimestamp(),
      'foodType': foodType?.dbValue,
      'allergens': allergens,
    };
  }

  factory MenuItem.fromFirestore(Map<String, dynamic> data, [String? id]) {
    final ftRaw = (data['foodType'] ?? '').toString().trim().toLowerCase();
    final norm =
        ftRaw.replaceAll('_', '').replaceAll('-', '').replaceAll(' ', '');
    final parsedAllergens = _normalizeAllergens(data['allergens']);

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

    return MenuItem(
      menuItemId: id ?? data['menuItemId'] as String?,
      menuId: data['menuId'] as String?,
      organisationId: data['organisationId'] as String?,
      name: data['name'] as String? ?? '',
      category: data['category'] as String? ??
          'Other', // Direct string assignment with fallback
      description: data['description'] as String?,
      imagePath: data['imagePath'] as String?,
      imageUrl: data['imageUrl'] as String?,
      price: data['price'] != null ? (data['price'] as num).toDouble() : null,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
      isDisabled: data['isDisabled'] as bool? ?? false,
      foodType: parsedFoodType,
      allergens: parsedAllergens,
    );
  }

  MenuItem copyWith({
    String? menuItemId,
    String? menuId,
    String? organisationId,
    String? name,
    String? category, // Changed from MenuCategory to String
    String? description,
    String? imagePath,
    String? imageUrl,
    double? price,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDisabled,
    FoodType? foodType,
    List<String>? allergens,
  }) {
    return MenuItem(
      menuItemId: menuItemId ?? this.menuItemId,
      menuId: menuId ?? this.menuId,
      organisationId: organisationId ?? this.organisationId,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      imageUrl: imageUrl ?? this.imageUrl,
      price: price ?? this.price,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDisabled: isDisabled ?? this.isDisabled,
      foodType: foodType ?? this.foodType,
      allergens: allergens ?? this.allergens,
    );
  }

  static List<String> _normalizeAllergens(dynamic raw) {
    final values = <String>[];

    void addValue(dynamic item) {
      final normalized =
          MenuSelectionResponseModel.normalizeAllergenKey(item?.toString());
      if (normalized != null && !values.contains(normalized)) {
        values.add(normalized);
      }
    }

    if (raw is List) {
      for (final item in raw) {
        addValue(item);
      }
    } else if (raw is String) {
      for (final item in raw.split(',')) {
        addValue(item);
      }
    } else if (raw is Map) {
      raw.forEach((key, value) {
        if (value == true) addValue(key);
      });
    }

    return values;
  }
}

/// ✅ Group DTO returned by Cloud Function
class MenuGroupDto {
  final String groupId;
  final String name;
  final int maxPick;
  final String categoryKey;
  final String categoryLabel;
  final List<MenuItemDto> items;

  MenuGroupDto({
    required this.groupId,
    required this.name,
    required this.maxPick,
    required this.categoryKey,
    required this.categoryLabel,
    required this.items,
  });

  factory MenuGroupDto.fromMap(Map<String, dynamic> m) {
    final rawItems = (m['items'] as List? ?? []);
    return MenuGroupDto(
      groupId: (m['groupId'] ?? '').toString(),
      name: (m['name'] ?? '').toString(),
      maxPick: (m['maxPick'] is num) ? (m['maxPick'] as num).toInt() : 1,
      categoryKey: (m['categoryKey'] ?? '').toString(),
      categoryLabel: (m['categoryLabel'] ?? '').toString(),
      items: rawItems
          .whereType<Map>()
          .map((x) => MenuItemDto.fromMap(Map<String, dynamic>.from(x)))
          .toList(),
    );
  }
}

/// DTO for menu items displayed in the UI.
class MenuItemDto {
  final String id;
  final String name;
  final String description;
  final String categoryLabel;
  final bool? isVeg;
  final String? foodType;
  final double? price;
  final String? imagePath;
  final String? imageUrl;

  MenuItemDto({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryLabel,
    required this.isVeg,
    required this.foodType,
    required this.price,
    this.imagePath,
    this.imageUrl,
  });

  factory MenuItemDto.fromMap(Map<String, dynamic> m) {
    double? asDouble(dynamic v) {
      if (v == null) return null;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString());
    }

    final rawFoodType = (m['foodType'] ?? '').toString();
    final parsedIsVeg = _parseBool(m['isVeg']);
    final derivedIsVeg = parsedIsVeg ?? _deriveIsVegFromFoodType(rawFoodType);

    final labelFromCf = (m['categoryLabel'] ?? '').toString().trim();
    final rawCategory = (m['categoryKey'] ?? m['category'] ?? '').toString();

    return MenuItemDto(
      id: (m['id'] ?? '').toString(),
      name: (m['name'] ?? 'Menu item').toString(),
      description: (m['description'] ?? '').toString(),
      categoryLabel:
          labelFromCf.isNotEmpty ? labelFromCf : _prettyCategory(rawCategory),
      isVeg: derivedIsVeg,
      foodType: rawFoodType.trim().isEmpty ? null : rawFoodType.trim(),
      price: asDouble(m['price']),
      imagePath:
          m['imagePath'] != null && m['imagePath'].toString().trim().isNotEmpty
              ? m['imagePath'].toString()
              : null,
      imageUrl:
          m['imageUrl'] != null && m['imageUrl'].toString().trim().isNotEmpty
              ? m['imageUrl'].toString()
              : null,
    );
  }

  static bool? _parseBool(dynamic v) {
    if (v == null) return null;
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = v.toString().trim().toLowerCase();
    if (s == 'true' || s == '1' || s == 'yes') return true;
    if (s == 'false' || s == '0' || s == 'no') return false;
    return null;
  }

  static bool? _deriveIsVegFromFoodType(String? ft) {
    final raw = (ft ?? '').trim().toLowerCase();
    if (raw.isEmpty) return null;

    final norm =
        raw.replaceAll('_', '').replaceAll('-', '').replaceAll(' ', '');

    if (norm == 'vegan' || norm == 'plantbased')
      return true; // vegan is veg-safe
    if (norm == 'veg' || norm == 'vegetarian') return true;

    if (norm.startsWith('non') || norm == 'nonveg' || norm == 'nonvegetarian')
      return false;

    return null;
  }

  static String _prettyCategory(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return 'Other';

    final lower = s.toLowerCase();
    if (lower == 'dessert') return 'Desserts';
    if (lower == 'entree') return 'Entrees';
    if (lower == 'appetizer') return 'Appetizers';
    if (lower == 'drink') return 'Beverages';

    final spaced =
        s.replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m[1]}').trim();
    final title = spaced.split(' ').where((w) => w.isNotEmpty).map((w) {
      final t = w.toLowerCase();
      if (t == 'bbq') return 'BBQ';
      return t[0].toUpperCase() + t.substring(1);
    }).join(' ');

    if (s == 'lateNightSnacks') return 'Late-Night Snacks';
    if (s == 'kidsMenu') return 'Kids Menu';
    if (s == 'culturalRegional') return 'Cultural / Regional';
    if (s == 'dietSpecific') return 'Diet-Specific';

    return title;
  }
}

bool matchesDiet(MenuItemDto it, DietPreference pref) {
  if (pref == DietPreference.all) return true;

  final ft = (it.foodType ?? '').trim().toLowerCase();
  final norm = ft.replaceAll('_', '').replaceAll('-', '').replaceAll(' ', '');

  if (pref == DietPreference.vegan) {
    return norm == 'vegan' || norm == 'plantbased';
  }

  if (pref == DietPreference.veg) {
    return norm == 'veg' || norm == 'vegetarian';
  }

  if (pref == DietPreference.nonVeg) {
    return norm.startsWith('non') ||
        norm.contains('nonveg') ||
        norm.contains('nonvegetarian');
  }

  // keep unknown visible
  return true;
}

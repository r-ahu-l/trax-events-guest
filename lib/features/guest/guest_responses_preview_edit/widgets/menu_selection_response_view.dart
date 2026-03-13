import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/menu_item_card.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';
import 'package:trax_guest_portal/services/guest_firestore_services.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class MenuSelectionResponseView extends StatefulWidget {
  final MenuSelectionResponseModel response;

  /// true => show prices, false => hide prices
  final bool showPrices;

  const MenuSelectionResponseView({
    super.key,
    required this.response,
    this.showPrices = true,
  });

  @override
  State<MenuSelectionResponseView> createState() =>
      _MenuSelectionResponseViewState();
}

class _MenuSelectionResponseViewState extends State<MenuSelectionResponseView> {
  late Future<MenuSelectionPreviewData> _previewFuture;

  GuestFirestoreServices get _guestFirestore =>
      Get.find<GuestFirestoreServices>();
  GuestSessionController get _guestSession =>
      Get.find<GuestSessionController>();
  CloudFunctionsService get _cloudFunctions =>
      Get.find<CloudFunctionsService>();

  @override
  void initState() {
    super.initState();
    _previewFuture = _fetchPreviewData();
  }

  @override
  void didUpdateWidget(covariant MenuSelectionResponseView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.response.responseId != widget.response.responseId ||
        oldWidget.response.invitationId != widget.response.invitationId ||
        !_sameSelectedIds(
          oldWidget.response.selectedMenuItemIds,
          widget.response.selectedMenuItemIds,
        )) {
      _previewFuture = _fetchPreviewData();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.response.selectedMenuItemIds.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          'No menu items selected yet',
          style: GoogleFonts.poppins(fontSize: 14, color: kTextBody),
        ),
      );
    }

    return FutureBuilder<MenuSelectionPreviewData>(
      future: _previewFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child:
                  CircularProgressIndicator(strokeWidth: 3, color: kGfPurple),
            ),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Error loading menu items',
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.redAccent),
            ),
          );
        }

        final previewData = snapshot.data ?? const MenuSelectionPreviewData();
        if (previewData.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'No menu items found',
              style: GoogleFonts.poppins(fontSize: 14, color: kTextBody),
            ),
          );
        }

        final categoryEntries =
            previewData.ungroupedByCategory.entries.toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (previewData.groups.isNotEmpty) ...[
              _buildSectionHeading(
                title: 'Pick-Limited Groups',
                subtitle:
                    'Your saved selections are grouped the same way as the edit screen.',
              ),
              const SizedBox(height: 12),
              for (final group in previewData.groups) ...[
                _buildGroupSection(group),
                const SizedBox(height: 16),
              ],
            ],
            if (categoryEntries.isNotEmpty) ...[
              _buildSectionHeading(
                title: previewData.groups.isNotEmpty
                    ? 'Additional Items'
                    : 'Menu Items',
                subtitle: previewData.groups.isNotEmpty
                    ? 'These saved dishes are not part of a capped group.'
                    : 'Your saved menu items are grouped by category.',
              ),
              const SizedBox(height: 12),
              for (final entry in categoryEntries) ...[
                _buildCategorySection(entry.key, entry.value),
                const SizedBox(height: 16),
              ],
            ],
          ],
        );
      },
    );
  }

  Widget _buildSectionHeading({
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: AppColors.secondary,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildGroupSection(MenuSelectionPreviewGroup group) {
    final selectedCount = group.items.length;
    final isAtLimit = selectedCount >= group.maxPick;
    final isOverLimit = selectedCount > group.maxPick;
    final statusColor = isOverLimit
        ? Colors.red.shade700
        : isAtLimit
            ? Colors.orange.shade800
            : AppColors.primaryAccent;
    final borderColor = isOverLimit
        ? Colors.red.shade200
        : isAtLimit
            ? Colors.orange.shade200
            : AppColors.borderSubtle;
    final backgroundColor = isOverLimit
        ? Colors.red.shade50
        : isAtLimit
            ? Colors.orange.shade50
            : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    _getCategoryIcon(group.displayCategoryLabel),
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        group.maxPick == 1
                            ? 'Saved up to 1 item from this menu group.'
                            : 'Saved $selectedCount of up to ${group.maxPick} items from this menu group.',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.secondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border:
                        Border.all(color: statusColor.withValues(alpha: 0.22)),
                  ),
                  child: Text(
                    '$selectedCount / ${group.maxPick}',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildMetaChip(
                  label: group.displayCategoryLabel,
                  color: AppColors.primaryAccent,
                ),
                _buildMetaChip(
                  label: group.maxPick == 1
                      ? 'Up to 1 item'
                      : 'Up to ${group.maxPick} items',
                  color: statusColor,
                ),
                if (isAtLimit && !isOverLimit)
                  _buildMetaChip(
                    label: 'Limit reached',
                    color: Colors.orange.shade800,
                  ),
                if (isOverLimit)
                  _buildMetaChip(
                    label: 'Too many selected',
                    color: Colors.red.shade700,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            for (final item in group.items)
              MenuItemCard(
                key: ValueKey(
                    'preview_group_${group.groupId}_${item.menuItemId}'),
                item: item,
                selected: true,
                readOnly: true,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaChip({
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildCategorySection(String category, List<MenuItem> items) {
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
            for (final item in items)
              MenuItemCard(
                key: ValueKey('preview_item_${item.menuItemId}'),
                item: item,
                selected: true,
                readOnly: true,
              ),
          ],
        ),
      ),
    );
  }

  Future<MenuSelectionPreviewData> _fetchPreviewData() async {
    final selectedIds = widget.response.selectedMenuItemIds;
    if (selectedIds.isEmpty) {
      return const MenuSelectionPreviewData();
    }

    final selectedSet = selectedIds.toSet();
    final itemById = <String, MenuItem>{};
    final groupedItemIds = <String>{};
    final groups = <MenuSelectionPreviewGroup>[];

    final invitationId = widget.response.invitationId.trim();
    final token = (_guestSession.currentToken ?? '').trim();

    if (invitationId.isNotEmpty && token.isNotEmpty) {
      try {
        final result = await _cloudFunctions.getSelectedMenuItemsForInvitation(
          invitationId: invitationId,
          token: token,
        );

        final rawGroups = (result['groups'] as List?) ?? [];
        for (final rawGroup in rawGroups.whereType<Map>()) {
          final groupData = Map<String, dynamic>.from(rawGroup);
          final groupItems = ((groupData['items'] as List?) ?? [])
              .whereType<Map>()
              .map((item) => _menuItemFromCloudFunction(
                    Map<String, dynamic>.from(item),
                  ))
              .where((item) {
            final id = item.menuItemId;
            return id != null && selectedSet.contains(id);
          }).toList();

          if (groupItems.isEmpty) continue;

          for (final item in groupItems) {
            itemById[item.menuItemId!] = item;
            groupedItemIds.add(item.menuItemId!);
          }

          groups.add(
            MenuSelectionPreviewGroup(
              groupId: (groupData['groupId'] ?? '').toString(),
              name: (groupData['name'] ?? 'Menu Group').toString(),
              maxPick: (groupData['maxPick'] is num)
                  ? (groupData['maxPick'] as num).toInt()
                  : 1,
              categoryKey: (groupData['categoryKey'] ?? '').toString(),
              categoryLabel: (groupData['categoryLabel'] ?? '').toString(),
              items: groupItems,
            ),
          );
        }

        final rawUngroupedItems = (result['items'] as List?) ?? [];
        for (final rawItem in rawUngroupedItems.whereType<Map>()) {
          final item =
              _menuItemFromCloudFunction(Map<String, dynamic>.from(rawItem));
          final id = item.menuItemId;
          if (id == null || !selectedSet.contains(id)) continue;
          itemById[id] = item;
        }
      } catch (e) {
        debugPrint('MenuSelectionResponseView: group fetch failed - $e');
      }
    }

    final missingIds =
        selectedIds.where((id) => !itemById.containsKey(id)).toList();
    if (missingIds.isNotEmpty) {
      final fetchedItems = await _guestFirestore.getMenuItemsDirectlyByIds(
        missingIds,
      );
      for (final item in fetchedItems) {
        final id = (item['id'] ?? '').toString().trim();
        if (id.isEmpty) continue;
        itemById[id] = MenuItem.fromFirestore(item, id);
      }
    }

    final ungroupedItems = <MenuItem>[];
    for (final id in selectedIds) {
      final item = itemById[id];
      if (item == null) continue;
      if (groupedItemIds.contains(id)) continue;
      ungroupedItems.add(item);
    }

    return MenuSelectionPreviewData(
      groups: groups,
      ungroupedByCategory: _groupItemsByCategory(ungroupedItems),
    );
  }

  Map<String, List<MenuItem>> _groupItemsByCategory(List<MenuItem> items) {
    final grouped = <String, List<MenuItem>>{};
    for (final item in items) {
      final category = item.category.trim().isEmpty ? 'Other' : item.category;
      grouped.putIfAbsent(category, () => <MenuItem>[]).add(item);
    }
    return grouped;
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

  bool _sameSelectedIds(List<String> a, List<String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

class MenuSelectionPreviewData {
  final List<MenuSelectionPreviewGroup> groups;
  final Map<String, List<MenuItem>> ungroupedByCategory;

  const MenuSelectionPreviewData({
    this.groups = const <MenuSelectionPreviewGroup>[],
    this.ungroupedByCategory = const <String, List<MenuItem>>{},
  });

  bool get isEmpty => groups.isEmpty && ungroupedByCategory.isEmpty;
}

class MenuSelectionPreviewGroup {
  final String groupId;
  final String name;
  final int maxPick;
  final String categoryKey;
  final String categoryLabel;
  final List<MenuItem> items;

  const MenuSelectionPreviewGroup({
    required this.groupId,
    required this.name,
    required this.maxPick,
    required this.categoryKey,
    required this.categoryLabel,
    required this.items,
  });

  String get displayCategoryLabel {
    if (categoryLabel.trim().isNotEmpty) return categoryLabel.trim();
    if (items.isNotEmpty) return items.first.category;
    return 'Menu Group';
  }
}

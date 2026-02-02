import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/food_type_icon.dart';

/// A card widget displaying a menu item with selection capability.
/// Matches Traxx's MenuSelectableTile styling.
class MenuItemCard extends StatelessWidget {
  final MenuItem item;
  final bool selected;
  final bool readOnly;
  final VoidCallback? onTap;

  const MenuItemCard({
    super.key,
    required this.item,
    required this.selected,
    this.readOnly = false,
    this.onTap,
  });

  bool? get _isVeg {
    if (item.foodType == null) return null;
    return item.foodType == FoodType.veg;
  }

  @override
  Widget build(BuildContext context) {
    final isVeg = _isVeg;

    final Color tint = isVeg == true
        ? Colors.green.shade50
        : isVeg == false
            ? Colors.red.shade50
            : Colors.grey.shade50;

    final Color border = isVeg == true
        ? Colors.green.shade400
        : isVeg == false
            ? Colors.red.shade400
            : kBorder;

    // Build subtitle from food type and category
    final foodTypeLabel = isVeg == true
        ? 'Veg'
        : isVeg == false
            ? 'Non-Veg'
            : '';
    final subtitle = foodTypeLabel.isEmpty
        ? item.category
        : '$foodTypeLabel • ${item.category}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: readOnly ? Colors.white : (selected ? tint : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: readOnly ? kBorder : (selected ? border : kBorder),
            width: readOnly ? 1 : (selected ? 1.5 : 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: readOnly ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  _buildThumb(),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: kTextDark,
                          ),
                        ),
                        if (subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: kTextBody,
                            ),
                          ),
                        if (item.description != null &&
                            item.description!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              item.description!,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: kTextBody.withOpacity(0.8),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Selection indicator
                  if (!readOnly) ...[
                    const SizedBox(width: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? border : Colors.transparent,
                        border: Border.all(
                          color: selected ? border : kBorder,
                          width: 2,
                        ),
                      ),
                      child: selected
                          ? const Icon(Icons.check,
                              size: 16, color: Colors.white)
                          : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThumb() {
    final url = (item.imageUrl ?? '').trim();

    // If no image -> fallback to veg/non-veg icon
    if (url.isEmpty) return FoodTypeIcon(isVeg: _isVeg);

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 52,
        height: 52,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildPlaceholder(),
          loadingBuilder: (ctx, child, progress) {
            if (progress == null) return child;
            return _buildPlaceholder();
          },
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 52,
      height: 52,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant_menu,
        size: 26,
        color: Colors.grey.shade400,
      ),
    );
  }
}

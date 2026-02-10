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

  FoodType? get _type => item.foodType;

  bool get _isVegan => _type == FoodType.vegan;
  bool get _isVeg => _type == FoodType.veg;
  bool get _isNonVeg => _type == FoodType.nonVeg;

  String get _dietLabel {
    if (_isVegan) return 'Vegan';
    if (_isVeg) return 'Veg';
    if (_isNonVeg) return 'Non-Veg';
    return '';
  }

  // Colors
  Color get _tint {
    if (_isVegan) return const Color(0xFF0F766E).withOpacity(0.08); // teal
    if (_isVeg) return Colors.green.shade50;
    if (_isNonVeg) return Colors.red.shade50;
    return Colors.grey.shade50;
  }

  Color get _borderColor {
    if (_isVegan) return const Color(0xFF0F766E);
    if (_isVeg) return Colors.green.shade400;
    if (_isNonVeg) return Colors.red.shade400;
    return kBorder;
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    final isPhone = w < 700;
    final titleFs = isPhone ? 14.5 : 15.5;
    final subFs = isPhone ? 12.5 : 13.0;
    final descFs = isPhone ? 11.5 : 12.0;
    final iconBox = isPhone ? 18.0 : 20.0; // ✅ bigger diet icon
    final thumbSize = isPhone ? 50.0 : 54.0;

    final subtitle =
        _dietLabel.isEmpty ? item.category : '$_dietLabel • ${item.category}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: readOnly ? Colors.white : (selected ? _tint : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: readOnly ? kBorder : (selected ? _borderColor : kBorder),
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
                  _buildThumb(thumbSize, iconBox),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ✅ Name row with diet icon in front (requested)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (_type != null) ...[
                              _dietIcon(box: iconBox),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                item.name,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700,
                                  fontSize: titleFs,
                                  color: kTextDark,
                                  height: 1.15,
                                ),
                              ),
                            ),
                          ],
                        ),

                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: GoogleFonts.poppins(
                              fontSize: subFs,
                              color: kTextBody,
                            ),
                          ),
                        ],

                        if (item.description != null &&
                            item.description!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              item.description!,
                              style: GoogleFonts.poppins(
                                fontSize: descFs,
                                color: kTextBody.withOpacity(0.85),
                                height: 1.35,
                              ),
                              maxLines: isPhone ? 2 : 3,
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
                      width: isPhone ? 24 : 26,
                      height: isPhone ? 24 : 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? _borderColor : Colors.transparent,
                        border: Border.all(
                          color: selected ? _borderColor : kBorder,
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

  Widget _buildThumb(double thumbSize, double iconBox) {
    final url = (item.imageUrl ?? '').trim();

    // If no image -> show diet icon
    if (url.isEmpty) {
      return Container(
        width: thumbSize,
        height: thumbSize,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kBorder),
        ),
        alignment: Alignment.center,
        child: _type == null
            ? Icon(Icons.restaurant_menu,
                size: thumbSize * 0.45, color: Colors.grey.shade400)
            : _dietIcon(box: iconBox + 4), // ✅ slightly bigger in thumb
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: thumbSize,
        height: thumbSize,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildPlaceholder(thumbSize),
          loadingBuilder: (ctx, child, progress) {
            if (progress == null) return child;
            return _buildPlaceholder(thumbSize);
          },
        ),
      ),
    );
  }

  Widget _buildPlaceholder(double size) {
    return Container(
      width: size,
      height: size,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: Icon(Icons.restaurant_menu,
          size: size * 0.48, color: Colors.grey.shade400),
    );
  }

  /// ✅ Vegan = leaf, Veg/Non-Veg = dot
  Widget _dietIcon({required double box}) {
    final Color veganColor = const Color(0xFF0F766E);
    final Color vegColor = Colors.green.shade700;
    final Color nonVegColor = Colors.red.shade700;

    final Color border =
        _isVegan ? veganColor : (_isNonVeg ? nonVegColor : vegColor);
    final Color bg = border.withOpacity(0.10);

    return Container(
      width: box,
      height: box,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border, width: 1.6),
      ),
      alignment: Alignment.center,
      child: _isVegan
          ? Icon(Icons.eco_rounded,
              size: box * 0.72, color: veganColor) // ✅ leaf
          : Container(
              width: box * 0.32,
              height: box * 0.32,
              decoration: BoxDecoration(
                color: _isNonVeg ? nonVegColor : vegColor,
                shape: BoxShape.circle,
              ),
            ),
    );
  }
}

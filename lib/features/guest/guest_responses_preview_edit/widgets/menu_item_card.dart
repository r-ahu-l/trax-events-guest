import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:trax_guest_portal/services/storage_services.dart';

enum MenuItemSelectionStyle { checkbox, radio }

/// A card widget displaying a menu item with selection capability.
class MenuItemCard extends StatelessWidget {
  final MenuItem item;
  final bool selected;
  final bool readOnly;
  final bool enabled;
  final MenuItemSelectionStyle selectionStyle;
  final VoidCallback? onTap;

  const MenuItemCard({
    super.key,
    required this.item,
    required this.selected,
    this.readOnly = false,
    this.enabled = true,
    this.selectionStyle = MenuItemSelectionStyle.checkbox,
    this.onTap,
  });

  static final StorageServices _storageServices = StorageServices();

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

  Color get _tint {
    if (_isVegan) return const Color(0xFF0F766E).withValues(alpha: 0.08);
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
    final width = MediaQuery.of(context).size.width;
    final isPhone = width < 700;
    final titleFs = isPhone ? 14.5 : 15.5;
    final subFs = isPhone ? 12.5 : 13.0;
    final descFs = isPhone ? 11.5 : 12.0;
    final iconBox = isPhone ? 18.0 : 20.0;
    final thumbSize = isPhone ? 50.0 : 54.0;

    final subtitle =
        _dietLabel.isEmpty ? item.category : '$_dietLabel • ${item.category}';
    final isInteractive = !readOnly && enabled;
    final showMutedState = !readOnly && !enabled && !selected;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: readOnly
              ? Colors.white
              : showMutedState
                  ? Colors.grey.shade50
                  : (selected ? _tint : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: readOnly
                ? kBorder
                : showMutedState
                    ? Colors.grey.shade300
                    : (selected ? _borderColor : kBorder),
            width: readOnly ? 1 : (selected ? 1.5 : 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: isInteractive ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Opacity(
                opacity: showMutedState ? 0.6 : 1,
                child: Row(
                  children: [
                    _buildThumb(thumbSize, iconBox),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                                  color: kTextBody.withValues(alpha: 0.85),
                                  height: 1.35,
                                ),
                                maxLines: isPhone ? 2 : 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!readOnly) ...[
                      const SizedBox(width: 8),
                      _buildSelectionIndicator(isPhone),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionIndicator(bool isPhone) {
    final indicatorSize = isPhone ? 24.0 : 26.0;
    final borderColor = selected
        ? _borderColor
        : enabled
            ? kBorder
            : Colors.grey.shade300;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: indicatorSize,
      height: indicatorSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? _borderColor : Colors.transparent,
        border: Border.all(color: borderColor, width: 2),
      ),
      alignment: Alignment.center,
      child: !selected
          ? null
          : selectionStyle == MenuItemSelectionStyle.radio
              ? Container(
                  width: indicatorSize * 0.34,
                  height: indicatorSize * 0.34,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                )
              : const Icon(Icons.check, size: 16, color: Colors.white),
    );
  }

  Widget _buildThumb(double thumbSize, double iconBox) {
    return FutureBuilder<String?>(
      future: _resolveImageSource(),
      builder: (context, snapshot) {
        final url = (snapshot.data ?? '').trim();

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
                ? Icon(
                    Icons.restaurant_menu,
                    size: thumbSize * 0.45,
                    color: Colors.grey.shade400,
                  )
                : _dietIcon(box: iconBox + 4),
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
              loadingBuilder: (_, child, progress) {
                if (progress == null) return child;
                return _buildPlaceholder(thumbSize);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlaceholder(double size) {
    return Container(
      width: size,
      height: size,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant_menu,
        size: size * 0.48,
        color: Colors.grey.shade400,
      ),
    );
  }

  Future<String?> _resolveImageSource() async {
    final imageUrl = (item.imageUrl ?? '').trim();
    if (imageUrl.isNotEmpty) return imageUrl;

    final imagePath = (item.imagePath ?? '').trim();
    if (imagePath.isEmpty) return null;
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }

    return _storageServices.loadImageURL(imagePath);
  }

  Widget _dietIcon({required double box}) {
    final veganColor = const Color(0xFF0F766E);
    final vegColor = Colors.green.shade700;
    final nonVegColor = Colors.red.shade700;

    final border = _isVegan ? veganColor : (_isNonVeg ? nonVegColor : vegColor);
    final bg = border.withValues(alpha: 0.10);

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
          ? Icon(
              Icons.eco_rounded,
              size: box * 0.72,
              color: veganColor,
            )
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

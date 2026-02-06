import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'dart:math';

class MenuSelectionResponseView extends StatelessWidget {
  final MenuSelectionResponseModel response;

  /// true => show prices, false => hide prices
  final bool showPrices;

  const MenuSelectionResponseView({
    super.key,
    required this.response,
    this.showPrices = true,
  });

  @override
  Widget build(BuildContext context) {
    if (response.selectedMenuItemIds.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          'No menu items selected yet',
          style: GoogleFonts.poppins(fontSize: 14, color: kTextBody),
        ),
      );
    }

    return FutureBuilder<List<MenuItem>>(
      future: _fetchMenuItems(),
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

        final menuItems = snapshot.data ?? [];
        if (menuItems.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'No menu items found',
              style: GoogleFonts.poppins(fontSize: 14, color: kTextBody),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: menuItems
              .map((item) => _buildMenuItemCard(context, item))
              .toList(),
        );
      },
    );
  }

  // ─────────────────────────────────────────────
  // UI
  // ─────────────────────────────────────────────
  Widget _buildMenuItemCard(BuildContext context, MenuItem item) {
    final w = MediaQuery.sizeOf(context).width;

    final isPhone = w < 600;
    final isTablet = w >= 600 && w < 1024;

    final imageSize = isPhone
        ? 84.0
        : isTablet
            ? 96.0
            : 110.0;
    final pad = isPhone ? 12.0 : 14.0;

    final iconBox = isPhone
        ? 24.0
        : isTablet
            ? 26.0
            : 28.0; // ✅ bigger symbol
    final nameFs = isPhone
        ? 16.0
        : isTablet
            ? 17.0
            : 18.0; // ✅ bigger name
    final catFs = isPhone
        ? 12.5
        : isTablet
            ? 13.5
            : 14.0; // ✅ bigger chip
    final catHPad = isPhone ? 10.0 : 12.0;
    final catVPad = isPhone ? 6.0 : 7.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      decoration: BoxDecoration(
        color: gfBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(13),
              bottomLeft: Radius.circular(13),
            ),
            child: _buildItemImage(item, imageSize),
          ),

          Expanded(
            child: Padding(
              padding: EdgeInsets.all(pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name + icon
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item.foodType != null) ...[
                        _buildFoodTypeIcon(item.foodType!, boxSize: iconBox),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Text(
                          item.name,
                          style: GoogleFonts.poppins(
                            fontSize: nameFs,
                            fontWeight: FontWeight.w700,
                            color: kTextDark,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Category chip
                  if (item.category.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: catHPad,
                        vertical: catVPad,
                      ),
                      decoration: BoxDecoration(
                        color: kAccent.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: kAccent.withOpacity(0.25)),
                      ),
                      child: Text(
                        item.category,
                        style: GoogleFonts.poppins(
                          fontSize: catFs,
                          fontWeight: FontWeight.w600,
                          color: kAccent,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ],

                  // Description
                  if (item.description != null &&
                      item.description!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      item.description!,
                      maxLines: isPhone ? 2 : 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: isPhone ? 13.5 : 14,
                        color: kTextBody,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemImage(MenuItem item, double size) {
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return Image.network(
        item.imageUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: size,
            height: size,
            color: kBorder.withOpacity(0.3),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: kGfPurple,
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _buildPlaceholder(size),
      );
    }

    return _buildPlaceholder(size);
  }

  Widget _buildPlaceholder(double size) {
    return Container(
      width: size,
      height: size,
      color: kGfPurple.withOpacity(0.08),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant_menu,
              size: size * 0.32, color: kGfPurple.withOpacity(0.4)),
          const SizedBox(height: 4),
          Text(
            'No image',
            style: GoogleFonts.poppins(
                fontSize: 10, color: kGfPurple.withOpacity(0.5)),
          ),
        ],
      ),
    );
  }

  /// ✅ Food type symbol:
  /// - Vegan => LEAF icon (was used for Veg before)
  /// - Veg   => green dot in square
  /// - Non-Veg => red dot in square
  Widget _buildFoodTypeIcon(FoodType foodType, {required double boxSize}) {
    Color border;
    Color bg;
    Widget inner;

    switch (foodType) {
      case FoodType.vegan:
        border = const Color(0xFF0F766E); // teal
        bg = border.withOpacity(0.10);
        inner = Icon(
          Icons.eco_rounded, // ✅ leaf icon for Vegan
          size: boxSize * 0.70, // ✅ bigger
          color: border,
        );
        break;

      case FoodType.veg:
        border = const Color(0xFF16A34A); // green
        bg = border.withOpacity(0.10);
        inner = Container(
          width: boxSize * 0.34,
          height: boxSize * 0.34,
          decoration: BoxDecoration(color: border, shape: BoxShape.circle),
        );
        break;

      case FoodType.nonVeg:
        border = const Color(0xFFDC2626); // red
        bg = border.withOpacity(0.10);
        inner = Container(
          width: boxSize * 0.34,
          height: boxSize * 0.34,
          decoration: BoxDecoration(color: border, shape: BoxShape.circle),
        );
        break;
    }

    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border, width: 1.6),
      ),
      child: Center(child: inner),
    );
  }

  // ─────────────────────────────────────────────
  // Firestore fetch (handles whereIn max 10)
  // ─────────────────────────────────────────────
  Future<List<MenuItem>> _fetchMenuItems() async {
    try {
      final ids = response.selectedMenuItemIds;
      if (ids.isEmpty) return [];

      // Firestore whereIn has a limit (commonly 10)
      final chunks = <List<String>>[];
      for (int i = 0; i < ids.length; i += 10) {
        chunks.add(ids.sublist(i, min(i + 10, ids.length)));
      }

      final docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      for (final c in chunks) {
        final snap = await FirebaseFirestore.instance
            .collection('menu_items')
            .where(FieldPath.documentId, whereIn: c)
            .get();
        docs.addAll(snap.docs);
      }

      final byId = <String, MenuItem>{};
      for (final d in docs) {
        byId[d.id] = MenuItem.fromFirestore(d.data(), d.id);
      }

      // Preserve the selection order
      final out = <MenuItem>[];
      for (final id in ids) {
        final m = byId[id];
        if (m != null) out.add(m);
      }
      return out;
    } catch (e) {
      // ignore: avoid_print
      print('❌ Error fetching menu items: $e');
      return [];
    }
  }
}

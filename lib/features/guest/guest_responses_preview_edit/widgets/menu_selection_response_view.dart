import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';

/// Widget to display menu selection response details in read-only mode
class MenuSelectionResponseView extends StatelessWidget {
  final MenuSelectionResponseModel response;

  const MenuSelectionResponseView({
    super.key,
    required this.response,
  });

  @override
  Widget build(BuildContext context) {
    if (response.selectedMenuItemIds.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(
          'No menu items selected yet',
          style: GoogleFonts.poppins(
            fontSize: 14,
            color: kTextBody,
          ),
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
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: kGfPurple,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Error loading menu items',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.red[700],
              ),
            ),
          );
        }

        final menuItems = snapshot.data ?? [];
        if (menuItems.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'No menu items found',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: kTextBody,
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: menuItems.map((item) {
            return _buildMenuItemCard(context, item);
          }).toList(),
        );
      },
    );
  }

  /// Build individual menu item card with photo
  Widget _buildMenuItemCard(BuildContext context, MenuItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      decoration: BoxDecoration(
        color: gfBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo or placeholder
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(11),
              bottomLeft: Radius.circular(11),
            ),
            child: _buildItemImage(item),
          ),
          
          // Item details
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name and food type badge row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Food type indicator
                      if (item.foodType != null) ...[
                        _buildFoodTypeIcon(item.foodType!),
                        const SizedBox(width: 8),
                      ],
                      
                      // Name
                      Expanded(
                        child: Text(
                          item.name,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: kTextDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  // Category
                  if (item.category.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: kAccent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.category,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: kAccent,
                        ),
                      ),
                    ),
                  ],
                  
                  // Description
                  if (item.description != null && item.description!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      item.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: kTextBody,
                        height: 1.4,
                      ),
                    ),
                  ],
                  
                  // Price if available
                  if (item.price != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '\$${item.price!.toStringAsFixed(2)}',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kGfPurple,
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

  /// Build item image or placeholder
  Widget _buildItemImage(MenuItem item) {
    const double imageSize = 100;
    
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return Image.network(
        item.imageUrl!,
        width: imageSize,
        height: imageSize,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: imageSize,
            height: imageSize,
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
        errorBuilder: (context, error, stackTrace) {
          return _buildPlaceholder(imageSize);
        },
      );
    }
    
    return _buildPlaceholder(imageSize);
  }

  /// Build placeholder for missing image
  Widget _buildPlaceholder(double size) {
    return Container(
      width: size,
      height: size,
      color: kGfPurple.withOpacity(0.08),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant_menu,
            size: 32,
            color: kGfPurple.withOpacity(0.4),
          ),
          const SizedBox(height: 4),
          Text(
            'No image',
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: kGfPurple.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  /// Build food type icon (veg/non-veg)
  Widget _buildFoodTypeIcon(FoodType foodType) {
    final isVeg = foodType == FoodType.veg;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isVeg ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isVeg ? Colors.green : Colors.red,
          width: 1.5,
        ),
      ),
      child: Icon(
        isVeg ? Icons.eco : Icons.circle,
        size: 12,
        color: isVeg ? Colors.green[700] : Colors.red[700],
      ),
    );
  }

  Future<List<MenuItem>> _fetchMenuItems() async {
    try {
      if (response.selectedMenuItemIds.isEmpty) {
        return [];
      }

      final snapshot = await FirebaseFirestore.instance
          .collection('menu_items')
          .where(FieldPath.documentId, whereIn: response.selectedMenuItemIds)
          .get();

      return snapshot.docs
          .map((doc) => MenuItem.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('❌ Error fetching menu items: $e');
      return [];
    }
  }
}

import 'package:flutter/material.dart';
import 'package:trax_guest_portal/features/guest/photo_booth/widgets/photo_booth_photos.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

/// Main gallery card widget displaying the photo slider
class PhotoBoothGalleryCard extends StatelessWidget {
  final List<String> photos;
  final void Function(String url, int index) onImageTap;

  const PhotoBoothGalleryCard({
    super.key,
    required this.photos,
    required this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktop = ScreenSize.isDesktop(context);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFDFEFF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.9),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.all(isDesktop ? 24 : 16),
              child: PhotoBoothPhotos(
                photos: photos,
                borderRadius: 16,
                onImageTap: onImageTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

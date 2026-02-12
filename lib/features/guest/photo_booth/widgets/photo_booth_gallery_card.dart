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
    final isTablet = ScreenSize.isTablet(context);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.borderSubtle.withOpacity(0.8),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card header
            // Container(
            //   padding: EdgeInsets.all(isDesktop ? 24 : 20),
            //   decoration: BoxDecoration(
            //     gradient: LinearGradient(
            //       begin: Alignment.topLeft,
            //       end: Alignment.bottomRight,
            //       colors: [
            //         AppColors.surfaceCard.withOpacity(0.6),
            //         Colors.white,
            //       ],
            //     ),
            //     border: Border(
            //       bottom: BorderSide(
            //         color: AppColors.borderSubtle.withOpacity(0.6),
            //         width: 1,
            //       ),
            //     ),
            //   ),
              // child: Row(
              //   children: [
              //     // Gallery icon
              //     Container(
              //       padding: const EdgeInsets.all(10),
              //       decoration: BoxDecoration(
              //         color: AppColors.primaryAccent.withOpacity(0.08),
              //         borderRadius: BorderRadius.circular(12),
              //         border: Border.all(
              //           color: AppColors.primaryAccent.withOpacity(0.15),
              //           width: 1,
              //         ),
              //       ),
              //       child: Icon(
              //         Icons.collections_outlined,
              //         color: AppColors.primaryAccent,
              //         size: 20,
              //       ),
              //     ),
              //     const SizedBox(width: 14),
                  // Title
                  // Expanded(
                  //   child: Column(
                  //     crossAxisAlignment: CrossAxisAlignment.start,
                  //     children: [
                  //       Text(
                  //         'Event Gallery',
                  //         style: TextStyle(
                  //           fontSize: isDesktop ? 18 : 16,
                  //           fontWeight: FontWeight.w600,
                  //           color: AppColors.primary,
                  //         ),
                  //       ),
                  //       const SizedBox(height: 2),
                  //       Text(
                  //         '${photos.length} ${photos.length == 1 ? 'photo' : 'photos'} available',
                  //         style: TextStyle(
                  //           fontSize: 13,
                  //           color: AppColors.textMuted,
                  //         ),
                  //       ),
                  //     ],
                  //   ),
                  // ),
                  // // View mode indicator (desktop only)
                  // if (!isTablet && !isDesktop)
                  //   Container(
                  //     padding: const EdgeInsets.symmetric(
                  //       horizontal: 12,
                  //       vertical: 6,
                  //     ),
                  //     decoration: BoxDecoration(
                  //       color: AppColors.surfaceCard,
                  //       borderRadius: BorderRadius.circular(20),
                  //       border: Border.all(
                  //         color: AppColors.borderSubtle,
                  //         width: 1,
                  //       ),
                  //     ),
                  //     child: Row(
                  //       mainAxisSize: MainAxisSize.min,
                  //       children: [
                  //         Icon(
                  //           Icons.swipe_rounded,
                  //           size: 14,
                  //           color: AppColors.textMuted,
                  //         ),
                  //         const SizedBox(width: 6),
                  //         Text(
                  //           'Swipe to browse',
                  //           style: TextStyle(
                  //             fontSize: 12,
                  //             color: AppColors.textMuted,
                  //             fontWeight: FontWeight.w500,
                  //           ),
                  //         ),
                  //       ],
                  //     ),
                  //   ),
              //   ],
              // ),
            // ),

            // Photo slider
            Padding(
              padding: EdgeInsets.all(isDesktop ? 24 : 16),
              child: PhotoBoothPhotos(
                photos: photos,
                borderRadius: 16,
                onImageTap: onImageTap,
              ),
            ),

            // Footer with tips
            Container(
              margin: EdgeInsets.fromLTRB(
                isDesktop ? 24 : 16,
                0,
                isDesktop ? 24 : 16,
                isDesktop ? 24 : 16,
              ),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryAccent.withOpacity(0.04),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.primaryAccent.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.touch_app_rounded,
                      size: 18,
                      color: AppColors.primaryAccent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pro tip',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryAccent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap any photo to view it in full screen mode',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

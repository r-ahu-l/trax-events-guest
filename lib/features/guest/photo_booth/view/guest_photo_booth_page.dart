import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_portal_banner.dart';
import 'package:trax_guest_portal/features/guest/photo_booth/widgets/photo_booth_empty_state.dart';
import 'package:trax_guest_portal/features/guest/photo_booth/widgets/photo_booth_gallery_card.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/widgets/modals/image_viewer_modal.dart';

/// Standalone Photo Booth gallery page for guests
/// Redesigned with premium UI/UX for an exceptional viewing experience
class GuestPhotoBoothPage extends StatelessWidget {
  const GuestPhotoBoothPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Get.find<GuestSessionController>();
    final isDesktop = ScreenSize.isDesktop(context);

    // Responsive padding
    final horizontalPadding = ScreenSize.pick<double>(
      context,
      phone: 16,
      tablet: 32,
      desktop: 48,
    );
    final verticalPadding = ScreenSize.pick<double>(
      context,
      phone: 20,
      tablet: 28,
      desktop: 36,
    );

    return Obx(() {
      final photos = session.photoBoothUrls.toList();
      final hasPhotos = photos.isNotEmpty;

      return Container(
        // Subtle gradient background for depth
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.surfaceCard.withValues(alpha: 0.5),
              Colors.white,
              AppColors.surfaceCard.withValues(alpha: 0.3),
            ],
            stops: const [0.0, 0.4, 1.0],
          ),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: verticalPadding,
            ),
            child: Center(
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: isDesktop ? 1100 : double.infinity,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Page header with icon
                    _buildPageHeader(context, hasPhotos, photos.length),

                    SizedBox(height: isDesktop ? 32 : 24),

                    // Main content area
                    if (hasPhotos)
                      PhotoBoothGalleryCard(
                        photos: photos,
                        onImageTap: (url, index) =>
                            _openImageViewer(context, photos, index),
                      )
                    else
                      const PhotoBoothEmptyState(),

                    // Footer spacing
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  /// Builds the page header with title and subtitle
  Widget _buildPageHeader(
      BuildContext context, bool hasPhotos, int photoCount) {
    final isPhone = ScreenSize.isPhone(context);

    return GuestPortalBanner(
      isPhone: isPhone,
      title: 'Photo Booth',
      subtitle: hasPhotos
          ? 'Tap any photo to view full size • $photoCount ${photoCount == 1 ? 'memory' : 'memories'} captured'
          : 'Your event memories will appear here',
      chipLabel: 'Photo Memories',
      chipIcon: Icons.photo_camera_rounded,
    );
  }

  void _openImageViewer(
      BuildContext context, List<String> photos, int initialIndex) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (_) => ImageViewerModal(
        images: photos,
        initialIndex: initialIndex,
      ),
    );
  }
}

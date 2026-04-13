import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/photo_booth/widgets/photo_booth_empty_state.dart';
import 'package:trax_guest_portal/features/guest/photo_booth/widgets/photo_booth_gallery_card.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/theme/app_font_poppins.dart';
import 'package:trax_guest_portal/widgets/modals/image_viewer_modal.dart';

/// Standalone Photo Booth gallery page for guests
/// Redesigned with premium UI/UX for an exceptional viewing experience
class GuestPhotoBoothPage extends StatelessWidget {
  const GuestPhotoBoothPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Get.find<GuestSessionController>();
    final isDesktop = ScreenSize.isDesktop(context);
    final isPhone = ScreenSize.isPhone(context);

    final horizontalPadding = ScreenSize.pick<double>(
      context,
      phone: 12,
      tablet: 20,
      desktop: 20,
    );
    final verticalPadding = ScreenSize.pick<double>(
      context,
      phone: 10,
      tablet: 16,
      desktop: 16,
    );

    return Obx(() {
      final photos = session.photoBoothUrls.toList();
      final hasPhotos = photos.isNotEmpty;

      return PoppinsTheme(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF7FBFF),
                Color(0xFFF3F8FF),
                Color(0xFFF7FAFF),
              ],
            ),
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isPhone ? 16 : 40,
                      isPhone ? 16 : 24,
                      isPhone ? 16 : 40,
                      isPhone ? 18 : 28,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeaderBanner(isPhone, hasPhotos, photos.length),
                        const SizedBox(height: 16),
                        _buildGallerySection(
                          context,
                          photos: photos,
                          hasPhotos: hasPhotos,
                          isPhone: isPhone,
                        ),
                        SizedBox(height: isDesktop ? 28 : 18),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildHeaderBanner(bool isPhone, bool hasPhotos, int photoCount) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primary.withValues(alpha: 0.95),
            AppColors.primaryAccent,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.14),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isPhone ? 18 : 24,
          isPhone ? 18 : 22,
          isPhone ? 18 : 24,
          isPhone ? 18 : 22,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Photo Booth',
              style: GoogleFonts.poppins(
                fontSize: isPhone ? 28 : 31,
                fontWeight: FontWeight.w800,
                color: AppColors.white,
                height: 1.08,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.white.withValues(alpha: 0.22),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.photo_camera_back_outlined,
                    size: 15,
                    color: AppColors.white,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Photo Memories',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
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

  Widget _buildGallerySection(
    BuildContext context, {
    required List<String> photos,
    required bool hasPhotos,
    required bool isPhone,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: EdgeInsets.all(isPhone ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionIcon(
                const Color(0xFFEDEBFF),
                const Color(0xFF4F46E5),
                Icons.photo_library_outlined,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasPhotos ? 'Event Gallery' : 'Photo Updates',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (hasPhotos) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${photos.length} ${photos.length == 1 ? 'image ready to view' : 'images ready to view'}',
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (hasPhotos)
            PhotoBoothGalleryCard(
              photos: photos,
              onImageTap: (url, index) =>
                  _openImageViewer(context, photos, index),
            )
          else
            const PhotoBoothEmptyState(),
        ],
      ),
    );
  }

  Widget _buildSectionIcon(Color background, Color iconColor, IconData icon) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        color: iconColor,
        size: 24,
      ),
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

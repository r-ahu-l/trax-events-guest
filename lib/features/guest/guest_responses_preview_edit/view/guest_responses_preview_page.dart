import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_responses_preview_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/event_info_card.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_info_card.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/welcome_header.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/theme/styled_app_text.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';

/// Guest Responses Preview Page
/// Shows the guest's event details and RSVP status
class GuestResponsesPreviewPage extends StatelessWidget {
  const GuestResponsesPreviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<GuestResponsesPreviewController>()
        ? Get.find<GuestResponsesPreviewController>()
        : Get.put(GuestResponsesPreviewController());

    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      final event = controller.event;
      final guest = controller.guest;

      if (event == null || guest == null) {
        return Center(
          child: AppText.styledBodyMedium(
            context,
            'No event or guest data found',
            color: AppColors.textMuted,
          ),
        );
      }

      final isDesktop = ScreenSize.isDesktop(context);
      final isTablet = ScreenSize.isTablet(context);
      final isMobile = !isDesktop && !isTablet;

      return CustomScrollView(
        slivers: [
          // Cover image as a flexible sliver
          if ((controller.coverImageUrl ?? '').isNotEmpty)
            _buildCoverImageSliver(
              context,
              controller.coverImageUrl!,
              isDesktop: isDesktop,
              isTablet: isTablet,
              isMobile: isMobile,
            ),

          // Main content
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 40 : (isTablet ? 32 : 20),
                vertical: isDesktop ? 40 : (isTablet ? 32 : 24),
              ),
              child: Center(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: isDesktop ? 1000 : double.infinity,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WelcomeHeader(guestName: guest.name),
                      const SizedBox(height: 32),

                      // Companion Selector
                      Obx(() {
                        if (!controller.hasCompanions ||
                            !controller.canEditCompanionResponses) {
                          return const SizedBox.shrink();
                        }

                        return _buildCompanionSelector(context, controller);
                      }),

                      Obx(() => controller.hasCompanions
                          ? const SizedBox(height: 24)
                          : const SizedBox.shrink()),

                      EventInfoCard(event: event),
                      const SizedBox(height: 24),
                      Obx(() => GuestInfoCard(guest: controller.currentGuest!)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  /// Builds a beautiful responsive cover image sliver
  Widget _buildCoverImageSliver(
    BuildContext context,
    String imageUrl, {
    required bool isDesktop,
    required bool isTablet,
    required bool isMobile,
  }) {
    // Responsive heights
    double minHeight;
    double maxHeight;

    if (isDesktop) {
      minHeight = 300;
      maxHeight = 450;
    } else if (isTablet) {
      minHeight = 250;
      maxHeight = 380;
    } else {
      minHeight = 200;
      maxHeight = 320;
    }

    return SliverAppBar(
      expandedHeight: maxHeight,
      collapsedHeight: minHeight * 0.6,
      pinned: false,
      floating: false,
      stretch: true,
      backgroundColor: Colors.transparent,
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [
          StretchMode.zoomBackground,
          StretchMode.fadeTitle,
        ],
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Main image with hero-like effect
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: AppColors.surfaceCard,
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.image_not_supported_outlined,
                      size: 48,
                      color: AppColors.textMuted.withOpacity(0.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Unable to load cover image',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Container(
                  color: AppColors.surfaceCard,
                  alignment: Alignment.center,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    value: progress.expectedTotalBytes != null
                        ? progress.cumulativeBytesLoaded /
                            progress.expectedTotalBytes!
                        : null,
                  ),
                );
              },
            ),

            // Gradient overlays for better content visibility
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 120,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.3),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 150,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.6),
                      Colors.black.withOpacity(0.8),
                    ],
                    stops: const [0.0, 0.7, 1.0],
                  ),
                ),
              ),
            ),

            // Decorative corner accent (optional subtle branding)
            if (isDesktop || isTablet)
              Positioned(
                top: 24,
                right: 24,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.25),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.celebration_outlined,
                            color: Colors.white.withOpacity(0.95),
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Event',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.95),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanionSelector(
    BuildContext context,
    GuestResponsesPreviewController controller,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.people,
                    color: Colors.blue[700],
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                AppText.styledHeadingSmall(
                  context,
                  'Select Person',
                  weight: FontWeight.w600,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Obx(() {
              final guests = controller.allGuestsUnique;

              String? effectiveId(GuestModel g) =>
                  Get.find<GuestSessionController>().effectiveGuestId(g);

              final selected = controller.selectedGuestId.value;

              final values = guests
                  .map(effectiveId)
                  .whereType<String>()
                  .where((v) => v.trim().isNotEmpty)
                  .toList();

              final safeValue = (selected != null && values.contains(selected))
                  ? selected
                  : (values.isNotEmpty ? values.first : null);

              return Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderSubtle, width: 1.5),
                ),
                child: DropdownButtonFormField<String>(
                  value: safeValue,
                  isExpanded: true,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    prefixIcon: Icon(Icons.person_outline,
                        color: AppColors.primaryAccent),
                  ),
                  dropdownColor: Colors.white,
                  icon: Icon(Icons.arrow_drop_down,
                      color: AppColors.primaryAccent),
                  items: guests
                      .map((g) {
                        final id = effectiveId(g);
                        if (id == null || id.trim().isEmpty) return null;

                        final label = g.isCompanion
                            ? '${g.name} (Companion)'
                            : '${g.name} (Main Guest)';

                        return DropdownMenuItem<String>(
                          value: id,
                          child: AppText.styledBodyMedium(context, label),
                        );
                      })
                      .whereType<DropdownMenuItem<String>>()
                      .toList(),
                  onChanged: (id) {
                    if (id != null) controller.selectGuest(id);
                  },
                ),
              );
            })
          ],
        ),
      ),
    );
  }
}

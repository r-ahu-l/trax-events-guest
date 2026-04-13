import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_responses_preview_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/event_info_card.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_info_card.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_preview_companion_selector.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_preview_hero_section.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_preview_welcome_surface.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/models/event.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/theme/app_font_poppins.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/theme/styled_app_text.dart';

class GuestResponsesPreviewPage extends StatelessWidget {
  const GuestResponsesPreviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.isRegistered<GuestResponsesPreviewController>()
        ? Get.find<GuestResponsesPreviewController>()
        : Get.put(GuestResponsesPreviewController());

    return Obx(() {
      if (controller.isLoading.value) {
        return Center(
          child: CircularProgressIndicator(color: AppColors.primaryAccent),
        );
      }

      final event = controller.event;
      final guest = controller.guest;
      if (event == null || guest == null) {
        return _buildEmptyState(context);
      }

      final isDesktop = ScreenSize.isDesktop(context);
      final isTablet = ScreenSize.isTablet(context);
      final isMobile = !isDesktop && !isTablet;
      final horizontalPadding = isDesktop ? 40.0 : (isTablet ? 28.0 : 16.0);
      final maxContentWidth = isDesktop ? 1140.0 : 980.0;

      return PoppinsTheme(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF6F8FC),
                Color(0xFFF8FAFD),
                Color(0xFFF4F7FB),
              ],
            ),
          ),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    isDesktop ? 30 : (isTablet ? 24 : 16),
                    horizontalPadding,
                    0,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxContentWidth),
                      child: GuestPreviewHeroSection(
                        event: event,
                        guest: guest,
                        imageUrl: controller.coverImageUrl,
                        isDesktop: isDesktop,
                        isTablet: isTablet,
                        isMobile: isMobile,
                        partySize: controller.allGuestsUnique.length,
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    isDesktop ? 26 : 20,
                    horizontalPadding,
                    isDesktop ? 40 : 28,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxContentWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GuestPreviewWelcomeSurface(
                            guestName: guest.name,
                            rsvpDeadline: event.rsvpDeadline,
                            guestCount: controller.allGuestsUnique.length,
                            canEditCompanionResponses:
                                controller.canEditCompanionResponses,
                            isMobile: isMobile,
                          ),
                          const SizedBox(height: 18),
                          Obx(() {
                            if (!controller.hasCompanions ||
                                !controller.canEditCompanionResponses) {
                              return const SizedBox.shrink();
                            }
                            return GuestPreviewCompanionSelector(
                              controller: controller,
                            );
                          }),
                          Obx(() => controller.hasCompanions
                              ? const SizedBox(height: 20)
                              : const SizedBox.shrink()),
                          const GuestPreviewSectionIntro(),
                          const SizedBox(height: 8),
                          _buildDetailsLayout(
                            controller: controller,
                            event: event,
                            guest: guest,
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
    });
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.04),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: AppText.styledBodyMedium(
          context,
          'No event or guest data found.',
          color: AppColors.textMuted,
          weight: FontWeight.w500,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildDetailsLayout({
    required GuestResponsesPreviewController controller,
    required Event event,
    required GuestModel guest,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumns = constraints.maxWidth >= 980;
        final guestCard = Obx(() {
          final selectedGuest = controller.currentGuest ?? guest;
          return GuestInfoCard(guest: selectedGuest);
        });

        if (useTwoColumns) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: EventInfoCard(event: event),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 5,
                child: guestCard,
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EventInfoCard(event: event),
            const SizedBox(height: 20),
            guestCard,
          ],
        );
      },
    );
  }
}

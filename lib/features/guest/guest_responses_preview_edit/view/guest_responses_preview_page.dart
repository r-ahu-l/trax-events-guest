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

      return SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WelcomeHeader(guestName: guest.name),
                const SizedBox(height: 32),

                // 🆕 Companion Selector (show only if there are companions AND main guest can edit)
                Obx(() {
                  if (!controller.hasCompanions ||
                      !controller.canEditCompanionResponses) {
                    return const SizedBox.shrink();
                  }

                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: AppColors.borderSubtle, width: 1.5),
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

                            // Effective id (guestId if present else docId) — matches your controller logic
                            String? effectiveId(GuestModel g) =>
                                Get.find<GuestSessionController>()
                                    .effectiveGuestId(g);

                            final selected = controller.selectedGuestId.value;

                            final values = guests
                                .map(effectiveId)
                                .whereType<String>()
                                .where((v) => v.trim().isNotEmpty)
                                .toList();

                            final safeValue =
                                (selected != null && values.contains(selected))
                                    ? selected
                                    : (values.isNotEmpty ? values.first : null);

                            return Container(
                              decoration: BoxDecoration(
                                color: AppColors.surfaceCard,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: AppColors.borderSubtle, width: 1.5),
                              ),
                              child: DropdownButtonFormField<String>(
                                value: safeValue, // ✅ use value (safe)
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
                                      if (id == null || id.trim().isEmpty)
                                        return null;

                                      final label = g.isCompanion
                                          ? '${g.name} (Companion)'
                                          : '${g.name} (Main Guest)';

                                      return DropdownMenuItem<String>(
                                        value: id, // ✅ unique effective id
                                        child: AppText.styledBodyMedium(
                                            context, label),
                                      );
                                    })
                                    .whereType<DropdownMenuItem<String>>()
                                    .toList(),
                                onChanged: (id) {
                                  if (id != null)
                                    controller.selectGuest(
                                        id); // ✅ expects effective id
                                },
                              ),
                            );
                          })
                        ],
                      ),
                    ),
                  );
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
      );
    });
  }
}

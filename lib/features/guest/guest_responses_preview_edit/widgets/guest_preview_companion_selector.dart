import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_responses_preview_controller.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/theme/styled_app_text.dart';

class GuestPreviewCompanionSelector extends StatelessWidget {
  final GuestResponsesPreviewController controller;

  const GuestPreviewCompanionSelector({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.people_outline_rounded,
                    color: AppColors.primaryAccent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText.styledHeadingSmall(
                        context,
                        'Viewing as',
                        weight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Switch to preview and edit responses for another guest in your party.',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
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

              return DropdownButtonFormField<String>(
                initialValue: safeValue,
                isExpanded: true,
                menuMaxHeight: 330,
                borderRadius: BorderRadius.circular(14),
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surfaceCard,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  prefixIcon: Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primaryAccent,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: AppColors.borderSubtle,
                      width: 1.2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: AppColors.primaryAccent,
                      width: 1.3,
                    ),
                  ),
                ),
                dropdownColor: AppColors.white,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primaryAccent,
                ),
                items: guests
                    .map((g) {
                      final id = effectiveId(g);
                      if (id == null || id.trim().isEmpty) return null;

                      final label = g.isCompanion
                          ? '${g.name} (Companion)'
                          : '${g.name} (Main Guest)';

                      return DropdownMenuItem<String>(
                        value: id,
                        child: Text(
                          label,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    })
                    .whereType<DropdownMenuItem<String>>()
                    .toList(),
                onChanged: (id) {
                  if (id != null) controller.selectGuest(id);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}

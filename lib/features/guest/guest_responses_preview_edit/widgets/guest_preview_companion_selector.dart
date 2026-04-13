import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:get/get.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_responses_preview_controller.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class GuestPreviewCompanionSelector extends StatelessWidget {
  final GuestResponsesPreviewController controller;

  const GuestPreviewCompanionSelector({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.045),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.people_outline_rounded,
                    color: AppColors.primaryAccent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Viewing as',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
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
              final guestsById = <String, GuestModel>{
                for (final g in guests)
                  if ((effectiveId(g) ?? '').trim().isNotEmpty)
                    effectiveId(g)!: g,
              };

              return DropdownButtonFormField<String>(
                initialValue: safeValue,
                isExpanded: true,
                menuMaxHeight: 330,
                borderRadius: BorderRadius.circular(16),
                style: GoogleFonts.poppins(
                  color: AppColors.primary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
                selectedItemBuilder: (context) => values
                    .map((id) => Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _labelForGuest(guestsById[id]),
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: AppColors.primary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ))
                    .toList(),
                decoration: InputDecoration(
                  fillColor: const Color(0xFFF8FAFD),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  prefixIcon: Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primaryAccent,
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
                          style: GoogleFonts.poppins(
                            color: AppColors.primary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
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

  String _labelForGuest(GuestModel? guest) {
    if (guest == null) return '';
    return guest.isCompanion
        ? '${guest.name} (Companion)'
        : '${guest.name} (Main Guest)';
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_responses_preview_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographics_response_view.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_portal_banner.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

/// Guest Demographics View Page
/// Shows demographics responses with option to edit
/// UI matches the Traxx demographics page for consistency
class GuestDemographicsViewPage extends StatefulWidget {
  const GuestDemographicsViewPage({super.key});

  @override
  State<GuestDemographicsViewPage> createState() =>
      _GuestDemographicsViewPageState();
}

class _GuestDemographicsViewPageState extends State<GuestDemographicsViewPage> {
  final ScrollController _pageCtrl = ScrollController();

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(GuestResponsesPreviewController());
    final isPhone = MediaQuery.of(context).size.width < 700;
    final outerVPad = isPhone ? 10.0 : 14.0;
    final outerHPad = isPhone ? 12.0 : 16.0;

    return Stack(
      children: [
        // Page background
        const Positioned.fill(child: ColoredBox(color: gfBackground)),

        // Main scroll view
        Scrollbar(
          controller: _pageCtrl,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _pageCtrl,
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.symmetric(
                horizontal: outerHPad, vertical: outerVPad),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1040),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ColoredBox(
                    color: gfBackground,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isPhone ? 16 : 40,
                        isPhone ? 16 : 22,
                        isPhone ? 16 : 40,
                        isPhone ? 14 : 18,
                      ),
                      child: Obx(() {
                        if (controller.isLoading.value) {
                          return Center(
                            child: Padding(
                              padding: EdgeInsets.all(60.0),
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: AppColors.primaryAccent,
                              ),
                            ),
                          );
                        }

                        final demographicsResponse =
                            controller.demographicsResponse;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GuestPortalBanner(
                              isPhone: isPhone,
                              title: 'Demographics',
                              subtitle:
                                  'Review your submitted profile information and update if needed.',
                              chipLabel: 'Guest Profile',
                              chipIcon: Icons.badge_outlined,
                            ),
                            const SizedBox(height: 16),

                            // Header card with status and edit button
                            _buildHeaderCard(context, controller,
                                demographicsResponse != null, isPhone),
                            const SizedBox(height: 14),

                            // Companion Selector (show only if there are companions AND main guest can edit)
                            if (controller.hasCompanions &&
                                controller.canEditCompanionResponses) ...[
                              _buildCompanionSelectorCard(
                                  context, controller, isPhone),
                              const SizedBox(height: 14),
                            ],

                            // Responses section
                            if (demographicsResponse != null)
                              _buildResponsesSection(
                                  context, demographicsResponse, isPhone)
                            else
                              _buildEmptyState(context, isPhone),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Header card with status and edit button
  Widget _buildHeaderCard(
    BuildContext context,
    GuestResponsesPreviewController controller,
    bool hasResponses,
    bool isPhone,
  ) {
    final title = hasResponses ? 'Responses Submitted' : 'No Responses Yet';
    final subtitle = hasResponses
        ? (isPhone
            ? 'Your profile info is saved'
            : 'Your demographic information has been saved')
        : (isPhone
            ? 'Tap Edit to submit your profile'
            : 'Click Edit to submit your demographic information');

    final statusText = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: isPhone ? 16 : 18,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: isPhone ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: isPhone ? 13 : 14,
              color: AppColors.secondary,
            ),
          ),
        ],
      ),
    );

    final editButton = ElevatedButton.icon(
      onPressed: () => controller.editDemographics(context),
      icon: const Icon(Icons.edit, size: 18),
      label: Text(
        'Edit',
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryAccent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 0,
      ),
    );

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: hasResponses
                      ? Colors.green.withValues(alpha: 0.1)
                      : AppColors.primaryAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  hasResponses
                      ? Icons.check_circle
                      : Icons.question_answer_outlined,
                  color: hasResponses
                      ? Colors.green[700]
                      : AppColors.primaryAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              statusText,
              if (!isPhone) ...[
                const SizedBox(width: 12),
                editButton,
              ],
            ],
          ),
          if (isPhone) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: editButton),
          ],
        ],
      ),
    );
  }

  /// Companion selector card
  Widget _buildCompanionSelectorCard(
    BuildContext context,
    GuestResponsesPreviewController controller,
    bool isPhone,
  ) {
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
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.people,
                  color: AppColors.primaryAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Select Person',
                style: GoogleFonts.poppins(
                  fontSize: isPhone ? 16 : 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Obx(() => Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderSubtle, width: 1.5),
                ),
                child: DropdownButtonFormField<String>(
                  initialValue: controller.selectedGuestId.value,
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
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    color: AppColors.primary,
                  ),
                  items: controller.allGuests.map((guest) {
                    final roleSuffix = isPhone
                        ? ''
                        : guest.isCompanion
                            ? ' (Companion)'
                            : ' (Main Guest)';
                    final label = '${guest.name}$roleSuffix';
                    return DropdownMenuItem(
                      value: guest.guestId,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                      ),
                    );
                  }).toList(),
                  onChanged: (guestId) {
                    if (guestId != null) {
                      controller.selectGuest(guestId);
                    }
                  },
                ),
              )),
        ],
      ),
    );
  }

  /// Responses section showing all submitted answers
  Widget _buildResponsesSection(
    BuildContext context,
    dynamic demographicsResponse,
    bool isPhone,
  ) {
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
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.list_alt,
                  color: AppColors.primaryAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Your Responses',
                style: GoogleFonts.poppins(
                  fontSize: isPhone ? 16 : 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          DemographicsResponseView(response: demographicsResponse),
        ],
      ),
    );
  }

  /// Empty state when no responses submitted
  Widget _buildEmptyState(BuildContext context, bool isPhone) {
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
      padding: EdgeInsets.all(isPhone ? 24 : 40),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryAccent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.question_answer_outlined,
              size: 48,
              color: AppColors.primaryAccent,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Responses Yet',
            style: GoogleFonts.poppins(
              fontSize: isPhone ? 18 : 20,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You have not submitted any demographic information yet.\nClick the Edit button above to get started.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: isPhone ? 14 : 15,
              color: AppColors.secondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

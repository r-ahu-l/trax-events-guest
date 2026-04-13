import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_responses_preview_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographics_response_view.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/theme/app_font_poppins.dart';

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
    final outerVPad = isPhone ? 10.0 : 16.0;
    final outerHPad = isPhone ? 12.0 : 20.0;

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
        child: Scrollbar(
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
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isPhone ? 16 : 40,
                    isPhone ? 16 : 24,
                    isPhone ? 16 : 40,
                    isPhone ? 18 : 28,
                  ),
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(60),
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
                        _buildHeaderBanner(isPhone),
                        const SizedBox(height: 18),
                        _buildStatusCard(
                          context,
                          controller,
                          demographicsResponse != null,
                          isPhone,
                        ),
                        const SizedBox(height: 16),
                        if (controller.hasCompanions &&
                            controller.canEditCompanionResponses) ...[
                          _buildCompanionSelectorCard(
                            context,
                            controller,
                            isPhone,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (demographicsResponse != null)
                          _buildResponsesSection(
                            context,
                            demographicsResponse,
                            isPhone,
                          )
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
    );
  }

  Widget _buildStatusCard(
    BuildContext context,
    GuestResponsesPreviewController controller,
    bool hasResponses,
    bool isPhone,
  ) {
    final title = hasResponses ? 'Responses Submitted' : 'No Responses Yet';
    final subtitle = hasResponses
        ? 'Your demographic information is saved and ready to review.'
        : 'Start by adding your profile details and preferences.';
    final isExpired = controller.isInvitationExpired;

    final editButton = ElevatedButton.icon(
      onPressed: () => controller.editDemographics(context),
      icon: Icon(
        isExpired ? Icons.lock_clock_outlined : Icons.edit_outlined,
        size: 18,
      ),
      label: Text(
        isExpired ? 'Expired' : 'Edit',
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isExpired ? const Color(0xFFF3F4F6) : AppColors.primaryAccent,
        foregroundColor: isExpired ? AppColors.secondary : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        elevation: 0,
      ),
    );

    return _DemographicsSectionCard(
      footer: isPhone
          ? Padding(
              padding: const EdgeInsets.only(top: 16),
              child: SizedBox(width: double.infinity, child: editButton),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionIcon(
            hasResponses
                ? const Color(0xFFEAF7EE)
                : AppColors.primaryAccent.withValues(alpha: 0.12),
            hasResponses ? const Color(0xFF2E8B57) : AppColors.primaryAccent,
            hasResponses
                ? Icons.check_circle_rounded
                : Icons.fact_check_outlined,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Text(
                //   title,
                //   style: GoogleFonts.poppins(
                //     fontSize: 23,
                //     fontWeight: FontWeight.w800,
                //     color: AppColors.primary,
                //     height: 1.12,
                //   ),
                // ),
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                if (isExpired) ...[
                  const SizedBox(height: 8),
                  Text(
                    controller.invitationExpiredMessage,
                    style: TextStyle(
                      color: const Color(0xFFB45309),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!isPhone) ...[
            const SizedBox(width: 16),
            editButton,
          ],
        ],
      ),
    );
  }

  Widget _buildCompanionSelectorCard(
    BuildContext context,
    GuestResponsesPreviewController controller,
    bool isPhone,
  ) {
    return _DemographicsSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionIcon(
                AppColors.primaryAccent.withValues(alpha: 0.12),
                AppColors.primaryAccent,
                Icons.people_outline_rounded,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Person',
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
            final guests = controller.allGuests;
            final safeValue = guests.any((guest) =>
                    guest.guestId == controller.selectedGuestId.value)
                ? controller.selectedGuestId.value
                : (guests.isNotEmpty ? guests.first.guestId : null);

            return Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFF8FBFF),
                    Color(0xFFF4F8FF),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primaryAccent.withValues(alpha: 0.18),
                ),
              ),
              child: DropdownButtonFormField<String>(
                initialValue: safeValue,
                isExpanded: true,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  prefixIcon: Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primaryAccent,
                  ),
                ),
                dropdownColor: Colors.white,
                borderRadius: BorderRadius.circular(16),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.primaryAccent,
                ),
                style: GoogleFonts.poppins(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
                items: controller.allGuests.map((guest) {
                  final roleSuffix =
                      guest.isCompanion ? ' (Companion)' : ' (Main Guest)';
                  final label = '${guest.name}$roleSuffix';
                  return DropdownMenuItem(
                    value: guest.guestId,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (guestId) {
                  if (guestId != null) {
                    controller.selectGuest(guestId);
                  }
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildResponsesSection(
    BuildContext context,
    dynamic demographicsResponse,
    bool isPhone,
  ) {
    return _DemographicsSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionIcon(
                const Color(0xFFEDEBFF),
                const Color(0xFF4F46E5),
                Icons.forum_outlined,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Responses',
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
          const SizedBox(height: 18),
          DemographicsResponseView(response: demographicsResponse),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isPhone) {
    return _DemographicsSectionCard(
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
              fontSize: isPhone ? 20 : 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You have not submitted any demographic information yet.\nUse the Edit button above to get started.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: isPhone ? 14.5 : 15.5,
              color: AppColors.secondary,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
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

  Widget _buildHeaderBanner(bool isPhone) {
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
              'Demographics',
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
                    Icons.badge_outlined,
                    size: 15,
                    color: AppColors.white,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Guest Profile',
                    style: GoogleFonts.poppins(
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
}

class _DemographicsSectionCard extends StatelessWidget {
  final Widget child;
  final Widget? footer;

  const _DemographicsSectionCard({
    required this.child,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFFBFDFF),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          child,
          if (footer != null) footer!,
        ],
      ),
    );
  }
}

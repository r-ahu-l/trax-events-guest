import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_responses_preview_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/menu_selection_response_view.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/theme/app_font_poppins.dart';

class GuestMenuSelectionViewPage extends StatefulWidget {
  const GuestMenuSelectionViewPage({super.key});

  @override
  State<GuestMenuSelectionViewPage> createState() =>
      _GuestMenuSelectionViewPageState();
}

class _GuestMenuSelectionViewPageState
    extends State<GuestMenuSelectionViewPage> {
  final ScrollController _pageCtrl = ScrollController();

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  OrganisationPublicSettingsController ensureOrgPublicSettings(String orgId) {
    final id = orgId.trim();
    if (id.isEmpty) {
      throw Exception('orgId is empty');
    }

    if (Get.isRegistered<OrganisationPublicSettingsController>(tag: id)) {
      return Get.find<OrganisationPublicSettingsController>(tag: id);
    }

    return Get.put(
      OrganisationPublicSettingsController(id),
      tag: id,
      permanent: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(GuestResponsesPreviewController());
    final isPhone = MediaQuery.of(context).size.width < 700;
    final outerVPad = isPhone ? 10.0 : 14.0;
    final outerHPad = isPhone ? 12.0 : 16.0;

    return PoppinsTheme(
      child: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: gfBackground)),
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

                          // Ensure the guest public settings controller is registered
                          // once we know the event orgId.
                          final orgId =
                              (controller.event?.organisationId ?? '').trim();
                          if (orgId.isNotEmpty &&
                              !Get.isRegistered<
                                  OrganisationPublicSettingsController>()) {
                            Get.put(OrganisationPublicSettingsController(orgId),
                                permanent: true);
                          }

                          final settingsCtrl = orgId.isEmpty
                              ? null
                              : (Get.isRegistered<
                                          OrganisationPublicSettingsController>(
                                      tag: orgId)
                                  ? Get.find<
                                          OrganisationPublicSettingsController>(
                                      tag: orgId)
                                  : Get.put(
                                      OrganisationPublicSettingsController(
                                          orgId),
                                      tag: orgId,
                                      permanent: true));

                          final showPrices =
                              settingsCtrl?.showMenuItemPrices.value ?? true;

                          final menuSelectionResponse =
                              controller.menuSelectionResponse;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeaderBanner(isPhone),
                              const SizedBox(height: 16),
                              _buildHeaderCard(
                                context,
                                controller,
                                menuSelectionResponse != null,
                                isPhone,
                              ),
                              const SizedBox(height: 14),
                              if (controller.hasCompanions &&
                                  controller.canEditCompanionResponses) ...[
                                _buildCompanionSelectorCard(
                                    context, controller, isPhone),
                                const SizedBox(height: 14),
                              ],
                              if (menuSelectionResponse != null)
                                _buildResponsesSection(
                                  context,
                                  menuSelectionResponse,
                                  isPhone,
                                  showPrices: showPrices, // ✅ pass through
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
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(
    BuildContext context,
    GuestResponsesPreviewController controller,
    bool hasResponses,
    bool isPhone,
  ) {
    final title = hasResponses ? 'Selections Submitted' : 'No Selections Yet';
    final subtitle = hasResponses
        ? (isPhone
            ? 'Your menu choices are saved'
            : 'Your menu choices have been saved')
        : (isPhone
            ? 'Tap Edit to choose your menu'
            : 'Click Edit to select your menu preferences');
    final isExpired = controller.isInvitationExpired;

    final statusText = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: _sectionTitleStyle(),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: _sectionSubtitleStyle(),
          ),
          if (isExpired) ...[
            const SizedBox(height: 8),
            Text(
              controller.invitationExpiredMessage,
              style: GoogleFonts.poppins(
                color: const Color(0xFFB45309),
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );

    final editButton = ElevatedButton.icon(
      onPressed: () => controller.editMenuSelection(context),
      icon: Icon(
        isExpired ? Icons.lock_clock_outlined : Icons.edit,
        size: 18,
      ),
      label: Text(
        isExpired ? 'Expired' : 'Edit',
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isExpired ? const Color(0xFFF3F4F6) : AppColors.primaryAccent,
        foregroundColor: isExpired ? AppColors.secondary : Colors.white,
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
                      : Icons.restaurant_menu_outlined,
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
                      style: _sectionTitleStyle(),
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
                style: _dropdownTextStyle(),
                items: guests
                    .map((g) {
                      final id = effectiveId(g);
                      if (id == null || id.trim().isEmpty) return null;

                      final roleSuffix =
                          g.isCompanion ? ' (Companion)' : ' (Main Guest)';
                      final label = '${g.name}$roleSuffix';

                      return DropdownMenuItem<String>(
                        value: id, // ✅ effective id
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          style: _dropdownTextStyle(),
                        ),
                      );
                    })
                    .whereType<DropdownMenuItem<String>>()
                    .toList(),
                onChanged: (id) {
                  if (id != null) {
                    controller.selectGuest(id);
                  }
                },
              ),
            );
          })
        ],
      ),
    );
  }

  Widget _buildResponsesSection(
    BuildContext context,
    MenuSelectionResponseModel menuSelectionResponse,
    bool isPhone, {
    required bool showPrices,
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
                Icons.restaurant_menu_rounded,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Selections',
                      style: _sectionTitleStyle(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _buildPreferenceSummary(menuSelectionResponse, isPhone),
          const SizedBox(height: 16),
          MenuSelectionResponseView(
            response: menuSelectionResponse,
            showPrices: showPrices,
          ),
        ],
      ),
    );
  }

  Widget _buildPreferenceSummary(
    MenuSelectionResponseModel response,
    bool isPhone,
  ) {
    final allergenLabels = response.allergens
        .map(_labelForAllergen)
        .where((value) => value.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isPhone ? 14 : 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saved Dietary Preferences',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildPreferenceChip(
                Icons.restaurant_menu,
                'Diet: ${DietPreferenceX.fromDb(response.dietPreference).label}',
                AppColors.primaryAccent,
              ),
              if (allergenLabels.isEmpty)
                _buildPreferenceChip(
                  Icons.check_circle_outline,
                  'Allergens: None',
                  Colors.green,
                )
              else
                ...allergenLabels.map(
                  (label) => _buildPreferenceChip(
                    Icons.warning_amber_rounded,
                    label,
                    Colors.red.shade400,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreferenceChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  String _labelForAllergen(String allergen) {
    switch (allergen) {
      case 'tree_nuts':
        return 'Tree nuts';
      case 'shellfish':
        return 'Shellfish';
      default:
        if (allergen.isEmpty) return '';
        return allergen[0].toUpperCase() + allergen.substring(1);
    }
  }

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
              Icons.restaurant_menu_outlined,
              size: 48,
              color: AppColors.primaryAccent,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Selections Yet',
            style: GoogleFonts.poppins(
              fontSize: isPhone ? 18 : 20,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You have not selected any menu items yet.\nClick the Edit button above to get started.',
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
              'Menu Selection',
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
                    Icons.restaurant_menu_outlined,
                    size: 15,
                    color: AppColors.white,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Guest Menu',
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

  TextStyle _sectionTitleStyle() {
    return TextStyle(
      color: AppColors.primary,
      fontSize: 23,
      fontWeight: FontWeight.w800,
    );
  }

  TextStyle _sectionSubtitleStyle() {
    return TextStyle(
      color: AppColors.secondary,
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      height: 1.4,
    );
  }

  TextStyle _dropdownTextStyle() {
    return GoogleFonts.poppins(
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      color: AppColors.primary,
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
}

/// ✅ Guest-side realtime settings controller (host-style pattern)
/// Reads: orgPublicSettings/{orgId}.showMenuItemPrices
class OrganisationPublicSettingsController extends GetxController {
  final String orgId;
  OrganisationPublicSettingsController(this.orgId);

  final RxBool showMenuItemPrices = true.obs; // default = show
  final CloudFunctionsService _cloud = Get.find<CloudFunctionsService>();
  Timer? _poller;

  @override
  void onInit() {
    super.onInit();
    final id = orgId.trim();
    if (id.isEmpty) return;

    _loadSettings();
    _poller = Timer.periodic(
      const Duration(seconds: 6),
      (_) => _loadSettings(),
    );
  }

  Future<void> _loadSettings() async {
    try {
      final response = await _cloud.callBackendAction(
        'getOrgPublicSettings',
        payload: <String, dynamic>{'orgId': orgId.trim()},
      );
      final settings = response['settings'];
      if (settings is Map) {
        showMenuItemPrices.value = settings['showMenuItemPrices'] != false;
      }
    } catch (e) {
      debugPrint('OrgPublicSettings fetch error: $e');
    }
  }

  @override
  void onClose() {
    _poller?.cancel();
    super.onClose();
  }
}

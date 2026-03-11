import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_responses_preview_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/guest_portal_banner.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/menu_selection_response_view.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/models/menu_item.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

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

    return Stack(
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
                                    OrganisationPublicSettingsController(orgId),
                                    tag: orgId,
                                    permanent: true));

                        final showPrices =
                            settingsCtrl?.showMenuItemPrices.value ?? true;

                        final menuSelectionResponse =
                            controller.menuSelectionResponse;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GuestPortalBanner(
                              isPhone: isPhone,
                              title: 'Menu Selection',
                              subtitle:
                                  'Review your saved menu choices and make updates when needed.',
                              chipLabel: 'Guest Menu',
                              chipIcon: Icons.restaurant_menu_outlined,
                            ),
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
      onPressed: () => controller.editMenuSelection(context),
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
    // final guests = controller.allGuestsUnique
    //     .where((g) => (g.guestId ?? '').toString().trim().isNotEmpty)
    //     .toList();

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
                initialValue: safeValue,
                isExpanded: true,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  prefixIcon: Icon(Icons.person_outline,
                      color: AppColors.primaryAccent),
                ),
                dropdownColor: Colors.white,
                icon:
                    Icon(Icons.arrow_drop_down, color: AppColors.primaryAccent),
                style:
                    GoogleFonts.poppins(fontSize: 15, color: AppColors.primary),
                items: guests
                    .map((g) {
                      final id = effectiveId(g);
                      if (id == null || id.trim().isEmpty) return null;

                      final roleSuffix = isPhone
                          ? ''
                          : g.isCompanion
                              ? ' (Companion)'
                              : ' (Main Guest)';
                      final label = '${g.name}$roleSuffix';

                      return DropdownMenuItem<String>(
                        value: id, // ✅ effective id
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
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
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.restaurant_menu,
                  color: AppColors.primaryAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Your Selections',
                style: GoogleFonts.poppins(
                  fontSize: isPhone ? 16 : 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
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
              fontSize: isPhone ? 14 : 15,
              fontWeight: FontWeight.w600,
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

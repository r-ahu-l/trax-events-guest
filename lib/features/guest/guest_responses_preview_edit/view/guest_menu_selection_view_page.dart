import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/controllers/guest_responses_preview_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/demographic_constants.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/widgets/menu_selection_response_view.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';

// keep your existing imports/constants:
// gfBackground, kGfPurple, kBorder, kAccent, kTextDark, kTextBody, AppRoute, etc.

class GuestMenuSelectionViewPage extends StatefulWidget {
  const GuestMenuSelectionViewPage({super.key});

  @override
  State<GuestMenuSelectionViewPage> createState() =>
      _GuestMenuSelectionViewPageState();
}

class _GuestMenuSelectionViewPageState extends State<GuestMenuSelectionViewPage> {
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
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(60.0),
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: kGfPurple,
                              ),
                            ),
                          );
                        }

                        // ✅ Ensure the guest public settings controller is registered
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

                        // ✅ Real-time show/hide prices (same pattern as host)
                        // final showPrices = ensureOrgPublicSettings(orgId)
                        //     .showMenuItemPrices
                        //     .value;

                        final menuSelectionResponse =
                            controller.menuSelectionResponse;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Menu Selection',
                              style: GoogleFonts.poppins(
                                fontSize: isPhone ? 26 : 32,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 14),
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: EdgeInsets.all(isPhone ? 16 : 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: hasResponses
                  ? Colors.green.withOpacity(0.1)
                  : kGfPurple.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              hasResponses
                  ? Icons.check_circle
                  : Icons.restaurant_menu_outlined,
              color: hasResponses ? Colors.green[700] : kGfPurple,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasResponses ? 'Selections Submitted' : 'No Selections Yet',
                  style: GoogleFonts.poppins(
                    fontSize: isPhone ? 16 : 18,
                    fontWeight: FontWeight.w600,
                    color: kTextDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hasResponses
                      ? 'Your menu choices have been saved'
                      : 'Click Edit to select your menu preferences',
                  style: GoogleFonts.poppins(
                    fontSize: isPhone ? 13 : 14,
                    color: kTextBody,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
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
              backgroundColor: kGfPurple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          ),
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
        border: Border.all(color: kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
                  color: kGfPurple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.people,
                  color: kGfPurple,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Select Person',
                style: GoogleFonts.poppins(
                  fontSize: isPhone ? 16 : 18,
                  fontWeight: FontWeight.w600,
                  color: kTextDark,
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
                color: gfBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kBorder, width: 1.5),
              ),
              child: DropdownButtonFormField<String>(
                value: safeValue, // ✅ MUST match exactly one item
                isExpanded: true,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  prefixIcon: Icon(Icons.person_outline, color: kGfPurple),
                ),
                dropdownColor: Colors.white,
                icon: Icon(Icons.arrow_drop_down, color: kGfPurple),
                style: GoogleFonts.poppins(fontSize: 15, color: kTextDark),
                items: guests
                    .map((g) {
                      final id = effectiveId(g);
                      if (id == null || id.trim().isEmpty) return null;

                      final label = g.isCompanion
                          ? '${g.name} (Companion)'
                          : '${g.name} (Main Guest)';

                      return DropdownMenuItem<String>(
                        value: id, // ✅ effective id
                        child: Text(label),
                      );
                    })
                    .whereType<DropdownMenuItem<String>>()
                    .toList(),
                onChanged: (id) {
                  if (id != null)
                    controller.selectGuest(id); // ✅ expects effective id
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
        border: Border.all(color: kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
                  color: kAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.restaurant_menu,
                  color: kAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Your Selections',
                style: GoogleFonts.poppins(
                  fontSize: isPhone ? 16 : 18,
                  fontWeight: FontWeight.w600,
                  color: kTextDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (menuSelectionResponse != null) ...[
            const SizedBox(height: 16),
            MenuSelectionResponseView(
              response: menuSelectionResponse,
              showPrices: showPrices,
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isPhone) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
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
              color: kGfPurple.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.restaurant_menu_outlined,
              size: 48,
              color: kGfPurple,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Selections Yet',
            style: GoogleFonts.poppins(
              fontSize: isPhone ? 18 : 20,
              fontWeight: FontWeight.w600,
              color: kTextDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You have not selected any menu items yet.\nClick the Edit button above to get started.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: isPhone ? 14 : 15,
              color: kTextBody,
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
      print('OrgPublicSettings fetch error: $e');
    }
  }

  @override
  void onClose() {
    _poller?.cancel();
    super.onClose();
  }
}

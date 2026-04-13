import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/guest_responses_preview_edit/view/guest_menu_selection_view_page.dart';
import 'package:trax_guest_portal/models/event.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/models/demographic_response_model.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/services/guest_firestore_services.dart';
import 'package:trax_guest_portal/utils/navigation/app_routes.dart';

/// Controller for Guest Responses Preview page
/// Displays the guest's event, RSVP status, and allows editing responses
class GuestResponsesPreviewController extends GetxController {
  // Observable state
  final isLoading = true.obs;

  // Session controller
  final GuestSessionController _guestSession =
      Get.find<GuestSessionController>();

  // ✅ Selected guest is ALWAYS the EFFECTIVE guest id (guestId if present else docId)
  final RxnString selectedGuestId = RxnString();

  // Getters for guest and event from session
  Event? get event => _guestSession.event.value;
  GuestModel? get guest => _guestSession.guest.value;

  // Raw group guests
  List<GuestModel> get allGuests => _guestSession.groupGuests.toList();

  // ✅ Dedup by effectiveGuestId (prevents dropdown duplicate value assertion)
  List<GuestModel> get allGuestsUnique {
    final seen = <String>{};
    final out = <GuestModel>[];

    for (final g in allGuests) {
      final id = _guestSession.effectiveGuestId(g);
      if (id == null || id.trim().isEmpty) continue;
      if (seen.add(id)) out.add(g);
    }

    return out;
  }

  final GuestFirestoreServices _firestore = GuestFirestoreServices();

  final RxMap<String, String> demographicOptionLabels = <String, String>{}.obs;
  String? _loadedDemographicSetId;

  // ✅ Current guest derived from selectedGuestId (effective id)
  GuestModel? get currentGuest {
    final id = selectedGuestId.value;
    if (id == null) return guest;

    for (final g in allGuestsUnique) {
      final gid = _guestSession.effectiveGuestId(g);
      if (gid == id) return g;
    }
    return guest;
  }

  // Companions info
  bool get hasCompanions => allGuestsUnique.length > 1;
  int get companionCount => allGuestsUnique.where((g) => g.isCompanion).length;

  // Companion editing allowed?
  bool get canEditCompanionResponses => _guestSession.canEditCompanionResponses;

  // ✅ Effective guest id for current selection
  String? get _currentEffectiveGuestId {
    final selected = selectedGuestId.value;
    if (selected != null && selected.trim().isNotEmpty) return selected;
    return _guestSession.effectiveGuestId(guest);
  }

  // Responses for selected guest
  DemographicResponseModel? get demographicsResponse {
    final guestId = _currentEffectiveGuestId;
    if (guestId == null) return null;

    return _guestSession.getDemographicsResponseForGuest(guestId) ??
        _guestSession.demographicsResponse.value;
  }

  MenuSelectionResponseModel? get menuSelectionResponse {
    final guestId = _currentEffectiveGuestId;
    if (guestId == null) return null;

    return _guestSession.getMenuResponseForGuest(guestId) ??
        _guestSession.menuSelectionResponse.value;
  }

  String? get coverImageUrl => _guestSession.coverImageDownloadUrl.value;

  bool get hasDemographicsResponse => demographicsResponse != null;
  bool get hasMenuSelectionResponse => menuSelectionResponse != null;
  bool get isInvitationExpired => _guestSession.invitationIsExpired;
  DateTime? get invitationExpiresAt => _guestSession.invitationExpiresAt;

  int get demographicsAnswerCount => demographicsResponse?.answers.length ?? 0;
  int get menuItemsSelectedCount => menuSelectionResponse?.selectedCount ?? 0;

  String get invitationExpiredMessage {
    final expiresAt = invitationExpiresAt;
    if (expiresAt == null) {
      return 'This invitation has expired. Editing demographics and menu selections is no longer available.';
    }

    final formatted = DateFormat('MMM d, yyyy • h:mm a').format(expiresAt);
    return 'This invitation expired on $formatted. Editing demographics and menu selections is no longer available.';
  }

  @override
  void onInit() {
    super.onInit();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      isLoading.value = true;

      // ✅ Ensure session data is loaded (important when navigating away/back)
      await _guestSession.loadResponses();
      await _guestSession.loadGroupGuests();
      final orgId = (_guestSession.event.value?.organisationId ?? '').trim();
      if (orgId.isNotEmpty &&
          !Get.isRegistered<OrganisationPublicSettingsController>()) {
        Get.put(OrganisationPublicSettingsController(orgId), permanent: true);
      }

      // ✅ Ensure selectedGuestId is valid for dropdown
      _ensureSelectedValid();

      // ✅ Load labels for selected guest
      await _loadDemographicOptionLabels();

      // Debug
      debugPrint(
        '✅ Preview bootstrap: guests=${allGuestsUnique.length} selected=${selectedGuestId.value}',
      );
    } catch (e, st) {
      debugPrint('❌ GuestResponsesPreviewController bootstrap error: $e\n$st');
    } finally {
      isLoading.value = false;
    }
  }

  void _ensureSelectedValid() {
    final guests = allGuestsUnique;

    final current = selectedGuestId.value;
    final preferred = _guestSession.effectiveGuestId(guest);

    bool exists(String? id) =>
        id != null &&
        guests.any((g) => _guestSession.effectiveGuestId(g) == id);

    if (exists(current)) return;

    if (exists(preferred)) {
      selectedGuestId.value = preferred;
      return;
    }

    selectedGuestId.value =
        guests.isNotEmpty ? _guestSession.effectiveGuestId(guests.first) : null;
  }

  /// Switch selected guest (pass EFFECTIVE guest id)
  void selectGuest(String effectiveGuestId) {
    selectedGuestId.value = effectiveGuestId;
    _loadDemographicOptionLabels();
  }

  Future<void> _loadDemographicOptionLabels() async {
    final resp = demographicsResponse;
    if (resp == null) return;

    final setId = (resp.demographicQuestionSetId ?? '').trim();
    if (setId.isEmpty) return;

    if (_loadedDemographicSetId == setId &&
        demographicOptionLabels.isNotEmpty) {
      return;
    }
    _loadedDemographicSetId = setId;

    final questions = await _firestore.getDemographicQuestions(setId);
    if (questions.isEmpty) return;

    final optionsByQ = await _firestore.getDemographicOptions(
      questions.map((q) => q.id).toList(),
    );

    final map = <String, String>{};

    for (final opts in optionsByQ.values) {
      for (final o in opts) {
        final label = o.label.trim();
        if (label.isEmpty) continue;

        map[o.id] = label;

        final val = o.value.trim();
        if (val.isNotEmpty) {
          map[val] = label;
        }
      }
    }

    demographicOptionLabels.assignAll(map);
  }

  // Navigation helpers
  void editRsvpResponse(BuildContext context) {
    debugPrint('📝 Edit RSVP clicked');
    debugPrint('   Guest: ${guest?.name}');
    debugPrint('   Event: ${event?.name}');
  }

  void editDemographics(BuildContext context) {
    if (isInvitationExpired) {
      showExpiredEditAlert(context, sectionLabel: 'demographic responses');
      return;
    }

    final guestId = _currentEffectiveGuestId;
    debugPrint('📝 Edit demographics clicked guestId=$guestId');
    context.push(
      AppRoute.guestDemographicsEdit.path,
      extra: {'guestId': guestId},
    );
  }

  void editMenuSelection(BuildContext context) {
    if (isInvitationExpired) {
      showExpiredEditAlert(context, sectionLabel: 'menu selections');
      return;
    }

    final guestId = _currentEffectiveGuestId;
    debugPrint('📝 Edit menu selection clicked guestId=$guestId');
    context.push(
      AppRoute.guestMenuSelectionEdit.path,
      extra: {'guestId': guestId},
    );
  }

  void showExpiredEditAlert(
    BuildContext context, {
    required String sectionLabel,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Editing Unavailable',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
        content: Text(
          '$invitationExpiredMessage\n\nYou can still review your saved $sectionLabel here, but you can no longer make changes.',
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Colors.black87,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(
              'OK',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> logout() async {
    try {
      isLoading.value = true;
      await _guestSession.clearSession();
      return true;
    } catch (e) {
      debugPrint('❌ logout error: $e');
      return false;
    } finally {
      isLoading.value = false;
    }
  }
}

import 'package:get/get.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';

class GuestFirestoreServices {
  final CloudFunctionsService _cloud = Get.find<CloudFunctionsService>();

  Future<Map<String, dynamic>?> getInvitation(
    String invitationId, {
    bool forceServer = false,
  }) async {
    final res = await _cloud.callBackendAction(
      'getInvitationById',
      payload: <String, dynamic>{
        'invitationId': invitationId,
        'forceServer': forceServer,
      },
    );

    final raw = res['invitation'];
    if (raw is! Map) return null;
    return _normalizeDateFields(Map<String, dynamic>.from(raw));
  }

  Future<void> updateInvitation(
    String invitationId,
    Map<String, dynamic> fields,
  ) async {
    await _cloud.callBackendAction(
      'updateInvitation',
      payload: <String, dynamic>{
        'invitationId': invitationId,
        'fields': fields,
      },
    );
  }

  InvitationValidation validateInvitation(
    Map<String, dynamic> invitation,
    String providedToken,
  ) {
    final invToken = (invitation['token'] ?? '').toString().trim();
    if (invToken.isEmpty || invToken != providedToken) {
      return InvitationValidation(isValid: false, error: 'Invalid token');
    }

    final expiresAt = invitation['expiresAt'];
    final expiryDate = _toDateTime(expiresAt);
    if (expiryDate != null && expiryDate.isBefore(DateTime.now())) {
      return InvitationValidation(
        isValid: false,
        error: 'Invitation has expired',
      );
    }

    return InvitationValidation(isValid: true);
  }

  Future<bool> menuResponseExists(
    String invitationId, {
    int? companionIndex,
  }) async {
    final docId = companionIndex == null
        ? invitationId
        : '${invitationId}_companion_$companionIndex';

    final res = await _cloud.callBackendAction(
      'getMenuResponseByDocId',
      payload: <String, dynamic>{'responseId': docId},
    );

    return res['response'] is Map;
  }

  Future<Map<String, dynamic>?> getMenuResponse(
    String invitationId, {
    int? companionIndex,
  }) async {
    final docId = companionIndex == null
        ? invitationId
        : '${invitationId}_companion_$companionIndex';

    final res = await _cloud.callBackendAction(
      'getMenuResponseByDocId',
      payload: <String, dynamic>{'responseId': docId},
    );

    final raw = res['response'];
    if (raw is! Map) return null;
    return _normalizeDateFields(Map<String, dynamic>.from(raw));
  }

  Future<List<Map<String, dynamic>>> getMenuItemsByIds({
    required String menuId,
    required List<String> itemIds,
  }) async {
    final res = await _cloud.callBackendAction(
      'getMenuItemsByIds',
      payload: <String, dynamic>{
        'menuId': menuId,
        'itemIds': itemIds,
      },
    );

    final raw = res['items'];
    if (raw is! List) return <Map<String, dynamic>>[];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getMenuItemsDirectlyByIds(
    List<String> itemIds,
  ) async {
    final res = await _cloud.callBackendAction(
      'getMenuItemsByIds',
      payload: <String, dynamic>{'itemIds': itemIds},
    );

    final raw = res['items'];
    if (raw is! List) return <Map<String, dynamic>>[];

    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<bool> demographicResponseExists(
    String invitationId, {
    int? companionIndex,
  }) async {
    final invitation = await getInvitation(invitationId);
    if (invitation == null) return false;

    if (companionIndex == null) {
      return invitation['used'] == true;
    } else {
      final companions = (invitation['companions'] as List?) ?? [];
      if (companionIndex >= companions.length) return false;
      final companion = companions[companionIndex] as Map<String, dynamic>;
      return companion['demographicSubmitted'] == true;
    }
  }

  Future<Map<String, dynamic>?> getDemographicQuestionSet(
    String questionSetId,
  ) async {
    final res = await _cloud.callBackendAction(
      'getDemographicQuestionSet',
      payload: <String, dynamic>{'questionSetId': questionSetId},
    );

    final raw = res['questionSet'];
    if (raw is! Map) return null;
    return _normalizeDateFields(Map<String, dynamic>.from(raw));
  }

  Future<List<DemographicQuestion>> getDemographicQuestions(
    String questionSetId,
  ) async {
    final res = await _cloud.callBackendAction(
      'getDemographicQuestions',
      payload: <String, dynamic>{'questionSetId': questionSetId},
    );

    final raw = res['questions'];
    if (raw is! List) return <DemographicQuestion>[];

    final out = <DemographicQuestion>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final data = Map<String, dynamic>.from(item);

      final parent = (data['parentQuestionId'] ?? '').toString().trim();
      final trigger = (data['triggerOptionId'] ?? '').toString().trim();

      out.add(
        DemographicQuestion(
          id: (data['id'] ?? data['questionId'] ?? '').toString(),
          text: (data['questionText'] ?? '').toString(),
          type: _normalizeQuestionType((data['questionType'] ?? '').toString()),
          isRequired: _asBool(data['isRequired']),
          displayOrder: _asInt(data['displayOrder']),
          parentQuestionId: parent.isEmpty ? null : parent,
          triggerOptionId: trigger.isEmpty ? null : trigger,
        ),
      );
    }

    out.sort((a, b) {
      final d = a.displayOrder.compareTo(b.displayOrder);
      if (d != 0) return d;
      return a.id.compareTo(b.id);
    });

    return out;
  }

  Future<Map<String, List<DemographicOption>>> getDemographicOptions(
    List<String> questionIds,
  ) async {
    final ids = questionIds.where((e) => e.trim().isNotEmpty).toList();
    if (ids.isEmpty) return <String, List<DemographicOption>>{};

    final res = await _cloud.callBackendAction(
      'getDemographicOptions',
      payload: <String, dynamic>{'questionIds': ids},
    );

    final raw = res['optionsByQuestionId'];
    if (raw is! Map) return <String, List<DemographicOption>>{};

    final out = <String, List<DemographicOption>>{};

    for (final entry in raw.entries) {
      final key = entry.key.toString();
      final value = entry.value;
      if (value is! List) continue;

      final options = <DemographicOption>[];
      for (final item in value) {
        if (item is! Map) continue;
        final data = Map<String, dynamic>.from(item);

        options.add(
          DemographicOption(
            id: (data['id'] ?? '').toString(),
            questionId: (data['questionId'] ?? key).toString(),
            label: (data['label'] ?? '').toString(),
            value: (data['value'] ?? '').toString(),
            requiresFreeText: _asBool(data['requiresFreeText']),
            displayOrder: _asInt(data['displayOrder']),
          ),
        );
      }

      options.sort((a, b) {
        final d = a.displayOrder.compareTo(b.displayOrder);
        if (d != 0) return d;
        return a.label.toLowerCase().compareTo(b.label.toLowerCase());
      });

      out[key] = options;
    }

    return out;
  }

  Future<String?> getQuestionSetId(
    Map<String, dynamic> invitation, {
    bool allowEventFallback = false,
  }) async {
    final res = await _cloud.callBackendAction(
      'getQuestionSetId',
      payload: <String, dynamic>{
        'invitation': invitation,
        'allowEventFallback': allowEventFallback,
      },
    );

    final id = (res['questionSetId'] ?? '').toString().trim();
    return id.isEmpty ? null : id;
  }

  static String _normalizeQuestionType(String type) {
    switch (type) {
      case 'short_answer':
      case 'paragraph':
      case 'multiple_choice':
      case 'checkboxes':
      case 'dropdown':
        return type;
      case 'text':
        return 'short_answer';
      case 'single_choice':
        return 'multiple_choice';
      case 'multi_choice':
        return 'checkboxes';
      default:
        return 'multiple_choice';
    }
  }

  static int _asInt(dynamic v, {int fallback = 0}) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString().trim()) ?? fallback;
  }

  static bool _asBool(dynamic v, {bool fallback = false}) {
    if (v == null) return fallback;
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = v.toString().trim().toLowerCase();
    if (s == 'true' || s == '1' || s == 'yes') return true;
    if (s == 'false' || s == '0' || s == 'no') return false;
    return fallback;
  }

  List<Map<String, dynamic>> getCompanions(Map<String, dynamic> invitation) {
    final raw = invitation['companions'] as List?;
    if (raw == null) return [];
    return raw.map((c) => Map<String, dynamic>.from(c as Map)).toList();
  }

  Map<String, dynamic>? getCompanion(
    Map<String, dynamic> invitation,
    int index,
  ) {
    final companions = getCompanions(invitation);
    if (index < 0 || index >= companions.length) return null;
    return companions[index];
  }

  String getCompanionName(Map<String, dynamic> companion, int index) {
    return (companion['guestName'] ??
            companion['name'] ??
            'Companion ${index + 1}')
        .toString();
  }

  String getMainGuestName(Map<String, dynamic> invitation) {
    return (invitation['guestName'] ?? 'Guest').toString();
  }

  bool isMainDemographicsComplete(Map<String, dynamic> invitation) {
    return invitation['used'] == true;
  }

  bool isMainMenuComplete(Map<String, dynamic> invitation) {
    return invitation['menuSelectionSubmitted'] == true;
  }

  bool isCompanionDemographicsComplete(Map<String, dynamic> companion) {
    return companion['demographicSubmitted'] == true;
  }

  bool isCompanionMenuComplete(Map<String, dynamic> companion) {
    return companion['menuSubmitted'] == true;
  }

  bool isFlowComplete(Map<String, dynamic> invitation) {
    if (!isMainDemographicsComplete(invitation)) return false;
    if (!isMainMenuComplete(invitation)) return false;

    final companions = getCompanions(invitation);
    for (final c in companions) {
      if (!isCompanionDemographicsComplete(c)) return false;
      if (!isCompanionMenuComplete(c)) return false;
    }
    return true;
  }

  Map<String, dynamic> _normalizeDateFields(Map<String, dynamic> input) {
    final out = <String, dynamic>{};
    input.forEach((key, value) {
      if (value is Map) {
        out[key] = _normalizeDateFields(Map<String, dynamic>.from(value));
        return;
      }

      if (value is List) {
        out[key] = value
            .map((e) => e is Map
                ? _normalizeDateFields(Map<String, dynamic>.from(e))
                : e)
            .toList();
        return;
      }

      out[key] = _shouldParseDateKey(key) ? (_toDateTime(value) ?? value) : value;
    });
    return out;
  }

  bool _shouldParseDateKey(String key) {
    final k = key.trim().toLowerCase();
    return k.endsWith('at') ||
        k.contains('date') ||
        k.contains('time') ||
        k == 'expiresat' ||
        k == 'rsvpdeadline' ||
        k == 'startdatetime' ||
        k == 'enddatetime';
  }

  DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;

    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true)
          .toLocal();
    }

    if (value is String) {
      final raw = value.trim();
      if (raw.isEmpty) return null;

      final asNum = int.tryParse(raw);
      if (asNum != null) {
        return DateTime.fromMillisecondsSinceEpoch(asNum, isUtc: true)
            .toLocal();
      }

      return DateTime.tryParse(raw)?.toLocal();
    }

    if (value is Map) {
      final sec = value['seconds'] ?? value['_seconds'];
      if (sec is num) {
        final nanos = value['nanoseconds'] ?? value['_nanoseconds'] ?? 0;
        final millis =
            sec.toInt() * 1000 + ((nanos is num ? nanos.toInt() : 0) ~/ 1000000);
        return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true)
            .toLocal();
      }
    }

    return null;
  }
}

class InvitationValidation {
  final bool isValid;
  final String? error;

  InvitationValidation({
    required this.isValid,
    this.error,
  });
}

class DemographicQuestion {
  final String id;
  final String text;
  final String type;
  final bool isRequired;
  final int displayOrder;
  final String? parentQuestionId;
  final String? triggerOptionId;
  List<DemographicOption> options;

  DemographicQuestion({
    required this.id,
    required this.text,
    required this.type,
    required this.isRequired,
    required this.displayOrder,
    this.parentQuestionId,
    this.triggerOptionId,
    this.options = const [],
  });

  bool get isBaseQuestion =>
      parentQuestionId == null || parentQuestionId!.trim().isEmpty;

  bool get isSubQuestion =>
      parentQuestionId != null &&
      parentQuestionId!.trim().isNotEmpty &&
      triggerOptionId != null &&
      triggerOptionId!.trim().isNotEmpty;

  DemographicQuestion copyWith({
    String? id,
    String? text,
    String? type,
    bool? isRequired,
    int? displayOrder,
    String? parentQuestionId,
    String? triggerOptionId,
    List<DemographicOption>? options,
  }) {
    return DemographicQuestion(
      id: id ?? this.id,
      text: text ?? this.text,
      type: type ?? this.type,
      isRequired: isRequired ?? this.isRequired,
      displayOrder: displayOrder ?? this.displayOrder,
      parentQuestionId: parentQuestionId ?? this.parentQuestionId,
      triggerOptionId: triggerOptionId ?? this.triggerOptionId,
      options: options ?? this.options,
    );
  }
}

class DemographicOption {
  final String id;
  final String questionId;
  final String label;
  final String value;
  final bool requiresFreeText;
  final int displayOrder;

  const DemographicOption({
    required this.id,
    required this.questionId,
    required this.label,
    required this.value,
    required this.requiresFreeText,
    required this.displayOrder,
  });
}

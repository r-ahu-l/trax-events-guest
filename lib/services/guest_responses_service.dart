import 'package:get/get.dart';
import 'package:trax_guest_portal/models/demographic_response_model.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/models/menu_selection_response_model.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';

class GuestResponsesService {
  final CloudFunctionsService _cloud = Get.find<CloudFunctionsService>();

  Future<DemographicResponseModel?> fetchDemographicResponse({
    required String guestId,
    required String eventId,
  }) async {
    try {
      final res = await _cloud.callBackendAction(
        'fetchDemographicResponse',
        payload: <String, dynamic>{
          'guestId': guestId,
          'eventId': eventId,
        },
      );

      final raw = res['response'];
      if (raw is! Map) return null;

      final data = _normalizeDateFields(Map<String, dynamic>.from(raw));
      return DemographicResponseModel.fromFirestore(data);
    } catch (_) {
      return null;
    }
  }

  Future<MenuSelectionResponseModel?> fetchMenuSelectionResponse({
    required String guestId,
    required String eventId,
  }) async {
    try {
      final res = await _cloud.callBackendAction(
        'fetchMenuSelectionResponse',
        payload: <String, dynamic>{
          'guestId': guestId,
          'eventId': eventId,
        },
      );

      final raw = res['response'];
      if (raw is! Map) return null;

      final data = _normalizeDateFields(Map<String, dynamic>.from(raw));
      return MenuSelectionResponseModel.fromFirestore(data);
    } catch (_) {
      return null;
    }
  }

  Future<DemographicResponseModel> updateDemographicResponse(
    DemographicResponseModel response,
  ) async {
    final res = await _cloud.callBackendAction(
      'upsertDemographicResponse',
      payload: <String, dynamic>{
        'response': response.toFirestore()
          ..['responseId'] = response.responseId
          ..['createdAt'] = response.createdAt.millisecondsSinceEpoch
          ..['modifiedAt'] = response.modifiedAt?.millisecondsSinceEpoch,
      },
    );

    final raw = res['response'];
    if (raw is! Map) {
      throw Exception('Failed to save demographic response');
    }

    final data = _normalizeDateFields(Map<String, dynamic>.from(raw));
    return DemographicResponseModel.fromFirestore(data);
  }

  Future<MenuSelectionResponseModel> updateMenuSelectionResponse(
    MenuSelectionResponseModel response,
  ) async {
    final res = await _cloud.callBackendAction(
      'updateMenuSelectionResponse',
      payload: <String, dynamic>{
        'response': response.toFirestore()
          ..['responseId'] = response.responseId
          ..['createdAt'] = response.createdAt.millisecondsSinceEpoch
          ..['modifiedAt'] = response.modifiedAt?.millisecondsSinceEpoch,
      },
    );

    final raw = res['response'];
    if (raw is! Map) {
      throw Exception('Failed to save menu selection response');
    }

    final data = _normalizeDateFields(Map<String, dynamic>.from(raw));
    return MenuSelectionResponseModel.fromFirestore(data);
  }

  Future<Map<String, dynamic>> fetchAllResponses({
    required String guestId,
    required String eventId,
  }) async {
    final results = await Future.wait<dynamic>([
      fetchDemographicResponse(guestId: guestId, eventId: eventId),
      fetchMenuSelectionResponse(guestId: guestId, eventId: eventId),
    ]);

    return <String, dynamic>{
      'demographics': results[0] as DemographicResponseModel?,
      'menuSelection': results[1] as MenuSelectionResponseModel?,
    };
  }

  Future<bool> hasDemographicResponse({
    required String guestId,
    required String eventId,
  }) async {
    final res = await _cloud.callBackendAction(
      'hasDemographicResponse',
      payload: <String, dynamic>{
        'guestId': guestId,
        'eventId': eventId,
      },
    );

    return res['exists'] == true;
  }

  Future<bool> hasMenuSelectionResponse({
    required String guestId,
    required String eventId,
  }) async {
    final res = await _cloud.callBackendAction(
      'hasMenuSelectionResponse',
      payload: <String, dynamic>{
        'guestId': guestId,
        'eventId': eventId,
      },
    );

    return res['exists'] == true;
  }

  Future<List<GuestModel>> fetchGroupGuests({
    required String groupId,
    required String eventId,
  }) async {
    if (groupId.isEmpty) return <GuestModel>[];

    final res = await _cloud.callBackendAction(
      'fetchGroupGuests',
      payload: <String, dynamic>{
        'groupId': groupId,
        'eventId': eventId,
      },
    );

    final raw = res['guests'];
    if (raw is! List) return <GuestModel>[];

    return raw
        .whereType<Map>()
        .map((e) => _normalizeDateFields(Map<String, dynamic>.from(e)))
        .map((data) => GuestModel.fromFirestore(data, (data['id'] ?? '').toString()))
        .toList();
  }

  Future<Map<String, Map<String, dynamic>>> fetchGroupResponses({
    required String groupId,
    required String eventId,
  }) async {
    final guests = await fetchGroupGuests(groupId: groupId, eventId: eventId);

    if (guests.isEmpty) return <String, Map<String, dynamic>>{};

    final responseFutures = guests.map((guest) async {
      final guestId = guest.guestId ?? guest.docId;
      final responses = await fetchAllResponses(
        guestId: guestId,
        eventId: eventId,
      );
      return MapEntry(guestId, responses);
    });

    final responsesList = await Future.wait(responseFutures);
    return Map<String, Map<String, dynamic>>.fromEntries(responsesList);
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

import 'dart:async';

import 'package:get/get.dart';
import 'package:trax_guest_portal/models/invitation_status.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';

class InvitationResponseServices {
  final CloudFunctionsService _cloud = Get.find<CloudFunctionsService>();

  Future<void> submitRsvp({
    required String invitationId,
    required bool isAttending,
    String? declineReason,
  }) async {
    await _cloud.callBackendAction(
      'submitRsvp',
      payload: <String, dynamic>{
        'invitationId': invitationId,
        'isAttending': isAttending,
        if (declineReason != null && declineReason.trim().isNotEmpty)
          'declineReason': declineReason.trim(),
      },
    );
  }

  Future<void> submitCompanions({
    required String invitationId,
    required int companionsCount,
    bool? isInvitingCompanionsByEmail,
  }) async {
    await _cloud.callBackendAction(
      'submitCompanions',
      payload: <String, dynamic>{
        'invitationId': invitationId,
        'companionsCount': companionsCount,
        'isInvitingCompanionsByEmail': isInvitingCompanionsByEmail,
      },
    );
  }

  Future<Map<String, dynamic>?> getInvitation(String invitationId) async {
    final res = await _cloud.callBackendAction(
      'getInvitationById',
      payload: <String, dynamic>{'invitationId': invitationId},
    );

    final raw = res['invitation'];
    if (raw is! Map) return null;
    return _normalizeDateFields(Map<String, dynamic>.from(raw));
  }

  Future<Map<String, dynamic>?> getInvitationByEmailAndEvent({
    required String email,
    required String eventId,
  }) async {
    final res = await _cloud.callBackendAction(
      'getInvitationByEmailAndEvent',
      payload: <String, dynamic>{
        'email': email,
        'eventId': eventId,
      },
    );

    final raw = res['invitation'];
    if (raw is! Map) return null;
    return _normalizeDateFields(Map<String, dynamic>.from(raw));
  }

  Future<bool> validateInvitationToken({
    required String invitationId,
    required String token,
  }) async {
    final res = await _cloud.callBackendAction(
      'validateInvitationToken',
      payload: <String, dynamic>{
        'invitationId': invitationId,
        'token': token,
      },
    );

    return res['isValid'] == true;
  }

  Future<InvitationStatus?> checkRsvpStatus({
    required String invitationId,
  }) async {
    final res = await _cloud.callBackendAction(
      'checkRsvpStatus',
      payload: <String, dynamic>{'invitationId': invitationId},
    );

    final raw = res['invitation'];
    if (raw is! Map) return null;

    final data = _normalizeDateFields(Map<String, dynamic>.from(raw));
    return InvitationStatus.fromFirestore(invitationId, data);
  }

  Future<void> submitDemographicResponse({
    required String invitationId,
    required String eventId,
    required List<Map<String, dynamic>> answers,
  }) async {
    await _cloud.callBackendAction(
      'submitDemographicResponse',
      payload: <String, dynamic>{
        'invitationId': invitationId,
        'eventId': eventId,
        'answers': answers,
      },
    );
  }

  Future<Map<String, dynamic>?> getDemographicResponse(
    String invitationId,
  ) async {
    final res = await _cloud.callBackendAction(
      'getDemographicResponseByDocId',
      payload: <String, dynamic>{'responseId': invitationId},
    );

    final raw = res['response'];
    if (raw is! Map) return null;
    return _normalizeDateFields(Map<String, dynamic>.from(raw));
  }

  Future<void> submitMenuResponse({
    required String invitationId,
    required String eventId,
    required List<String> selectedMenuItemIds,
  }) async {
    await _cloud.callBackendAction(
      'submitMenuResponse',
      payload: <String, dynamic>{
        'invitationId': invitationId,
        'eventId': eventId,
        'selectedMenuItemIds': selectedMenuItemIds,
      },
    );
  }

  Future<Map<String, dynamic>?> getMenuResponse(String invitationId) async {
    final res = await _cloud.callBackendAction(
      'getMenuResponseByDocId',
      payload: <String, dynamic>{'responseId': invitationId},
    );

    final raw = res['response'];
    if (raw is! Map) return null;
    return _normalizeDateFields(Map<String, dynamic>.from(raw));
  }

  Future<List<Map<String, dynamic>>> getInvitationsForEvent(String eventId) async {
    final res = await _cloud.callBackendAction(
      'getInvitationsForEvent',
      payload: <String, dynamic>{'eventId': eventId},
    );

    final raw = res['invitations'];
    if (raw is! List) return <Map<String, dynamic>>[];

    return raw
        .whereType<Map>()
        .map((e) => _normalizeDateFields(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getDemographicResponsesForEvent(
    String eventId,
  ) async {
    final res = await _cloud.callBackendAction(
      'getDemographicResponsesForEvent',
      payload: <String, dynamic>{'eventId': eventId},
    );

    final raw = res['responses'];
    if (raw is! List) return <Map<String, dynamic>>[];

    return raw
        .whereType<Map>()
        .map((e) => _normalizeDateFields(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getMenuResponsesForEvent(
    String eventId,
  ) async {
    final res = await _cloud.callBackendAction(
      'getMenuResponsesForEvent',
      payload: <String, dynamic>{'eventId': eventId},
    );

    final raw = res['responses'];
    if (raw is! List) return <Map<String, dynamic>>[];

    return raw
        .whereType<Map>()
        .map((e) => _normalizeDateFields(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, int>> getRsvpStats(String eventId) async {
    final invitations = await getInvitationsForEvent(eventId);

    int total = invitations.length;
    int attending = 0;
    int declined = 0;
    int pending = 0;

    for (final data in invitations) {
      final isAttending = data['isAttending'];
      if (isAttending == true) {
        attending++;
      } else if (isAttending == false) {
        declined++;
      } else {
        pending++;
      }
    }

    return <String, int>{
      'total': total,
      'attending': attending,
      'declined': declined,
      'pending': pending,
    };
  }

  Stream<Map<String, dynamic>?> streamInvitation(
    String invitationId, {
    Duration interval = const Duration(seconds: 5),
  }) {
    return Stream<Map<String, dynamic>?>.periodic(
      interval,
      (_) => null,
    )
        .asyncMap((_) => getInvitation(invitationId));
  }

  Stream<List<Map<String, dynamic>>> streamInvitationsForEvent(
    String eventId, {
    Duration interval = const Duration(seconds: 8),
  }) {
    return Stream<List<Map<String, dynamic>>>.periodic(
      interval,
      (_) => const <Map<String, dynamic>>[],
    )
        .asyncMap((_) => getInvitationsForEvent(eventId));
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

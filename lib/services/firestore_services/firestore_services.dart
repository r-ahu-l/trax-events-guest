import 'package:get/get.dart';
import 'package:trax_guest_portal/models/event.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';

class FirestoreServices {
  final CloudFunctionsService _cloud = Get.find<CloudFunctionsService>();

  Future<Event> getEventById(String eventId) async {
    final res = await _cloud.callBackendAction(
      'getEventById',
      payload: <String, dynamic>{'eventId': eventId},
    );

    final raw = res['event'];
    if (raw is! Map) {
      throw Exception('Event not found for id: $eventId');
    }

    final data = _normalizeEventMap(Map<String, dynamic>.from(raw));
    return Event.fromFirestore(_MapDoc(data));
  }

  Future<Map<String, dynamic>?> getInvitationById(String invitationId) async {
    final res = await _cloud.callBackendAction(
      'getInvitationById',
      payload: <String, dynamic>{'invitationId': invitationId},
    );

    final raw = res['invitation'];
    if (raw is! Map) return null;
    return _normalizeDateFields(Map<String, dynamic>.from(raw));
  }

  Future<Map<String, dynamic>?> validateGuestLogin({
    required String invitationCode,
    required String batchId,
  }) async {
    final res = await _cloud.callBackendAction(
      'validateGuestLogin',
      payload: <String, dynamic>{
        'invitationCode': invitationCode.trim().toUpperCase(),
        'batchId': batchId.trim(),
      },
    );

    if (res['ok'] != true) return null;

    final rawEvent = res['event'];
    final rawGuest = res['guest'];
    final rawInvitation = res['invitation'];

    if (rawEvent is! Map || rawGuest is! Map || rawInvitation is! Map) {
      return null;
    }

    final eventData = _normalizeEventMap(Map<String, dynamic>.from(rawEvent));
    final guestData =
        _normalizeDateFields(Map<String, dynamic>.from(rawGuest));
    final invitationData =
        _normalizeDateFields(Map<String, dynamic>.from(rawInvitation));

    return <String, dynamic>{
      'event': Event.fromFirestore(_MapDoc(eventData)),
      'guest': GuestModel.fromFirestore(guestData, _asString(guestData['id'])),
      'invitationId': _asString(res['invitationId']),
      'token': _asString(res['token']),
      'invitation': invitationData,
    };
  }

  Future<String?> getGroupIdForMainGuest(String mainGuestId) async {
    final res = await _cloud.callBackendAction(
      'getGroupIdForMainGuest',
      payload: <String, dynamic>{'mainGuestId': mainGuestId},
    );

    final groupId = _asString(res['groupId']);
    return groupId.isEmpty ? null : groupId;
  }

  Future<int> getCompanionCountByGroupId(String groupId) async {
    final res = await _cloud.callBackendAction(
      'getCompanionCountByGroupId',
      payload: <String, dynamic>{'groupId': groupId},
    );

    final value = res['count'];
    if (value is num) return value.toInt();
    return int.tryParse(_asString(value)) ?? 0;
  }

  Future<Map<String, dynamic>?> getVenueById(String venueId) async {
    final res = await _cloud.callBackendAction(
      'getVenueById',
      payload: <String, dynamic>{'venueId': venueId},
    );

    final raw = res['venue'];
    if (raw is! Map) return null;
    return _normalizeDateFields(Map<String, dynamic>.from(raw));
  }

  Map<String, dynamic> _normalizeEventMap(Map<String, dynamic> map) {
    final out = _normalizeDateFields(map);
    for (final key in <String>[
      'startDateTime',
      'endDateTime',
      'rsvpDeadline',
      'createdAt',
      'updatedAt',
    ]) {
      final dt = _toDateTime(out[key]);
      if (dt != null) out[key] = dt;
    }
    return out;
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

    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true).toLocal();
    }

    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true)
          .toLocal();
    }

    if (value is String) {
      final raw = value.trim();
      if (raw.isEmpty) return null;

      final numValue = int.tryParse(raw);
      if (numValue != null) {
        return DateTime.fromMillisecondsSinceEpoch(numValue, isUtc: true)
            .toLocal();
      }

      return DateTime.tryParse(raw)?.toLocal();
    }

    if (value is Map) {
      final seconds = value['seconds'] ?? value['_seconds'];
      if (seconds is num) {
        final nanos = value['nanoseconds'] ?? value['_nanoseconds'] ?? 0;
        final millis = (seconds * 1000).toInt() +
            ((nanos is num ? nanos.toInt() : 0) ~/ 1000000);
        return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true)
            .toLocal();
      }
    }

    return null;
  }

  String _asString(dynamic value) => (value ?? '').toString().trim();
}

class _MapDoc {
  _MapDoc(this._value);
  final Map<String, dynamic> _value;
  Map<String, dynamic> data() => _value;
}

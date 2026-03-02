import 'package:get/get.dart';
import 'package:trax_guest_portal/models/user_model.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';
import 'package:uuid/uuid.dart';

class UserAndRoleFirestoreServices {
  final CloudFunctionsService _cloud = Get.find<CloudFunctionsService>();

  Future<UserModel> saveUser({required UserModel user}) async {
    final userFieldId = (user.userId != null && user.userId!.isNotEmpty)
        ? user.userId!
        : const Uuid().v4();

    final res = await _cloud.callBackendAction(
      'saveUser',
      payload: <String, dynamic>{
        'user': <String, dynamic>{
          ...user.toFirestoreCreate(),
          'userId': userFieldId,
        },
      },
    );

    final raw = res['user'];
    if (raw is! Map) {
      throw Exception('Failed to save user');
    }

    final data = _normalizeDateFields(Map<String, dynamic>.from(raw));
    return UserModel.fromFirestore(data);
  }

  Future<void> deleteUser({required String userId}) async {
    await _cloud.callBackendAction(
      'deleteUser',
      payload: <String, dynamic>{'userId': userId},
    );
  }

  Future<UserModel> updateUser({required UserModel user}) async {
    if (user.userId == null || user.userId!.isEmpty) {
      throw ArgumentError('user.userId is required to update user');
    }

    final res = await _cloud.callBackendAction(
      'updateUser',
      payload: <String, dynamic>{
        'user': <String, dynamic>{
          ...user.toFirestoreUpdate(),
          'userId': user.userId,
        },
      },
    );

    final raw = res['user'];
    if (raw is! Map) {
      throw Exception('Failed to update user: ${user.userId}');
    }

    final data = _normalizeDateFields(Map<String, dynamic>.from(raw));
    return UserModel.fromFirestore(data);
  }

  Future<UserModel?> getUserWithRole({
    required String userId,
    required String organisationId,
  }) async {
    final res = await _cloud.callBackendAction(
      'getUserWithRole',
      payload: <String, dynamic>{
        'userId': userId,
        'organisationId': organisationId,
      },
    );

    final raw = res['user'];
    if (raw is! Map) return null;

    final data = _normalizeDateFields(Map<String, dynamic>.from(raw));
    return UserModel.fromFirestore(data);
  }

  Future<List<UserModel>> getAllUsersWithRole({
    required String organisationId,
  }) async {
    final res = await _cloud.callBackendAction(
      'getAllUsersWithRole',
      payload: <String, dynamic>{'organisationId': organisationId},
    );

    final raw = res['users'];
    if (raw is! List) return <UserModel>[];

    return raw
        .whereType<Map>()
        .map((e) => _normalizeDateFields(Map<String, dynamic>.from(e)))
        .map(UserModel.fromFirestore)
        .toList();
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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:trax_guest_portal/utils/enums/user_type.dart';

/// Merged User model which now contains organisation and role information.
///
/// Fields:
/// - `userId` (optional) : logical user id stored in field (documents still use auto ids)
/// - `organisationId` (required) : organisation this user belongs to
/// - `role` (required) : UserRole enum
/// - `email` (required)
/// - timestamps and disabled flag
class UserModel {
  final String? userId;
  final String organisationId;
  final UserRole role;
  final String email;
  final DateTime? createdAt;
  final DateTime? modifiedAt;
  final bool isDisabled;

  UserModel({
    this.userId,
    required this.organisationId,
    required this.role,
    required this.email,
    this.createdAt,
    this.modifiedAt,
    this.isDisabled = false,
  });

  /// Firestore: create (new document)
  Map<String, dynamic> toFirestoreCreate() {
    return {
      'userId': userId,
      'organisationId': organisationId,
      'role': role.name,
      'email': email,
      'isDisabled': isDisabled,
      'createdAt': FieldValue.serverTimestamp(),
      'modifiedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Firestore: update (existing document)
  Map<String, dynamic> toFirestoreUpdate() {
    return {
      'userId': userId,
      'organisationId': organisationId,
      'role': role.name,
      'email': email,
      'isDisabled': isDisabled,
      // keep old createdAt, only update modifiedAt
      'modifiedAt': FieldValue.serverTimestamp(),
    };
  }

  factory UserModel.fromFirestore(Map<String, dynamic> data, [String? id]) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      if (value is DateTime) return value;
      if (value is Timestamp) return value.toDate();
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
          final millis = sec.toInt() * 1000 +
              ((nanos is num ? nanos.toInt() : 0) ~/ 1000000);
          return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true)
              .toLocal();
        }
      }
      return null;
    }

    return UserModel(
      userId: data['userId'] as String?,
      // userId: id ?? data['userId'] as String?,
      organisationId: data['organisationId'] as String,
      role: UserRole.values.firstWhere(
        (e) => e.name == (data['role'] as String? ?? ''),
        orElse: () => UserRole.user,
      ),
      email: data['email'] as String,
      createdAt: parseDate(data['createdAt']),
      modifiedAt: parseDate(data['modifiedAt']),
      isDisabled: data['isDisabled'] as bool? ?? false,
    );
  }

  UserModel copyWith({
    String? userId,
    String? organisationId,
    UserRole? role,
    String? email,
    DateTime? createdAt,
    DateTime? modifiedAt,
    bool? isDisabled,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      organisationId: organisationId ?? this.organisationId,
      role: role ?? this.role,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      isDisabled: isDisabled ?? this.isDisabled,
    );
  }
}

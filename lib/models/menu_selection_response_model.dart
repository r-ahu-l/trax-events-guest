import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing a menu selection response from Firestore
/// Used to store and retrieve guest's selected menu items
class MenuSelectionResponseModel {
  final String responseId;
  final String eventId;
  final String guestId;
  final String guestEmail;
  final String? guestName;
  final String invitationId;
  final List<String> selectedMenuItemIds;
  final String? dietPreference;
  final List<String> allergens;
  final DateTime createdAt;
  final DateTime? modifiedAt;
  final bool isCompanion;
  final int? companionIndex;

  MenuSelectionResponseModel({
    required this.responseId,
    required this.eventId,
    required this.guestId,
    required this.guestEmail,
    this.guestName,
    required this.invitationId,
    required this.selectedMenuItemIds,
    this.dietPreference,
    this.allergens = const <String>[],
    required this.createdAt,
    this.modifiedAt,
    this.isCompanion = false,
    this.companionIndex,
  });

  /// Create from Firestore document
  factory MenuSelectionResponseModel.fromFirestore(Map<String, dynamic> data) {
    DateTime parseTimestamp(dynamic timestamp) {
      if (timestamp == null) return DateTime.now();
      if (timestamp is Timestamp) return timestamp.toDate();
      if (timestamp is DateTime) return timestamp;
      return DateTime.now();
    }

    DateTime? parseOptionalTimestamp(dynamic timestamp) {
      if (timestamp == null) return null;
      if (timestamp is Timestamp) return timestamp.toDate();
      if (timestamp is DateTime) return timestamp;
      return null;
    }

    final itemIds = data['selectedMenuItemIds'] as List<dynamic>? ?? [];
    final selectedIds = itemIds.map((id) => id.toString()).toList();
    final allergenValues = _normalizeAllergens(data['allergens']);

    return MenuSelectionResponseModel(
      responseId: data['responseId'] as String? ?? '',
      eventId: data['eventId'] as String? ?? '',
      guestId: data['guestId'] as String? ?? '',
      guestEmail: data['guestEmail'] as String? ?? '',
      guestName: data['guestName'] as String?,
      invitationId: data['invitationId'] as String? ?? '',
      selectedMenuItemIds: selectedIds,
      dietPreference: data['dietPreference'] as String?,
      allergens: allergenValues,
      createdAt: parseTimestamp(data['createdAt']),
      modifiedAt: parseOptionalTimestamp(data['modifiedAt']),
      isCompanion: data['isCompanion'] as bool? ?? false,
      companionIndex: data['companionIndex'] as int?,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'eventId': eventId,
      'guestId': guestId,
      'guestEmail': guestEmail,
      if (guestName != null) 'guestName': guestName,
      'invitationId': invitationId,
      'selectedMenuItemIds': selectedMenuItemIds,
      if (dietPreference != null) 'dietPreference': dietPreference,
      'allergens': allergens,
      'createdAt': Timestamp.fromDate(createdAt),
      if (modifiedAt != null) 'modifiedAt': Timestamp.fromDate(modifiedAt!),
      'isCompanion': isCompanion,
      if (companionIndex != null) 'companionIndex': companionIndex,
    };
  }

  /// Create a copy with updated fields
  MenuSelectionResponseModel copyWith({
    String? responseId,
    String? eventId,
    String? guestId,
    String? guestEmail,
    String? guestName,
    String? invitationId,
    List<String>? selectedMenuItemIds,
    String? dietPreference,
    List<String>? allergens,
    DateTime? createdAt,
    DateTime? modifiedAt,
    bool? isCompanion,
    int? companionIndex,
  }) {
    return MenuSelectionResponseModel(
      responseId: responseId ?? this.responseId,
      eventId: eventId ?? this.eventId,
      guestId: guestId ?? this.guestId,
      guestEmail: guestEmail ?? this.guestEmail,
      guestName: guestName ?? this.guestName,
      invitationId: invitationId ?? this.invitationId,
      selectedMenuItemIds: selectedMenuItemIds ?? this.selectedMenuItemIds,
      dietPreference: dietPreference ?? this.dietPreference,
      allergens: allergens ?? this.allergens,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      isCompanion: isCompanion ?? this.isCompanion,
      companionIndex: companionIndex ?? this.companionIndex,
    );
  }

  /// Get count of selected items
  int get selectedCount => selectedMenuItemIds.length;

  /// Check if any items are selected
  bool get hasSelections => selectedMenuItemIds.isNotEmpty;

  @override
  String toString() {
    return 'MenuSelectionResponseModel('
        'responseId: $responseId, '
        'eventId: $eventId, '
        'guestId: $guestId, '
        'guestEmail: $guestEmail, '
        'guestName: $guestName, '
        'invitationId: $invitationId, '
        'selectedMenuItemIds: ${selectedMenuItemIds.length} items, '
        'dietPreference: $dietPreference, '
        'allergens: $allergens, '
        'createdAt: $createdAt, '
        'modifiedAt: $modifiedAt, '
        'isCompanion: $isCompanion, '
        'companionIndex: $companionIndex'
        ')';
  }

  static List<String> _normalizeAllergens(dynamic raw) {
    final values = <String>[];

    void addValue(dynamic value) {
      final normalized = normalizeAllergenKey(value?.toString());
      if (normalized != null && !values.contains(normalized)) {
        values.add(normalized);
      }
    }

    if (raw is List) {
      for (final item in raw) {
        addValue(item);
      }
    } else if (raw is String) {
      for (final item in raw.split(',')) {
        addValue(item);
      }
    } else if (raw is Map) {
      raw.forEach((key, value) {
        if (value == true) addValue(key);
      });
    }

    return values;
  }

  static String? normalizeAllergenKey(String? raw) {
    final value = (raw ?? '').trim().toLowerCase();
    if (value.isEmpty) return null;

    final compact =
        value.replaceAll(RegExp(r'[\s-]+'), '_').replaceAll('__', '_');

    switch (compact) {
      case 'egg':
        return 'eggs';
      case 'peanut':
        return 'peanuts';
      case 'treenut':
      case 'tree_nut':
      case 'tree_nuts':
        return 'tree_nuts';
      default:
        return compact;
    }
  }
}

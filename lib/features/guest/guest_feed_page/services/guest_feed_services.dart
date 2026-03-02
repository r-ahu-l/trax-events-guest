import 'dart:async';

import 'package:get/get.dart';
import 'package:trax_guest_portal/models/message.dart';
import 'package:trax_guest_portal/services/cloud_functions_services.dart';
import 'package:uuid/uuid.dart';

class GuestFeedServices {
  final CloudFunctionsService _cloud = Get.find<CloudFunctionsService>();
  final Uuid _uuid = const Uuid();

  Future<Message> createMessage({
    required String eventId,
    required Message message,
  }) async {
    final messageId = _uuid.v4();
    final messageWithId = message.copyWith(messageId: messageId);

    final res = await _cloud.callBackendAction(
      'createMessage',
      payload: <String, dynamic>{
        'eventId': eventId,
        'message': <String, dynamic>{
          'messageId': messageWithId.messageId,
          'userId': messageWithId.userId,
          'userName': messageWithId.userName,
          'userPhoto': messageWithId.userPhoto,
          'text': messageWithId.text,
          'attachments':
              messageWithId.attachments.map((e) => e.toJson()).toList(),
          'isDisabled': messageWithId.isDisabled,
          'isHost': messageWithId.isHost,
        },
      },
    );

    final raw = res['message'];
    if (raw is! Map) return messageWithId;
    return _messageFromMap(Map<String, dynamic>.from(raw));
  }

  Stream<List<Message>> getMessagesStream({
    required String eventId,
    int limit = 20,
    Duration pollInterval = const Duration(seconds: 3),
  }) {
    return Stream<List<Message>>.periodic(
      pollInterval,
      (_) => const <Message>[],
    )
        .startWith(const <Message>[])
        .asyncMap((_) async {
      final res = await _cloud.callBackendAction(
        'getMessages',
        payload: <String, dynamic>{
          'eventId': eventId,
          'limit': limit,
        },
      );

      final raw = res['messages'];
      if (raw is! List) return <Message>[];

      return raw
          .whereType<Map>()
          .map((e) => _messageFromMap(Map<String, dynamic>.from(e)))
          .toList();
    });
  }

  Future<List<Message>> loadOlderMessages({
    required String eventId,
    required DateTime cursor,
    int limit = 20,
  }) async {
    final res = await _cloud.callBackendAction(
      'getMessages',
      payload: <String, dynamic>{
        'eventId': eventId,
        'limit': limit,
        'cursorMillis': cursor.millisecondsSinceEpoch,
      },
    );

    final raw = res['messages'];
    if (raw is! List) return <Message>[];

    return raw
        .whereType<Map>()
        .map((e) => _messageFromMap(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> updateMessage({
    required String eventId,
    required Message message,
  }) async {
    if (message.messageId == null || message.messageId!.isEmpty) {
      throw Exception('Cannot update message without messageId');
    }

    await _cloud.callBackendAction(
      'updateMessage',
      payload: <String, dynamic>{
        'eventId': eventId,
        'messageId': message.messageId,
        'text': message.text,
        'attachments': message.attachments.map((e) => e.toJson()).toList(),
      },
    );
  }

  Future<void> softDeleteMessage({
    required String eventId,
    required String messageId,
  }) async {
    await _cloud.callBackendAction(
      'softDeleteMessage',
      payload: <String, dynamic>{
        'eventId': eventId,
        'messageId': messageId,
      },
    );
  }

  Future<Message> getMessageById({
    required String eventId,
    required String messageId,
  }) async {
    final res = await _cloud.callBackendAction(
      'getMessageById',
      payload: <String, dynamic>{
        'eventId': eventId,
        'messageId': messageId,
      },
    );

    final raw = res['message'];
    if (raw is! Map) {
      throw Exception('Message not found: $messageId');
    }

    return _messageFromMap(Map<String, dynamic>.from(raw));
  }

  Message _messageFromMap(Map<String, dynamic> data) {
    DateTime? parseTimestamp(dynamic value) {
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
          final millis = sec.toInt() * 1000 +
              ((nanos is num ? nanos.toInt() : 0) ~/ 1000000);
          return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true)
              .toLocal();
        }
      }
      return null;
    }

    final attachmentsRaw = (data['attachments'] as List?) ?? const [];
    final attachments = attachmentsRaw
        .whereType<Map>()
        .map((e) => MessageAttachment.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return Message(
      messageId: (data['messageId'] ?? data['id'])?.toString(),
      userId: (data['userId'] ?? '').toString(),
      userName: (data['userName'] ?? '').toString(),
      userPhoto: data['userPhoto']?.toString(),
      text: (data['text'] ?? '').toString(),
      createdAt: parseTimestamp(data['createdAt']),
      modifiedAt: parseTimestamp(data['modifiedAt']),
      attachments: attachments,
      isDisabled: data['isDisabled'] == true,
      isHost: data['isHost'] == true,
    );
  }
}

extension _StreamStartWith<T> on Stream<T> {
  Stream<T> startWith(T value) async* {
    yield value;
    yield* this;
  }
}

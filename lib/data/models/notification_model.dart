import 'package:hisabwalla/domain/entities/notification_entity.dart';

/// Single notification item returned by the API.
class NotificationItemModel {
  const NotificationItemModel({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.sentAt,
    this.data,
  });

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    return NotificationItemModel(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      isRead: json['is_read'] as bool? ?? false,
      sentAt: DateTime.tryParse(json['sent_at'] as String? ?? '') ?? DateTime.now(),
      data: json['data'] as Map<String, dynamic>?,
    );
  }

  final int id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime sentAt;
  final Map<String, dynamic>? data;

  NotificationEntity toEntity() => NotificationEntity(
        id: id,
        title: title,
        body: body,
        isRead: isRead,
        sentAt: sentAt,
        data: data,
      );
}

/// API response wrapping the notification list.
class NotificationListModel {
  const NotificationListModel({
    required this.items,
    required this.unreadCount,
  });

  factory NotificationListModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const <dynamic>[];
    return NotificationListModel(
      items: rawItems
          .cast<Map<String, dynamic>>()
          .map(NotificationItemModel.fromJson)
          .toList(growable: false),
      unreadCount: json['unread_count'] as int? ?? 0,
    );
  }

  final List<NotificationItemModel> items;
  final int unreadCount;
}

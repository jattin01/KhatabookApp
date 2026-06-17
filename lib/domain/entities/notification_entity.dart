/// A single push notification stored in the user's inbox.
class NotificationEntity {
  const NotificationEntity({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.sentAt,
    this.data,
  });

  final int id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime sentAt;
  final Map<String, dynamic>? data;
}

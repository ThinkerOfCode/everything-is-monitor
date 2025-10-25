enum NotificationType {
  info,
  success,
  warning,
  error,
}

class NotificationEvent {
  final int id;
  final String title;
  final String body;
  final String? payload;
  final DateTime timestamp;
  final NotificationType type;
  final bool isRead;

  NotificationEvent({
    required this.id,
    required this.title,
    required this.body,
    this.payload,
    required this.timestamp,
    required this.type,
    this.isRead = false,
  });

  NotificationEvent copyWith({
    int? id,
    String? title,
    String? body,
    String? payload,
    DateTime? timestamp,
    NotificationType? type,
    bool? isRead,
  }) {
    return NotificationEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      payload: payload ?? this.payload,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
    );
  }
}

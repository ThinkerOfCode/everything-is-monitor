import 'monitor_event.dart';

class AlertRule {
  final String id;
  final String title;
  final String description;
  final EventType eventType;
  final String? deviceId;
  final bool isEnabled;
  final DateTime createdAt;

  AlertRule({
    required this.id,
    required this.title,
    required this.description,
    required this.eventType,
    this.deviceId,
    this.isEnabled = true,
    required this.createdAt,
  });

  AlertRule copyWith({
    String? id,
    String? title,
    String? description,
    EventType? eventType,
    String? deviceId,
    bool? isEnabled,
    DateTime? createdAt,
  }) {
    return AlertRule(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      eventType: eventType ?? this.eventType,
      deviceId: deviceId ?? this.deviceId,
      isEnabled: isEnabled ?? this.isEnabled,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
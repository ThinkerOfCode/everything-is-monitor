class MonitorEvent {
  final String id;
  final String deviceId;
  final EventType eventType;
  final String description;
  final DateTime timestamp;
  final String? imagePath;
  final String? videoPath;
  final bool isRead;

  MonitorEvent({
    required this.id,
    required this.deviceId,
    required this.eventType,
    required this.description,
    required this.timestamp,
    this.imagePath,
    this.videoPath,
    this.isRead = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'deviceId': deviceId,
      'eventType': eventType.toString(),
      'description': description,
      'timestamp': timestamp.toIso8601String(),
      'imagePath': imagePath,
      'videoPath': videoPath,
      'isRead': isRead,
    };
  }

  factory MonitorEvent.fromJson(Map<String, dynamic> json) {
    return MonitorEvent(
      id: json['id'],
      deviceId: json['deviceId'],
      eventType: EventType.values.firstWhere(
        (e) => e.toString() == json['eventType'],
        orElse: () => EventType.motion,
      ),
      description: json['description'],
      timestamp: DateTime.parse(json['timestamp']),
      imagePath: json['imagePath'],
      videoPath: json['videoPath'],
      isRead: json['isRead'] ?? false,
    );
  }

  MonitorEvent copyWith({
    String? id,
    String? deviceId,
    EventType? eventType,
    String? description,
    DateTime? timestamp,
    String? imagePath,
    String? videoPath,
    bool? isRead,
  }) {
    return MonitorEvent(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      eventType: eventType ?? this.eventType,
      description: description ?? this.description,
      timestamp: timestamp ?? this.timestamp,
      imagePath: imagePath ?? this.imagePath,
      videoPath: videoPath ?? this.videoPath,
      isRead: isRead ?? this.isRead,
    );
  }
}

enum EventType {
  motion,
  sound,
  connection,
  disconnection,
  error,
  recording,
  deviceStatusChange,
}

// 为了保持向后兼容，添加MonitorEventType别名
typedef MonitorEventType = EventType;
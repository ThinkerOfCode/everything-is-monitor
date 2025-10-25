class MonitorStream {
  final String id;
  final String deviceId;
  final String name;
  final String description;
  final String streamUrl;
  final StreamType streamType;
  final bool isRecording;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? thumbnailPath;

  MonitorStream({
    required this.id,
    required this.deviceId,
    required this.name,
    this.description = '',
    required this.streamUrl,
    required this.streamType,
    this.isRecording = false,
    this.isActive = true,
    required this.createdAt,
    DateTime? updatedAt,
    this.thumbnailPath,
  }) : updatedAt = updatedAt ?? createdAt;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'deviceId': deviceId,
      'name': name,
      'description': description,
      'streamUrl': streamUrl,
      'streamType': streamType.toString(),
      'isRecording': isRecording,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'thumbnailPath': thumbnailPath,
    };
  }

  factory MonitorStream.fromJson(Map<String, dynamic> json) {
    return MonitorStream(
      id: json['id'],
      deviceId: json['deviceId'],
      name: json['name'] ?? '未命名流',
      description: json['description'] ?? '',
      streamUrl: json['streamUrl'],
      streamType: StreamType.values.firstWhere(
        (e) => e.toString() == json['streamType'],
        orElse: () => StreamType.hls,
      ),
      isRecording: json['isRecording'] ?? false,
      isActive: json['isActive'] ?? true,
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: json['updatedAt'] != null 
          ? DateTime.parse(json['updatedAt'])
          : DateTime.parse(json['createdAt']),
      thumbnailPath: json['thumbnailPath'],
    );
  }

  MonitorStream copyWith({
    String? id,
    String? deviceId,
    String? name,
    String? description,
    String? streamUrl,
    StreamType? streamType,
    bool? isRecording,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? thumbnailPath,
  }) {
    return MonitorStream(
      id: id ?? this.id,
      deviceId: deviceId ?? this.deviceId,
      name: name ?? this.name,
      description: description ?? this.description,
      streamUrl: streamUrl ?? this.streamUrl,
      streamType: streamType ?? this.streamType,
      isRecording: isRecording ?? this.isRecording,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
    );
  }
}

enum StreamType {
  hls,
  webrtc,
  rtmp,
  websocket,
}
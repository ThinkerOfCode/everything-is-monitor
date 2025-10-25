enum VideoQuality {
  low,
  medium,
  high,
  ultra,
}

class AppConfig {
  final String serverUrl;
  final int serverPort;
  final String username;
  final String password;
  final bool enableNotifications;
  final bool enableRecording;
  final int recordingQuality;
  final VideoQuality videoQuality;
  final int maxRecordingDuration;
  final bool enableMotionDetection;
  final double motionSensitivity;
  final int maxStorageSize; // in MB
  final String storagePath;

  AppConfig({
    required this.serverUrl,
    this.serverPort = 8080,
    required this.username,
    required this.password,
    this.enableNotifications = true,
    this.enableRecording = false,
    this.recordingQuality = 2, // 0: low, 1: medium, 2: high
    this.videoQuality = VideoQuality.high,
    this.maxRecordingDuration = 60, // in minutes
    this.enableMotionDetection = true,
    this.motionSensitivity = 0.5,
    this.maxStorageSize = 1024, // 1GB in MB
    this.storagePath = '/storage/emulated/0/Monitor',
  });

  Map<String, dynamic> toJson() {
    return {
      'serverUrl': serverUrl,
      'serverPort': serverPort,
      'username': username,
      'password': password,
      'enableNotifications': enableNotifications,
      'enableRecording': enableRecording,
      'recordingQuality': recordingQuality,
      'videoQuality': videoQuality.index,
      'maxRecordingDuration': maxRecordingDuration,
      'enableMotionDetection': enableMotionDetection,
      'motionSensitivity': motionSensitivity,
      'maxStorageSize': maxStorageSize,
      'storagePath': storagePath,
    };
  }

  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      serverUrl: json['serverUrl'] ?? '',
      serverPort: json['serverPort'] ?? 8080,
      username: json['username'] ?? '',
      password: json['password'] ?? '',
      enableNotifications: json['enableNotifications'] ?? true,
      enableRecording: json['enableRecording'] ?? false,
      recordingQuality: json['recordingQuality'] ?? 2,
      videoQuality: VideoQuality.values[json['videoQuality'] ?? 2],
      maxRecordingDuration: json['maxRecordingDuration'] ?? 60,
      enableMotionDetection: json['enableMotionDetection'] ?? true,
      motionSensitivity: (json['motionSensitivity'] ?? 0.5).toDouble(),
      maxStorageSize: json['maxStorageSize'] ?? 1024,
      storagePath: json['storagePath'] ?? '/storage/emulated/0/Monitor',
    );
  }

  AppConfig copyWith({
    String? serverUrl,
    int? serverPort,
    String? username,
    String? password,
    bool? enableNotifications,
    bool? enableRecording,
    int? recordingQuality,
    VideoQuality? videoQuality,
    int? maxRecordingDuration,
    bool? enableMotionDetection,
    double? motionSensitivity,
    int? maxStorageSize,
    String? storagePath,
  }) {
    return AppConfig(
      serverUrl: serverUrl ?? this.serverUrl,
      serverPort: serverPort ?? this.serverPort,
      username: username ?? this.username,
      password: password ?? this.password,
      enableNotifications: enableNotifications ?? this.enableNotifications,
      enableRecording: enableRecording ?? this.enableRecording,
      recordingQuality: recordingQuality ?? this.recordingQuality,
      videoQuality: videoQuality ?? this.videoQuality,
      maxRecordingDuration: maxRecordingDuration ?? this.maxRecordingDuration,
      enableMotionDetection: enableMotionDetection ?? this.enableMotionDetection,
      motionSensitivity: motionSensitivity ?? this.motionSensitivity,
      maxStorageSize: maxStorageSize ?? this.maxStorageSize,
      storagePath: storagePath ?? this.storagePath,
    );
  }
}
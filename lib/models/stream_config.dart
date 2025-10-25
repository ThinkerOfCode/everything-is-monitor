class StreamConfig {
  String quality = 'high';
  int fps = 30;
  int bitrate = 2000;
  String resolution = '1920x1080';
  bool audioEnabled = true;
  bool motionDetection = false;
  int recordingDuration = 60; // 分钟

  StreamConfig({
    this.quality = 'high',
    this.fps = 30,
    this.bitrate = 2000,
    this.resolution = '1920x1080',
    this.audioEnabled = true,
    this.motionDetection = false,
    this.recordingDuration = 60,
  });

  Map<String, dynamic> toJson() {
    return {
      'quality': quality,
      'fps': fps,
      'bitrate': bitrate,
      'resolution': resolution,
      'audioEnabled': audioEnabled,
      'motionDetection': motionDetection,
      'recordingDuration': recordingDuration,
    };
  }

  factory StreamConfig.fromJson(Map<String, dynamic> json) {
    return StreamConfig(
      quality: json['quality'] ?? 'high',
      fps: json['fps'] ?? 30,
      bitrate: json['bitrate'] ?? 2000,
      resolution: json['resolution'] ?? '1920x1080',
      audioEnabled: json['audioEnabled'] ?? true,
      motionDetection: json['motionDetection'] ?? false,
      recordingDuration: json['recordingDuration'] ?? 60,
    );
  }

  StreamConfig copyWith({
    String? quality,
    int? fps,
    int? bitrate,
    String? resolution,
    bool? audioEnabled,
    bool? motionDetection,
    int? recordingDuration,
  }) {
    return StreamConfig(
      quality: quality ?? this.quality,
      fps: fps ?? this.fps,
      bitrate: bitrate ?? this.bitrate,
      resolution: resolution ?? this.resolution,
      audioEnabled: audioEnabled ?? this.audioEnabled,
      motionDetection: motionDetection ?? this.motionDetection,
      recordingDuration: recordingDuration ?? this.recordingDuration,
    );
  }
}
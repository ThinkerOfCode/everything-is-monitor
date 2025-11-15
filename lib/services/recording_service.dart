import 'dart:io';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class RecordingService {
  RecordingService._internal();
  static final RecordingService instance = RecordingService._internal();

  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  final ValueNotifier<bool> recording = ValueNotifier<bool>(false);
  bool _initialized = false;
  String? _targetPath;
  DeviceOrientation? _lockedOrientation;

  CameraController? get controller => _controller;
  bool get isInitialized =>
      _initialized && (_controller?.value.isInitialized ?? false);

  Future<void> ensureInitialized(List<CameraDescription> cameras) async {
    if (_initialized &&
        _controller != null &&
        _controller!.value.isInitialized) {
      return;
    }
    _cameras = cameras;
    if (_cameras.isEmpty) {
      throw Exception('no camera');
    }
    final statuses = await [
      Permission.camera,
      Permission.microphone,
      Permission.storage,
    ].request();
    if (!(statuses[Permission.camera]!.isGranted &&
        statuses[Permission.microphone]!.isGranted)) {
      throw Exception('permissions not granted');
    }
    _controller = CameraController(
      _cameras[0],
      ResolutionPreset.high,
      enableAudio: true,
    );
    await _controller!.initialize();
    _initialized = true;
  }

  Future<void> startRecording() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception('controller not initialized');
    }
    if (_controller!.value.isRecordingVideo) {
      return;
    }
    final appDir = await getApplicationDocumentsDirectory();
    final videoDirPath = '${appDir.path}/Videos';
    await Directory(videoDirPath).create(recursive: true);
    final currentTime = DateTime.now().millisecondsSinceEpoch.toString();
    final filePath = '$videoDirPath/video_$currentTime.mp4';
    _targetPath = filePath;
    await _controller!.startVideoRecording();
    recording.value = true;
  }

  Future<String?> stopRecording() async {
    if (_controller == null || !_controller!.value.isRecordingVideo) {
      return null;
    }
    final xfile = await _controller!.stopVideoRecording();
    String? savedPath;
    if (_targetPath != null) {
      final recordedFile = File(xfile.path);
      final targetFile = File(_targetPath!);
      if (await recordedFile.exists()) {
        await recordedFile.copy(targetFile.path);
        await recordedFile.delete();
        savedPath = _targetPath;
      } else {
        savedPath = xfile.path;
      }
    } else {
      savedPath = xfile.path;
    }
    recording.value = false;
    _targetPath = null;
    return savedPath;
  }

  Future<void> setOrientation(DeviceOrientation? orientation) async {
    if (_controller == null) return;
    if (orientation == null) {
      await _controller!.unlockCaptureOrientation();
      _lockedOrientation = null;
    } else {
      await _controller!.lockCaptureOrientation(orientation);
      _lockedOrientation = orientation;
    }
  }

  Future<void> dispose() async {
    try {
      if (_controller != null) {
        await _controller!.dispose();
      }
    } finally {
      _controller = null;
      _initialized = false;
      recording.value = false;
      _targetPath = null;
      _lockedOrientation = null;
    }
  }
}

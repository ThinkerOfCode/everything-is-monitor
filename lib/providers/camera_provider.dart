import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/video_service.dart';

class CameraProvider with ChangeNotifier {
  List<CameraDescription> _cameras = [];
  CameraController? _cameraController;
  bool _isInitialized = false;
  bool _isRecording = false;
  String? _recordedVideoPath;
  final VideoService _videoService = VideoService();
  bool _isChunkedRecording = false;
  List<String> _chunkPaths = [];

  List<CameraDescription> get cameras => _cameras;
  CameraController? get cameraController => _cameraController;
  bool get isInitialized => _isInitialized;
  bool get isRecording => _isRecording;
  String? get recordedVideoPath => _recordedVideoPath;
  bool get isChunkedRecording => _isChunkedRecording;
  List<String> get chunkPaths => _chunkPaths;

  Future<void> initializeCameras() async {
    try {
      // 请求相机和麦克风权限
      await _requestPermissions();

      // 获取可用相机列表
      _cameras = await availableCameras();

      if (_cameras.isNotEmpty) {
        // 默认使用后置相机，如果没有则使用第一个相机
        final camera = _cameras.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
          orElse: () => _cameras.first,
        );

        // 初始化相机控制器
        _cameraController = CameraController(
          camera,
          ResolutionPreset.high,
          enableAudio: true,
        );

        await _cameraController!.initialize();
        _isInitialized = true;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('相机初始化失败: $e');
    }
  }

  Future<void> _requestPermissions() async {
    // 请求相机权限
    final cameraStatus = await Permission.camera.request();
    if (!cameraStatus.isGranted) {
      throw Exception('相机权限被拒绝');
    }

    // 请求麦克风权限
    final microphoneStatus = await Permission.microphone.request();
    if (!microphoneStatus.isGranted) {
      throw Exception('麦克风权限被拒绝');
    }

    // 请求存储权限（Android）
    if (defaultTargetPlatform == TargetPlatform.android) {
      final storageStatus = await Permission.storage.request();
      if (!storageStatus.isGranted) {
        throw Exception('存储权限被拒绝');
      }
    }
  }

  Future<void> startRecording() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    try {
      await _cameraController!.startVideoRecording();
      _isRecording = true;
      notifyListeners();
    } catch (e) {
      debugPrint('开始录制失败: $e');
    }
  }

  Future<void> stopRecording() async {
    if (_cameraController == null ||
        !_cameraController!.value.isRecordingVideo) {
      return;
    }

    try {
      final video = await _cameraController!.stopVideoRecording();
      _recordedVideoPath = video.path;
      _isRecording = false;
      notifyListeners();
    } catch (e) {
      debugPrint('停止录制失败: $e');
    }
  }

  // 开始分片录制
  Future<void> startChunkedRecording({String? sessionPrefix}) async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    try {
      // 如果正在普通录制，先停止
      if (_isRecording) {
        await stopRecording();
      }

      // 开始分片录制
      await _videoService.startChunkedRecording(
        _cameraController!,
        sessionPrefix: sessionPrefix,
      );
      
      _isChunkedRecording = true;
      _chunkPaths = _videoService.currentChunkPaths;
      notifyListeners();
    } catch (e) {
      debugPrint('开始分片录制失败: $e');
    }
  }

  // 停止分片录制
  Future<void> stopChunkedRecording() async {
    if (!_isChunkedRecording) {
      return;
    }

    try {
      _chunkPaths = await _videoService.stopChunkedRecording();
      _isChunkedRecording = false;
      notifyListeners();
    } catch (e) {
      debugPrint('停止分片录制失败: $e');
    }
  }

  Future<void> switchCamera() async {
    if (_cameras.length < 2 || _cameraController == null) {
      return;
    }

    try {
      final newCamera = _cameras.firstWhere(
        (camera) =>
            camera.lensDirection !=
            _cameraController!.description.lensDirection,
      );

      await _cameraController!.dispose();

      _cameraController = CameraController(
        newCamera,
        ResolutionPreset.high,
        enableAudio: true,
      );

      await _cameraController!.initialize();
      notifyListeners();
    } catch (e) {
      debugPrint('切换相机失败: $e');
    }
  }

  @override
  void dispose() {
    // 停止所有录制
    if (_isRecording) {
      stopRecording();
    }
    
    if (_isChunkedRecording) {
      stopChunkedRecording();
    }
    
    _cameraController?.dispose();
    super.dispose();
  }
}

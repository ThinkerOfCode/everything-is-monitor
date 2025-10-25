import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class CameraService {
  static final CameraService _instance = CameraService._internal();
  factory CameraService() => _instance;
  CameraService._internal();

  static List<CameraDescription> _cameras = [];
  CameraController? _controller;
  bool _isInitialized = false;
  bool _isRecording = false;
  StreamController<Uint8List>? _imageStreamController;

  List<CameraDescription> get cameras => _cameras;
  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;
  bool get isRecording => _isRecording;
  Stream<Uint8List>? get imageStream => _imageStreamController?.stream;

  static CameraService get instance => _instance;

  static Future<void> initialize() async {
    await initializeCameras();
  }

  static Future<void> initializeCameras() async {
    try {
      _cameras = await availableCameras();
    } catch (e) {
      debugPrint('Error initializing cameras: $e');
    }
  }

  Future<void> initializeCamera(CameraDescription camera) async {
    if (_controller != null) {
      await dispose();
    }

    _controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
      _isInitialized = true;
      
      // 初始化图像流控制器
      _imageStreamController = StreamController<Uint8List>.broadcast();
      
      // 开始图像流
      await _controller!.startImageStream(_processCameraImage);
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      _isInitialized = false;
    }
  }

  Future<void> startRecording() async {
    if (!_isInitialized || _controller == null || _isRecording) return;

    try {
      await _controller!.startVideoRecording();
      _isRecording = true;
    } catch (e) {
      debugPrint('Error starting recording: $e');
    }
  }

  Future<String?> stopRecording() async {
    if (!_isRecording || _controller == null) return null;

    try {
      final videoFile = await _controller!.stopVideoRecording();
      _isRecording = false;
      return videoFile.path;
    } catch (e) {
      debugPrint('Error stopping recording: $e');
      _isRecording = false;
      return null;
    }
  }

  Future<void> dispose() async {
    // 停止图像流
    if (_controller != null && _isInitialized) {
      try {
        await _controller!.stopImageStream();
      } catch (e) {
        debugPrint('Error stopping image stream: $e');
      }
    }
    
    // 关闭图像流控制器
    if (_imageStreamController != null) {
      await _imageStreamController!.close();
      _imageStreamController = null;
    }
    
    // 释放摄像头控制器
    if (_controller != null && _controller!.value.isInitialized) {
      await _controller!.dispose();
      _controller = null;
      _isInitialized = false;
      _isRecording = false;
    }
  }

  Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  Future<bool> requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  Future<bool> checkCameraPermission() async {
    final status = await Permission.camera.status;
    return status.isGranted;
  }

  Future<bool> checkMicrophonePermission() async {
    final status = await Permission.microphone.status;
    return status.isGranted;
  }

  // 处理摄像头图像
  void _processCameraImage(CameraImage cameraImage) {
    try {
      // 将CameraImage转换为JPEG格式的字节数组
      _convertCameraImageToJpeg(cameraImage).then((imageBytes) {
        // 将图像数据添加到流中
        if (_imageStreamController != null && !_imageStreamController!.isClosed) {
          _imageStreamController!.add(imageBytes);
        }
      }).catchError((error) {
        debugPrint('Error converting camera image: $error');
      });
    } catch (e) {
      debugPrint('Error processing camera image: $e');
    }
  }

  // 将CameraImage转换为JPEG格式的字节数组
  Future<Uint8List> _convertCameraImageToJpeg(CameraImage cameraImage) async {
    // 这里需要实现图像转换逻辑
    // 由于Flutter的camera包不直接支持将CameraImage转换为JPEG，
    // 我们可以使用一个简化的方法，或者使用第三方库
    
    // 这是一个简化的实现，实际应用中可能需要更复杂的图像处理
    // 例如使用image包进行图像转换
    
    // 注意：这是一个示例实现，可能需要根据实际需求调整
    final imagePlane = cameraImage.planes[0];
    return Uint8List.fromList(imagePlane.bytes);
  }

  // 切换前后摄像头
  Future<void> switchCamera() async {
    if (_cameras.length < 2 || !_isInitialized || _controller == null) return;
    
    final currentCameraIndex = _cameras.indexOf(_controller!.description);
    final nextCameraIndex = (currentCameraIndex + 1) % _cameras.length;
    
    await initializeCamera(_cameras[nextCameraIndex]);
  }

  // 设置闪光灯模式
  Future<void> setFlashMode(FlashMode flashMode) async {
    if (!_isInitialized || _controller == null) return;
    
    try {
      await _controller!.setFlashMode(flashMode);
    } catch (e) {
      debugPrint('Error setting flash mode: $e');
    }
  }

  // 获取当前闪光灯模式
  Future<FlashMode?> getFlashMode() async {
    if (!_isInitialized || _controller == null) return null;
    
    try {
      return _controller!.value.flashMode;
    } catch (e) {
      debugPrint('Error getting flash mode: $e');
      return null;
    }
  }

  // 设置焦点
  Future<void> setFocusPoint(Offset point) async {
    if (!_isInitialized || _controller == null) return;
    
    try {
      await _controller!.setFocusPoint(point);
    } catch (e) {
      debugPrint('Error setting focus point: $e');
    }
  }

  // 设置曝光点
  Future<void> setExposurePoint(Offset point) async {
    if (!_isInitialized || _controller == null) return;
    
    try {
      await _controller!.setExposurePoint(point);
    } catch (e) {
      debugPrint('Error setting exposure point: $e');
    }
  }

  // 设置缩放级别
  Future<void> setZoomLevel(double zoom) async {
    if (!_isInitialized || _controller == null) return;
    
    try {
      final maxZoom = await _controller!.getMaxZoomLevel();
      final minZoom = await _controller!.getMinZoomLevel();
      
      final clampedZoom = zoom.clamp(minZoom, maxZoom);
      await _controller!.setZoomLevel(clampedZoom);
    } catch (e) {
      debugPrint('Error setting zoom level: $e');
    }
  }
}
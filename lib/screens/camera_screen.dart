import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../services/recording_service.dart';

class CameraScreen extends StatefulWidget {
  final List<CameraDescription> cameras;

  const CameraScreen({super.key, required this.cameras});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  bool isCameraInitialized = false;
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  DeviceOrientation _currentOrientation = DeviceOrientation.portraitUp;

  @override
  void initState() {
    super.initState();
    _initializeViaService();
    _setupDeviceOrientation();
  }

  void _setupDeviceOrientation() {
    // 监听加速度传感器，自动检测设备方向
    _accelerometerSubscription = accelerometerEvents.listen((event) {
      DeviceOrientation newOrientation = _detectOrientation(event);
      if (newOrientation != _currentOrientation) {
        setState(() {
          _currentOrientation = newOrientation;
        });
        // 自动设置相机方向
        RecordingService.instance.setOrientation(newOrientation);
      }
    });
  }

  DeviceOrientation _detectOrientation(AccelerometerEvent event) {
    final double x = event.x;
    final double y = event.y;

    // 根据加速度值检测设备方向
    if (y.abs() > x.abs()) {
      if (y > 0) {
        return DeviceOrientation.portraitUp;
      } else {
        return DeviceOrientation.portraitDown;
      }
    } else {
      if (x > 0) {
        return DeviceOrientation.landscapeRight;
      } else {
        return DeviceOrientation.landscapeLeft;
      }
    }
  }

  Future<void> _initializeViaService() async {
    try {
      await RecordingService.instance.ensureInitialized(widget.cameras);
      setState(() {
        isCameraInitialized = true;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('相机初始化失败: $e')),
      );
    }
  }

  Future<void> _startRecording() async {
    try {
      await RecordingService.instance.startRecording();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('开始录制...')),
      );
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('开始录制失败: $e')),
      );
    }
  }

  Future<void> _stopRecording() async {
    try {
      final savedPath = await RecordingService.instance.stopRecording();
      if (savedPath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('视频已保存到: $savedPath')),
        );
      }
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('停止录制失败: $e')),
      );
    }
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!isCameraInitialized || !RecordingService.instance.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final controller = RecordingService.instance.controller!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('监控录制'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // 动态调整相机预览大小，根据视频比例，使用Flexible防止溢出
          Flexible(
            fit: FlexFit.tight,
            child: AspectRatio(
              aspectRatio: _getCameraAspectRatio(),
              child: Container(
                color: Colors.black,
                child: CameraPreview(controller),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              children: [
                // 显示当前方向信息
                Text(
                  '当前方向: ${_getOrientationText(_currentOrientation)}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                // 录制控制区域
                ValueListenableBuilder<bool>(
                  valueListenable: RecordingService.instance.recording,
                  builder: (context, recording, _) {
                    return Column(
                      children: [
                        FloatingActionButton(
                          onPressed:
                              recording ? _stopRecording : _startRecording,
                          backgroundColor: recording ? Colors.red : Colors.blue,
                          child: Icon(
                            recording ? Icons.stop : Icons.videocam,
                            size: 30,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (recording) ...[
                          const Text(
                            '录制中...',
                            style: TextStyle(color: Colors.red, fontSize: 16),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  double _getCameraAspectRatio() {
    // 根据当前方向返回合适的宽高比
    if (_currentOrientation == DeviceOrientation.portraitUp ||
        _currentOrientation == DeviceOrientation.portraitDown) {
      return 9.0 / 16.0; // 竖屏宽高比
    } else {
      return 16.0 / 9.0; // 横屏宽高比
    }
  }

  String _getOrientationText(DeviceOrientation orientation) {
    switch (orientation) {
      case DeviceOrientation.portraitUp:
        return '竖屏(上)';
      case DeviceOrientation.portraitDown:
        return '竖屏(下)';
      case DeviceOrientation.landscapeLeft:
        return '横屏(左)';
      case DeviceOrientation.landscapeRight:
        return '横屏(右)';
      default:
        return '未知';
    }
  }
}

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
    // 锁定应用为竖屏模式
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  }

  @override
  void dispose() {
    // 恢复设备方向设置
    SystemChrome.setPreferredOrientations([]);
    _accelerometerSubscription?.cancel();
    super.dispose();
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

  Future<void> _switchCamera() async {
    try {
      await RecordingService.instance.switchCamera();
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('切换相机失败: $e')),
      );
    }
  }

  void _showSettingsDialog(BuildContext context) {
    final TextEditingController formatController = TextEditingController(
      text: RecordingService.instance.watermarkFormat,
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('水印设置'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('水印格式 (支持 yyyy/MM/dd HH:mm:ss)'),
            const SizedBox(height: 12),
            TextField(
              controller: formatController,
              decoration: const InputDecoration(
                hintText: '例如: yyyy-MM-dd HH:mm:ss',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            const Text('预设格式:'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () {
                    formatController.text = 'yyyy/MM/dd HH:mm:ss';
                  },
                  child: const Text('2023/01/01 12:00:00'),
                ),
                ElevatedButton(
                  onPressed: () {
                    formatController.text = 'yyyy-MM-dd HH:mm:ss';
                  },
                  child: const Text('2023-01-01 12:00:00'),
                ),
                ElevatedButton(
                  onPressed: () {
                    formatController.text = 'MM/dd HH:mm';
                  },
                  child: const Text('01/01 12:00'),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              // 保存水印格式
              RecordingService.instance.watermarkFormat = formatController.text;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('水印格式已保存')),
              );
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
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
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 相机预览区域，占满整个屏幕
          Positioned.fill(
            child: CameraPreview(controller),
          ),
          // 设置按钮，左上角
          Positioned(
            top: 40,
            left: 20,
            child: GestureDetector(
              onTap: () => _showSettingsDialog(context),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.5),
                ),
                child: RotatedBox(
                  quarterTurns: _getRotationQuarterTurns(),
                  child: const Icon(
                    Icons.settings,
                    size: 28,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          // 相机翻转按钮，右上角
          Positioned(
            top: 40,
            right: 20,
            child: GestureDetector(
              onTap: _switchCamera,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.5),
                ),
                child: RotatedBox(
                  quarterTurns: _getRotationQuarterTurns(),
                  child: const Icon(
                    Icons.flip_camera_ios,
                    size: 28,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          // 录制控制区域，底部居中
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: ValueListenableBuilder<bool>(
                valueListenable: RecordingService.instance.recording,
                builder: (context, recording, _) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 录制按钮
                      GestureDetector(
                        onTap: recording ? _stopRecording : _startRecording,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.transparent,
                            border: Border.all(
                              color: Colors.white,
                              width: 4,
                            ),
                          ),
                          child: Center(
                            child: Container(
                              width: recording ? 60 : 70,
                              height: recording ? 60 : 70,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: recording ? Colors.red : Colors.white,
                              ),
                              child: recording
                                  ? null
                                  : RotatedBox(
                                      quarterTurns: _getRotationQuarterTurns(),
                                      child: const Icon(
                                        Icons.videocam,
                                        size: 40,
                                        color: Colors.black,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (recording) ...[
                        RotatedBox(
                          quarterTurns: _getRotationQuarterTurns(),
                          child: const Text(
                            '录制中...',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                shadows: [
                                  Shadow(
                                      color: Colors.black,
                                      offset: Offset(1, 1),
                                      blurRadius: 2),
                                ]),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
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

  int _getRotationQuarterTurns() {
    // 根据设备方向返回旋转的四分之一圈数
    switch (_currentOrientation) {
      case DeviceOrientation.portraitUp:
        return 0;
      case DeviceOrientation.landscapeLeft:
        return 3; // 逆时针90度
      case DeviceOrientation.portraitDown:
        return 2;
      case DeviceOrientation.landscapeRight:
        return 1; // 逆时针270度（相当于顺时针90度）
      default:
        return 0;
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

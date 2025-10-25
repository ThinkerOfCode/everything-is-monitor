import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import '../services/camera_service.dart';
import '../services/streaming_service.dart';
import '../services/local_stream_service.dart';
import '../services/providers.dart';
import '../models/models.dart';
import '../providers/providers.dart';

class MonitorModeScreen extends StatefulWidget {
  const MonitorModeScreen({super.key});

  @override
  State<MonitorModeScreen> createState() => _MonitorModeScreenState();
}

class _MonitorModeScreenState extends State<MonitorModeScreen> {
  final CameraService _cameraService = CameraService();
  final StreamingService _streamingService = StreamingService();
  final LocalStreamService _localStreamService = LocalStreamService();
  bool _isMonitoring = false;
  bool _isStreaming = false;
  bool _isRecording = false;
  String _streamUrl = '';
  String _deviceName = '监控设备';
  String _deviceDescription = '旧设备监控';
  int _port = 8080;
  MonitorDevice? _currentDevice;
  MonitorStream? _currentStream;
  int _selectedCameraIndex = 0;
  List<CameraDescription> _cameras = [];

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    await CameraService.initialize();
    await _localStreamService.initialize();
    final fullStreamUrl = await _localStreamService.getFullStreamUrl();
    setState(() {
      _cameras = CameraService.instance.cameras;
      _streamUrl = fullStreamUrl;
    });
  }

  Future<void> _startMonitoring() async {
    if (_cameras.isEmpty) {
      _showMessage('未找到可用摄像头');
      return;
    }

    // 请求摄像头权限
    final hasPermission = await _cameraService.requestCameraPermission();
    if (!hasPermission) {
      _showMessage('需要摄像头权限才能开始监控');
      return;
    }

    // 初始化摄像头
    await _cameraService.initializeCamera(_cameras[_selectedCameraIndex]);

    // 启动本地流媒体服务器
    final success =
        await _localStreamService.startLocalStreamServer(port: _port);
    if (!success) {
      _showMessage('无法启动流媒体服务器');
      return;
    }

    // 创建监控设备记录
    _currentDevice = MonitorDevice(
      id: 'local_device_${DateTime.now().millisecondsSinceEpoch}',
      name: _deviceName,
      description: _deviceDescription,
      ipAddress: '127.0.0.1',
      port: _port,
      type: DeviceType.mobile,
      status: DeviceStatus.online,
      isActive: true,
      lastConnected: DateTime.now(),
    );

    // 添加到设备列表
    context.read<MonitorDeviceProvider>().addDevice(_currentDevice!);

    // 设置当前监控设备
    context
        .read<MonitorDeviceProvider>()
        .setCurrentMonitoringDevice(_currentDevice!);

    // 创建流
    _currentStream = _localStreamService.createMonitorStream(
      deviceId: _currentDevice!.id,
      name: '$_deviceName 视频流',
      description: '$_deviceDescription 实时视频流',
    );

    // 开始流媒体传输
    _startStreaming();

    final streamUrl = await _localStreamService.getFullStreamUrl();
    setState(() {
      _isMonitoring = true;
      _streamUrl = streamUrl;
    });
  }

  Future<void> _stopMonitoring() async {
    // 停止录制
    if (_isRecording) {
      await _stopRecording();
    }

    // 停止流媒体传输
    _stopStreaming();

    // 停止本地流媒体服务器
    await _localStreamService.stopLocalStreamServer();

    // 更新监控流状态
    if (_currentStream != null) {
      _localStreamService.updateStreamStatus(_currentStream!);
    }

    // 释放摄像头
    await _cameraService.dispose();

    // 更新设备状态
    if (_currentDevice != null) {
      final updatedDevice = _currentDevice!.copyWith(
        status: DeviceStatus.offline,
        isActive: false,
      );
      context.read<MonitorDeviceProvider>().updateDevice(updatedDevice);
    }

    // 停止当前监控
    context.read<MonitorDeviceProvider>().stopCurrentMonitoring();

    setState(() {
      _isMonitoring = false;
      _streamUrl = '';
    });
  }

  Future<void> _startStreaming() async {
    if (_currentStream == null) return;

    // 连接到WebSocket流
    final success =
        await _streamingService.connectToWebSocketStream(_currentStream!);
    if (success) {
      setState(() {
        _isStreaming = true;
        _streamUrl = _currentStream!.streamUrl;
      });
      _showMessage('流媒体传输已启动');
    } else {
      _showMessage('启动流媒体传输失败');
    }
  }

  void _stopStreaming() {
    if (_currentStream != null) {
      _streamingService.disconnectWebSocketStream(_currentStream!.id);
    }
    setState(() {
      _isStreaming = false;
      _streamUrl = '';
    });
  }

  Future<void> _startRecording() async {
    if (!_isMonitoring) return;

    await _cameraService.startRecording();
    setState(() {
      _isRecording = true;
    });
    _showMessage('录制已开始');
  }

  Future<void> _stopRecording() async {
    if (!_isRecording) return;

    final videoPath = await _cameraService.stopRecording();
    setState(() {
      _isRecording = false;
    });
    if (videoPath != null) {
      _showMessage('录制已保存: $videoPath');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('监控模式'),
        actions: [
          IconButton(
            icon: Icon(_isMonitoring ? Icons.stop : Icons.play_arrow),
            onPressed: _isMonitoring ? _stopMonitoring : _startMonitoring,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 设备状态卡片
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isMonitoring ? Icons.videocam : Icons.videocam_off,
                          color: _isMonitoring ? Colors.green : Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isMonitoring ? '监控中' : '未监控',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _isMonitoring ? Colors.green : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_isMonitoring) ...[
                      Text('设备名称: $_deviceName'),
                      Text('设备描述: $_deviceDescription'),
                      Text('端口: $_port'),
                      if (_isStreaming) ...[
                        const SizedBox(height: 8),
                        Text(
                          '流地址: $_streamUrl',
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 摄像头预览
            if (_isMonitoring && _cameraService.isInitialized)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '摄像头预览',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      AspectRatio(
                        aspectRatio:
                            _cameraService.controller!.value.aspectRatio,
                        child: CameraPreview(_cameraService.controller!),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // 控制按钮
            if (_isMonitoring)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '控制选项',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isRecording
                                  ? _stopRecording
                                  : _startRecording,
                              icon: Icon(_isRecording
                                  ? Icons.stop
                                  : Icons.fiber_manual_record),
                              label: Text(_isRecording ? '停止录制' : '开始录制'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    _isRecording ? Colors.red : Colors.green,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // 设备配置
            if (!_isMonitoring)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '设备配置',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: _deviceName,
                        decoration: const InputDecoration(
                          labelText: '设备名称',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          setState(() {
                            _deviceName = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: _deviceDescription,
                        decoration: const InputDecoration(
                          labelText: '设备描述',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          setState(() {
                            _deviceDescription = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        initialValue: _port.toString(),
                        decoration: const InputDecoration(
                          labelText: '端口',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (value) {
                          setState(() {
                            _port = int.tryParse(value) ?? 8080;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_cameras.isNotEmpty)
                        DropdownButtonFormField<int>(
                          value: _selectedCameraIndex,
                          decoration: const InputDecoration(
                            labelText: '选择摄像头',
                            border: OutlineInputBorder(),
                          ),
                          items: _cameras.asMap().entries.map((entry) {
                            final index = entry.key;
                            final camera = entry.value;
                            return DropdownMenuItem(
                              value: index,
                              child: Text(camera.name.isEmpty
                                  ? '摄像头 $index'
                                  : camera.name),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _selectedCameraIndex = value;
                              });
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    if (_isMonitoring) {
      _stopMonitoring();
    }
    super.dispose();
  }
}

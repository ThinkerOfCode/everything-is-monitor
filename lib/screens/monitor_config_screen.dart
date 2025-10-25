import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../services/services.dart';
import '../models/models.dart';
import '../providers/providers.dart';

class MonitorConfigScreen extends StatefulWidget {
  final MonitorDevice? device;

  const MonitorConfigScreen({super.key, this.device});

  @override
  _MonitorConfigScreenState createState() => _MonitorConfigScreenState();
}

class _MonitorConfigScreenState extends State<MonitorConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _portController;
  late TextEditingController _resolutionController;
  late TextEditingController _frameRateController;
  late TextEditingController _bitrateController;

  bool _autoStart = false;
  bool _enableAudio = false;
  bool _enableRecording = false;
  int _selectedQuality = 1; // 0: 低, 1: 中, 2: 高
  int _selectedCamera = 0;

  List<String> _availableCameras = [];
  final List<Map<String, dynamic>> _qualityPresets = [
    {
      'name': '低质量',
      'resolution': '640x480',
      'frameRate': '15',
      'bitrate': '500'
    },
    {
      'name': '中等质量',
      'resolution': '1280x720',
      'frameRate': '30',
      'bitrate': '1500'
    },
    {
      'name': '高质量',
      'resolution': '1920x1080',
      'frameRate': '30',
      'bitrate': '3000'
    },
  ];

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _loadAvailableCameras();
  }

  void _initializeControllers() {
    _nameController = TextEditingController(
        text: widget.device?.name ??
            '监控设备-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}');
    _descriptionController = TextEditingController(
        text: widget.device?.description ?? '使用旧设备转换的监控设备');
    _portController =
        TextEditingController(text: widget.device?.port.toString() ?? '8080');

    final qualityPreset = _qualityPresets[_selectedQuality];
    _resolutionController =
        TextEditingController(text: qualityPreset['resolution']);
    _frameRateController =
        TextEditingController(text: qualityPreset['frameRate']);
    _bitrateController = TextEditingController(text: qualityPreset['bitrate']);
  }

  Future<void> _loadAvailableCameras() async {
    try {
      await CameraService.initialize();
      final cameras = CameraService.instance.cameras;
      setState(() {
        _availableCameras = cameras.map((camera) => camera.name).toList();
      });
    } catch (e) {
      debugPrint('加载摄像头列表失败: $e');
    }
  }

  void _updateQualityPreset(int index) {
    if (index < 0 || index >= _qualityPresets.length) return;

    setState(() {
      _selectedQuality = index;
      final preset = _qualityPresets[index];
      _resolutionController.text = preset['resolution'];
      _frameRateController.text = preset['frameRate'];
      _bitrateController.text = preset['bitrate'];
    });
  }

  Future<void> _saveConfig() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      // 创建或更新监控设备
      final device = MonitorDevice(
        id: widget.device?.id ??
            'device_${DateTime.now().millisecondsSinceEpoch}',
        name: _nameController.text,
        description: _descriptionController.text,
        ipAddress: '127.0.0.1',
        port: int.tryParse(_portController.text) ?? 8080,
        lastConnected: DateTime.now(),
        type: DeviceType.mobile,
        status: DeviceStatus.offline,
      );

      // 创建监控流配置
      final streamConfig = {
        'resolution': _resolutionController.text,
        'frameRate': int.tryParse(_frameRateController.text) ?? 30,
        'bitrate': int.tryParse(_bitrateController.text) ?? 1500,
        'cameraIndex': _selectedCamera,
        'autoStart': _autoStart,
        'enableAudio': _enableAudio,
        'enableRecording': _enableRecording,
      };

      // 保存配置到本地存储
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'monitor_device_config', json.encode(device.toJson()));
      await prefs.setString('monitor_stream_config', json.encode(streamConfig));

      // 更新设备列表
      final deviceProvider =
          Provider.of<MonitorDeviceProvider>(context, listen: false);
      if (widget.device != null) {
        // 编辑现有设备
        await deviceProvider.updateDevice(device);
      } else {
        // 添加新设备
        await deviceProvider.addDevice(device);
      }

      Navigator.of(context).pop(device);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('保存配置失败: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device == null ? '添加监控设备' : '编辑监控设备'),
        actions: [
          TextButton(
            onPressed: _saveConfig,
            child: const Text('保存'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 基本信息部分
              _buildSectionHeader('基本信息'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: '设备名称',
                  hintText: '输入监控设备名称',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '请输入设备名称';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: '设备描述',
                  hintText: '输入设备描述信息',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _portController,
                decoration: const InputDecoration(
                  labelText: '端口',
                  hintText: '输入流媒体服务端口',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '请输入端口号';
                  }
                  final port = int.tryParse(value);
                  if (port == null || port < 1 || port > 65535) {
                    return '请输入有效的端口号 (1-65535)';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              // 摄像头设置部分
              _buildSectionHeader('摄像头设置'),
              const SizedBox(height: 8),
              if (_availableCameras.isNotEmpty)
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(
                    labelText: '选择摄像头',
                    border: OutlineInputBorder(),
                  ),
                  value: _selectedCamera,
                  items: _availableCameras.asMap().entries.map((entry) {
                    final index = entry.key;
                    final name = entry.value;
                    return DropdownMenuItem<int>(
                      value: index,
                      child: Text(name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCamera = value ?? 0;
                    });
                  },
                ),

              const SizedBox(height: 24),

              // 视频质量部分
              _buildSectionHeader('视频质量'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '质量预设:',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: List.generate(_qualityPresets.length, (index) {
                  final preset = _qualityPresets[index];
                  final isSelected = _selectedQuality == index;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _updateQualityPreset(index),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Theme.of(context).primaryColor
                              : Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          preset['name'],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _resolutionController,
                      decoration: const InputDecoration(
                        labelText: '分辨率',
                        hintText: '例如: 1920x1080',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _frameRateController,
                      decoration: const InputDecoration(
                        labelText: '帧率 (fps)',
                        hintText: '例如: 30',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _bitrateController,
                decoration: const InputDecoration(
                  labelText: '比特率 (kbps)',
                  hintText: '例如: 1500',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),

              const SizedBox(height: 24),

              // 高级设置部分
              _buildSectionHeader('高级设置'),
              const SizedBox(height: 8),
              SwitchListTile(
                title: const Text('自动启动'),
                subtitle: const Text('应用启动时自动开始监控'),
                value: _autoStart,
                onChanged: (value) {
                  setState(() {
                    _autoStart = value;
                  });
                },
              ),
              SwitchListTile(
                title: const Text('启用音频'),
                subtitle: const Text('同时传输音频流'),
                value: _enableAudio,
                onChanged: (value) {
                  setState(() {
                    _enableAudio = value;
                  });
                },
              ),
              SwitchListTile(
                title: const Text('启用录制'),
                subtitle: const Text('将监控视频保存到本地'),
                value: _enableRecording,
                onChanged: (value) {
                  setState(() {
                    _enableRecording = value;
                  });
                },
              ),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveConfig,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('保存配置'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}

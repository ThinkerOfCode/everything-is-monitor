import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/providers.dart';
import '../providers/providers.dart';

class DeviceConfigScreen extends StatefulWidget {
  final MonitorDevice? device;

  const DeviceConfigScreen({
    super.key,
    this.device,
  });

  @override
  State<DeviceConfigScreen> createState() => _DeviceConfigScreenState();
}

class _DeviceConfigScreenState extends State<DeviceConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _ipController = TextEditingController();
  final _portController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _locationController = TextEditingController();

  DeviceType _selectedType = DeviceType.ipCamera;
  DeviceStatus _selectedStatus = DeviceStatus.online;
  bool _isEnabled = true;

  @override
  void initState() {
    super.initState();
    if (widget.device != null) {
      _nameController.text = widget.device!.name;
      _descriptionController.text = widget.device!.description;
      _ipController.text = widget.device!.ipAddress;
      _portController.text = widget.device!.port.toString();
      _usernameController.text = widget.device!.username;
      _passwordController.text = widget.device!.password;
      _locationController.text = widget.device!.location;
      _selectedType = widget.device!.type;
      _selectedStatus = widget.device!.status;
      _isEnabled = widget.device!.isEnabled;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _ipController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device == null ? '添加设备' : '编辑设备'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveDevice,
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
              // 基本信息
              _buildSectionHeader('基本信息'),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: '设备名称',
                  hintText: '请输入设备名称',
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
                  hintText: '请输入设备描述',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<DeviceType>(
                value: _selectedType,
                decoration: const InputDecoration(
                  labelText: '设备类型',
                  border: OutlineInputBorder(),
                ),
                items: DeviceType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(_getDeviceTypeText(type)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedType = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: '设备位置',
                  hintText: '请输入设备位置',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),

              // 网络配置
              _buildSectionHeader('网络配置'),
              TextFormField(
                controller: _ipController,
                decoration: const InputDecoration(
                  labelText: 'IP地址',
                  hintText: '请输入IP地址',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '请输入IP地址';
                  }
                  // 简单的IP地址验证
                  final ipRegex = RegExp(r'^(\d{1,3}\.){3}\d{1,3}$');
                  if (!ipRegex.hasMatch(value)) {
                    return '请输入有效的IP地址';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _portController,
                decoration: const InputDecoration(
                  labelText: '端口',
                  hintText: '请输入端口号',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '请输入端口号';
                  }
                  final port = int.tryParse(value);
                  if (port == null || port < 1 || port > 65535) {
                    return '请输入有效的端口号(1-65535)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: '用户名',
                  hintText: '请输入用户名',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: '密码',
                  hintText: '请输入密码',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 24),

              // 状态设置
              _buildSectionHeader('状态设置'),
              DropdownButtonFormField<DeviceStatus>(
                value: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: '设备状态',
                  border: OutlineInputBorder(),
                ),
                items: DeviceStatus.values.map((status) {
                  return DropdownMenuItem(
                    value: status,
                    child: Text(_getDeviceStatusText(status)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedStatus = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('启用设备'),
                subtitle: const Text('是否启用此设备进行监控'),
                value: _isEnabled,
                onChanged: (value) {
                  setState(() {
                    _isEnabled = value;
                  });
                },
              ),
              const SizedBox(height: 32),

              // 保存按钮
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveDevice,
                  child: Text(widget.device == null ? '添加设备' : '保存更改'),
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
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _getDeviceTypeText(DeviceType type) {
    switch (type) {
      case DeviceType.ipCamera:
        return 'IP摄像头';
      case DeviceType.webcam:
        return '网络摄像头';
      case DeviceType.nvr:
        return 'NVR录像机';
      case DeviceType.dvr:
        return 'DVR录像机';
      case DeviceType.mobile:
        return '移动设备';
    }
  }

  String _getDeviceStatusText(DeviceStatus status) {
    switch (status) {
      case DeviceStatus.online:
        return '在线';
      case DeviceStatus.offline:
        return '离线';
      case DeviceStatus.connecting:
        return '连接中';
      case DeviceStatus.error:
        return '错误';
      case DeviceStatus.unknown:
        return '未知';
    }
  }

  void _saveDevice() {
    if (_formKey.currentState!.validate()) {
      final device = MonitorDevice(
        id: widget.device?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text,
        description: _descriptionController.text,
        type: _selectedType,
        ipAddress: _ipController.text,
        port: int.parse(_portController.text),
        username: _usernameController.text,
        password: _passwordController.text,
        location: _locationController.text,
        status: _selectedStatus,
        isEnabled: _isEnabled,
        lastConnected: widget.device?.lastConnected ?? DateTime.now(),
      );

      if (widget.device == null) {
        // 添加新设备
        context.read<MonitorDeviceProvider>().addDevice(device);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('设备添加成功')),
        );
      } else {
        // 更新现有设备
        context.read<MonitorDeviceProvider>().updateDevice(device);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('设备更新成功')),
        );
      }

      Navigator.of(context).pop();
    }
  }
}

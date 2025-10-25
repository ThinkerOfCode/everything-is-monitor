import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import '../models/monitor_device.dart';

class MonitorDeviceProvider with ChangeNotifier {
  final List<MonitorDevice> _devices = [];
  MonitorDevice? _currentMonitoringDevice;

  List<MonitorDevice> get devices => _devices;
  bool get isLoading => false; // 简单实现，实际应用中可以根据加载状态返回

  Future<void> addDevice(MonitorDevice device) async {
    _devices.add(device);
    // 使用addPostFrameCallback确保不在构建过程中调用notifyListeners
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  Future<void> updateDevice(MonitorDevice device) async {
    final index = _devices.indexWhere((d) => d.id == device.id);
    if (index != -1) {
      _devices[index] = device;
      // 使用addPostFrameCallback确保不在构建过程中调用notifyListeners
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }

  Future<void> removeDevice(String deviceId) async {
    _devices.removeWhere((d) => d.id == deviceId);
    // 使用addPostFrameCallback确保不在构建过程中调用notifyListeners
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  // 为了兼容旧代码，添加deleteDevice方法
  Future<void> deleteDevice(String deviceId) async {
    await removeDevice(deviceId);
  }

  MonitorDevice? getDeviceById(String deviceId) {
    try {
      return _devices.firstWhere((d) => d.id == deviceId);
    } catch (e) {
      return null;
    }
  }

  // 加载设备列表
  Future<void> loadDevices() async {
    // 这里可以从数据库或API加载设备
    // 现在只是空实现
    // 使用addPostFrameCallback确保不在构建过程中调用notifyListeners
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  // 测试设备连接
  Future<bool> testDeviceConnection(MonitorDevice device) async {
    // 这里应该实现实际的连接测试
    // 现在只是简单返回true
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // 设置当前监控设备
  void setCurrentMonitoringDevice(MonitorDevice device) {
    if (_currentMonitoringDevice?.id != device.id) {
      _currentMonitoringDevice = device;
      // 使用addPostFrameCallback确保不在构建过程中调用notifyListeners
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }

  // 获取当前监控设备
  MonitorDevice? getCurrentMonitorDevice() {
    return _currentMonitoringDevice;
  }

  // 检查是否正在监控
  bool isCurrentlyMonitoring() {
    return _currentMonitoringDevice != null;
  }

  // 停止当前监控
  void stopCurrentMonitoring() {
    if (_currentMonitoringDevice != null) {
      _currentMonitoringDevice = null;
      // 使用addPostFrameCallback确保不在构建过程中调用notifyListeners
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifyListeners();
      });
    }
  }
}

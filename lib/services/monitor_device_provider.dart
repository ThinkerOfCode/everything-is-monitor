import 'package:flutter/widgets.dart';
import '../models/models.dart';
import 'device_connection_service.dart';

class MonitorDeviceProvider with ChangeNotifier {
  List<MonitorDevice> _devices = [];
  bool _isLoading = false;
  String? _error;

  List<MonitorDevice> get devices => _devices;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadDevices() async {
    _setLoading(true);
    try {
      // TODO: 实现从本地存储或API加载设备列表
      await Future.delayed(const Duration(seconds: 1));
      _devices = [];
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> addDevice(MonitorDevice device) async {
    _setLoading(true);
    try {
      // TODO: 实现添加设备到本地存储或API
      await Future.delayed(const Duration(seconds: 1));
      _devices.add(device);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateDevice(MonitorDevice device) async {
    _setLoading(true);
    try {
      // TODO: 实现更新设备到本地存储或API
      await Future.delayed(const Duration(seconds: 1));
      final index = _devices.indexWhere((d) => d.id == device.id);
      if (index != -1) {
        _devices[index] = device;
      }
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> removeDevice(String deviceId) async {
    _setLoading(true);
    try {
      // TODO: 实现从本地存储或API删除设备
      await Future.delayed(const Duration(seconds: 1));
      _devices.removeWhere((d) => d.id == deviceId);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteDevice(String deviceId) async {
    await removeDevice(deviceId);
  }

  Future<bool> testDeviceConnection(MonitorDevice device) async {
    try {
      final connectionService = DeviceConnectionService();
      final isConnected = await connectionService.testConnection(device);

      // 更新设备状态
      final updatedDevice = device.copyWith(
        status: isConnected ? DeviceStatus.online : DeviceStatus.offline,
        lastConnected: DateTime.now(),
      );

      await updateDevice(updatedDevice);
      return isConnected;
    } catch (e) {
      _error = e.toString();
      _safeNotifyListeners();
      return false;
    }
  }

  Future<void> checkAllDevicesStatus() async {
    if (_devices.isEmpty) return;

    _setLoading(true);
    try {
      final connectionService = DeviceConnectionService();
      final statusMap = await connectionService.batchTestDevices(_devices);

      // 更新所有设备状态
      for (final device in _devices) {
        final status = statusMap[device.id] ?? DeviceStatus.error;
        final index = _devices.indexWhere((d) => d.id == device.id);
        if (index != -1) {
          _devices[index] = _devices[index].copyWith(
            status: status,
            lastConnected: DateTime.now(),
          );
        }
      }

      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateDeviceStatus(String deviceId, DeviceStatus status) async {
    final index = _devices.indexWhere((d) => d.id == deviceId);
    if (index != -1) {
      _devices[index] = _devices[index].copyWith(
        status: status,
        lastConnected: DateTime.now(),
      );
      _safeNotifyListeners();

      // TODO: 实现保存到本地存储或API
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    _safeNotifyListeners();
  }

  void _safeNotifyListeners() {
    // 使用addPostFrameCallback确保不在构建过程中调用notifyListeners
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  void clearError() {
    _error = null;
    _safeNotifyListeners();
  }
}

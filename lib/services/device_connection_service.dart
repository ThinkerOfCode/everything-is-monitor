import 'dart:async';
import 'dart:io';
import '../models/models.dart';

class DeviceConnectionService {
  static final DeviceConnectionService _instance = DeviceConnectionService._internal();
  factory DeviceConnectionService() => _instance;
  DeviceConnectionService._internal();

  // 测试设备连接
  Future<bool> testConnection(MonitorDevice device) async {
    try {
      switch (device.type) {
        case DeviceType.ipCamera:
        case DeviceType.webcam:
          return await _testHttpConnection(device);
        case DeviceType.nvr:
        case DeviceType.dvr:
          return await _testRtspConnection(device);
        default:
          return false;
      }
    } catch (e) {
      print('连接测试失败: $e');
      return false;
    }
  }

  // 测试HTTP连接
  Future<bool> _testHttpConnection(MonitorDevice device) async {
    try {
      final url = 'http://${device.ipAddress}:${device.port}';
      final client = HttpClient();
      
      // 设置超时时间
      client.connectionTimeout = const Duration(seconds: 10);
      
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      
      client.close();
      
      return response.statusCode == HttpStatus.ok;
    } catch (e) {
      print('HTTP连接测试失败: $e');
      return false;
    }
  }

  // 测试RTSP连接
  Future<bool> _testRtspConnection(MonitorDevice device) async {
    try {
      // 构建RTSP URL
      final rtspUrl = 'rtsp://${device.ipAddress}:${device.port}';
      
      // 这里应该使用RTSP客户端库进行连接测试
      // 由于Flutter没有内置RTSP支持，这里只是模拟测试
      // 实际项目中应该集成第三方RTSP库
      
      // 模拟连接测试
      await Future.delayed(const Duration(seconds: 2));
      
      // 随机返回连接结果，实际项目中应该根据真实连接状态返回
      return true;
    } catch (e) {
      print('RTSP连接测试失败: $e');
      return false;
    }
  }

  // 获取设备状态
  Future<DeviceStatus> getDeviceStatus(MonitorDevice device) async {
    try {
      final isConnected = await testConnection(device);
      return isConnected ? DeviceStatus.online : DeviceStatus.offline;
    } catch (e) {
      print('获取设备状态失败: $e');
      return DeviceStatus.error;
    }
  }

  // 批量测试设备连接
  Future<Map<String, DeviceStatus>> batchTestDevices(List<MonitorDevice> devices) async {
    final Map<String, DeviceStatus> results = {};
    
    // 使用Future.wait并行测试所有设备
    final futures = devices.map((device) async {
      final status = await getDeviceStatus(device);
      return MapEntry(device.id, status);
    });
    
    final resultsList = await Future.wait(futures);
    
    for (final entry in resultsList) {
      results[entry.key] = entry.value;
    }
    
    return results;
  }

  // 定期检查设备状态
  Stream<Map<String, DeviceStatus>> periodicDeviceCheck(
    List<MonitorDevice> devices, {
    Duration interval = const Duration(minutes: 5),
  }) {
    return Stream.periodic(interval, (_) async {
      return await batchTestDevices(devices);
    }).asyncMap((future) => future);
  }
}
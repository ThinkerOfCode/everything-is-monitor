import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/models.dart';

class NetworkService {
  static const String _defaultServerUrl = 'http://localhost:8080';
  WebSocketChannel? _channel;
  bool _isConnected = false;

  bool get isConnected => _isConnected;

  Future<bool> testConnection(String serverUrl, int port) async {
    try {
      final url = Uri.parse('$serverUrl:$port/api/status');
      final response = await http.get(url).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Connection test failed: $e');
      return false;
    }
  }

  Future<List<MonitorDevice>> fetchDevices(String serverUrl, int port) async {
    try {
      final url = Uri.parse('$serverUrl:$port/api/devices');
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((item) => MonitorDevice.fromJson(item)).toList();
      } else {
        throw Exception('Failed to load devices');
      }
    } catch (e) {
      debugPrint('Error fetching devices: $e');
      return [];
    }
  }

  Future<bool> addDevice(String serverUrl, int port, MonitorDevice device) async {
    try {
      final url = Uri.parse('$serverUrl:$port/api/devices');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(device.toJson()),
      );
      
      return response.statusCode == 201;
    } catch (e) {
      debugPrint('Error adding device: $e');
      return false;
    }
  }

  Future<bool> updateDevice(String serverUrl, int port, MonitorDevice device) async {
    try {
      final url = Uri.parse('$serverUrl:$port/api/devices/${device.id}');
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(device.toJson()),
      );
      
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updating device: $e');
      return false;
    }
  }

  Future<bool> deleteDevice(String serverUrl, int port, String deviceId) async {
    try {
      final url = Uri.parse('$serverUrl:$port/api/devices/$deviceId');
      final response = await http.delete(url);
      
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error deleting device: $e');
      return false;
    }
  }

  Future<List<MonitorStream>> fetchStreams(String serverUrl, int port) async {
    try {
      final url = Uri.parse('$serverUrl:$port/api/streams');
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((item) => MonitorStream.fromJson(item)).toList();
      } else {
        throw Exception('Failed to load streams');
      }
    } catch (e) {
      debugPrint('Error fetching streams: $e');
      return [];
    }
  }

  Future<bool> connectWebSocket(String serverUrl, int port, Function(dynamic) onMessage) async {
    try {
      final wsUrl = Uri.parse('$serverUrl:$port/ws');
      _channel = WebSocketChannel.connect(wsUrl);
      
      _isConnected = true;
      
      _channel!.stream.listen(
        (data) {
          onMessage(data);
        },
        onError: (error) {
          debugPrint('WebSocket error: $error');
          _isConnected = false;
        },
        onDone: () {
          debugPrint('WebSocket connection closed');
          _isConnected = false;
        },
      );
      
      return true;
    } catch (e) {
      debugPrint('Error connecting to WebSocket: $e');
      _isConnected = false;
      return false;
    }
  }

  void disconnectWebSocket() {
    if (_channel != null) {
      _channel!.sink.close();
      _channel = null;
    }
    _isConnected = false;
  }

  void sendMessage(String message) {
    if (_channel != null && _isConnected) {
      _channel!.sink.add(message);
    }
  }

  Future<String?> getLocalIpAddress() async {
    try {
      final interfaces = await NetworkInterface.list(includeLoopback: false);
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4) {
            return addr.address;
          }
        }
      }
    } catch (e) {
      debugPrint('Error getting local IP address: $e');
    }
    return null;
  }
}
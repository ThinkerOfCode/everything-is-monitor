import 'package:flutter/foundation.dart';
import '../models/models.dart';

class MonitorStreamProvider with ChangeNotifier {
  List<MonitorStream> _streams = [];
  bool _isLoading = false;
  String? _error;

  List<MonitorStream> get streams => _streams;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadStreams([String? deviceId]) async {
    _setLoading(true);
    try {
      // TODO: 实现从本地存储或API加载流列表
      await Future.delayed(const Duration(seconds: 1));
      
      if (deviceId != null) {
        // 加载特定设备的流
        _streams = _streams.where((stream) => stream.deviceId == deviceId).toList();
      } else {
        // 加载所有流
        _streams = [];
      }
      
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> addStream(MonitorStream stream) async {
    _setLoading(true);
    try {
      // TODO: 实现添加流到本地存储或API
      await Future.delayed(const Duration(seconds: 1));
      _streams.add(stream);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateStream(MonitorStream stream) async {
    _setLoading(true);
    try {
      // TODO: 实现更新流到本地存储或API
      await Future.delayed(const Duration(seconds: 1));
      final index = _streams.indexWhere((s) => s.id == stream.id);
      if (index != -1) {
        _streams[index] = stream;
      }
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> removeStream(String streamId) async {
    _setLoading(true);
    try {
      // TODO: 实现从本地存储或API删除流
      await Future.delayed(const Duration(seconds: 1));
      _streams.removeWhere((s) => s.id == streamId);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> toggleRecording(String streamId) async {
    _setLoading(true);
    try {
      // TODO: 实现切换录制状态
      await Future.delayed(const Duration(seconds: 1));
      final index = _streams.indexWhere((s) => s.id == streamId);
      if (index != -1) {
        _streams[index] = _streams[index].copyWith(
          isRecording: !_streams[index].isRecording,
        );
      }
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
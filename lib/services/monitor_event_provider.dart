import 'package:flutter/foundation.dart';
import '../models/models.dart';

class MonitorEventProvider with ChangeNotifier {
  List<MonitorEvent> _events = [];
  bool _isLoading = false;
  String? _error;

  List<MonitorEvent> get events => _events;
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get unreadCount => _events.where((e) => !e.isRead).length;

  Future<void> loadEvents() async {
    _setLoading(true);
    try {
      // TODO: 实现从本地存储或API加载事件列表
      await Future.delayed(const Duration(seconds: 1));
      _events = [];
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> addEvent(MonitorEvent event) async {
    _setLoading(true);
    try {
      // TODO: 实现添加事件到本地存储或API
      await Future.delayed(const Duration(seconds: 1));
      _events.insert(0, event); // 新事件插入到列表开头
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> markAsRead(String eventId) async {
    _setLoading(true);
    try {
      // TODO: 实现更新事件状态到本地存储或API
      await Future.delayed(const Duration(seconds: 1));
      final index = _events.indexWhere((e) => e.id == eventId);
      if (index != -1) {
        _events[index] = _events[index].copyWith(isRead: true);
      }
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> markAllAsRead() async {
    _setLoading(true);
    try {
      // TODO: 实现更新所有事件状态到本地存储或API
      await Future.delayed(const Duration(seconds: 1));
      _events = _events.map((e) => e.copyWith(isRead: true)).toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> removeEvent(String eventId) async {
    _setLoading(true);
    try {
      // TODO: 实现从本地存储或API删除事件
      await Future.delayed(const Duration(seconds: 1));
      _events.removeWhere((e) => e.id == eventId);
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> clearAllEvents() async {
    _setLoading(true);
    try {
      // TODO: 实现清空所有事件到本地存储或API
      await Future.delayed(const Duration(seconds: 1));
      _events = [];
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
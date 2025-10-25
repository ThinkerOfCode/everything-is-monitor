import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../models/models.dart';

// 为避免命名冲突，创建别名
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    as notif;

class NotificationService extends ChangeNotifier {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  // 通知事件流
  final StreamController<NotificationEvent> _notificationStreamController =
      StreamController<NotificationEvent>.broadcast();

  // 警报规则列表
  final List<AlertRule> _alertRules = [];

  // 设备状态缓存
  final Map<String, DeviceStatus> _deviceStatusCache = {};

  bool get isInitialized => _isInitialized;
  Stream<NotificationEvent> get notificationStream =>
      _notificationStreamController.stream;
  List<AlertRule> get alertRules => List.unmodifiable(_alertRules);

  // 通知列表
  final List<NotificationEvent> _notifications = [];

  // 处理通知点击事件
  void handleNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null) {
      debugPrint('通知点击: $payload');
      // 这里可以根据payload处理不同的点击事件
      // 例如导航到特定页面
    }
  }

  // 获取通知列表
  List<NotificationEvent> get notifications => _notifications;

  // 清除通知
  void clearNotifications() {
    _notifications.clear();
    _safeNotifyListeners();
  }

  // 获取未读通知数量
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  // 标记通知为已读
  void markAsRead(int notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      _safeNotifyListeners();
    }
  }

  // 标记所有通知为已读
  void markAllAsRead() {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    _safeNotifyListeners();
  }

  // 删除通知
  void deleteNotification(int notificationId) {
    _notifications.removeWhere((n) => n.id == notificationId);
    _safeNotifyListeners();
  }

  // 警报规则管理
  void addAlertRule(AlertRule rule) {
    _alertRules.add(rule);
    _safeNotifyListeners();
  }

  void deleteAlertRule(String ruleId) {
    _alertRules.removeWhere((rule) => rule.id == ruleId);
    _safeNotifyListeners();
  }

  void updateAlertRule(AlertRule rule) {
    final index = _alertRules.indexWhere((r) => r.id == rule.id);
    if (index != -1) {
      _alertRules[index] = rule;
      _safeNotifyListeners();
    }
  }

  // 加载警报规则
  Future<void> loadAlertRules() async {
    // 这里可以从本地存储或服务器加载警报规则
    // 为了演示，我们添加一些默认规则
    if (_alertRules.isEmpty) {
      _alertRules.addAll([
        AlertRule(
          id: '1',
          title: '运动检测警报',
          description: '检测到运动时发送通知',
          eventType: EventType.motion,
          isEnabled: true,
          createdAt: DateTime.now(),
        ),
        AlertRule(
          id: '2',
          title: '设备离线警报',
          description: '设备离线时发送通知',
          eventType: EventType.disconnection,
          isEnabled: true,
          createdAt: DateTime.now(),
        ),
      ]);
      _safeNotifyListeners();
    }
  }

  // 检查警报规则
  Future<void> checkAlertRules(MonitorDevice device, MonitorEvent event) async {
    for (final rule in _alertRules) {
      if (rule.deviceId == device.id && rule.eventType == event.eventType) {
        await showNotification(
          id: event.id.hashCode,
          title: rule.title,
          body: rule.description,
          payload: 'alert_${rule.id}',
          type: NotificationType.warning,
        );
      }
    }
  }

  // 设备状态变化处理
  Future<void> handleDeviceStatusChange(
      MonitorDevice device, DeviceStatus newStatus) async {
    final oldStatus = _deviceStatusCache[device.id];

    if (oldStatus != newStatus) {
      _deviceStatusCache[device.id] = newStatus;

      // 检查是否有状态变化警报规则
      for (final rule in _alertRules) {
        if (rule.deviceId == device.id &&
            rule.eventType == EventType.deviceStatusChange) {
          await showNotification(
            id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
            title: rule.title,
            body:
                '设备 ${device.name} 状态从 ${_getStatusText(oldStatus)} 变为 ${_getStatusText(newStatus)}',
            payload: 'alert_${rule.id}',
            type: NotificationType.warning,
          );
        }
      }

      // 如果设备离线超过一定时间，发送通知
      if (newStatus == DeviceStatus.offline) {
        _scheduleOfflineNotification(device);
      } else if (newStatus == DeviceStatus.online &&
          oldStatus == DeviceStatus.offline) {
        // 设备重新上线，取消离线通知
        _cancelOfflineNotification(device);
      }
    }
  }

  // 安排离线通知
  Future<void> _scheduleOfflineNotification(MonitorDevice device) async {
    final notificationId = device.id.hashCode + 5000;

    await _flutterLocalNotificationsPlugin.zonedSchedule(
      notificationId,
      '设备离线警报',
      '${device.name} 已离线超过5分钟',
      tz.TZDateTime.now(tz.local).add(const Duration(minutes: 5)),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'device_status',
          '设备状态',
          channelDescription: '设备状态变化通知',
          importance: Importance.high,
          priority: notif.Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // 取消离线通知
  Future<void> _cancelOfflineNotification(MonitorDevice device) async {
    final notificationId = device.id.hashCode + 5000;
    await _flutterLocalNotificationsPlugin.cancel(notificationId);
  }

  // 获取状态文本
  String _getStatusText(DeviceStatus? status) {
    switch (status) {
      case DeviceStatus.online:
        return '在线';
      case DeviceStatus.offline:
        return '离线';
      case DeviceStatus.error:
        return '错误';
      case DeviceStatus.connecting:
        return '连接中';
      case DeviceStatus.unknown:
      default:
        return '未知';
    }
  }

  // 获取通知重要性
  Importance _getImportance(NotificationType type) {
    switch (type) {
      case NotificationType.error:
        return Importance.high;
      case NotificationType.warning:
        return Importance.high;
      case NotificationType.success:
        return Importance.defaultImportance;
      case NotificationType.info:
      default:
        return Importance.low;
    }
  }

  // 获取通知优先级
  notif.Priority _getNotificationPriority(NotificationType type) {
    switch (type) {
      case NotificationType.error:
        return notif.Priority.high;
      case NotificationType.warning:
        return notif.Priority.high;
      case NotificationType.success:
        return notif.Priority.defaultPriority;
      case NotificationType.info:
      default:
        return notif.Priority.low;
    }
  }

  // 获取通知颜色
  Color _getColor(NotificationType type) {
    switch (type) {
      case NotificationType.error:
        return Colors.red;
      case NotificationType.warning:
        return Colors.orange;
      case NotificationType.success:
        return Colors.green;
      case NotificationType.info:
      default:
        return Colors.blue;
    }
  }

  // 安全地通知监听器，避免在构建过程中调用
  void _safeNotifyListeners() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    // 初始化时区数据
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    // 初始化通知点击处理
    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: handleNotificationResponse,
    );

    // 创建Android通知渠道
    if (!kIsWeb && Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>();

      await androidImplementation?.createNotificationChannel(
        const AndroidNotificationChannel(
          'monitor_alerts',
          '监控警报',
          description: '用于监控系统事件和警报',
          importance: Importance.high,
        ),
      );

      await androidImplementation?.createNotificationChannel(
        const AndroidNotificationChannel(
          'device_status',
          '设备状态',
          description: '设备状态变化通知',
          importance: Importance.defaultImportance,
        ),
      );
    }

    _isInitialized = true;
    debugPrint('通知服务初始化完成');
  }

  Future<bool> requestPermissions() async {
    final androidPermission = await Permission.notification.request();
    final iosPermission = await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

    return androidPermission.isGranted && (iosPermission ?? false);
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    NotificationType type = NotificationType.info,
    String channel = 'monitor_alerts',
  }) async {
    if (!_isInitialized) await initialize();

    AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      channel,
      channel == 'monitor_alerts' ? '监控警报' : '设备状态',
      channelDescription:
          channel == 'monitor_alerts' ? '用于监控系统事件和警报' : '设备状态变化通知',
      importance: _getImportance(type),
      priority: _getNotificationPriority(type),
      color: _getColor(type),
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(body),
    );

    const DarwinNotificationDetails iOSPlatformChannelSpecifics =
        DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );

    await _flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      platformChannelSpecifics,
      payload: payload,
    );

    // 添加到通知流
    _notificationStreamController.add(
      NotificationEvent(
        id: id,
        title: title,
        body: body,
        payload: payload,
        timestamp: DateTime.now(),
        type: type,
      ),
    );

    // 添加到通知列表
    _notifications.insert(
        0,
        NotificationEvent(
          id: id,
          title: title,
          body: body,
          payload: payload,
          timestamp: DateTime.now(),
          type: type,
        ));

    // 限制通知列表数量
    if (_notifications.length > 100) {
      _notifications.removeRange(100, _notifications.length);
    }

    notifyListeners();

    debugPrint('已显示通知: $title');
  }

  Future<void> showDeviceConnectedNotification(MonitorDevice device) async {
    await showNotification(
      id: device.id.hashCode,
      title: '设备已连接',
      body: '${device.name} 已成功连接',
      payload: 'device_connected_${device.id}',
      type: NotificationType.success,
      channel: 'device_status',
    );

    // 更新设备状态缓存
    _deviceStatusCache[device.id] = DeviceStatus.online;
  }

  Future<void> showDeviceDisconnectedNotification(MonitorDevice device) async {
    await showNotification(
      id: device.id.hashCode + 1000,
      title: '设备已断开',
      body: '${device.name} 连接已断开',
      payload: 'device_disconnected_${device.id}',
      type: NotificationType.error,
      channel: 'device_status',
    );

    // 更新设备状态缓存
    _deviceStatusCache[device.id] = DeviceStatus.offline;
  }

  Future<void> showMotionDetectedNotification(MonitorDevice device) async {
    await showNotification(
      id: device.id.hashCode + 2000,
      title: '检测到运动',
      body: '${device.name} 检测到运动',
      payload: 'motion_detected_${device.id}',
      type: NotificationType.warning,
    );
  }

  Future<void> showRecordingStartedNotification(MonitorDevice device) async {
    await showNotification(
      id: device.id.hashCode + 3000,
      title: '录制已开始',
      body: '${device.name} 开始录制',
      payload: 'recording_started_${device.id}',
      type: NotificationType.info,
    );
  }

  Future<void> showRecordingStoppedNotification(MonitorDevice device) async {
    await showNotification(
      id: device.id.hashCode + 4000,
      title: '录制已停止',
      body: '${device.name} 录制已停止',
      payload: 'recording_stopped_${device.id}',
      type: NotificationType.info,
    );
  }

  Future<void> showErrorNotification(String title, String error) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: error,
      payload: 'error',
      type: NotificationType.error,
    );
  }

  Future<void> cancelNotification(int id) async {
    await _flutterLocalNotificationsPlugin.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }

  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    // TODO: 处理通知点击事件，根据payload导航到相应页面
  }
}

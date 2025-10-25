import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/notification_service.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _showUnreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final notificationService = context.watch<NotificationService>();
    final notifications = _showUnreadOnly
        ? notificationService.notifications.where((n) => !n.isRead).toList()
        : notificationService.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('通知'),
        actions: [
          // 筛选按钮
          PopupMenuButton<bool>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                _showUnreadOnly = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: false,
                child: Text('显示全部'),
              ),
              const PopupMenuItem(
                value: true,
                child: Text('仅显示未读'),
              ),
            ],
          ),
          // 全部标记为已读按钮
          IconButton(
            icon: const Icon(Icons.done_all),
            onPressed: () {
              notificationService.markAllAsRead();
            },
            tooltip: '全部标记为已读',
          ),
          // 清除通知按钮
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: () {
              _showClearAllConfirmation(notificationService);
            },
            tooltip: '清除全部',
          ),
        ],
      ),
      body: notifications.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                _buildNotificationHeader(),
                Expanded(
                  child: ListView.builder(
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      return _buildNotificationItem(notification);
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/alert_rules');
        },
        tooltip: '警报规则',
        child: const Icon(Icons.rule),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _showUnreadOnly ? Icons.mark_email_read : Icons.notifications_off,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            _showUnreadOnly ? '没有未读通知' : '没有通知',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 16),
          if (!_showUnreadOnly)
            ElevatedButton(
              onPressed: () {
                Navigator.pushNamed(context, '/alert_rules');
              },
              child: const Text('设置警报规则'),
            ),
        ],
      ),
    );
  }

  Widget _buildNotificationHeader() {
    final notificationService = context.watch<NotificationService>();
    final unreadCount = notificationService.unreadCount;
    final totalCount = notificationService.notifications.length;

    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: Row(
        children: [
          Text(
            '共 $totalCount 条通知',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (unreadCount > 0) ...[
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$unreadCount 条未读',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotificationItem(NotificationEvent notification) {
    final notificationService = context.watch<NotificationService>();

    return Dismissible(
      key: Key(notification.id.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(
          Icons.delete,
          color: Colors.white,
        ),
      ),
      onDismissed: (direction) {
        notificationService.deleteNotification(notification.id);
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        elevation: notification.isRead ? 1 : 3,
        color: notification.isRead ? Colors.grey[50] : null,
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: _getNotificationColor(notification.type),
            child: Icon(
              _getNotificationIcon(notification.type),
              color: Colors.white,
            ),
          ),
          title: Text(
            notification.title,
            style: TextStyle(
              fontWeight:
                  notification.isRead ? FontWeight.normal : FontWeight.bold,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(notification.body),
              const SizedBox(height: 4),
              Text(
                DateFormat('yyyy-MM-dd HH:mm:ss')
                    .format(notification.timestamp),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          trailing: notification.isRead
              ? null
              : IconButton(
                  icon: const Icon(Icons.mark_email_read),
                  onPressed: () {
                    notificationService.markAsRead(notification.id);
                  },
                ),
          onTap: () {
            _handleNotificationTap(notification);
          },
        ),
      ),
    );
  }

  Color _getNotificationColor(NotificationType type) {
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

  IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.error:
        return Icons.error;
      case NotificationType.warning:
        return Icons.warning;
      case NotificationType.success:
        return Icons.check_circle;
      case NotificationType.info:
      default:
        return Icons.info;
    }
  }

  void _handleNotificationTap(NotificationEvent notification) {
    final notificationService = context.read<NotificationService>();

    // 标记为已读
    if (!notification.isRead) {
      notificationService.markAsRead(notification.id);
    }

    // 根据通知类型处理点击事件
    if (notification.payload != null) {
      final payload = notification.payload!;

      if (payload.startsWith('device_connected_') ||
          payload.startsWith('device_disconnected_')) {
        final deviceId = payload.split('_').last;
        // 导航到设备详情页面
        Navigator.pushNamed(
          context,
          '/device_detail',
          arguments: deviceId,
        );
      } else if (payload.startsWith('motion_detected_')) {
        final deviceId = payload.split('_').last;
        // 导航到设备详情页面的事件标签页
        Navigator.pushNamed(
          context,
          '/device_detail',
          arguments: {'deviceId': deviceId, 'initialTab': 1},
        );
      } else if (payload.startsWith('alert_')) {
        // 导航到警报规则页面
        Navigator.pushNamed(context, '/alert_rules');
      }
    }
  }

  void _showClearAllConfirmation(NotificationService notificationService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认清除'),
        content: const Text('确定要清除所有通知吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              notificationService.clearNotifications();
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}

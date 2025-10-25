import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/providers.dart';
import '../widgets/widgets.dart';

class EventListScreen extends StatefulWidget {
  const EventListScreen({super.key});

  @override
  State<EventListScreen> createState() => _EventListScreenState();
}

class _EventListScreenState extends State<EventListScreen> {
  @override
  void initState() {
    super.initState();
    // 加载事件列表
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MonitorEventProvider>().loadEvents();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('监控事件'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'mark_all_read':
                  _markAllEventsAsRead();
                  break;
                case 'clear_all':
                  _showClearAllEventsConfirmation();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'mark_all_read',
                child: Text('全部标记为已读'),
              ),
              const PopupMenuItem(
                value: 'clear_all',
                child: Text('清空所有事件'),
              ),
            ],
          ),
        ],
      ),
      body: Consumer<MonitorEventProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.events.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.event_busy,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '没有事件记录',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await context.read<MonitorEventProvider>().loadEvents();
            },
            child: ListView.builder(
              itemCount: provider.events.length,
              itemBuilder: (context, index) {
                final event = provider.events[index];
                return EventListItem(
                  event: event,
                  onTap: () {
                    _showEventDetailDialog(event);
                  },
                  onMarkAsRead: () {
                    context.read<MonitorEventProvider>().markAsRead(event.id);
                  },
                  onDelete: () {
                    context.read<MonitorEventProvider>().removeEvent(event.id);
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _markAllEventsAsRead() {
    context.read<MonitorEventProvider>().markAllAsRead();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('所有事件已标记为已读')),
    );
  }

  void _showClearAllEventsConfirmation() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('清空所有事件'),
          content: const Text('确定要清空所有事件记录吗？此操作不可撤销。'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<MonitorEventProvider>().clearAllEvents();
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('所有事件已清空')),
                );
              },
              child: const Text('确定'),
            ),
          ],
        );
      },
    );
  }

  void _showEventDetailDialog(MonitorEvent event) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(event.description),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('时间: ${event.timestamp.toString()}'),
                const SizedBox(height: 8),
                Text('类型: ${event.eventType.toString().split('.').last}'),
                const SizedBox(height: 8),
                Text('设备ID: ${event.deviceId}'),
                const SizedBox(height: 8),
                if (event.imagePath != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('相关图片:'),
                      const SizedBox(height: 8),
                      Image.network(
                        event.imagePath!,
                        height: 200,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Text('无法加载图片');
                        },
                      ),
                    ],
                  ),
                if (event.videoPath != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('相关视频:'),
                      const SizedBox(height: 8),
                      const Text('视频预览功能待实现'),
                    ],
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('关闭'),
            ),
          ],
        );
      },
    );
  }
}

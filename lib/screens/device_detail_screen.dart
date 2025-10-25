import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/providers.dart';
import '../widgets/widgets.dart';
import '../providers/providers.dart';
import 'stream_config_screen.dart';
import 'multi_view_screen.dart';

class DeviceDetailScreen extends StatefulWidget {
  final MonitorDevice device;

  const DeviceDetailScreen({
    super.key,
    required this.device,
  });

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // 加载设备的监控流和事件
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MonitorStreamProvider>().loadStreams();
      context.read<MonitorEventProvider>().loadEvents();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.device.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.wifi_outlined),
            onPressed: _testDeviceConnection,
            tooltip: '测试设备连接',
          ),
          IconButton(
            icon: const Icon(Icons.grid_view),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const MultiViewScreen(),
                ),
              );
            },
            tooltip: '多视图监控',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '监控流', icon: Icon(Icons.videocam)),
            Tab(text: '事件', icon: Icon(Icons.event)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStreamsTab(),
          _buildEventsTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddStreamDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStreamsTab() {
    return Consumer<MonitorStreamProvider>(
      builder: (context, provider, child) {
        final deviceStreams = provider.streams
            .where((stream) => stream.deviceId == widget.device.id)
            .toList();

        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (deviceStreams.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.videocam_off,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  '没有监控流',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '点击右下角按钮添加监控流',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.0,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: deviceStreams.length,
          itemBuilder: (context, index) {
            final stream = deviceStreams[index];
            return Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: StreamPlayerWidget(
                      stream: stream,
                      autoPlay: false,
                      showControls: true,
                      onStreamConnected: () {
                        print('流连接成功: ${stream.name}');
                      },
                      onStreamDisconnected: () {
                        print('流断开连接: ${stream.name}');
                      },
                      onStreamError: (error) {
                        print('流错误: ${stream.name}, 错误: $error');
                      },
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stream.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                stream.isRecording
                                    ? Icons.fiber_manual_record
                                    : Icons.fiber_smart_record,
                                size: 16,
                                color: stream.isRecording
                                    ? Colors.red
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                stream.isRecording ? '录制中' : '未录制',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: stream.isRecording
                                      ? Colors.red
                                      : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEventsTab() {
    return Consumer<MonitorEventProvider>(
      builder: (context, provider, child) {
        final deviceEvents = provider.events
            .where((event) => event.deviceId == widget.device.id)
            .toList();

        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (deviceEvents.isEmpty) {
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
            itemCount: deviceEvents.length,
            itemBuilder: (context, index) {
              final event = deviceEvents[index];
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
    );
  }

  void _showAddStreamDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StreamConfigScreen(
          device: widget.device,
        ),
      ),
    );
  }

  void _showEditStreamDialog(MonitorStream stream) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StreamConfigScreen(
          device: widget.device,
          stream: stream,
        ),
      ),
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

  void _testDeviceConnection() {
    // 显示连接测试中的提示
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('正在测试设备连接...'),
        duration: Duration(seconds: 2),
      ),
    );

    // 测试设备连接
    context
        .read<MonitorDeviceProvider>()
        .testDeviceConnection(widget.device)
        .then((success) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('设备 "${widget.device.name}" 连接成功'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('设备 "${widget.device.name}" 连接失败'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }).catchError((error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('连接测试出错: ${error.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    });
  }
}

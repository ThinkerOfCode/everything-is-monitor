import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/providers.dart';
import '../widgets/widgets.dart';
import '../providers/providers.dart';
import 'device_config_screen.dart';

class DeviceListScreen extends StatefulWidget {
  const DeviceListScreen({super.key});

  @override
  State<DeviceListScreen> createState() => _DeviceListScreenState();
}

class _DeviceListScreenState extends State<DeviceListScreen> {
  @override
  void initState() {
    super.initState();
    // 加载设备列表
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MonitorDeviceProvider>().loadDevices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('监控设备'),
        actions: [
          IconButton(
            icon: const Icon(Icons.videocam),
            onPressed: () {
              Navigator.of(context).pushNamed('/monitorMode');
            },
            tooltip: '监控模式',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<MonitorDeviceProvider>().loadDevices();
            },
          ),
        ],
      ),
      body: Consumer<MonitorDeviceProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.devices.isEmpty) {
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
                    '没有监控设备',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '点击右下角按钮添加设备',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await context.read<MonitorDeviceProvider>().loadDevices();
            },
            child: Column(
              children: [
                // 添加监控状态指示器
                const MonitorStatusIndicator(),
                // 设备列表
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: provider.devices.length,
                    itemBuilder: (context, index) {
                      final device = provider.devices[index];
                      return DeviceCard(
                        device: device,
                        onTap: () {
                          _navigateToDeviceDetail(device);
                        },
                        onEdit: () {
                          _showEditDeviceDialog(device);
                        },
                        onDelete: () {
                          _showDeleteDeviceConfirmation(device);
                        },
                        onToggleEnabled: () {
                          context.read<MonitorDeviceProvider>().updateDevice(
                                device.copyWith(isEnabled: !device.isEnabled),
                              );
                        },
                        onTestConnection: () {
                          _testDeviceConnection(device);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDeviceDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _navigateToDeviceDetail(MonitorDevice device) {
    Navigator.of(context).pushNamed('/deviceDetail', arguments: device);
  }

  void _showAddDeviceDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const DeviceConfigScreen(),
      ),
    );
  }

  void _showEditDeviceDialog(MonitorDevice device) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DeviceConfigScreen(device: device),
      ),
    );
  }

  void _showDeleteDeviceConfirmation(MonitorDevice device) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('删除设备'),
          content: Text('确定要删除设备"${device.name}"吗？'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<MonitorDeviceProvider>().deleteDevice(device.id);
                Navigator.of(context).pop();
              },
              child: const Text('删除'),
            ),
          ],
        );
      },
    );
  }

  void _testDeviceConnection(MonitorDevice device) {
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
        .testDeviceConnection(device)
        .then((success) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('设备 "${device.name}" 连接成功'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('设备 "${device.name}" 连接失败'),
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

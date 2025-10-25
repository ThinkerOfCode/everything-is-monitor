import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/providers.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    // 加载应用配置
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppConfigProvider>().loadConfig();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: Consumer<AppConfigProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final config = provider.config;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSection(
                title: '服务器设置',
                children: [
                  ListTile(
                    title: const Text('服务器地址'),
                    subtitle: Text(config.serverUrl),
                    trailing: const Icon(Icons.edit),
                    onTap: () => _showEditServerUrlDialog(config),
                  ),
                  ListTile(
                    title: const Text('服务器端口'),
                    subtitle: Text(config.serverPort.toString()),
                    trailing: const Icon(Icons.edit),
                    onTap: () => _showEditServerPortDialog(config),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: '通知设置',
                children: [
                  SwitchListTile(
                    title: const Text('推送通知'),
                    subtitle: const Text('接收应用推送通知'),
                    value: config.enableNotifications,
                    onChanged: (value) {
                      provider.updateConfigWithObject(
                        config.copyWith(enableNotifications: value),
                      );
                    },
                  ),
                  SwitchListTile(
                    title: const Text('声音提醒'),
                    subtitle: const Text('事件发生时播放声音'),
                    value: config.enableNotifications,
                    onChanged: (value) {
                      provider.updateConfigWithObject(
                        config.copyWith(enableNotifications: value),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: '通知管理',
                children: [
                  ListTile(
                    title: const Text('通知历史'),
                    subtitle: const Text('查看所有通知记录'),
                    leading: const Icon(Icons.notifications),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () {
                      Navigator.pushNamed(context, '/notifications');
                    },
                  ),
                  ListTile(
                    title: const Text('警报规则'),
                    subtitle: const Text('管理警报触发规则'),
                    leading: const Icon(Icons.rule),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () {
                      Navigator.pushNamed(context, '/alertRules');
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: '录制设置',
                children: [
                  ListTile(
                    title: const Text('视频质量'),
                    subtitle: Text(_getVideoQualityText(config.videoQuality)),
                    trailing: const Icon(Icons.edit),
                    onTap: () => _showEditVideoQualityDialog(config),
                  ),
                  SwitchListTile(
                    title: const Text('自动录制'),
                    subtitle: const Text('检测到运动时自动开始录制'),
                    value: config.enableRecording,
                    onChanged: (value) {
                      provider.updateConfigWithObject(
                        config.copyWith(enableRecording: value),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: '存储设置',
                children: [
                  ListTile(
                    title: const Text('存储位置'),
                    subtitle: Text(config.storagePath),
                    trailing: const Icon(Icons.edit),
                    onTap: () => _showEditStoragePathDialog(config),
                  ),
                  ListTile(
                    title: const Text('最大存储空间 (MB)'),
                    subtitle: Text(config.maxStorageSize.toString()),
                    trailing: const Icon(Icons.edit),
                    onTap: () => _showEditMaxStorageSizeDialog(config),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSection(
                title: '关于',
                children: [
                  ListTile(
                    title: const Text('应用版本'),
                    subtitle: const Text('1.0.0'),
                  ),
                  ListTile(
                    title: const Text('重置设置'),
                    subtitle: const Text('恢复到默认设置'),
                    trailing: const Icon(Icons.restore),
                    onTap: () => _showResetSettingsConfirmation(),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
        ),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  String _getVideoQualityText(VideoQuality quality) {
    switch (quality) {
      case VideoQuality.low:
        return '低 (360p)';
      case VideoQuality.medium:
        return '中 (720p)';
      case VideoQuality.high:
        return '高 (1080p)';
      case VideoQuality.ultra:
        return '超高 (4K)';
    }
  }

  void _showEditServerUrlDialog(AppConfig config) {
    final controller = TextEditingController(text: config.serverUrl);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('服务器地址'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: '服务器地址',
              hintText: '请输入服务器地址',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                if (controller.text.isNotEmpty) {
                  context.read<AppConfigProvider>().updateConfigWithObject(
                        config.copyWith(serverUrl: controller.text),
                      );
                  Navigator.of(context).pop();
                }
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
  }

  void _showEditServerPortDialog(AppConfig config) {
    final controller =
        TextEditingController(text: config.serverPort.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('服务器端口'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: '服务器端口',
              hintText: '请输入服务器端口',
            ),
            keyboardType: TextInputType.number,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                final port = int.tryParse(controller.text);
                if (port != null && port > 0 && port <= 65535) {
                  context.read<AppConfigProvider>().updateConfigWithObject(
                        config.copyWith(serverPort: port),
                      );
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请输入有效的端口号 (1-65535)')),
                  );
                }
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
  }

  void _showEditVideoQualityDialog(AppConfig config) {
    VideoQuality selectedQuality = config.videoQuality;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('视频质量'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: VideoQuality.values.map((quality) {
                  return RadioListTile<VideoQuality>(
                    title: Text(_getVideoQualityText(quality)),
                    value: quality,
                    groupValue: selectedQuality,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          selectedQuality = value;
                        });
                      }
                    },
                  );
                }).toList(),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('取消'),
                ),
                ElevatedButton(
                  onPressed: () {
                    context.read<AppConfigProvider>().updateConfigWithObject(
                          config.copyWith(videoQuality: selectedQuality),
                        );
                    Navigator.of(context).pop();
                  },
                  child: const Text('保存'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showEditStoragePathDialog(AppConfig config) {
    final controller = TextEditingController(text: config.storagePath);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('存储位置'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: '存储位置',
              hintText: '请输入存储位置',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                if (controller.text.isNotEmpty) {
                  context.read<AppConfigProvider>().updateConfigWithObject(
                        config.copyWith(storagePath: controller.text),
                      );
                  Navigator.of(context).pop();
                }
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
  }

  void _showEditMaxStorageSizeDialog(AppConfig config) {
    final controller =
        TextEditingController(text: config.maxStorageSize.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('最大存储空间 (MB)'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: '最大存储空间',
              hintText: '请输入最大存储空间 (MB)',
            ),
            keyboardType: TextInputType.number,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                final size = int.tryParse(controller.text);
                if (size != null && size > 0) {
                  context.read<AppConfigProvider>().updateConfigWithObject(
                        config.copyWith(maxStorageSize: size),
                      );
                  Navigator.of(context).pop();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('请输入有效的存储空间大小')),
                  );
                }
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
  }

  void _showResetSettingsConfirmation() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('重置设置'),
          content: const Text('确定要重置所有设置吗？此操作不可撤销。'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<AppConfigProvider>().resetToDefaults();
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('设置已重置')),
                );
              },
              child: const Text('确定'),
            ),
          ],
        );
      },
    );
  }
}

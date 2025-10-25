import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/alert_rule.dart';
import '../models/monitor_event.dart';
import '../services/notification_service.dart';
import '../widgets/device_selector.dart';

class AlertRuleScreen extends StatefulWidget {
  const AlertRuleScreen({super.key});

  @override
  State<AlertRuleScreen> createState() => _AlertRuleScreenState();
}

class _AlertRuleScreenState extends State<AlertRuleScreen> {
  @override
  void initState() {
    super.initState();
    // 确保在初始化时获取最新的警报规则
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationService>().loadAlertRules();
    });
  }

  @override
  Widget build(BuildContext context) {
    final notificationService = context.watch<NotificationService>();
    final alertRules = notificationService.alertRules;

    return Scaffold(
      appBar: AppBar(
        title: const Text('警报规则'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              _showAddRuleDialog();
            },
            tooltip: '添加规则',
          ),
        ],
      ),
      body: alertRules.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              itemCount: alertRules.length,
              itemBuilder: (context, index) {
                final rule = alertRules[index];
                return _buildRuleItem(rule);
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.rule,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            '没有警报规则',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              _showAddRuleDialog();
            },
            child: const Text('添加警报规则'),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleItem(AlertRule rule) {
    final notificationService = context.read<NotificationService>();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getEventTypeColor(rule.eventType),
          child: Icon(
            _getEventTypeIcon(rule.eventType),
            color: Colors.white,
          ),
        ),
        title: Text(rule.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(rule.description),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  rule.isEnabled ? Icons.check_circle : Icons.cancel,
                  size: 16,
                  color: rule.isEnabled ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 4),
                Text(
                  rule.isEnabled ? '已启用' : '已禁用',
                  style: TextStyle(
                    fontSize: 12,
                    color: rule.isEnabled ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: rule.isEnabled,
              onChanged: (value) {
                notificationService.updateAlertRule(
                  rule.copyWith(isEnabled: value),
                );
              },
            ),
            PopupMenuButton(
              icon: const Icon(Icons.more_vert),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Text('编辑'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('删除'),
                ),
              ],
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditRuleDialog(rule);
                } else if (value == 'delete') {
                  _showDeleteRuleConfirmation(rule);
                }
              },
            ),
          ],
        ),
        onTap: () {
          _showEditRuleDialog(rule);
        },
      ),
    );
  }

  Color _getEventTypeColor(EventType eventType) {
    switch (eventType) {
      case EventType.motion:
        return Colors.orange;
      case EventType.recording:
        return Colors.red;
      case EventType.connection:
        return Colors.blue;
      case EventType.disconnection:
        return Colors.grey;
      case EventType.error:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getEventTypeIcon(EventType eventType) {
    switch (eventType) {
      case EventType.motion:
        return Icons.motion_photos_on;
      case EventType.recording:
        return Icons.fiber_manual_record;
      case EventType.connection:
        return Icons.link;
      case EventType.disconnection:
        return Icons.link_off;
      case EventType.error:
        return Icons.error;
      default:
        return Icons.help;
    }
  }

  void _showAddRuleDialog() {
    _showRuleDialog();
  }

  void _showEditRuleDialog(AlertRule rule) {
    _showRuleDialog(rule: rule);
  }

  void _showRuleDialog({AlertRule? rule}) {
    final notificationService = context.read<NotificationService>();
    final isEditing = rule != null;
    final titleController = TextEditingController(text: rule?.title ?? '');
    final descriptionController =
        TextEditingController(text: rule?.description ?? '');
    EventType? selectedEventType = rule?.eventType;
    String? selectedDeviceId = rule?.deviceId;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(isEditing ? '编辑警报规则' : '添加警报规则'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: '标题',
                    hintText: '输入警报规则标题',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '请输入标题';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: '描述',
                    hintText: '输入警报规则描述',
                  ),
                  maxLines: 3,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return '请输入描述';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<EventType>(
                  value: selectedEventType,
                  decoration: const InputDecoration(
                    labelText: '事件类型',
                  ),
                  items: EventType.values.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(_getEventTypeName(type)),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedEventType = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return '请选择事件类型';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedDeviceId,
                  decoration: const InputDecoration(
                    labelText: '设备',
                    hintText: '选择设备（可选）',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('所有设备'),
                    ),
                    // 这里应该从设备提供者获取设备列表
                    // 为了简化，这里使用静态数据
                    const DropdownMenuItem(
                      value: 'all',
                      child: Text('所有设备'),
                    ),
                    const DropdownMenuItem(
                      value: 'camera1',
                      child: Text('摄像头1'),
                    ),
                    const DropdownMenuItem(
                      value: 'camera2',
                      child: Text('摄像头2'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      selectedDeviceId = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                if (titleController.text.isNotEmpty &&
                    descriptionController.text.isNotEmpty &&
                    selectedEventType != null) {
                  final newRule = AlertRule(
                    id: rule?.id ??
                        DateTime.now().millisecondsSinceEpoch.toString(),
                    title: titleController.text,
                    description: descriptionController.text,
                    eventType: selectedEventType!,
                    deviceId: selectedDeviceId,
                    isEnabled: rule?.isEnabled ?? true,
                    createdAt: rule?.createdAt ?? DateTime.now(),
                  );

                  if (isEditing) {
                    notificationService.updateAlertRule(newRule);
                  } else {
                    notificationService.addAlertRule(newRule);
                  }

                  Navigator.pop(context);
                }
              },
              child: Text(isEditing ? '保存' : '添加'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteRuleConfirmation(AlertRule rule) {
    final notificationService = context.read<NotificationService>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除警报规则 "${rule.title}" 吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              notificationService.deleteAlertRule(rule.id);
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  String _getEventTypeName(EventType eventType) {
    switch (eventType) {
      case EventType.motion:
        return '运动检测';
      case EventType.recording:
        return '录制事件';
      case EventType.connection:
        return '连接事件';
      case EventType.disconnection:
        return '断开连接';
      case EventType.error:
        return '错误事件';
      default:
        return '未知事件';
    }
  }
}

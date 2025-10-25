import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/providers.dart';

class MonitorStatusIndicator extends StatefulWidget {
  const MonitorStatusIndicator({super.key});

  @override
  State<MonitorStatusIndicator> createState() => _MonitorStatusIndicatorState();
}

class _MonitorStatusIndicatorState extends State<MonitorStatusIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _animationController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MonitorDeviceProvider>(
      builder: (context, provider, child) {
        final isMonitoring = provider.isCurrentlyMonitoring();
        final device = provider.getCurrentMonitorDevice();

        return Card(
          margin: const EdgeInsets.all(8.0),
          elevation: 4.0,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: isMonitoring ? Colors.red : Colors.grey,
                            shape: BoxShape.circle,
                            boxShadow: isMonitoring
                                ? [
                                    BoxShadow(
                                      color: Colors.red.withValues(
                                          alpha: _pulseAnimation.value),
                                      blurRadius: 8.0,
                                      spreadRadius: 2.0,
                                    ),
                                  ]
                                : null,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '监控状态',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const Spacer(),
                    Text(
                      isMonitoring ? '监控中' : '未监控',
                      style: TextStyle(
                        color: isMonitoring ? Colors.red : Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (isMonitoring && device != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8.0),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '设备名称: ${device.name}',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        if (device.description.isNotEmpty)
                          Text(
                            '描述: ${device.description}',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          '流地址: http://${device.ipAddress}:${device.port}/stream',
                          style: const TextStyle(
                            color: Colors.blue,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

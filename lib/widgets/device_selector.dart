import 'package:flutter/material.dart';
import '../models/models.dart';

class DeviceSelector extends StatelessWidget {
  final List<MonitorDevice> devices;
  final MonitorDevice? selectedDevice;
  final Function(MonitorDevice) onDeviceSelected;

  const DeviceSelector({
    super.key,
    required this.devices,
    this.selectedDevice,
    required this.onDeviceSelected,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<MonitorDevice>(
      value: selectedDevice,
      decoration: const InputDecoration(
        labelText: '选择设备',
        border: OutlineInputBorder(),
      ),
      items: devices.map((device) {
        return DropdownMenuItem(
          value: device,
          child: Text(device.name),
        );
      }).toList(),
      onChanged: (device) {
        if (device != null) {
          onDeviceSelected(device);
        }
      },
    );
  }
}
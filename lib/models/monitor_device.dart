enum DeviceType {
  ipCamera,
  webcam,
  nvr,
  dvr,
  mobile,
}

enum DeviceStatus {
  online,
  offline,
  connecting,
  error,
  unknown,
}

class MonitorDevice {
  final String id;
  final String name;
  final String description;
  final String ipAddress;
  final int port;
  final String username;
  final String password;
  final String location;
  final bool isActive;
  final DateTime lastConnected;
  final DeviceType type;
  final DeviceStatus status;
  final bool isEnabled;

  MonitorDevice({
    required this.id,
    required this.name,
    this.description = '',
    required this.ipAddress,
    required this.port,
    this.username = '',
    this.password = '',
    this.location = '',
    this.isActive = false,
    required this.lastConnected,
    this.type = DeviceType.ipCamera,
    this.status = DeviceStatus.unknown,
    this.isEnabled = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'ipAddress': ipAddress,
      'port': port,
      'username': username,
      'password': password,
      'location': location,
      'isActive': isActive,
      'lastConnected': lastConnected.toIso8601String(),
      'type': type.index,
      'status': status.index,
      'isEnabled': isEnabled,
    };
  }

  factory MonitorDevice.fromJson(Map<String, dynamic> json) {
    return MonitorDevice(
      id: json['id'],
      name: json['name'],
      description: json['description'] ?? '',
      ipAddress: json['ipAddress'],
      port: json['port'],
      username: json['username'] ?? '',
      password: json['password'] ?? '',
      location: json['location'] ?? '',
      isActive: json['isActive'] ?? false,
      lastConnected: DateTime.parse(json['lastConnected']),
      type: DeviceType.values[json['type'] ?? 0],
      status: DeviceStatus.values[json['status'] ?? 4],
      isEnabled: json['isEnabled'] ?? true,
    );
  }

  MonitorDevice copyWith({
    String? id,
    String? name,
    String? description,
    String? ipAddress,
    int? port,
    String? username,
    String? password,
    String? location,
    bool? isActive,
    DateTime? lastConnected,
    DeviceType? type,
    DeviceStatus? status,
    bool? isEnabled,
  }) {
    return MonitorDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      ipAddress: ipAddress ?? this.ipAddress,
      port: port ?? this.port,
      username: username ?? this.username,
      password: password ?? this.password,
      location: location ?? this.location,
      isActive: isActive ?? this.isActive,
      lastConnected: lastConnected ?? this.lastConnected,
      type: type ?? this.type,
      status: status ?? this.status,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}
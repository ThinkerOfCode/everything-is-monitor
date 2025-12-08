import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'screens/camera_screen.dart';
import 'screens/video_list_screen.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    cameras = await availableCameras();
  } on CameraException catch (e) {
    print('Error in fetching the cameras: $e');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '监控录制应用',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  DeviceOrientation _currentOrientation = DeviceOrientation.portraitUp;

  @override
  void initState() {
    super.initState();
    _setupDeviceOrientation();
    // 锁定应用为竖屏模式
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    // 恢复设备方向设置
    SystemChrome.setPreferredOrientations([]);
    super.dispose();
  }

  void _setupDeviceOrientation() {
    // 监听加速度传感器，自动检测设备方向
    _accelerometerSubscription = accelerometerEvents.listen((event) {
      DeviceOrientation newOrientation = _detectOrientation(event);
      if (newOrientation != _currentOrientation) {
        setState(() {
          _currentOrientation = newOrientation;
        });
      }
    });
  }

  DeviceOrientation _detectOrientation(AccelerometerEvent event) {
    final double x = event.x;
    final double y = event.y;

    // 根据加速度值检测设备方向
    if (y.abs() > x.abs()) {
      if (y > 0) {
        return DeviceOrientation.portraitUp;
      } else {
        return DeviceOrientation.portraitDown;
      }
    } else {
      if (x > 0) {
        return DeviceOrientation.landscapeRight;
      } else {
        return DeviceOrientation.landscapeLeft;
      }
    }
  }

  int _getRotationQuarterTurns() {
    // 根据设备方向返回旋转的四分之一圈数
    switch (_currentOrientation) {
      case DeviceOrientation.portraitUp:
        return 0;
      case DeviceOrientation.landscapeLeft:
        return 3; // 逆时针90度
      case DeviceOrientation.portraitDown:
        return 2;
      case DeviceOrientation.landscapeRight:
        return 1; // 顺时针90度
      default:
        return 0;
    }
  }

  final List<Widget> _screens = [
    CameraScreen(cameras: cameras),
    const VideoListScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        height: 60,
        color: Colors.white,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 录制Tab - 固定宽度
            SizedBox(
              width: 120,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _currentIndex = 0;
                  });
                },
                child: Container(
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: 60,
                    child: RotatedBox(
                      quarterTurns: _getRotationQuarterTurns(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.videocam,
                            color:
                                _currentIndex == 0 ? Colors.blue : Colors.grey,
                            size: 24,
                          ),
                          Text(
                            '录制',
                            style: TextStyle(
                              color: _currentIndex == 0
                                  ? Colors.blue
                                  : Colors.grey,
                              fontSize: 12,
                              overflow: TextOverflow.visible,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 回看Tab - 固定宽度
            SizedBox(
              width: 120,
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _currentIndex = 1;
                  });
                },
                child: Container(
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: 60,
                    child: RotatedBox(
                      quarterTurns: _getRotationQuarterTurns(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.video_library,
                            color:
                                _currentIndex == 1 ? Colors.blue : Colors.grey,
                            size: 24,
                          ),
                          Text(
                            '回看',
                            style: TextStyle(
                              color: _currentIndex == 1
                                  ? Colors.blue
                                  : Colors.grey,
                              fontSize: 12,
                              overflow: TextOverflow.visible,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class CameraScreen extends StatefulWidget {
  final List<CameraDescription> cameras;

  const CameraScreen({super.key, required this.cameras});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? controller;
  bool isRecording = false;
  bool isCameraInitialized = false;
  String? videoPath;

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.camera,
      Permission.microphone,
      Permission.storage,
    ].request();

    if (statuses[Permission.camera]!.isGranted &&
        statuses[Permission.microphone]!.isGranted) {
      _initializeCamera();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('需要相机和麦克风权限才能录制视频')),
      );
    }
  }

  Future<void> _initializeCamera() async {
    if (widget.cameras.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('未找到可用相机')),
      );
      return;
    }

    controller = CameraController(
      widget.cameras[0],
      ResolutionPreset.high,
      enableAudio: true,
    );

    try {
      await controller!.initialize();
      setState(() {
        isCameraInitialized = true;
      });
    } catch (e) {
      print('Error initializing camera: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('相机初始化失败: $e')),
      );
    }
  }

  Future<void> _startRecording() async {
    if (controller == null || !controller!.value.isInitialized) {
      return;
    }

    if (controller!.value.isRecordingVideo) {
      return;
    }

    try {
      // 确保视频目录存在
      final Directory appDirectory = await getApplicationDocumentsDirectory();
      final String videoDirectory = '${appDirectory.path}/Videos';
      await Directory(videoDirectory).create(recursive: true);
      
      // 使用自定义文件路径进行录制
      final String currentTime = DateTime.now().millisecondsSinceEpoch.toString();
      final String filePath = '$videoDirectory/video_$currentTime.mp4';

      await controller!.startVideoRecording();
      
      setState(() {
        isRecording = true;
        videoPath = filePath;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('开始录制...')),
      );
    } catch (e) {
      print('Error starting recording: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('开始录制失败: $e')),
      );
    }
  }

  Future<void> _stopRecording() async {
    if (controller == null || !controller!.value.isRecordingVideo) {
      return;
    }

    try {
      // 停止录制并获取录制的视频文件
      final XFile videoFile = await controller!.stopVideoRecording();
      
      // 如果之前设置了自定义路径，将文件移动到指定位置
      if (videoPath != null) {
        final File recordedFile = File(videoFile.path);
        final File targetFile = File(videoPath!);
        
        if (await recordedFile.exists()) {
          await recordedFile.copy(targetFile.path);
          await recordedFile.delete(); // 删除原始文件
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('视频已保存到: $videoPath')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('视频已保存到: ${videoFile.path}')),
        );
      }
      
      setState(() {
        isRecording = false;
        videoPath = null; // 重置路径
      });
    } catch (e) {
      print('Error stopping recording: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('停止录制失败: $e')),
      );
      setState(() {
        isRecording = false;
        videoPath = null;
      });
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!isCameraInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('监控录制'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              color: Colors.black,
              child: CameraPreview(controller!),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.grey[900],
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FloatingActionButton(
                  onPressed: isRecording ? _stopRecording : _startRecording,
                  backgroundColor: isRecording ? Colors.red : Colors.blue,
                  child: Icon(
                    isRecording ? Icons.stop : Icons.videocam,
                    size: 30,
                    color: Colors.white,
                  ),
                ),
                if (isRecording) ...[
                  const SizedBox(width: 20),
                  const Text(
                    '录制中...',
                    style: TextStyle(color: Colors.red, fontSize: 16),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
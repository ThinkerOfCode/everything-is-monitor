import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import '../providers/camera_provider.dart';

class LiveMonitorScreen extends StatefulWidget {
  const LiveMonitorScreen({super.key});

  @override
  State<LiveMonitorScreen> createState() => _LiveMonitorScreenState();
}

class _LiveMonitorScreenState extends State<LiveMonitorScreen> {
  @override
  void initState() {
    super.initState();
    // 初始化相机
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CameraProvider>().initializeCameras();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CameraProvider>(
      builder: (context, cameraProvider, child) {
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                // 相机预览区域
                Expanded(
                  child: Container(
                    width: double.infinity,
                    color: Colors.black,
                    child: _buildCameraPreview(cameraProvider),
                  ),
                ),
                // 控制按钮区域
                Container(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // 切换相机按钮
                      IconButton(
                        onPressed: cameraProvider.isInitialized
                            ? () => cameraProvider.switchCamera()
                            : null,
                        icon: const Icon(
                          Icons.flip_camera_android,
                          color: Colors.white,
                          size: 30,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.blue,
                        ),
                      ),
                      // 录制/停止按钮
                      IconButton(
                        onPressed: cameraProvider.isInitialized
                            ? () {
                                if (cameraProvider.isRecording) {
                                  cameraProvider.stopRecording();
                                } else {
                                  cameraProvider.startRecording();
                                }
                              }
                            : null,
                        icon: Icon(
                          cameraProvider.isRecording
                              ? Icons.stop
                              : Icons.fiber_manual_record,
                          color: Colors.white,
                          size: 30,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: cameraProvider.isRecording
                              ? Colors.red
                              : Colors.green,
                        ),
                      ),
                      // 刷新按钮
                      IconButton(
                        onPressed: () => cameraProvider.initializeCameras(),
                        icon: const Icon(
                          Icons.refresh,
                          color: Colors.white,
                          size: 30,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
                // 状态信息
                Container(
                  padding: const EdgeInsets.all(16.0),
                  color: Colors.black.withValues(alpha: 0.7),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        cameraProvider.isRecording
                            ? Icons.fiber_manual_record
                            : Icons.videocam,
                        color: cameraProvider.isRecording
                            ? Colors.red
                            : Colors.green,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        cameraProvider.isRecording ? '正在录制...' : '实时监控',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCameraPreview(CameraProvider cameraProvider) {
    if (!cameraProvider.isInitialized) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            SizedBox(height: 16),
            Text(
              '正在初始化相机...',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      );
    }

    if (cameraProvider.cameraController == null) {
      return const Center(
        child: Text(
          '无法访问相机',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    return ClipRect(
      child: Transform.scale(
        scale: cameraProvider.cameraController!.value.aspectRatio /
            MediaQuery.of(context).size.aspectRatio,
        child: Center(
          child: AspectRatio(
            aspectRatio: cameraProvider.cameraController!.value.aspectRatio,
            child: CameraPreview(cameraProvider.cameraController!),
          ),
        ),
      ),
    );
  }
}
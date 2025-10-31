import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import 'package:intl/intl.dart';
import '../providers/camera_provider.dart';
import '../services/video_service.dart';

class VideoMonitorScreen extends StatefulWidget {
  const VideoMonitorScreen({super.key});

  @override
  State<VideoMonitorScreen> createState() => _VideoMonitorScreenState();
}

class _VideoMonitorScreenState extends State<VideoMonitorScreen> {
  @override
  void initState() {
    super.initState();
    // 初始化相机
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CameraProvider>(context, listen: false).initializeCameras();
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
                  flex: 3,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      border: Border.all(color: Colors.grey),
                    ),
                    child: cameraProvider.isInitialized
                        ? CameraPreview(cameraProvider.cameraController!)
                        : const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                                SizedBox(height: 16),
                                Text(
                                  '正在初始化相机...',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),

                // 控制按钮区域
                Expanded(
                  flex: 1,
                  child: Container(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 状态信息
                        Container(
                          padding: const EdgeInsets.all(12.0),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                cameraProvider.isRecording || cameraProvider.isChunkedRecording
                                    ? Icons.fiber_manual_record
                                    : Icons.videocam,
                                color: cameraProvider.isRecording || cameraProvider.isChunkedRecording
                                    ? Colors.red
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                cameraProvider.isRecording || cameraProvider.isChunkedRecording
                                    ? '录制中...' 
                                    : cameraProvider.chunkPaths.isNotEmpty
                                        ? '已录制 ${cameraProvider.chunkPaths.length} 个分片'
                                        : '准备就绪',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: cameraProvider.isRecording || cameraProvider.isChunkedRecording
                                      ? Colors.red
                                      : Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 控制按钮
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // 切换相机按钮
                            IconButton(
                              onPressed: cameraProvider.isInitialized
                                  ? () => cameraProvider.switchCamera()
                                  : null,
                              icon: const Icon(Icons.flip_camera_ios),
                              iconSize: 36,
                              color: Colors.blue,
                            ),

                            // 录制/停止按钮
                            GestureDetector(
                              onTap: cameraProvider.isInitialized
                                  ? () {
                                      if (cameraProvider.isRecording || cameraProvider.isChunkedRecording) {
                                        _stopRecording();
                                      } else {
                                        _startRecording();
                                      }
                                    }
                                  : null,
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: cameraProvider.isRecording || cameraProvider.isChunkedRecording
                                      ? Colors.red
                                      : Colors.red,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 4,
                                  ),
                                ),
                                child: Icon(
                                  cameraProvider.isRecording || cameraProvider.isChunkedRecording
                                      ? Icons.stop
                                      : Icons.fiber_manual_record,
                                  color: Colors.white,
                                  size: 40,
                                ),
                              ),
                            ),

                            // 占位空间，保持录制按钮居中
                            const SizedBox(width: 68),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 开始录制
  Future<void> _startRecording() async {
    final cameraProvider = Provider.of<CameraProvider>(context, listen: false);

    try {
      // 使用分片录制功能
      await cameraProvider.startChunkedRecording(
        sessionPrefix: 'monitoring',
      );

      // 显示录制开始的提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('开始分片录制视频，每个分片128MB'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('录制失败: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // 停止录制
  Future<void> _stopRecording() async {
    final cameraProvider = Provider.of<CameraProvider>(context, listen: false);

    try {
      // 停止分片录制
      if (cameraProvider.isChunkedRecording) {
        await cameraProvider.stopChunkedRecording();
      } else if (cameraProvider.isRecording) {
        await cameraProvider.stopRecording();
      }

      if (mounted) {
        // 显示保存成功的提示
        final chunkCount = cameraProvider.chunkPaths.length;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('录制完成，已保存 $chunkCount 个视频分片'),
            backgroundColor: Colors.green,
            action: SnackBarAction(
              label: '查看',
              textColor: Colors.white,
              onPressed: () {
                // 切换到视频回放页面
                DefaultTabController.of(context)?.animateTo(1);
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('保存失败: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

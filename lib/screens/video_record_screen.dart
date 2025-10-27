import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import 'package:intl/intl.dart';
import '../providers/camera_provider.dart';
import '../services/video_service.dart';
import 'video_playback_screen.dart';

class VideoRecordScreen extends StatefulWidget {
  const VideoRecordScreen({super.key});

  @override
  State<VideoRecordScreen> createState() => _VideoRecordScreenState();
}

class _VideoRecordScreenState extends State<VideoRecordScreen> {
  final VideoService _videoService = VideoService();
  List<String> _recordedVideos = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadRecordedVideos();
    // 初始化相机
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CameraProvider>().initializeCameras();
    });
  }

  Future<void> _loadRecordedVideos() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final videos = await _videoService.getRecordedVideos();
      setState(() {
        _recordedVideos = videos;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载视频列表失败: $e')),
        );
      }
    }
  }

  Future<void> _saveVideo(String videoPath) async {
    try {
      final savedPath = await _videoService.saveVideo(videoPath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('视频已保存到: $savedPath')),
        );
        // 重新加载视频列表
        _loadRecordedVideos();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存视频失败: $e')),
        );
      }
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CameraProvider>(
      builder: (context, cameraProvider, child) {
        return Scaffold(
          body: Column(
            children: [
              // 相机预览区域
              Expanded(
                flex: 2,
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
                          ? () async {
                              if (cameraProvider.isRecording) {
                                await cameraProvider.stopRecording();
                                // 保存录制的视频
                                if (cameraProvider.recordedVideoPath != null) {
                                  await _saveVideo(cameraProvider.recordedVideoPath!);
                                }
                              } else {
                                await cameraProvider.startRecording();
                              }
                            }
                          : null,
                      icon: Icon(
                        cameraProvider.isRecording
                            ? Icons.stop
                            : Icons.fiber_manual_record,
                        color: Colors.white,
                        size: 40,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: cameraProvider.isRecording
                            ? Colors.red
                            : Colors.green,
                        padding: const EdgeInsets.all(16),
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
              // 已录制视频列表
              Expanded(
                flex: 1,
                child: Container(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Text(
                          '已录制视频',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : _recordedVideos.isEmpty
                                ? const Center(
                                    child: Text('暂无录制视频'),
                                  )
                                : ListView.builder(
                                    itemCount: _recordedVideos.length,
                                    itemBuilder: (context, index) {
                                      final videoPath = _recordedVideos[index];
                                      final fileName = videoPath.split('/').last;
                                      
                                      return Card(
                                        margin: const EdgeInsets.symmetric(
                                          vertical: 4.0,
                                          horizontal: 8.0,
                                        ),
                                        child: ListTile(
                                          leading: const Icon(Icons.video_file),
                                          title: Text(fileName),
                                          subtitle: Text(
                                            _formatDateTime(
                                              DateTime.fromMillisecondsSinceEpoch(
                                                int.tryParse(
                                                      fileName
                                                          .replaceAll(RegExp(r'[^0-9]'), '')
                                                          .substring(0, 13),
                                                    ) ??
                                                    0,
                                              ),
                                            ),
                                          ),
                                          trailing: IconButton(
                                            icon: const Icon(Icons.play_arrow),
                                            onPressed: () {
                                              // 导航到视频播放页面
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      VideoPlaybackScreen(
                                                    videoPath: videoPath,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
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
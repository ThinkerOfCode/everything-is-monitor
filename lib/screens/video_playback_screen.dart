import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:intl/intl.dart';
import '../services/video_service.dart';

class VideoPlaybackScreen extends StatefulWidget {
  final String? videoPath;

  const VideoPlaybackScreen({super.key, this.videoPath});

  @override
  State<VideoPlaybackScreen> createState() => _VideoPlaybackScreenState();
}

class _VideoPlaybackScreenState extends State<VideoPlaybackScreen> {
  final VideoService _videoService = VideoService();
  VideoPlayerController? _controller;
  List<String> _recordedVideos = [];
  bool _isLoading = false;
  String? _selectedVideo;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _loadRecordedVideos();
    
    // 如果有传入的视频路径，则选择该视频
    if (widget.videoPath != null) {
      _selectedVideo = widget.videoPath;
      _initializeVideo(_selectedVideo!);
    }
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
        
        // 如果没有选中视频且有视频列表，则默认选择第一个
        if (_selectedVideo == null && videos.isNotEmpty) {
          _selectedVideo = videos.first;
          _initializeVideo(_selectedVideo!);
        }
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

  Future<void> _initializeVideo(String videoPath) async {
    try {
      // 释放之前的控制器
      await _controller?.dispose();
      
      // 创建新的控制器
      _controller = VideoPlayerController.file(File(videoPath));
      await _controller!.initialize();
      
      // 添加监听器
      _controller!.addListener(_videoListener);
      
      setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('初始化视频失败: $e')),
        );
      }
    }
  }

  void _videoListener() {
    if (_controller != null) {
      final isPlaying = _controller!.value.isPlaying;
      final position = _controller!.value.position;
      final duration = _controller!.value.duration;
      
      if (isPlaying != _isPlaying || 
          position != _position || 
          duration != _duration) {
        setState(() {
          _isPlaying = isPlaying;
          _position = position;
          _duration = duration;
        });
      }
    }
  }

  void _playPause() {
    if (_controller != null) {
      if (_isPlaying) {
        _controller!.pause();
      } else {
        _controller!.play();
      }
    }
  }

  void _seekTo(double value) {
    if (_controller != null && _duration.inMilliseconds > 0) {
      final position = Duration(milliseconds: (value * _duration.inMilliseconds).round());
      _controller!.seekTo(position);
    }
  }

  Future<void> _deleteVideo(String videoPath) async {
    try {
      await _videoService.deleteVideo(videoPath);
      
      // 如果删除的是当前播放的视频，则停止播放
      if (videoPath == _selectedVideo) {
        await _controller?.dispose();
        _controller = null;
        _selectedVideo = null;
      }
      
      // 重新加载视频列表
      await _loadRecordedVideos();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('视频已删除')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除视频失败: $e')),
        );
      }
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(dateTime);
  }

  @override
  void dispose() {
    _controller?.removeListener(_videoListener);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('视频回看'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRecordedVideos,
          ),
        ],
      ),
      body: Column(
        children: [
          // 视频播放区域
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              color: Colors.black,
              child: _buildVideoPlayer(),
            ),
          ),
          // 视频控制区域
          if (_controller != null)
            Container(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // 进度条
                  Slider(
                    value: _duration.inMilliseconds > 0
                        ? _position.inMilliseconds / _duration.inMilliseconds
                        : 0.0,
                    onChanged: _seekTo,
                  ),
                  // 时间显示
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_formatDuration(_position)),
                      Text(_formatDuration(_duration)),
                    ],
                  ),
                  // 控制按钮
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () {
                          if (_controller != null) {
                            _controller!.seekTo(Duration.zero);
                          }
                        },
                        icon: const Icon(Icons.replay_10),
                        color: Colors.white,
                      ),
                      const SizedBox(width: 20),
                      IconButton(
                        onPressed: _playPause,
                        icon: Icon(
                          _isPlaying ? Icons.pause : Icons.play_arrow,
                        ),
                        iconSize: 50,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 20),
                      IconButton(
                        onPressed: () {
                          if (_controller != null) {
                            _controller!.seekTo(_duration);
                          }
                        },
                        icon: const Icon(Icons.forward_10),
                        color: Colors.white,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          // 视频列表区域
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
                      '视频列表',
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
                                  final isSelected = videoPath == _selectedVideo;
                                  
                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                      vertical: 4.0,
                                      horizontal: 8.0,
                                    ),
                                    color: isSelected ? Colors.blue.shade100 : null,
                                    child: ListTile(
                                      leading: const Icon(Icons.video_file),
                                      title: Text(fileName),
                                      subtitle: FutureBuilder(
                                        future: _videoService.getVideoDate(videoPath),
                                        builder: (context, snapshot) {
                                          if (snapshot.hasData) {
                                            return Text(
                                              _formatDateTime(snapshot.data!),
                                            );
                                          }
                                          return const Text('加载中...');
                                        },
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: Icon(
                                              isSelected ? Icons.pause : Icons.play_arrow,
                                            ),
                                            onPressed: () {
                                              if (!isSelected) {
                                                setState(() {
                                                  _selectedVideo = videoPath;
                                                });
                                                _initializeVideo(videoPath);
                                              } else {
                                                _playPause();
                                              }
                                            },
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete),
                                            onPressed: () => _deleteVideo(videoPath),
                                          ),
                                        ],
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
  }

  Widget _buildVideoPlayer() {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            SizedBox(height: 16),
            Text(
              '请选择要播放的视频',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      );
    }

    return AspectRatio(
      aspectRatio: _controller!.value.aspectRatio,
      child: VideoPlayer(_controller!),
    );
  }
}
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
  bool _isDragging = false; // 标记是否正在拖动进度条
  bool _isSeeking = false; // 标记是否正在跳转视频位置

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
      
      // 检查视频是否播放完毕
      if (duration != null && 
          position.inMilliseconds > 0 && 
          (duration - position).inMilliseconds <= 100) {
        // 视频播放结束，自动播放下一个
        _playNextVideo();
      }
      
      // 只有在非拖动状态下才更新位置，避免与拖动操作冲突
      if (isPlaying != _isPlaying || 
          duration != _duration) {
        setState(() {
          _isPlaying = isPlaying;
          _duration = duration;
          // 只有在非拖动状态下才更新位置
          if (!_isDragging) {
            _position = position;
          }
        });
      } else if (!_isDragging && position != _position) {
        // 只有在非拖动状态下才更新位置
        setState(() {
          _position = position;
        });
      }
    }
  }

  void _playNextVideo() async {
    if (_recordedVideos.isEmpty) return;
    
    // 找到当前视频在列表中的索引
    final currentIndex = _recordedVideos.indexOf(_selectedVideo!);
    
    // 计算下一个视频的索引（循环播放）
    final nextIndex = (currentIndex + 1) % _recordedVideos.length;
    final nextVideoPath = _recordedVideos[nextIndex];
    
    // 播放下一个视频
    setState(() {
      _selectedVideo = nextVideoPath;
    });
    await _initializeVideo(nextVideoPath);
    
    // 初始化完成后自动播放
    if (_controller != null && _controller!.value.isInitialized) {
      _controller!.play();
    }
  }

  void _playPause() async {
    if (_controller != null) {
      if (_isPlaying) {
        _controller!.pause();
      } else {
        // 获取当前视频的实际位置并更新状态
        final currentPosition = _controller!.value.position;
        if (mounted) {
          setState(() {
            _position = currentPosition;
          });
        }
        _controller!.play();
      }
    }
  }

  Future<void> _seekTo(double value) async {
    if (_controller != null && _duration.inMilliseconds > 0) {
      final position = Duration(milliseconds: (value * _duration.inMilliseconds).round());
      
      // 设置加载状态
      setState(() {
        _isSeeking = true;
      });
      
      // 执行实际的跳转操作
      await _controller!.seekTo(position);
      
      // 确保状态同步更新
      if (mounted) {
        setState(() {
          _position = _controller!.value.position; // 使用控制器返回的实际位置
          _isSeeking = false; // 结束加载状态
        });
      }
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
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 视频播放区域
            Container(
              height: MediaQuery.of(context).size.height * 0.4, // 固定高度为屏幕的40%
              width: double.infinity,
              color: Colors.black,
              child: _buildVideoPlayer(),
            ),
            // 视频控制区域
            if (_controller != null)
              Container(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // 进度条和加载指示器
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Slider(
                          value: _duration.inMilliseconds > 0
                              ? _position.inMilliseconds / _duration.inMilliseconds
                              : 0.0,
                          onChanged: (value) {
                            // 拖动过程中实时更新位置
                            if (_duration.inMilliseconds > 0) {
                              final position = Duration(milliseconds: (value * _duration.inMilliseconds).round());
                              setState(() {
                                _position = position;
                              });
                            }
                          },
                          onChangeStart: (value) {
                            // 标记开始拖动
                            setState(() {
                              _isDragging = true;
                            });
                          },
                          onChangeEnd: (value) async {
                            // 标记结束拖动
                            setState(() {
                              _isDragging = false;
                            });
                            // 执行跳转
                            await _seekTo(value);
                          },
                        ),
                        // 加载指示器
                        if (_isSeeking)
                          Positioned(
                            right: 40,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    '加载中...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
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
            Container(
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
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _recordedVideos.isEmpty
                          ? const Center(
                              child: Text('暂无录制视频'),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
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
                                    onTap: () async {
                                      if (!isSelected) {
                                        setState(() {
                                          _selectedVideo = videoPath;
                                        });
                                        await _initializeVideo(videoPath);
                                        
                                        // 初始化完成后自动播放
                                        if (_controller != null && _controller!.value.isInitialized) {
                                          _controller!.play();
                                        }
                                      } else {
                                        _playPause();
                                      }
                                    },
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () => _deleteVideo(videoPath),
                                    ),
                                  ),
                                );
                              },
                            ),
                ],
              ),
            ),
          ],
        ),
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
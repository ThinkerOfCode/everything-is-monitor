import 'dart:io';
import 'dart:async';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:camera/camera.dart';

class VideoService {
  static const int _chunkDurationMinutes = 10; // 每个分片10分钟
  
  // 分片录制控制器
  VideoRecordingController? _recordingController;
  
  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  Future<String> get _videosDir async {
    final path = await _localPath;
    final videosDir = Directory('$path/videos');
    
    if (!await videosDir.exists()) {
      await videosDir.create(recursive: true);
    }
    
    return videosDir.path;
  }

  Future<String> saveVideo(String videoPath) async {
    try {
      final videosDir = await _videosDir;
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'video_$timestamp.mp4';
      final newPath = '$videosDir/$fileName';
      
      final sourceFile = File(videoPath);
      
      // 复制文件到目标位置
      await sourceFile.copy(newPath);
      
      return newPath;
    } catch (e) {
      throw Exception('保存视频失败: $e');
    }
  }

  Future<List<String>> getRecordedVideos() async {
    try {
      final videosDir = await _videosDir;
      final dir = Directory(videosDir);
      
      if (!await dir.exists()) {
        return [];
      }
      
      final files = await dir.list().toList();
      final videoFiles = files
          .where((file) => file.path.endsWith('.mp4'))
          .map((file) => file.path)
          .toList();
      
      // 按修改时间升序排序（最早的在前）
      videoFiles.sort((a, b) {
        final aFile = File(a);
        final bFile = File(b);
        return aFile.statSync().modified.compareTo(bFile.statSync().modified);
      });
      
      return videoFiles;
    } catch (e) {
      throw Exception('获取视频列表失败: $e');
    }
  }

  Future<void> deleteVideo(String videoPath) async {
    try {
      final file = File(videoPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw Exception('删除视频失败: $e');
    }
  }

  Future<String> getVideoSize(String videoPath) async {
    try {
      final file = File(videoPath);
      if (await file.exists()) {
        final bytes = await file.length();
        if (bytes < 1024) {
          return '$bytes B';
        } else if (bytes < 1024 * 1024) {
          return '${(bytes / 1024).toStringAsFixed(2)} KB';
        } else {
          return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
        }
      }
      return '未知';
    } catch (e) {
      return '未知';
    }
  }

  Future<DateTime> getVideoDate(String videoPath) async {
    try {
      final file = File(videoPath);
      if (await file.exists()) {
        return await file.lastModified();
      }
      return DateTime.now();
    } catch (e) {
      return DateTime.now();
    }
  }
  
  // 开始分片录制
  Future<void> startChunkedRecording(CameraController cameraController, {String? sessionPrefix}) async {
    if (cameraController == null || !cameraController.value.isInitialized) {
      throw Exception('相机未初始化');
    }
    
    // 停止之前的录制（如果有）
    await stopChunkedRecording();
    
    // 创建录制控制器
    _recordingController = VideoRecordingController(
      cameraController: cameraController,
      chunkDurationMinutes: _chunkDurationMinutes,
      sessionPrefix: sessionPrefix ?? 'recording',
    );
    
    await _recordingController!.start();
  }
  
  // 停止分片录制
  Future<List<String>> stopChunkedRecording() async {
    if (_recordingController == null) {
      return [];
    }
    
    final videoPaths = await _recordingController!.stop();
    _recordingController = null;
    
    return videoPaths;
  }
  
  // 检查是否正在录制
  bool get isChunkedRecording => _recordingController != null && _recordingController!.isRecording;
  
  // 获取当前录制的视频路径列表
  List<String> get currentChunkPaths => _recordingController?.chunkPaths ?? [];
}

// 视频分片录制控制器
class VideoRecordingController {
  final CameraController cameraController;
  final int chunkDurationMinutes;
  final String sessionPrefix;
  
  bool _isRecording = false;
  Timer? _chunkTimer;
  final List<String> _chunkPaths = [];
  int _currentChunkIndex = 0;
  String? _currentRecordingPath;
  DateTime? _currentChunkStartTime;
  
  VideoRecordingController({
    required this.cameraController,
    required this.chunkDurationMinutes,
    required this.sessionPrefix,
  });
  
  bool get isRecording => _isRecording;
  List<String> get chunkPaths => List.unmodifiable(_chunkPaths);
  
  Future<void> start() async {
    if (_isRecording) return;
    
    _isRecording = true;
    await _startNewChunk();
  }
  
  Future<void> _startNewChunk() async {
    try {
      // 记录当前分片开始时间
      _currentChunkStartTime = DateTime.now();
      
      // 开始录制新的分片
      await cameraController.startVideoRecording();
      _currentRecordingPath = await _generateChunkPath();
      
      // 启动定时器检查录制时间
      _chunkTimer = Timer.periodic(const Duration(seconds: 5), (_) => _checkChunkDuration());
    } catch (e) {
      _isRecording = false;
      throw Exception('开始录制分片失败: $e');
    }
  }
  
  Future<String> _generateChunkPath() async {
    final directory = await getApplicationDocumentsDirectory();
    final videosDir = Directory('${directory.path}/videos');
    
    if (!await videosDir.exists()) {
      await videosDir.create(recursive: true);
    }
    
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = '${sessionPrefix}_${timestamp}_${chunkDurationMinutes}min_chunk_${_currentChunkIndex.toString().padLeft(3, '0')}.mp4';
    final path = '${videosDir.path}/$fileName';
    
    return path;
  }
  
  Future<void> _checkChunkDuration() async {
    if (!_isRecording || _currentChunkStartTime == null) return;
    
    try {
      // 检查当前录制时间
      final now = DateTime.now();
      final duration = now.difference(_currentChunkStartTime!);
      
      // 如果录制时间超过限制，停止当前分片并开始新分片
      if (duration.inMinutes >= chunkDurationMinutes) {
        await _switchToNewChunk();
      }
    } catch (e) {
      // 忽略检查错误，继续录制
      print('检查分片时长失败: $e');
    }
  }
  
  Future<void> _switchToNewChunk() async {
    try {
      // 停止当前录制
      final video = await cameraController.stopVideoRecording();
      
      // 保存当前分片路径
      if (video.path.isNotEmpty) {
        // 将临时文件移动到目标位置
        final sourceFile = File(video.path);
        final targetFile = File(_currentRecordingPath!);
        
        if (await sourceFile.exists()) {
          await sourceFile.rename(targetFile.path);
          _chunkPaths.add(targetFile.path);
        }
      }
      
      // 开始新的分片
      _currentChunkIndex++;
      await _startNewChunk();
    } catch (e) {
      print('切换分片失败: $e');
      // 尝试重新开始录制
      _currentChunkIndex++;
      await _startNewChunk();
    }
  }
  
  Future<List<String>> stop() async {
    if (!_isRecording) return _chunkPaths;
    
    _isRecording = false;
    _chunkTimer?.cancel();
    _chunkTimer = null;
    
    try {
      // 停止当前录制
      final video = await cameraController.stopVideoRecording();
      
      // 保存最后一个分片
      if (video.path.isNotEmpty && _currentRecordingPath != null) {
        final sourceFile = File(video.path);
        final targetFile = File(_currentRecordingPath!);
        
        if (await sourceFile.exists()) {
          await sourceFile.rename(targetFile.path);
          _chunkPaths.add(targetFile.path);
        }
      }
    } catch (e) {
      print('停止录制失败: $e');
    }
    
    return _chunkPaths;
  }
}
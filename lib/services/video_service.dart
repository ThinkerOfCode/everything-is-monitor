import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

class VideoService {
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
      
      // 按修改时间降序排序（最新的在前）
      videoFiles.sort((a, b) {
        final aFile = File(a);
        final bFile = File(b);
        return bFile.statSync().modified.compareTo(aFile.statSync().modified);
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
}
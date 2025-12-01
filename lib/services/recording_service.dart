import 'dart:io';
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:ffmpeg_kit_flutter_full_gpl/ffmpeg_kit.dart';

class RecordingService {
  RecordingService._internal();
  static final RecordingService instance = RecordingService._internal();

  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  final ValueNotifier<bool> recording = ValueNotifier<bool>(false);
  bool _initialized = false;
  String? _targetPath;
  DeviceOrientation? _lockedOrientation;
  Timer? _chunkTimer;
  final Duration _chunkDuration = const Duration(minutes: 10);
  bool _serviceActive = false;
  String? _videoDirPath;
  String? _currentSegmentLabel;

  CameraController? get controller => _controller;
  bool get isInitialized =>
      _initialized && (_controller?.value.isInitialized ?? false);

  Future<void> ensureInitialized(List<CameraDescription> cameras) async {
    if (_initialized &&
        _controller != null &&
        _controller!.value.isInitialized) {
      return;
    }
    _cameras = cameras;
    if (_cameras.isEmpty) {
      throw Exception('no camera');
    }
    final statuses = await [
      Permission.camera,
      Permission.microphone,
      Permission.storage,
    ].request();
    if (!(statuses[Permission.camera]!.isGranted &&
        statuses[Permission.microphone]!.isGranted)) {
      throw Exception('permissions not granted');
    }
    _controller = CameraController(
      _cameras[0],
      ResolutionPreset.high,
      enableAudio: true,
    );
    await _controller!.initialize();
    _initialized = true;

    // 初始化时解锁方向，让相机跟随设备方向
    await _controller!.unlockCaptureOrientation();
  }

  Future<void> startRecording() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception('controller not initialized');
    }
    if (_controller!.value.isRecordingVideo) {
      return;
    }
    final appDir = await getApplicationDocumentsDirectory();
    _videoDirPath = '${appDir.path}/Videos';
    await Directory(_videoDirPath!).create(recursive: true);
    _serviceActive = true;
    await _startNewSegment();
    _scheduleRotation();
  }

  Future<String?> stopRecording() async {
    if (_controller == null || !_controller!.value.isRecordingVideo) {
      return null;
    }
    _serviceActive = false;
    _chunkTimer?.cancel();
    _chunkTimer = null;

    // 保存当前片段的标签，用于水印
    final currentLabel = _currentSegmentLabel;

    final xfile = await _controller!.stopVideoRecording();
    String? savedPath;
    if (_targetPath != null) {
      final recordedFile = File(xfile.path);
      final targetFile = File(_targetPath!);
      if (await recordedFile.exists()) {
        await recordedFile.copy(targetFile.path);
        await recordedFile.delete();
        savedPath = _targetPath;
      } else {
        savedPath = xfile.path;
      }
    } else {
      savedPath = xfile.path;
    }

    // 应用水印，确保手动停止录制的视频也有水印
    if (savedPath != null && currentLabel != null) {
      await _applyWatermark(savedPath, currentLabel);
    }

    recording.value = false;
    _targetPath = null;
    return savedPath;
  }

  Future<void> setOrientation(DeviceOrientation? orientation) async {
    if (_controller == null) return;
    if (orientation == null) {
      await _controller!.unlockCaptureOrientation();
      _lockedOrientation = null;
    } else {
      await _controller!.lockCaptureOrientation(orientation);
      _lockedOrientation = orientation;
    }
  }

  Future<void> dispose() async {
    try {
      if (_controller != null) {
        await _controller!.dispose();
      }
    } finally {
      _controller = null;
      _initialized = false;
      recording.value = false;
      _targetPath = null;
      _lockedOrientation = null;
      _chunkTimer?.cancel();
      _chunkTimer = null;
      _serviceActive = false;
      _videoDirPath = null;
    }
  }

  Future<void> _startNewSegment() async {
    if (_controller == null) return;
    final currentTime = DateTime.now().millisecondsSinceEpoch.toString();
    _targetPath = '$_videoDirPath/video_$currentTime.mp4';
    _currentSegmentLabel = _formatDateTime(DateTime.now());
    await _controller!.startVideoRecording();
    recording.value = true;
  }

  Future<String?> _stopCurrentSegment() async {
    if (_controller == null || !_controller!.value.isRecordingVideo) {
      return null;
    }
    final xfile = await _controller!.stopVideoRecording();
    String? savedPath;
    if (_targetPath != null) {
      final recordedFile = File(xfile.path);
      final targetFile = File(_targetPath!);
      if (await recordedFile.exists()) {
        await recordedFile.copy(targetFile.path);
        await recordedFile.delete();
        savedPath = _targetPath;
      } else {
        savedPath = xfile.path;
      }
    } else {
      savedPath = xfile.path;
    }
    return savedPath;
  }

  void _scheduleRotation() {
    _chunkTimer?.cancel();
    _chunkTimer = Timer(_chunkDuration, () async {
      if (!_serviceActive) {
        return;
      }
      if (_controller == null || !_controller!.value.isInitialized) {
        _scheduleRotation();
        return;
      }
      String? labelForStopped;
      String? savedPath;
      if (_controller!.value.isRecordingVideo) {
        labelForStopped = _currentSegmentLabel;
        savedPath = await _stopCurrentSegment();
      }
      await _startNewSegment();
      if (savedPath != null && labelForStopped != null) {
        _applyWatermark(savedPath, labelForStopped);
      }
      _scheduleRotation();
    });
  }

  String _formatDateTime(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return "$y/$m/$d $hh:$mm:$ss";
  }

  Future<void> _applyWatermark(String inputPath, String label) async {
    try {
      final dir = File(inputPath).parent;
      final tmpPath =
          '${dir.path}/wm_${DateTime.now().millisecondsSinceEpoch}.mp4';
      String fontOpt = '';

      // 尝试不同的字体路径，提高兼容性
      final fontPaths = [
        '/system/fonts/Roboto-Regular.ttf',
        '/system/fonts/DroidSans.ttf',
        '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', // Linux
        '/Library/Fonts/Arial.ttf', // macOS
      ];

      for (var path in fontPaths) {
        final fontFile = File(path);
        if (fontFile.existsSync()) {
          fontOpt = ":fontfile='$path'";
          break;
        }
      }

      // 确保标签包含日期时间信息
      final safeLabel = label.replaceAll("'", "\u2019");

      // 根据当前锁定的方向，确定视频的旋转角度
      int rotate = 0;
      if (_lockedOrientation != null) {
        switch (_lockedOrientation!) {
          case DeviceOrientation.portraitUp:
            rotate = 0;
            break;
          case DeviceOrientation.portraitDown:
            rotate = 180;
            break;
          case DeviceOrientation.landscapeRight:
            rotate = 90;
            break;
          case DeviceOrientation.landscapeLeft:
            rotate = 270;
            break;
          default:
            rotate = 0;
        }
      }

      // 构建FFmpeg命令，同时处理水印和视频旋转
      final List<String> filters = [];

      // 添加水印滤镜
      filters.add(
          'drawtext=text=$safeLabel${fontOpt}:fontcolor=white:fontsize=24:x=10:y=10:box=1:boxcolor=black@0.4:boxborderw=6');

      // 如果需要旋转，添加旋转滤镜
      if (rotate != 0) {
        filters.add('transpose=rotate=$rotate');
      }

      // 构建完整的滤镜链
      final filterChain = filters.join(',');

      // 构建完整的FFmpeg命令
      final cmd = [
        '-y',
        '-i',
        inputPath,
        '-vf',
        filterChain,
        '-c:v',
        'libx264', // 使用H.264编码器确保兼容性
        '-crf',
        '23', // 视频质量
        '-preset',
        'medium', // 编码速度/质量平衡
        '-c:a',
        'copy', // 复制音频流，不重新编码
        tmpPath
      ].join(' ');

      // 执行FFmpeg命令并获取结果
      final session = await FFmpegKit.execute(cmd);
      final returnCode = await session.getReturnCode();

      if (returnCode?.getValue() == 0) {
        final tmpFile = File(tmpPath);
        if (await tmpFile.exists()) {
          final orig = File(inputPath);
          await orig.delete();
          await tmpFile.rename(inputPath);
        }
      } else {
        // 如果FFmpeg命令失败，记录错误信息
        final logs = await session.getAllLogsAsString();
        print('FFmpeg watermark failed: $logs');
      }
    } catch (e) {
      print('Error applying watermark: $e');
    }
  }
}

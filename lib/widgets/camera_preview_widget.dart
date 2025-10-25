import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../services/camera_service.dart';

class CameraPreviewWidget extends StatefulWidget {
  final CameraDescription camera;
  final Function(String)? onVideoRecorded;
  final Function()? onRecordingStarted;
  final Function()? onRecordingStopped;

  const CameraPreviewWidget({
    super.key,
    required this.camera,
    this.onVideoRecorded,
    this.onRecordingStarted,
    this.onRecordingStopped,
  });

  @override
  _CameraPreviewWidgetState createState() => _CameraPreviewWidgetState();
}

class _CameraPreviewWidgetState extends State<CameraPreviewWidget> {
  final CameraService _cameraService = CameraService();
  bool _isRecording = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _cameraService.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    await _cameraService.initializeCamera(widget.camera);
    if (mounted) {
      setState(() {
        _isInitialized = _cameraService.isInitialized;
      });
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final videoPath = await _cameraService.stopRecording();
      if (videoPath != null) {
        widget.onVideoRecorded?.call(videoPath);
      }
      widget.onRecordingStopped?.call();
    } else {
      await _cameraService.startRecording();
      widget.onRecordingStarted?.call();
    }

    if (mounted) {
      setState(() {
        _isRecording = _cameraService.isRecording;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(_cameraService.controller!),
        Positioned(
          bottom: 20,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FloatingActionButton(
                onPressed: _toggleRecording,
                backgroundColor: _isRecording ? Colors.red : Colors.white,
                child: Icon(
                  _isRecording ? Icons.stop : Icons.fiber_manual_record,
                  color: _isRecording ? Colors.white : Colors.red,
                ),
              ),
            ],
          ),
        ),
        if (_isRecording)
          Positioned(
            top: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.fiber_manual_record,
                        color: Colors.white, size: 16),
                    SizedBox(width: 8),
                    Text(
                      '录制中',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

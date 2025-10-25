import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/models.dart';
import '../services/streaming_service.dart';

class StreamPlayerWidget extends StatefulWidget {
  final MonitorStream stream;
  final bool autoPlay;
  final bool showControls;
  final double? width;
  final double? height;
  final VoidCallback? onStreamConnected;
  final VoidCallback? onStreamDisconnected;
  final Function(String)? onStreamError;

  const StreamPlayerWidget({
    super.key,
    required this.stream,
    this.autoPlay = true,
    this.showControls = true,
    this.width,
    this.height,
    this.onStreamConnected,
    this.onStreamDisconnected,
    this.onStreamError,
  });

  @override
  _StreamPlayerWidgetState createState() => _StreamPlayerWidgetState();
}

class _StreamPlayerWidgetState extends State<StreamPlayerWidget> {
  final StreamingService _streamingService = StreamingService();
  VideoPlayerController? _videoPlayerController;
  WebSocketChannel? _webSocketChannel;
  StreamSubscription? _streamSubscription;
  bool _isConnecting = false;
  bool _isConnected = false;
  bool _hasError = false;
  String _errorMessage = '';
  Uint8List? _currentFrame;
  Timer? _connectionRetryTimer;
  int _retryCount = 0;
  final int _maxRetryCount = 3;

  @override
  void initState() {
    super.initState();
    _initializeStream();
  }

  @override
  void dispose() {
    _disposeStream();
    super.dispose();
  }

  @override
  void didUpdateWidget(StreamPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stream.id != widget.stream.id) {
      _disposeStream();
      _initializeStream();
    }
  }

  Future<void> _initializeStream() async {
    setState(() {
      _isConnecting = true;
      _hasError = false;
      _errorMessage = '';
    });

    try {
      bool connected = false;

      switch (widget.stream.streamType) {
        case StreamType.hls:
          connected = await _initializeHlsStream();
          break;
        case StreamType.rtmp:
          connected = await _initializeRtmpStream();
          break;
        case StreamType.websocket:
          connected = await _initializeWebSocketStream();
          break;
        case StreamType.webrtc:
          connected = await _initializeWebRtcStream();
          break;
      }

      if (connected) {
        setState(() {
          _isConnecting = false;
          _isConnected = true;
        });
        widget.onStreamConnected?.call();
      } else {
        _handleStreamError('无法连接到流媒体');
      }
    } catch (e) {
      _handleStreamError('连接流媒体时发生错误: $e');
    }
  }

  Future<bool> _initializeHlsStream() async {
    try {
      _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(widget.stream.streamUrl),
      );

      await _videoPlayerController!.initialize();

      if (widget.autoPlay) {
        await _videoPlayerController!.play();
      }

      return true;
    } catch (e) {
      debugPrint('HLS流初始化失败: $e');
      return false;
    }
  }

  Future<bool> _initializeRtmpStream() async {
    try {
      // RTMP流通常需要特殊处理，这里简化为使用video_player
      _videoPlayerController = VideoPlayerController.networkUrl(
        Uri.parse(widget.stream.streamUrl),
      );

      await _videoPlayerController!.initialize();

      if (widget.autoPlay) {
        await _videoPlayerController!.play();
      }

      return true;
    } catch (e) {
      debugPrint('RTMP流初始化失败: $e');
      return false;
    }
  }

  Future<bool> _initializeWebSocketStream() async {
    try {
      final connected =
          await _streamingService.connectToWebSocketStream(widget.stream);
      if (connected) {
        _webSocketChannel =
            _streamingService.webSocketChannels[widget.stream.id];
        _streamSubscription = _webSocketChannel?.stream.listen(
          (data) {
            _processWebSocketData(data);
          },
          onError: (error) {
            _handleStreamError('WebSocket错误: $error');
          },
          onDone: () {
            _handleStreamDisconnected();
          },
        );
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('WebSocket流初始化失败: $e');
      return false;
    }
  }

  Future<bool> _initializeWebRtcStream() async {
    try {
      final connected =
          await _streamingService.connectToWebRtcStream(widget.stream);
      if (connected) {
        // WebRTC需要特殊处理，这里简化处理
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('WebRTC流初始化失败: $e');
      return false;
    }
  }

  void _processWebSocketData(dynamic data) {
    // 处理WebSocket数据，更新当前帧
    if (data is Uint8List) {
      setState(() {
        _currentFrame = data;
      });
    }
  }

  void _handleStreamError(String error) {
    setState(() {
      _isConnecting = false;
      _isConnected = false;
      _hasError = true;
      _errorMessage = error;
    });
    widget.onStreamError?.call(error);
    _scheduleRetry();
  }

  void _handleStreamDisconnected() {
    setState(() {
      _isConnecting = false;
      _isConnected = false;
    });
    widget.onStreamDisconnected?.call();
    _scheduleRetry();
  }

  void _scheduleRetry() {
    if (_retryCount < _maxRetryCount) {
      _retryCount++;
      _connectionRetryTimer = Timer(Duration(seconds: 5 * _retryCount), () {
        _initializeStream();
      });
    }
  }

  void _disposeStream() {
    _connectionRetryTimer?.cancel();
    _streamSubscription?.cancel();
    _videoPlayerController?.dispose();
    _videoPlayerController = null;
    _webSocketChannel?.sink.close();
    _webSocketChannel = null;
    _streamingService.disconnectStream(
        widget.stream.id, widget.stream.streamType);
  }

  Widget _buildVideoPlayer() {
    if (_videoPlayerController == null ||
        !_videoPlayerController!.value.isInitialized) {
      return _buildLoadingIndicator();
    }

    return AspectRatio(
      aspectRatio: _videoPlayerController!.value.aspectRatio,
      child: VideoPlayer(_videoPlayerController!),
    );
  }

  Widget _buildWebSocketPlayer() {
    if (_currentFrame == null) {
      return _buildLoadingIndicator();
    }

    // 这里应该使用适当的图像解码器来显示帧
    // 简化处理，使用占位符
    return Container(
      color: Colors.black,
      child: Center(
        child: Icon(
          Icons.videocam,
          color: Colors.white,
          size: 48,
        ),
      ),
    );
  }

  Widget _buildWebRtcPlayer() {
    // WebRTC播放器实现
    return Container(
      color: Colors.black,
      child: Center(
        child: Icon(
          Icons.videocam,
          color: Colors.white,
          size: 48,
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            SizedBox(height: 16),
            Text(
              '连接中...',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorIndicator() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error,
              color: Colors.red,
              size: 48,
            ),
            SizedBox(height: 16),
            Text(
              '连接错误',
              style: TextStyle(color: Colors.white),
            ),
            SizedBox(height: 8),
            Text(
              _errorMessage,
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                _retryCount = 0;
                _initializeStream();
              },
              child: Text('重试'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    if (!widget.showControls || _videoPlayerController == null) {
      return SizedBox.shrink();
    }

    return Container(
      color: Colors.black54,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: Icon(
              _videoPlayerController!.value.isPlaying
                  ? Icons.pause
                  : Icons.play_arrow,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() {
                if (_videoPlayerController!.value.isPlaying) {
                  _videoPlayerController!.pause();
                } else {
                  _videoPlayerController!.play();
                }
              });
            },
          ),
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: Colors.white,
            ),
            onPressed: () {
              _disposeStream();
              _initializeStream();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (_hasError) {
      content = _buildErrorIndicator();
    } else if (_isConnecting) {
      content = _buildLoadingIndicator();
    } else if (!_isConnected) {
      content = _buildErrorIndicator();
    } else {
      switch (widget.stream.streamType) {
        case StreamType.hls:
        case StreamType.rtmp:
          content = _buildVideoPlayer();
          break;
        case StreamType.websocket:
          content = _buildWebSocketPlayer();
          break;
        case StreamType.webrtc:
          content = _buildWebRtcPlayer();
          break;
      }
    }

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Stack(
        children: [
          content,
          if (widget.showControls) _buildControls(),
        ],
      ),
    );
  }
}

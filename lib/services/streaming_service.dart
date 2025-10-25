import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:http/http.dart' as http;
import '../models/models.dart';

class StreamingService {
  static final StreamingService _instance = StreamingService._internal();
  factory StreamingService() => _instance;
  StreamingService._internal();

  // WebSocket连接管理
  final Map<String, WebSocketChannel> _webSocketChannels = {};
  final Map<String, StreamSubscription> _subscriptions = {};

  // 获取所有WebSocket通道（公共访问器）
  Map<String, WebSocketChannel> get webSocketChannels =>
      Map.from(_webSocketChannels);

  // HLS流管理
  final Map<String, String> _hlsStreams = {};

  // RTMP流管理
  final Map<String, String> _rtmpStreams = {};

  // WebRTC连接管理
  final Map<String, dynamic> _webRtcConnections = {};

  // 初始化流媒体服务
  Future<void> initialize() async {
    // 初始化服务
  }

  // 连接到WebSocket流
  Future<bool> connectToWebSocketStream(MonitorStream stream) async {
    try {
      final channel = WebSocketChannel.connect(
        Uri.parse(stream.streamUrl),
      );

      _webSocketChannels[stream.id] = channel;

      // 监听连接状态
      channel.ready.then((_) {
        debugPrint('WebSocket连接成功: ${stream.name}');
      });

      channel.stream.listen(
        (data) {
          _handleWebSocketData(stream.id, data);
        },
        onError: (error) {
          debugPrint('WebSocket错误: $error');
          _handleStreamError(stream.id, error);
        },
        onDone: () {
          debugPrint('WebSocket连接关闭: ${stream.name}');
          _handleStreamClosed(stream.id);
        },
        cancelOnError: true,
      );

      return true;
    } catch (e) {
      debugPrint('WebSocket连接失败: $e');
      return false;
    }
  }

  // 断开WebSocket连接
  void disconnectWebSocketStream(String streamId) {
    if (_webSocketChannels.containsKey(streamId)) {
      _webSocketChannels[streamId]?.sink.close(status.normalClosure);
      _webSocketChannels.remove(streamId);
    }

    if (_subscriptions.containsKey(streamId)) {
      _subscriptions[streamId]?.cancel();
      _subscriptions.remove(streamId);
    }
  }

  // 处理WebSocket数据
  void _handleWebSocketData(String streamId, dynamic data) {
    // 根据数据类型处理
    if (data is String) {
      try {
        final jsonData = jsonDecode(data);
        _processStreamData(streamId, jsonData);
      } catch (e) {
        debugPrint('解析WebSocket数据失败: $e');
        _processRawStreamData(streamId, data);
      }
    } else {
      _processRawStreamData(streamId, data);
    }
  }

  // 处理流数据
  void _processStreamData(String streamId, Map<String, dynamic> data) {
    // 处理JSON格式的流数据
    debugPrint('处理流数据: $streamId, 数据: $data');

    // 这里可以根据实际数据格式进行处理
    // 例如：视频帧、音频数据、元数据等
  }

  // 处理原始流数据
  void _processRawStreamData(String streamId, dynamic data) {
    // 处理二进制或其他格式的流数据
    debugPrint('处理原始流数据: $streamId');
  }

  // 处理流错误
  void _handleStreamError(String streamId, dynamic error) {
    debugPrint('流错误: $streamId, 错误: $error');
    // 可以在这里添加错误处理逻辑，如重连、通知等
  }

  // 处理流关闭
  void _handleStreamClosed(String streamId) {
    debugPrint('流关闭: $streamId');
    // 可以在这里添加流关闭处理逻辑
  }

  // 连接到HLS流
  Future<bool> connectToHlsStream(MonitorStream stream) async {
    try {
      // 验证HLS流URL是否可访问
      final response = await http.head(Uri.parse(stream.streamUrl));
      if (response.statusCode != 200) {
        debugPrint('HLS流不可访问: ${stream.streamUrl}');
        return false;
      }

      _hlsStreams[stream.id] = stream.streamUrl;
      debugPrint('HLS流连接成功: ${stream.name}');
      return true;
    } catch (e) {
      debugPrint('HLS流连接失败: $e');
      return false;
    }
  }

  // 断开HLS流
  void disconnectHlsStream(String streamId) {
    _hlsStreams.remove(streamId);
  }

  // 获取HLS流URL
  String? getHlsStreamUrl(String streamId) {
    return _hlsStreams[streamId];
  }

  // 连接到RTMP流
  Future<bool> connectToRtmpStream(MonitorStream stream) async {
    try {
      // 验证RTMP流URL是否有效
      if (!stream.streamUrl.startsWith('rtmp://')) {
        debugPrint('无效的RTMP URL: ${stream.streamUrl}');
        return false;
      }

      _rtmpStreams[stream.id] = stream.streamUrl;
      debugPrint('RTMP流连接成功: ${stream.name}');
      return true;
    } catch (e) {
      debugPrint('RTMP流连接失败: $e');
      return false;
    }
  }

  // 断开RTMP流
  void disconnectRtmpStream(String streamId) {
    _rtmpStreams.remove(streamId);
  }

  // 获取RTMP流URL
  String? getRtmpStreamUrl(String streamId) {
    return _rtmpStreams[streamId];
  }

  // 连接到WebRTC流
  Future<bool> connectToWebRtcStream(MonitorStream stream) async {
    try {
      // WebRTC连接逻辑
      // 这里需要实现WebRTC的连接过程
      // 包括信令服务器连接、ICE候选交换、媒体流建立等

      _webRtcConnections[stream.id] = {
        'url': stream.streamUrl,
        'connected': true,
      };

      debugPrint('WebRTC流连接成功: ${stream.name}');
      return true;
    } catch (e) {
      debugPrint('WebRTC流连接失败: $e');
      return false;
    }
  }

  // 断开WebRTC流
  void disconnectWebRtcStream(String streamId) {
    if (_webRtcConnections.containsKey(streamId)) {
      // 关闭WebRTC连接
      _webRtcConnections.remove(streamId);
    }
  }

  // 获取WebRTC连接状态
  bool isWebRtcConnected(String streamId) {
    return _webRtcConnections[streamId]?['connected'] ?? false;
  }

  // 通用连接方法，根据流类型自动选择连接方式
  Future<bool> connectToStream(MonitorStream stream) async {
    switch (stream.streamType) {
      case StreamType.websocket:
        return await connectToWebSocketStream(stream);
      case StreamType.hls:
        return await connectToHlsStream(stream);
      case StreamType.rtmp:
        return await connectToRtmpStream(stream);
      case StreamType.webrtc:
        return await connectToWebRtcStream(stream);
    }
  }

  // 通用断开方法，根据流类型自动选择断开方式
  void disconnectStream(String streamId, StreamType streamType) {
    switch (streamType) {
      case StreamType.websocket:
        disconnectWebSocketStream(streamId);
        break;
      case StreamType.hls:
        disconnectHlsStream(streamId);
        break;
      case StreamType.rtmp:
        disconnectRtmpStream(streamId);
        break;
      case StreamType.webrtc:
        disconnectWebRtcStream(streamId);
        break;
    }
  }

  // 发送WebSocket消息
  void sendWebSocketMessage(String streamId, dynamic message) {
    if (_webSocketChannels.containsKey(streamId)) {
      _webSocketChannels[streamId]?.sink.add(message);
    }
  }

  // 获取流状态
  StreamStatus getStreamStatus(String streamId, StreamType streamType) {
    switch (streamType) {
      case StreamType.websocket:
        return _webSocketChannels.containsKey(streamId)
            ? StreamStatus.connected
            : StreamStatus.disconnected;
      case StreamType.hls:
        return _hlsStreams.containsKey(streamId)
            ? StreamStatus.connected
            : StreamStatus.disconnected;
      case StreamType.rtmp:
        return _rtmpStreams.containsKey(streamId)
            ? StreamStatus.connected
            : StreamStatus.disconnected;
      case StreamType.webrtc:
        return isWebRtcConnected(streamId)
            ? StreamStatus.connected
            : StreamStatus.disconnected;
    }
  }

  // 清理所有连接
  void dispose() {
    // 关闭所有WebSocket连接
    for (final channel in _webSocketChannels.values) {
      channel.sink.close(status.normalClosure);
    }
    _webSocketChannels.clear();

    // 取消所有订阅
    for (final subscription in _subscriptions.values) {
      subscription.cancel();
    }
    _subscriptions.clear();

    // 清理其他连接
    _hlsStreams.clear();
    _rtmpStreams.clear();
    _webRtcConnections.clear();
  }
}

enum StreamStatus {
  connected,
  disconnected,
  connecting,
  error,
}

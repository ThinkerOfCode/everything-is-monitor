import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:stream_channel/stream_channel.dart';
import '../models/models.dart';
import 'camera_service.dart';

class LocalStreamService {
  static final LocalStreamService _instance = LocalStreamService._internal();
  factory LocalStreamService() => _instance;
  LocalStreamService._internal();

  HttpServer? _server;
  StreamChannel<List<int>>? _webSocketChannel;
  StreamSubscription? _imageStreamSubscription;
  bool _isStreaming = false;
  String _streamUrl = '';
  int _port = 8080;

  bool get isStreaming => _isStreaming;
  String get streamUrl => _streamUrl;
  int get port => _port;

  // 初始化本地流媒体服务
  Future<void> initialize() async {
    // 初始化服务
  }

  // 启动本地流媒体服务器
  Future<bool> startLocalStreamServer({int port = 8080}) async {
    if (_isStreaming) {
      debugPrint('流媒体服务器已在运行');
      return true;
    }

    try {
      _port = port;
      _server = await HttpServer.bind('0.0.0.0', _port);
      _streamUrl = 'ws://127.0.0.1:$_port/stream';
      
      debugPrint('流媒体服务器已启动: $_streamUrl');
      
      // 监听WebSocket连接
      await for (HttpRequest request in _server!) {
        if (request.uri.path == '/stream' && 
            WebSocketTransformer.isUpgradeRequest(request)) {
          _handleWebSocketConnection(request);
        } else {
          // 返回简单的HTML页面用于测试
          _handleHttpRequest(request);
        }
      }
      
      return true;
    } catch (e) {
      debugPrint('启动流媒体服务器失败: $e');
      return false;
    }
  }

  // 处理WebSocket连接
  void _handleWebSocketConnection(HttpRequest request) async {
    try {
      final webSocket = await WebSocketTransformer.upgrade(request);
      // 创建WebSocket通道
      final streamController = StreamController<List<int>>();
      _webSocketChannel = StreamChannel<List<int>>(
        webSocket.map((data) => data is List<int> ? data : data.codeUnits),
        streamController.sink,
      );
      
      debugPrint('WebSocket连接已建立');
      
      // 如果已有图像流，开始发送数据
      if (CameraService().imageStream != null) {
        _startImageStreamBroadcast();
      }
    } catch (e) {
      debugPrint('WebSocket连接失败: $e');
    }
  }

  // 处理HTTP请求
  void _handleHttpRequest(HttpRequest request) {
    final response = request.response;
    
    response.headers.set('Content-Type', 'text/html; charset=utf-8');
    response.write('''
<!DOCTYPE html>
<html>
<head>
    <title>监控流</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f5f5f5;
        }
        .container {
            max-width: 800px;
            margin: 0 auto;
            background-color: white;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
            overflow: hidden;
        }
        .header {
            background-color: #2196F3;
            color: white;
            padding: 15px;
            text-align: center;
        }
        .content {
            padding: 20px;
            text-align: center;
        }
        #video-container {
            margin-top: 20px;
            border: 1px solid #ddd;
            border-radius: 4px;
            background-color: #000;
            height: 0;
            padding-bottom: 56.25%; /* 16:9 宽高比 */
            position: relative;
        }
        #video {
            position: absolute;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            object-fit: contain;
        }
        .status {
            margin-top: 20px;
            padding: 10px;
            border-radius: 4px;
            background-color: #f0f0f0;
        }
        .connected {
            background-color: #e8f5e9;
            color: #2e7d32;
        }
        .disconnected {
            background-color: #ffebee;
            color: #c62828;
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>监控设备视频流</h1>
        </div>
        <div class="content">
            <div id="video-container">
                <img id="video" src="" alt="等待视频流...">
            </div>
            <div id="status" class="status disconnected">
                状态: 未连接
            </div>
        </div>
    </div>

    <script>
        const video = document.getElementById('video');
        const status = document.getElementById('status');
        let socket;
        
        function connectWebSocket() {
            const protocol = window.location.protocol === 'https:' ? 'wss:' : 'ws:';
            const wsUrl = `\${protocol}//\${window.location.host}/stream`;
            
            socket = new WebSocket(wsUrl);
            
            socket.onopen = function() {
                status.textContent = '状态: 已连接';
                status.className = 'status connected';
            };
            
            socket.onmessage = function(event) {
                // 接收到的是二进制数据（JPEG图像）
                if (event.data instanceof Blob) {
                    const url = URL.createObjectURL(event.data);
                    video.src = url;
                    
                    // 释放之前的URL对象
                    if (video.prevUrl) {
                        URL.revokeObjectURL(video.prevUrl);
                    }
                    video.prevUrl = url;
                }
            };
            
            socket.onclose = function() {
                status.textContent = '状态: 连接已断开';
                status.className = 'status disconnected';
                // 5秒后尝试重新连接
                setTimeout(connectWebSocket, 5000);
            };
            
            socket.onerror = function(error) {
                console.error('WebSocket错误:', error);
                status.textContent = '状态: 连接错误';
                status.className = 'status disconnected';
            };
        }
        
        // 页面加载完成后连接WebSocket
        window.onload = connectWebSocket;
    </script>
</body>
</html>
    ''');
    
    response.close();
  }

  // 开始广播图像流
  void _startImageStreamBroadcast() {
    if (_webSocketChannel == null || CameraService().imageStream == null) return;
    
    _imageStreamSubscription = CameraService().imageStream!.listen(
      (imageBytes) {
        if (_webSocketChannel != null) {
          try {
            // 将图像数据发送到WebSocket
            _webSocketChannel!.sink.add(imageBytes);
          } catch (e) {
            debugPrint('发送图像数据失败: $e');
          }
        }
      },
      onError: (error) {
        debugPrint('图像流错误: $error');
      },
      cancelOnError: true,
    );
    
    _isStreaming = true;
    debugPrint('开始广播图像流');
  }

  // 停止广播图像流
  void _stopImageStreamBroadcast() {
    if (_imageStreamSubscription != null) {
      _imageStreamSubscription!.cancel();
      _imageStreamSubscription = null;
    }
    
    _isStreaming = false;
    debugPrint('停止广播图像流');
  }

  // 停止本地流媒体服务器
  Future<void> stopLocalStreamServer() async {
    _stopImageStreamBroadcast();
    
    if (_webSocketChannel != null) {
      _webSocketChannel!.sink.close();
      _webSocketChannel = null;
    }
    
    if (_server != null) {
      await _server!.close();
      _server = null;
    }
    
    _streamUrl = '';
    debugPrint('流媒体服务器已停止');
  }

  // 获取本地IP地址
  Future<String> getLocalIpAddress() async {
    try {
      // 获取所有网络接口
      final interfaces = await NetworkInterface.list(
          includeLoopback: false, type: InternetAddressType.any);
      
      // 查找第一个非回环地址
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4) {
            return addr.address;
          }
        }
      }
      
      // 如果找不到，返回本地主机地址
      return '127.0.0.1';
    } catch (e) {
      debugPrint('获取本地IP地址失败: $e');
      return '127.0.0.1';
    }
  }

  // 获取完整的流URL（包含IP地址）
  Future<String> getFullStreamUrl() async {
    final ipAddress = await getLocalIpAddress();
    return 'ws://$ipAddress:$_port/stream';
  }

  // 创建监控流对象
  MonitorStream createMonitorStream({
    required String deviceId,
    required String name,
    String description = '',
  }) {
    return MonitorStream(
      id: 'local_stream_${DateTime.now().millisecondsSinceEpoch}',
      deviceId: deviceId,
      name: name,
      description: description,
      streamUrl: _streamUrl,
      streamType: StreamType.websocket,
      isActive: _isStreaming,
      createdAt: DateTime.now(),
    );
  }

  // 更新监控流状态
  void updateStreamStatus(MonitorStream stream) {
    final updatedStream = stream.copyWith(
      isActive: _isStreaming,
      updatedAt: DateTime.now(),
    );
    
    // 这里可以添加更新逻辑，例如通知监听器
    debugPrint('流状态已更新: ${updatedStream.isActive}');
  }
}
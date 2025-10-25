import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/providers.dart';

class StreamConfigScreen extends StatefulWidget {
  final MonitorDevice? device;
  final MonitorStream? stream;

  const StreamConfigScreen({
    super.key,
    this.device,
    this.stream,
  });

  @override
  _StreamConfigScreenState createState() => _StreamConfigScreenState();
}

class _StreamConfigScreenState extends State<StreamConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _urlController;
  late TextEditingController _descriptionController;
  late StreamType _selectedStreamType;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.stream?.name ?? '');
    _urlController =
        TextEditingController(text: widget.stream?.streamUrl ?? '');
    _descriptionController =
        TextEditingController(text: widget.stream?.description ?? '');
    _selectedStreamType = widget.stream?.streamType ?? StreamType.hls;
    _isActive = widget.stream?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _saveStream() {
    if (_formKey.currentState!.validate()) {
      final streamProvider =
          Provider.of<MonitorStreamProvider>(context, listen: false);

      if (widget.stream == null) {
        // 创建新流
        final newStream = MonitorStream(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          deviceId: widget.device?.id ?? '',
          name: _nameController.text,
          description: _descriptionController.text,
          streamUrl: _urlController.text,
          streamType: _selectedStreamType,
          isActive: _isActive,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        streamProvider.addStream(newStream);
      } else {
        // 更新现有流
        final updatedStream = MonitorStream(
          id: widget.stream!.id,
          deviceId: widget.stream!.deviceId,
          name: _nameController.text,
          description: _descriptionController.text,
          streamUrl: _urlController.text,
          streamType: _selectedStreamType,
          isActive: _isActive,
          createdAt: widget.stream!.createdAt,
          updatedAt: DateTime.now(),
        );

        streamProvider.updateStream(updatedStream);
      }

      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.stream == null ? '添加监控流' : '编辑监控流'),
        actions: [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: _saveStream,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: '流名称',
                  hintText: '输入监控流的名称',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '请输入流名称';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              DropdownButtonFormField<StreamType>(
                value: _selectedStreamType,
                decoration: InputDecoration(
                  labelText: '流类型',
                  border: OutlineInputBorder(),
                ),
                items: StreamType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(_getStreamTypeName(type)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedStreamType = value!;
                  });
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _urlController,
                decoration: InputDecoration(
                  labelText: '流地址',
                  hintText: '输入监控流的URL地址',
                  border: OutlineInputBorder(),
                  helperText: _getStreamUrlExample(_selectedStreamType),
                  helperMaxLines: 2,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '请输入流地址';
                  }
                  if (!_isValidUrl(value, _selectedStreamType)) {
                    return '请输入有效的流地址';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  labelText: '描述',
                  hintText: '输入监控流的描述信息',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              SizedBox(height: 16),
              SwitchListTile(
                title: Text('启用流'),
                subtitle: Text('是否启用此监控流'),
                value: _isActive,
                onChanged: (value) {
                  setState(() {
                    _isActive = value;
                  });
                },
              ),
              SizedBox(height: 16),
              if (_selectedStreamType != StreamType.hls)
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '配置说明',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(_getStreamConfigDescription(_selectedStreamType)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _getStreamTypeName(StreamType type) {
    switch (type) {
      case StreamType.hls:
        return 'HLS (HTTP Live Streaming)';
      case StreamType.rtmp:
        return 'RTMP (Real-Time Messaging Protocol)';
      case StreamType.websocket:
        return 'WebSocket';
      case StreamType.webrtc:
        return 'WebRTC (Web Real-Time Communication)';
    }
  }

  String _getStreamUrlExample(StreamType type) {
    switch (type) {
      case StreamType.hls:
        return '例如: http://example.com/stream.m3u8';
      case StreamType.rtmp:
        return '例如: rtmp://example.com/live/stream';
      case StreamType.websocket:
        return '例如: ws://example.com/stream';
      case StreamType.webrtc:
        return '例如: webrtc://example.com/stream';
    }
  }

  String _getStreamConfigDescription(StreamType type) {
    switch (type) {
      case StreamType.hls:
        return 'HLS是一种基于HTTP的自适应比特率流媒体传输协议，适用于广泛的设备和网络条件。';
      case StreamType.rtmp:
        return 'RTMP是一种基于TCP的实时消息传输协议，主要用于实时音视频流的传输。';
      case StreamType.websocket:
        return 'WebSocket是一种全双工通信协议，适用于实时数据传输和交互式应用。';
      case StreamType.webrtc:
        return 'WebRTC是一种支持实时音视频通信的开放标准，适用于点对点的实时通信场景。';
    }
  }

  bool _isValidUrl(String url, StreamType type) {
    switch (type) {
      case StreamType.hls:
        return url.startsWith('http://') || url.startsWith('https://');
      case StreamType.rtmp:
        return url.startsWith('rtmp://') || url.startsWith('rtmps://');
      case StreamType.websocket:
        return url.startsWith('ws://') || url.startsWith('wss://');
      case StreamType.webrtc:
        return url.startsWith('webrtc://') ||
            url.startsWith('http://') ||
            url.startsWith('https://');
    }
  }
}

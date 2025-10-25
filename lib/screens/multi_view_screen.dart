import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/providers.dart';
import '../widgets/widgets.dart';
import '../providers/providers.dart';

class MultiViewScreen extends StatefulWidget {
  const MultiViewScreen({super.key});

  @override
  _MultiViewScreenState createState() => _MultiViewScreenState();
}

class _MultiViewScreenState extends State<MultiViewScreen> {
  ViewMode _viewMode = ViewMode.grid;
  final List<MonitorStream> _selectedStreams = [];
  bool _isSelecting = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final deviceProvider =
        Provider.of<MonitorDeviceProvider>(context, listen: false);
    final streamProvider =
        Provider.of<MonitorStreamProvider>(context, listen: false);

    await deviceProvider.loadDevices();

    // 加载所有设备的流
    for (final device in deviceProvider.devices) {
      await streamProvider.loadStreams(device.id);
    }
  }

  void _toggleViewMode() {
    setState(() {
      _viewMode = _viewMode == ViewMode.grid ? ViewMode.list : ViewMode.grid;
    });
  }

  void _toggleSelection(MonitorStream stream) {
    setState(() {
      if (_selectedStreams.contains(stream)) {
        _selectedStreams.remove(stream);
      } else {
        _selectedStreams.add(stream);
      }

      if (_selectedStreams.isEmpty) {
        _isSelecting = false;
      }
    });
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelecting = !_isSelecting;
      if (!_isSelecting) {
        _selectedStreams.clear();
      }
    });
  }

  void _showStreamOptions(MonitorStream stream) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(Icons.fullscreen),
            title: Text('全屏查看'),
            onTap: () {
              Navigator.of(context).pop();
              _showFullScreenView(stream);
            },
          ),
          ListTile(
            leading: Icon(Icons.info),
            title: Text('流信息'),
            onTap: () {
              Navigator.of(context).pop();
              _showStreamInfo(stream);
            },
          ),
          ListTile(
            leading: Icon(Icons.edit),
            title: Text('编辑'),
            onTap: () {
              Navigator.of(context).pop();
              _editStream(stream);
            },
          ),
        ],
      ),
    );
  }

  void _showFullScreenView(MonitorStream stream) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FullScreenStreamView(stream: stream),
      ),
    );
  }

  void _showStreamInfo(MonitorStream stream) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(stream.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('类型: ${_getStreamTypeName(stream.streamType)}'),
            SizedBox(height: 8),
            Text('URL: ${stream.streamUrl}'),
            SizedBox(height: 8),
            Text('状态: ${stream.isActive ? '活跃' : '非活跃'}'),
            SizedBox(height: 8),
            if (stream.description.isNotEmpty)
              Text('描述: ${stream.description}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('关闭'),
          ),
        ],
      ),
    );
  }

  void _editStream(MonitorStream stream) {
    // 导航到流配置页面
    Navigator.of(context).pushNamed('/stream_config', arguments: {
      'stream': stream,
    });
  }

  String _getStreamTypeName(StreamType type) {
    switch (type) {
      case StreamType.hls:
        return 'HLS';
      case StreamType.rtmp:
        return 'RTMP';
      case StreamType.websocket:
        return 'WebSocket';
      case StreamType.webrtc:
        return 'WebRTC';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('多视图监控'),
        actions: [
          IconButton(
            icon: Icon(
                _viewMode == ViewMode.grid ? Icons.view_list : Icons.grid_view),
            onPressed: _toggleViewMode,
            tooltip: _viewMode == ViewMode.grid ? '列表视图' : '网格视图',
          ),
          IconButton(
            icon: Icon(_isSelecting ? Icons.check_circle : Icons.checklist),
            onPressed: _toggleSelectionMode,
            tooltip: _isSelecting ? '完成选择' : '选择模式',
          ),
          if (_selectedStreams.isNotEmpty)
            IconButton(
              icon: Icon(Icons.view_carousel),
              onPressed: _showSelectedStreamsView,
              tooltip: '查看选中的流',
            ),
        ],
      ),
      body: Consumer2<MonitorDeviceProvider, MonitorStreamProvider>(
        builder: (context, deviceProvider, streamProvider, child) {
          if (deviceProvider.isLoading || streamProvider.isLoading) {
            return Center(child: CircularProgressIndicator());
          }

          if (deviceProvider.devices.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.devices,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    '暂无设备',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushNamed('/device_config');
                    },
                    icon: Icon(Icons.add),
                    label: Text('添加设备'),
                  ),
                ],
              ),
            );
          }

          final allStreams = streamProvider.streams;

          if (allStreams.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.videocam_off,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    '暂无监控流',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushNamed('/stream_config');
                    },
                    icon: Icon(Icons.add),
                    label: Text('添加监控流'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _loadData,
            child: _viewMode == ViewMode.grid
                ? _buildGridView(allStreams)
                : _buildListView(allStreams),
          );
        },
      ),
    );
  }

  Widget _buildGridView(List<MonitorStream> streams) {
    return GridView.builder(
      padding: EdgeInsets.all(8),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _calculateCrossAxisCount(),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 16 / 9,
      ),
      itemCount: streams.length,
      itemBuilder: (context, index) {
        final stream = streams[index];
        final isSelected = _selectedStreams.contains(stream);

        return GestureDetector(
          onTap: () {
            if (_isSelecting) {
              _toggleSelection(stream);
            } else {
              _showStreamOptions(stream);
            }
          },
          onLongPress: () {
            if (!_isSelecting) {
              _toggleSelectionMode();
              _toggleSelection(stream);
            }
          },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? Theme.of(context).primaryColor
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: Stack(
              children: [
                StreamPlayerWidget(
                  stream: stream,
                  autoPlay: false,
                  showControls: false,
                ),
                if (_isSelecting)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).primaryColor
                            : Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isSelected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: isSelected ? Colors.white : Colors.grey,
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    color: Colors.black54,
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(
                      stream.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildListView(List<MonitorStream> streams) {
    return ListView.builder(
      padding: EdgeInsets.all(8),
      itemCount: streams.length,
      itemBuilder: (context, index) {
        final stream = streams[index];
        final isSelected = _selectedStreams.contains(stream);

        return Card(
          margin: EdgeInsets.only(bottom: 8),
          elevation: 2,
          child: InkWell(
            onTap: () {
              if (_isSelecting) {
                _toggleSelection(stream);
              } else {
                _showStreamOptions(stream);
              }
            },
            onLongPress: () {
              if (!_isSelecting) {
                _toggleSelectionMode();
                _toggleSelection(stream);
              }
            },
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected
                      ? Theme.of(context).primaryColor
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(8),
                        bottomLeft: Radius.circular(8),
                      ),
                      child: StreamPlayerWidget(
                        stream: stream,
                        autoPlay: false,
                        showControls: false,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stream.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 4),
                              Text(
                                _getStreamTypeName(stream.streamType),
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Icon(
                                stream.isActive
                                    ? Icons.videocam
                                    : Icons.videocam_off,
                                color: stream.isActive
                                    ? Colors.green
                                    : Colors.grey,
                                size: 16,
                              ),
                              if (_isSelecting)
                                Icon(
                                  isSelected
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color: isSelected
                                      ? Theme.of(context).primaryColor
                                      : Colors.grey,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  int _calculateCrossAxisCount() {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth > 1200) return 4;
    if (screenWidth > 800) return 3;
    if (screenWidth > 600) return 2;
    return 1;
  }

  void _showSelectedStreamsView() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SelectedStreamsView(
          streams: _selectedStreams,
        ),
      ),
    );
  }
}

enum ViewMode {
  grid,
  list,
}

class FullScreenStreamView extends StatelessWidget {
  final MonitorStream stream;

  const FullScreenStreamView({super.key, required this.stream});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: StreamPlayerWidget(
          stream: stream,
          autoPlay: true,
          showControls: true,
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
  }
}

class SelectedStreamsView extends StatelessWidget {
  final List<MonitorStream> streams;

  const SelectedStreamsView({super.key, required this.streams});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('选中的流 (${streams.length})'),
      ),
      body: GridView.builder(
        padding: EdgeInsets.all(8),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _calculateCrossAxisCount(context),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 16 / 9,
        ),
        itemCount: streams.length,
        itemBuilder: (context, index) {
          final stream = streams[index];
          return Card(
            clipBehavior: Clip.antiAlias,
            elevation: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: StreamPlayerWidget(
                    stream: stream,
                    autoPlay: false,
                    showControls: true,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(
                    stream.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  int _calculateCrossAxisCount(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth > 1200) return 4;
    if (screenWidth > 800) return 3;
    if (screenWidth > 600) return 2;
    return 1;
  }
}

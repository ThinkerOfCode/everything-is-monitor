import 'package:flutter/foundation.dart';
import '../models/stream_config.dart';

class StreamConfigProvider with ChangeNotifier {
  StreamConfig _config = StreamConfig();

  StreamConfig get config => _config;

  Future<void> updateConfig(StreamConfig config) async {
    _config = config;
    notifyListeners();
  }

  Future<void> updateQuality(String quality) async {
    _config.quality = quality;
    notifyListeners();
  }

  Future<void> updateFps(int fps) async {
    _config.fps = fps;
    notifyListeners();
  }

  Future<void> updateBitrate(int bitrate) async {
    _config.bitrate = bitrate;
    notifyListeners();
  }

  Future<void> updateResolution(String resolution) async {
    _config.resolution = resolution;
    notifyListeners();
  }
}
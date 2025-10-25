import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/models.dart';

class AppConfigProvider with ChangeNotifier {
  AppConfig _config = AppConfig(
    serverUrl: '',
    username: '',
    password: '',
  );
  bool _isLoading = false;
  String? _error;

  AppConfig get config => _config;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadConfig() async {
    _setLoading(true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final configJson = prefs.getString('app_config');
      
      if (configJson != null) {
        _config = AppConfig.fromJson(jsonDecode(configJson));
      }
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> saveConfig() async {
    _setLoading(true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_config', jsonEncode(_config.toJson()));
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateConfig({
    String? serverUrl,
    int? serverPort,
    String? username,
    String? password,
    bool? enableNotifications,
    bool? enableRecording,
    int? recordingQuality,
    VideoQuality? videoQuality,
    int? maxRecordingDuration,
    bool? enableMotionDetection,
    double? motionSensitivity,
    int? maxStorageSize,
    String? storagePath,
  }) async {
    _config = _config.copyWith(
      serverUrl: serverUrl,
      serverPort: serverPort,
      username: username,
      password: password,
      enableNotifications: enableNotifications,
      enableRecording: enableRecording,
      recordingQuality: recordingQuality,
      videoQuality: videoQuality,
      maxRecordingDuration: maxRecordingDuration,
      enableMotionDetection: enableMotionDetection,
      motionSensitivity: motionSensitivity,
      maxStorageSize: maxStorageSize,
      storagePath: storagePath,
    );
    await saveConfig();
  }

  Future<void> updateConfigWithObject(AppConfig config) async {
    _config = config;
    await saveConfig();
  }

  Future<void> resetToDefaults() async {
    _setLoading(true);
    try {
      _config = AppConfig(
        serverUrl: _config.serverUrl, // Keep current server URL
        username: _config.username,   // Keep current username
        password: _config.password,   // Keep current password
      );
      await saveConfig();
      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
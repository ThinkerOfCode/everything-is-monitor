# 全能监控应用 (Everything is Monitor)

这是一个使用Flutter开发的监控应用，支持实时监控、视频录制和视频回看功能。

## 功能特性

- **实时监控**: 在应用首页查看正在录制的画面
- **视频录制**: 调用相机录制视频并保存到本地
- **视频回看**: 在应用内回看已录制视频

## 技术架构

- **Flutter**: 跨平台UI框架
- **Provider**: 状态管理
- **Camera**: 相机功能
- **Video Player**: 视频播放
- **Path Provider**: 文件路径管理
- **Permission Handler**: 权限管理

## 项目结构

```
lib/
├── main.dart                 # 应用入口
├── providers/                # 状态管理
│   └── camera_provider.dart  # 相机状态管理
├── screens/                  # 页面
│   ├── live_monitor_screen.dart    # 实时监控页面
│   ├── video_record_screen.dart    # 视频录制页面
│   └── video_playback_screen.dart  # 视频回看页面
├── services/                 # 服务
│   └── video_service.dart    # 视频服务
└── utils/                    # 工具类
```

## 运行说明

### 环境要求

- Flutter SDK 3.6.2或更高版本
- Android SDK (Android开发)
- Xcode (iOS开发)

### 安装依赖

```bash
flutter pub get
```

### 运行应用

```bash
# Android设备
flutter run -d android

# iOS设备
flutter run -d ios

# Web浏览器
flutter run -d chrome

# Windows桌面
flutter run -d windows
```

### 注意事项

1. **相机权限**: 应用需要相机和麦克风权限才能正常工作
2. **存储权限**: 应用需要存储权限来保存录制的视频
3. **平台支持**: 
   - Android/iOS: 完全支持所有功能
   - Windows: 部分支持，相机功能可能受限
   - Web: 不支持相机功能

## 权限配置

### Android权限

已在 `android/app/src/main/AndroidManifest.xml` 中配置:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
```

### iOS权限

已在 `ios/Runner/Info.plist` 中配置:

```xml
<key>NSCameraUsageDescription</key>
<string>此应用需要访问相机来录制视频</string>
<key>NSMicrophoneUsageDescription</key>
<string>此应用需要访问麦克风来录制音频</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>此应用需要访问照片库来保存和查看视频</string>
```

## 开发说明

1. 应用使用Provider进行状态管理，CameraProvider管理相机状态
2. VideoService提供视频文件的保存、获取和删除功能
3. 应用底部导航栏包含三个主要功能页面
4. 支持前后摄像头切换
5. 支持视频录制和回看

## 故障排除

1. **相机初始化失败**: 检查权限是否正确配置
2. **视频无法保存**: 检查存储权限
3. **Windows平台相机问题**: Windows平台对相机插件支持有限，建议使用Android或iOS设备测试完整功能

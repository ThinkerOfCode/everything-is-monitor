# Git Ignore 说明

本项目使用了一个优化的 `.gitignore` 文件，专门针对 Flutter 多平台项目架构。

## 文件结构

新的 `.gitignore` 文件按以下类别组织：

1. **Flutter/Dart 特定文件**
   - `.dart_tool/` - Dart 工具生成的文件
   - `.packages` - 包依赖信息
   - `.pub-cache/` - Pub 缓存目录
   - `.pub/` - Pub 工作目录
   - `build/` - 构建输出目录
   - `.flutter-plugins` - Flutter 插件列表
   - `.flutter-plugins-dependencies` - Flutter 插件依赖
   - `.metadata` - Flutter 元数据

2. **Android 特定文件**
   - `android/app/build/` - Android 应用构建目录
   - `android/app/local.properties` - 本地配置
   - `android/app/release/` - 发布构建
   - `android/app/debug/` - 调试构建
   - `android/key.properties` - 签名密钥
   - `android/.gradle/` - Gradle 缓存
   - `android/captures/` - 截图目录
   - Gradle 脚本和配置文件

3. **iOS 特定文件**
   - Flutter 框架文件
   - CocoaPods 相关文件
   - Xcode 用户数据和构建文件

4. **其他平台特定文件**
   - Linux、macOS、Windows 和 Web 平台的构建文件

5. **IDE 和操作系统特定文件**
   - `.idea/`、`.vscode/` - IDE 配置
   - `.DS_Store`、`Thumbs.db` - 系统生成文件

6. **安全和敏感信息**
   - `.env*` - 环境变量文件
   - `secrets.json` - 密钥文件

## 使用说明

1. 新的 `.gitignore` 文件已经提交到版本控制
2. 已经从 Git 缓存中移除了应该被忽略的文件
3. 如果您需要添加新的忽略规则，请按照现有分类添加

## 注意事项

- 如果您需要提交某些通常被忽略的文件（如特定的配置文件），可以使用 `!` 前缀来覆盖忽略规则
- 对于团队协作，请确保所有成员都使用相同的 `.gitignore` 文件
- 定期检查是否有新的文件类型需要添加到忽略列表中
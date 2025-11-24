# 位置模拟应用使用说明

## 项目简介

这是一个基于 Flutter 开发的 Android 位置模拟应用，可以让你的设备模拟任意地理位置。应用使用 Dart + Kotlin 混合开发，通过 MethodChannel 实现 Flutter 和原生 Android 代码的通信。

## 功能特性

- ✅ 模拟任意经纬度位置
- ✅ 支持设置海拔和精度
- ✅ 预设常用城市位置
- ✅ 实时显示模拟状态
- ✅ 完整的权限管理
- ✅ 友好的用户界面

## 技术实现

### 架构
- **Flutter (Dart)**: 用户界面和业务逻辑
- **Kotlin**: 原生 Android 位置模拟功能
- **MethodChannel**: Flutter 和 Kotlin 通信桥梁

### 核心功能
1. **位置权限管理**: 请求和检查 ACCESS_FINE_LOCATION 和 ACCESS_COARSE_LOCATION 权限
2. **模拟位置提供者**: 使用 LocationManager.addTestProvider() 创建测试位置提供者
3. **位置设置**: 使用 LocationManager.setTestProviderLocation() 设置模拟位置
4. **GPS 和 Network**: 同时为 GPS 和 Network 提供者设置模拟位置

## 安装和运行

### 前置要求
- Flutter SDK (>= 3.9.0)
- Android SDK
- Android 设备或模拟器（需要开启开发者选项）

### 构建步骤

1. **安装依赖**
   ```bash
   flutter pub get
   ```

2. **连接设备或启动模拟器**
   ```bash
   flutter devices
   ```

3. **运行应用**
   ```bash
   flutter run
   ```

4. **构建 APK**
   ```bash
   # Debug 版本
   flutter build apk --debug

   # Release 版本
   flutter build apk --release
   ```

构建完成后，APK 文件位于：
- Debug: `build/app/outputs/flutter-apk/app-debug.apk`
- Release: `build/app/outputs/flutter-apk/app-release.apk`

## 使用步骤

### 1. 启用开发者选项
在 Android 设备上：
1. 打开 **设置**
2. 进入 **关于手机**
3. 连续点击 **版本号** 7 次
4. 开发者选项已启用

### 2. 设置模拟位置应用
1. 打开 **设置** -> **开发者选项**
2. 找到 **选择模拟位置应用** (或 "Select mock location app")
3. 选择 **location_mock_app**

### 3. 使用应用
1. **请求权限**: 点击"请求权限"按钮，授予位置权限
2. **启用模拟**: 点击"启用模拟"按钮，初始化模拟位置提供者
3. **选择位置**:
   - 方法1: 点击预设位置快捷按钮
   - 方法2: 手动输入经纬度坐标
4. **设置位置**: 点击"设置位置"按钮开始模拟
5. **停止模拟**: 使用完毕后点击"停止模拟"按钮

### 4. 验证模拟位置
打开其他使用位置的应用（如地图、天气等）查看位置是否已更改。

## 常见问题

### Q1: 提示"请在开发者选项中将此应用设置为模拟位置应用"
**解决方案**: 按照上述步骤 2 在开发者选项中设置本应用为模拟位置应用。

### Q2: 权限请求失败
**解决方案**:
- 检查应用权限设置
- 手动前往 设置 -> 应用 -> location_mock_app -> 权限，授予位置权限

### Q3: 其他应用没有显示模拟位置
**解决方案**:
1. 确保已点击"启用模拟"按钮
2. 确保已点击"设置位置"按钮
3. 尝试重启使用位置的目标应用
4. 检查目标应用的位置权限是否已授予

### Q4: 找不到"选择模拟位置应用"选项
**解决方案**:
- 确保已正确启用开发者选项
- 某些设备的选项名称可能不同，搜索"mock"或"模拟"关键字
- 在开发者选项中找到"允许模拟位置"并启用

## 项目结构

```
location_mock_app/
├── lib/
│   └── main.dart                    # Flutter UI 和业务逻辑
├── android/
│   ├── app/
│   │   ├── src/main/
│   │   │   ├── AndroidManifest.xml # 权限和配置声明
│   │   │   └── kotlin/
│   │   │       └── MainActivity.kt  # Kotlin 原生位置模拟实现
│   │   └── build.gradle.kts         # Android 构建配置
│   └── build.gradle.kts             # 项目级构建配置
├── pubspec.yaml                     # Flutter 依赖配置
└── README.md                        # 项目说明
```

## 核心代码说明

### MethodChannel 通信
应用使用以下方法进行 Flutter 和 Kotlin 通信：

- `checkPermissions`: 检查位置权限状态
- `requestPermissions`: 请求位置权限
- `enableMockLocationProvider`: 启用模拟位置提供者
- `setMockLocation`: 设置模拟位置（包含经纬度、海拔、精度）
- `stopMockLocation`: 停止位置模拟

### Android 权限
应用需要以下权限（已在 AndroidManifest.xml 中声明）：
- `ACCESS_FINE_LOCATION`: 精确位置
- `ACCESS_COARSE_LOCATION`: 粗略位置
- `ACCESS_MOCK_LOCATION`: 模拟位置（系统级权限）

## 注意事项

1. **仅用于开发和测试**: 此应用仅用于合法的开发和测试目的
2. **需要开发者选项**: 必须在设备上启用开发者选项
3. **系统级权限**: 模拟位置是系统级功能，需要在开发者选项中授权
4. **设备支持**: 某些定制 Android 系统可能有不同的设置界面
5. **位置准确性**: 模拟的位置可能被某些应用检测为虚假位置

## 技术支持

如遇到问题，请检查：
1. Flutter 版本是否满足要求
2. Android SDK 是否正确安装
3. 设备是否正确配置开发者选项
4. 应用权限是否正确授予

## 许可证

本项目仅供学习和研究使用。

## 更新日志

### v1.0.0 (2025-11-25)
- 初始版本发布
- 基础位置模拟功能
- 预设位置快捷选择
- 完整的权限管理
- 友好的用户界面

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const LocationMockApp());
}

class LocationMockApp extends StatelessWidget {
  const LocationMockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '位置模拟器',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const LocationMockPage(),
    );
  }
}

class LocationMockPage extends StatefulWidget {
  const LocationMockPage({super.key});

  @override
  State<LocationMockPage> createState() => _LocationMockPageState();
}

class _LocationMockPageState extends State<LocationMockPage> {
  static const platform = MethodChannel(
    'com.example.location_mock_app/location',
  );
  static const String _cachedLocationsKey = 'cached_locations';

  final TextEditingController _latitudeController = TextEditingController();
  final TextEditingController _longitudeController = TextEditingController();
  final TextEditingController _altitudeController = TextEditingController(
    text: '0.0',
  );
  final TextEditingController _accuracyController = TextEditingController(
    text: '1.0',
  );
  final TextEditingController _locationNameController = TextEditingController();

  bool _hasPermission = false;
  bool _isMocking = false;
  String _statusMessage = '请先请求权限';

  // 预设的一些常用位置
  final List<Map<String, dynamic>> _presetLocations = [
    {'name': '北京天安门', 'lat': 39.9075, 'lng': 116.3972},
    {'name': '上海东方明珠', 'lat': 31.2397, 'lng': 121.4994},
    {'name': '广州塔', 'lat': 23.1088, 'lng': 113.3191},
    {'name': '深圳市民中心', 'lat': 22.5455, 'lng': 114.0545},
  ];

  // 缓存的位置列表
  List<Map<String, dynamic>> _cachedLocations = [];

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await _checkPermissions();
    await _loadCachedLocations();
    await _checkClipboard();
  }

  @override
  void dispose() {
    _latitudeController.dispose();
    _longitudeController.dispose();
    _altitudeController.dispose();
    _accuracyController.dispose();
    _locationNameController.dispose();
    super.dispose();
  }

  // 读取剪切板并解析经纬度
  Future<void> _checkClipboard() async {
    try {
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      if (clipboardData?.text != null && clipboardData!.text!.isNotEmpty) {
        final text = clipboardData.text!;
        _parseAndFillCoordinates(text);
      }
    } catch (e) {
      // 忽略剪切板读取错误
      debugPrint('读取剪切板失败: $e');
    }
  }

  // 解析文本中的经纬度信息
  void _parseAndFillCoordinates(String text) {
    // 支持多种格式：
    // 1. "39.9075,116.3972" 或 "39.9075, 116.3972"
    // 2. "39.9075 116.3972"
    // 3. "lat:39.9075,lng:116.3972"
    // 4. "纬度:39.9075,经度:116.3972"

    // 移除空格并统一分隔符
    String cleanText = text.trim().replaceAll(' ', ',');

    // 正则表达式匹配经纬度
    final patterns = [
      // 匹配 "39.9075,116.3972" 或 "39.9075, 116.3972"
      RegExp(r'(-?\d+\.?\d*)[,\s]+(-?\d+\.?\d*)'),
      // 匹配 "lat:39.9075,lng:116.3972"
      RegExp(
        r'lat[:\s]*(-?\d+\.?\d*)[,\s]*lng[:\s]*(-?\d+\.?\d*)',
        caseSensitive: false,
      ),
      // 匹配 "纬度:39.9075,经度:116.3972"
      RegExp(r'纬度[:\s]*(-?\d+\.?\d*)[,\s]*经度[:\s]*(-?\d+\.?\d*)'),
      // 匹配 "latitude:39.9075,longitude:116.3972"
      RegExp(
        r'latitude[:\s]*(-?\d+\.?\d*)[,\s]*longitude[:\s]*(-?\d+\.?\d*)',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(cleanText);
      if (match != null && match.groupCount >= 2) {
        final lat = double.tryParse(match.group(1)!);
        final lng = double.tryParse(match.group(2)!);

        if (lat != null &&
            lng != null &&
            lat >= -90 &&
            lat <= 90 &&
            lng >= -180 &&
            lng <= 180) {
          setState(() {
            _latitudeController.text = lat.toString();
            _longitudeController.text = lng.toString();
          });
          _showSuccess('已从剪切板填充经纬度');
          return;
        }
      }
    }
  }

  // 加载缓存的位置列表
  Future<void> _loadCachedLocations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedString = prefs.getString(_cachedLocationsKey);
      if (cachedString != null) {
        final List<dynamic> decoded = jsonDecode(cachedString);
        setState(() {
          _cachedLocations = decoded
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        });
      }
    } catch (e) {
      debugPrint('加载缓存位置失败: $e');
    }
  }

  // 保存位置到缓存
  Future<void> _saveCachedLocation(String name, double lat, double lng) async {
    try {
      // 检查是否已存在相同名称或相同坐标的位置
      _cachedLocations.removeWhere(
        (loc) =>
            loc['name'] == name || (loc['lat'] == lat && loc['lng'] == lng),
      );

      // 添加新位置到列表开头
      _cachedLocations.insert(0, {'name': name, 'lat': lat, 'lng': lng});

      // 限制缓存数量（最多保存20个）
      if (_cachedLocations.length > 20) {
        _cachedLocations = _cachedLocations.sublist(0, 20);
      }

      // 保存到 SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cachedLocationsKey, jsonEncode(_cachedLocations));

      setState(() {});
      _showSuccess('位置已保存到快速列表');
    } catch (e) {
      debugPrint('保存位置失败: $e');
    }
  }

  // 删除缓存的位置
  Future<void> _deleteCachedLocation(int index) async {
    try {
      setState(() {
        _cachedLocations.removeAt(index);
      });

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cachedLocationsKey, jsonEncode(_cachedLocations));

      _showSuccess('位置已删除');
    } catch (e) {
      _showError('删除失败: $e');
    }
  }

  Future<void> _checkPermissions() async {
    try {
      final bool hasPermission = await platform.invokeMethod(
        'checkPermissions',
      );
      setState(() {
        _hasPermission = hasPermission;
        _statusMessage = hasPermission ? '已获得位置权限，可以开始使用' : '请先请求权限';
      });
    } catch (e) {
      _showError('检查权限失败: $e');
    }
  }

  Future<void> _requestPermissions() async {
    try {
      await platform.invokeMethod('requestPermissions');
      await Future.delayed(const Duration(milliseconds: 500));
      await _checkPermissions();
    } catch (e) {
      _showError('请求权限失败: $e');
    }
  }

  Future<void> _enableMockLocationProvider() async {
    try {
      await platform.invokeMethod('enableMockLocationProvider');
      _showSuccess('已启用模拟位置提供者');
    } on PlatformException catch (e) {
      if (e.code == 'SECURITY_ERROR') {
        _showError('请在设置->开发者选项中将本应用设置为"模拟位置应用"');
      } else {
        _showError('启用失败: ${e.message}');
      }
    } catch (e) {
      _showError('启用失败: $e');
    }
  }

  Future<void> _openDeveloperSettings() async {
    try {
      await platform.invokeMethod('openDeveloperSettings');
    } catch (e) {
      _showError('打开设置失败: $e');
    }
  }

  Future<void> _setMockLocation() async {
    if (!_hasPermission) {
      _showError('请先请求并获得位置权限');
      return;
    }

    final latitude = double.tryParse(_latitudeController.text);
    final longitude = double.tryParse(_longitudeController.text);
    final altitude = double.tryParse(_altitudeController.text) ?? 0.0;
    final accuracy = double.tryParse(_accuracyController.text) ?? 1.0;

    if (latitude == null || longitude == null) {
      _showError('请输入有效的经纬度');
      return;
    }

    if (latitude < -90 || latitude > 90) {
      _showError('纬度范围应为 -90 到 90');
      return;
    }

    if (longitude < -180 || longitude > 180) {
      _showError('经度范围应为 -180 到 180');
      return;
    }

    try {
      await platform.invokeMethod('setMockLocation', {
        'latitude': latitude,
        'longitude': longitude,
        'altitude': altitude,
        'accuracy': accuracy,
      });

      setState(() {
        _isMocking = true;
        _statusMessage = '位置模拟中: ($latitude, $longitude)';
      });

      _showSuccess('位置已设置');

      // 保存到缓存（如果有位置名称）
      final locationName = _locationNameController.text.trim();
      if (locationName.isNotEmpty) {
        await _saveCachedLocation(locationName, latitude, longitude);
      } else {
        // 如果没有名称，使用默认名称
        final defaultName =
            '位置 (${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)})';
        await _saveCachedLocation(defaultName, latitude, longitude);
      }
    } on PlatformException catch (e) {
      if (e.code == 'SECURITY_ERROR') {
        _showError('请在设置->开发者选项中将本应用设置为"模拟位置应用"');
      } else {
        _showError('设置位置失败: ${e.message}');
      }
    } catch (e) {
      _showError('设置位置失败: $e');
    }
  }

  Future<void> _stopMockLocation() async {
    try {
      await platform.invokeMethod('stopMockLocation');
      setState(() {
        _isMocking = false;
        _statusMessage = '已停止模拟位置';
      });
      _showSuccess('已停止模拟');
    } catch (e) {
      _showError('停止失败: $e');
    }
  }

  void _loadPresetLocation(Map<String, dynamic> location) {
    setState(() {
      _latitudeController.text = location['lat'].toString();
      _longitudeController.text = location['lng'].toString();
      _locationNameController.text = location['name'];
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('位置模拟器'), elevation: 2),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 状态卡片
            Card(
              color: _isMocking ? Colors.green[50] : Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Icon(
                      _isMocking ? Icons.location_on : Icons.location_off,
                      size: 48,
                      color: _isMocking ? Colors.green : Colors.grey,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _statusMessage,
                      style: Theme.of(context).textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 权限设置 - 授权后隐藏
            if (!_hasPermission) ...[
              Card(
                color: Colors.orange[50],
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.warning, color: Colors.orange),
                          const SizedBox(width: 8),
                          Text(
                            '需要授权',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: Colors.orange[900]),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '请先授予位置权限，然后在开发者选项中设置模拟位置应用。',
                        style: TextStyle(height: 1.5),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _requestPermissions,
                              icon: const Icon(Icons.location_on),
                              label: const Text('请求权限'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _enableMockLocationProvider,
                              icon: const Icon(Icons.developer_mode),
                              label: const Text('启用模拟'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _openDeveloperSettings,
                          icon: const Icon(Icons.settings, size: 18),
                          label: const Text('打开开发者选项'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 如果已授权，显示快捷启用按钮
            if (_hasPermission) ...[
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _enableMockLocationProvider,
                      icon: const Icon(Icons.developer_mode),
                      label: const Text('启用模拟提供者'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 1,
                    child: OutlinedButton.icon(
                      onPressed: _openDeveloperSettings,
                      icon: const Icon(Icons.settings, size: 18),
                      label: const Text('设置'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            // 快速位置 - 包含预设和缓存的位置
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '快速选择位置',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),

                    // 预设位置
                    const Text(
                      '常用城市：',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _presetLocations.map((location) {
                        return ActionChip(
                          label: Text(location['name']),
                          onPressed: () => _loadPresetLocation(location),
                          avatar: const Icon(Icons.place, size: 18),
                        );
                      }).toList(),
                    ),

                    // 缓存的位置
                    if (_cachedLocations.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '最近使用：',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          if (_cachedLocations.isNotEmpty)
                            TextButton.icon(
                              onPressed: () async {
                                final prefs =
                                    await SharedPreferences.getInstance();
                                await prefs.remove(_cachedLocationsKey);
                                setState(() {
                                  _cachedLocations.clear();
                                });
                                _showSuccess('已清除所有缓存位置');
                              },
                              icon: const Icon(Icons.delete_outline, size: 16),
                              label: const Text(
                                '清空',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _cachedLocations.asMap().entries.map<Widget>((
                          entry,
                        ) {
                          final index = entry.key;
                          final location = entry.value;
                          return InputChip(
                            label: Text(location['name']),
                            avatar: const Icon(Icons.history, size: 18),
                            deleteIcon: const Icon(Icons.close, size: 18),
                            onDeleted: () => _deleteCachedLocation(index),
                            onPressed: () => _loadPresetLocation(location),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 位置输入
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '输入位置信息',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),

                    // 位置名称输入框
                    TextField(
                      controller: _locationNameController,
                      decoration: const InputDecoration(
                        labelText: '位置名称（可选）',
                        hintText: '例如: 公司、家',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: _latitudeController,
                      decoration: const InputDecoration(
                        labelText: '纬度 (Latitude)',
                        hintText: '例如: 39.9075',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.south_america),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _longitudeController,
                      decoration: const InputDecoration(
                        labelText: '经度 (Longitude)',
                        hintText: '例如: 116.3972',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.east),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _altitudeController,
                            decoration: const InputDecoration(
                              labelText: '海拔 (米)',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _accuracyController,
                            decoration: const InputDecoration(
                              labelText: '精度 (米)',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // 操作按钮
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _setMockLocation,
                    icon: const Icon(Icons.gps_fixed),
                    label: const Text('设置位置'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isMocking ? _stopMockLocation : null,
                    icon: const Icon(Icons.stop),
                    label: const Text('停止模拟'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 使用说明
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          '使用说明',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: Colors.blue[900]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '1. 首次使用需要授予位置权限\n'
                      '2. 点击"打开开发者选项"快捷按钮，找到"选择模拟位置应用"，选择本应用\n'
                      '3. 返回应用，点击"启用模拟提供者"按钮\n'
                      '4. 可以从剪切板自动读取经纬度或手动输入\n'
                      '5. 输入位置名称后设置，位置会保存到快速列表\n'
                      '6. 使用完毕后点击"停止模拟"',
                      style: TextStyle(height: 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

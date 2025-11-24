package com.example.location_mock_app

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.location_mock_app/location"
    private val LOCATION_PERMISSION_REQUEST_CODE = 1001
    private lateinit var locationManager: LocationManager
    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        locationManager = getSystemService(Context.LOCATION_SERVICE) as LocationManager

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermissions" -> {
                    requestLocationPermissions(result)
                }
                "checkPermissions" -> {
                    val hasPermission = checkLocationPermissions()
                    result.success(hasPermission)
                }
                "setMockLocation" -> {
                    val latitude = call.argument<Double>("latitude")
                    val longitude = call.argument<Double>("longitude")
                    val altitude = call.argument<Double>("altitude") ?: 0.0
                    val accuracy = call.argument<Double>("accuracy")?.toFloat() ?: 1.0f

                    if (latitude != null && longitude != null) {
                        setMockLocation(latitude, longitude, altitude, accuracy, result)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Latitude and Longitude are required", null)
                    }
                }
                "stopMockLocation" -> {
                    stopMockLocation(result)
                }
                "enableMockLocationProvider" -> {
                    enableMockLocationProvider(result)
                }
                "openDeveloperSettings" -> {
                    openDeveloperSettings(result)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun checkLocationPermissions(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED &&
        ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestLocationPermissions(result: MethodChannel.Result) {
        if (checkLocationPermissions()) {
            result.success(true)
        } else {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                ),
                LOCATION_PERMISSION_REQUEST_CODE
            )
            // 注意：实际结果会在onRequestPermissionsResult中返回
            result.success(false)
        }
    }

    private fun enableMockLocationProvider(result: MethodChannel.Result) {
        try {
            if (!checkLocationPermissions()) {
                result.error("NO_PERMISSION", "Location permissions not granted", null)
                return
            }

            // 为GPS和Network提供者启用模拟位置
            val providers = listOf(
                LocationManager.GPS_PROVIDER,
                LocationManager.NETWORK_PROVIDER
            )

            for (provider in providers) {
                try {
                    // 移除现有的测试提供者（如果存在）
                    locationManager.removeTestProvider(provider)
                } catch (e: Exception) {
                    // 忽略错误，提供者可能不存在
                }

                // 添加测试提供者
                locationManager.addTestProvider(
                    provider,
                    false,  // requiresNetwork
                    false,  // requiresSatellite
                    false,  // requiresCell
                    false,  // hasMonetaryCost
                    true,   // supportsAltitude
                    true,   // supportsSpeed
                    true,   // supportsBearing
                    android.location.Criteria.POWER_LOW,
                    android.location.Criteria.ACCURACY_FINE
                )

                // 启用提供者
                locationManager.setTestProviderEnabled(provider, true)
            }

            result.success(true)
        } catch (e: SecurityException) {
            result.error(
                "SECURITY_ERROR",
                "请在开发者选项中将此应用设置为模拟位置应用",
                e.message
            )
        } catch (e: Exception) {
            result.error("ERROR", e.message, null)
        }
    }

    private fun setMockLocation(
        latitude: Double,
        longitude: Double,
        altitude: Double,
        accuracy: Float,
        result: MethodChannel.Result
    ) {
        try {
            if (!checkLocationPermissions()) {
                result.error("NO_PERMISSION", "Location permissions not granted", null)
                return
            }

            val providers = listOf(
                LocationManager.GPS_PROVIDER,
                LocationManager.NETWORK_PROVIDER
            )

            var successCount = 0
            val errors = mutableListOf<String>()

            for (provider in providers) {
                try {
                    // 确保提供者已添加和启用
                    ensureTestProviderEnabled(provider)

                    // 创建模拟位置
                    val mockLocation = Location(provider).apply {
                        this.latitude = latitude
                        this.longitude = longitude
                        this.altitude = altitude
                        this.accuracy = accuracy
                        this.time = System.currentTimeMillis()

                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.JELLY_BEAN_MR1) {
                            this.elapsedRealtimeNanos = SystemClock.elapsedRealtimeNanos()
                        }

                        // 设置一些额外的属性使位置看起来更真实
                        this.bearing = 0f
                        this.speed = 0f
                    }

                    // 设置模拟位置
                    locationManager.setTestProviderLocation(provider, mockLocation)
                    successCount++
                } catch (e: Exception) {
                    errors.add("$provider: ${e.message}")
                }
            }

            if (successCount > 0) {
                result.success(true)
            } else {
                result.error(
                    "ERROR",
                    "无法设置模拟位置。错误信息: ${errors.joinToString("; ")}",
                    null
                )
            }
        } catch (e: SecurityException) {
            result.error(
                "SECURITY_ERROR",
                "请在开发者选项中将此应用设置为模拟位置应用",
                e.message
            )
        } catch (e: Exception) {
            result.error("ERROR", "设置位置失败: ${e.message}", null)
        }
    }

    private fun ensureTestProviderEnabled(provider: String) {
        try {
            // 检查提供者是否已添加
            try {
                locationManager.getTestProviderLocation(provider)
                // 如果能获取到，说明提供者已存在，只需确保启用
                locationManager.setTestProviderEnabled(provider, true)
            } catch (e: IllegalArgumentException) {
                // 提供者不存在，需要添加
                locationManager.addTestProvider(
                    provider,
                    false,  // requiresNetwork
                    false,  // requiresSatellite
                    false,  // requiresCell
                    false,  // hasMonetaryCost
                    true,   // supportsAltitude
                    true,   // supportsSpeed
                    true,   // supportsBearing
                    android.location.Criteria.POWER_LOW,
                    android.location.Criteria.ACCURACY_FINE
                )
                locationManager.setTestProviderEnabled(provider, true)
            }
        } catch (e: Exception) {
            throw e
        }
    }

    private fun stopMockLocation(result: MethodChannel.Result) {
        try {
            val providers = listOf(
                LocationManager.GPS_PROVIDER,
                LocationManager.NETWORK_PROVIDER
            )

            for (provider in providers) {
                try {
                    locationManager.setTestProviderEnabled(provider, false)
                    locationManager.removeTestProvider(provider)
                } catch (e: Exception) {
                    // 忽略错误
                }
            }

            result.success(true)
        } catch (e: Exception) {
            result.error("ERROR", e.message, null)
        }
    }

    private fun openDeveloperSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)
            intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            // 如果无法打开开发者选项，尝试打开设置主页
            try {
                val fallbackIntent = Intent(Settings.ACTION_SETTINGS)
                fallbackIntent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                startActivity(fallbackIntent)
                result.success(true)
            } catch (ex: Exception) {
                result.error("ERROR", "无法打开设置页面: ${ex.message}", null)
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)

        if (requestCode == LOCATION_PERMISSION_REQUEST_CODE) {
            val granted = grantResults.isNotEmpty() &&
                         grantResults.all { it == PackageManager.PERMISSION_GRANTED }

            // 可以通过EventChannel通知Flutter权限结果
            // 这里简化处理，用户需要重新检查权限状态
        }
    }
}

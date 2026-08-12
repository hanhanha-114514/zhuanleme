package com.zhuanleme.zhuanleme

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "zhuanleme/platform",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isXiaomiDevice" -> result.success(
                    Build.MANUFACTURER.equals("Xiaomi", ignoreCase = true) ||
                        Build.BRAND.equals("Redmi", ignoreCase = true) ||
                        Build.BRAND.equals("POCO", ignoreCase = true),
                )
                "openHomeScreen" -> {
                    val intent = Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(intent)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}

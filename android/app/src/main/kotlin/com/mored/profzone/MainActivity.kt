package com.mored.profzone

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * القناة دي بتشغّل وتوقف خدمة مشاركة الشاشة.
 *
 * من أندرويد 14 لازم يكون فيه Foreground Service شغال بنوع mediaProjection
 * قبل ما النظام يسمح بعمل MediaProjection. لو الخدمة مش شغالة، عملية مشاركة
 * الشاشة بترمي SecurityException وبتقفل التطبيق كله.
 */
class MainActivity : FlutterActivity() {

    private val channelName = "com.mored.profzone/screen_capture"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startScreenCaptureService" -> result.success(startCaptureService())
                    "stopScreenCaptureService" -> result.success(stopCaptureService())
                    else -> result.notImplemented()
                }
            }
    }

    private fun startCaptureService(): Boolean {
        return try {
            val intent = Intent(this, ScreenCaptureService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
            true
        } catch (e: Exception) {
            // لو النظام رفض نبدأ الخدمة، بنرجّع false بدل ما نوقّع التطبيق.
            false
        }
    }

    private fun stopCaptureService(): Boolean {
        return try {
            stopService(Intent(this, ScreenCaptureService::class.java))
            true
        } catch (e: Exception) {
            false
        }
    }
}

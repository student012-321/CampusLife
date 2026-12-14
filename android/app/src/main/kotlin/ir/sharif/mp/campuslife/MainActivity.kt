package ir.sharif.mp.campuslife

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity is required by the fingerprint plugin (local_auth).
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "campuslife/notifications")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> result.success(askPermission())
                    "sync" -> {
                        val items = call.arguments as? List<*> ?: emptyList<Any>()
                        if (items.isNotEmpty()) askPermissionOnce()
                        Reminders.replaceAll(applicationContext, items)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun askPermission(): Boolean {
        if (Build.VERSION.SDK_INT < 33) return true
        val permission = Manifest.permission.POST_NOTIFICATIONS
        if (checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) return true
        requestPermissions(arrayOf(permission), 100)
        return false
    }

    private fun askPermissionOnce() {
        val prefs = getSharedPreferences("reminders", MODE_PRIVATE)
        if (prefs.getBoolean("asked", false)) return
        prefs.edit().putBoolean("asked", true).apply()
        askPermission()
    }
}

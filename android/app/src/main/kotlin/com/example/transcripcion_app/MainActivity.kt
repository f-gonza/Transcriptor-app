package com.example.transcripcion_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.transcripcion_app/permissions"
    private val micRequestCode = 1001
    private val notifRequestCode = 1002
    private var pendingMicResult: MethodChannel.Result? = null
    private var pendingNotifResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkMicrophonePermission" -> {
                        result.success(hasPermission(Manifest.permission.RECORD_AUDIO))
                    }
                    "requestMicrophonePermission" -> {
                        requestRuntimePermission(
                            Manifest.permission.RECORD_AUDIO,
                            micRequestCode,
                            result,
                            isMic = true
                        )
                    }
                    "isMicrophonePermanentlyDenied" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                            hasPermission(Manifest.permission.RECORD_AUDIO)
                        ) {
                            result.success(false)
                        } else {
                            val shouldShow = ActivityCompat.shouldShowRequestPermissionRationale(
                                this,
                                Manifest.permission.RECORD_AUDIO
                            )
                            result.success(!shouldShow)
                        }
                    }
                    "checkNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                            result.success(true)
                        } else {
                            result.success(hasPermission(Manifest.permission.POST_NOTIFICATIONS))
                        }
                    }
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                            result.success(true)
                        } else {
                            requestRuntimePermission(
                                Manifest.permission.POST_NOTIFICATIONS,
                                notifRequestCode,
                                result,
                                isMic = false
                            )
                        }
                    }
                    "openAppSettings" -> {
                        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                            data = Uri.fromParts("package", packageName, null)
                        }
                        startActivity(intent)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasPermission(permission: String): Boolean {
        return ContextCompat.checkSelfPermission(this, permission) ==
            PackageManager.PERMISSION_GRANTED
    }

    private fun requestRuntimePermission(
        permission: String,
        requestCode: Int,
        result: MethodChannel.Result,
        isMic: Boolean
    ) {
        if (hasPermission(permission) || Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            result.success(true)
            return
        }
        if (isMic) {
            if (pendingMicResult != null) {
                result.error("ALREADY_REQUESTING", "Mic permission request in progress", null)
                return
            }
            pendingMicResult = result
        } else {
            if (pendingNotifResult != null) {
                result.error("ALREADY_REQUESTING", "Notification permission request in progress", null)
                return
            }
            pendingNotifResult = result
        }
        ActivityCompat.requestPermissions(this, arrayOf(permission), requestCode)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        when (requestCode) {
            micRequestCode -> {
                pendingMicResult?.success(granted)
                pendingMicResult = null
            }
            notifRequestCode -> {
                pendingNotifResult?.success(granted)
                pendingNotifResult = null
            }
        }
    }
}
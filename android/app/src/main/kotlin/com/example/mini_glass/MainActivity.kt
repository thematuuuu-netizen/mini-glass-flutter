package com.example.mini_glass

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.PowerManager
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/// Round 8 (Fix Prompt 9, A7): the phone's own numbers for every history
/// entry — battery %, battery temperature (Android's standard
/// BatteryManager, no special permission) and the system thermal status
/// (PowerManager) — plus Save, which writes the plain-text report to
/// Downloads so the user can send it without touching any code.
///
/// Reads only; no network, no upload, no permissions to ask. The SoC
/// temperature is deliberately not invented: it needs root, and neither
/// DevTools nor BatteryManager exposes it.
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "mini_glass/device"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "read" -> {
                    try {
                        result.success(readDevice())
                    } catch (e: Exception) {
                        // No reading is better than a wrong one; the entry
                        // is written without the battery line.
                        result.success(null)
                    }
                }
                "saveReport" -> {
                    val text = call.argument<String>("text")
                    if (text == null) {
                        result.error("save", "missing text", null)
                    } else {
                        try {
                            result.success(saveReport(text))
                        } catch (e: Exception) {
                            result.error("save", e.message, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /// {percent, tempC, thermal} — all nullable, all from standard APIs.
    private fun readDevice(): Map<String, Any?> {
        // Sticky broadcast query with a null receiver: no permission, no
        // registration, exactly the documented way to read it.
        val sticky: Intent? = registerReceiver(
            null,
            IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        )
        var percent: Int? = null
        var tempC: Double? = null
        if (sticky != null) {
            val level = sticky.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
            val scale = sticky.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
            if (level >= 0 && scale > 0) {
                percent = (level * 100) / scale
            }
            // EXTRA_TEMPERATURE is tenths of a degree Celsius.
            val tenths = sticky.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, -1)
            if (tenths >= 0) {
                tempC = tenths / 10.0
            }
        }
        return mapOf(
            "percent" to percent,
            "tempC" to tempC,
            "thermal" to thermalStatus()
        )
    }

    /// PowerManager's thermal status level, by its standard names.
    private fun thermalStatus(): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            return "unsupported"
        }
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        return when (power.currentThermalStatus) {
            PowerManager.THERMAL_STATUS_NONE -> "none"
            PowerManager.THERMAL_STATUS_LIGHT -> "light"
            PowerManager.THERMAL_STATUS_MODERATE -> "moderate"
            PowerManager.THERMAL_STATUS_SEVERE -> "severe"
            PowerManager.THERMAL_STATUS_CRITICAL -> "critical"
            PowerManager.THERMAL_STATUS_EMERGENCY -> "emergency"
            PowerManager.THERMAL_STATUS_SHUTDOWN -> "shutdown"
            else -> "unknown"
        }
    }

    /// The report as a file the user can reach: the phone's Downloads
    /// (MediaStore, Android 10+, no permission), or the app's own
    /// downloads folder below that. Returns where it went.
    private fun saveReport(text: String): String {
        val stamp = SimpleDateFormat("yyyyMMdd-HHmmss", Locale.US).format(Date())
        val name = "mini-glass-report-$stamp.txt"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, name)
                put(MediaStore.Downloads.MIME_TYPE, "text/plain")
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val resolver = contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("no MediaStore uri")
            resolver.openOutputStream(uri)?.use {
                it.write(text.toByteArray(Charsets.UTF_8))
            } ?: throw IllegalStateException("no output stream")
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return "Downloads/$name"
        }
        val dir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir
        val file = File(dir, name)
        file.writeText(text)
        return file.absolutePath
    }
}

package com.aura.tracker.personal_tracker_mobile

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.content.ContextCompat
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.math.max

/**
 * Thread-safe native step baseline store backed by SharedPreferences and Sensor.TYPE_STEP_COUNTER.
 * Captures step snapshots periodically via WorkManager even while Flutter UI is closed.
 */
object StepCounterStore {
    private const val PREFS_NAME = "eranker_step_prefs"
    private const val KEY_BASELINE_JSON = "step_baseline_v1"
    private const val WORK_NAME = "eranker_step_snapshot_work"

    private val lock = Any()

    fun todayDateKey(now: Date = Date()): String {
        return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(now)
    }

    fun hasActivityPermission(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.ACTIVITY_RECOGNITION
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    fun hasStepSensor(context: Context): Boolean {
        val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        return sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null
    }

    fun schedulePeriodicWorker(context: Context) {
        if (!hasActivityPermission(context) || !hasStepSensor(context)) return
        val request = PeriodicWorkRequestBuilder<StepSnapshotWorker>(
            15, TimeUnit.MINUTES
        ).build()
        WorkManager.getInstance(context.applicationContext).enqueueUniquePeriodicWork(
            WORK_NAME,
            ExistingPeriodicWorkPolicy.KEEP,
            request
        )
    }

    /**
     * Reads a single cumulative step value from Sensor.TYPE_STEP_COUNTER with a short timeout
     * and updates the daily baseline atomically. Safe to call from WorkManager or MethodChannel.
     */
    fun captureSnapshot(context: Context, timeoutMs: Long = 2500L): Map<String, Any?>? {
        if (!hasActivityPermission(context)) return loadBaselineMap(context)
        val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        val stepSensor = sensorManager?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
            ?: return loadBaselineMap(context)

        var rawSteps: Int? = null
        val latch = CountDownLatch(1)

        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent?) {
                val value = event?.values?.firstOrNull()?.toInt()
                if (value != null) {
                    rawSteps = value
                    latch.countDown()
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }

        val handler = Handler(Looper.getMainLooper())
        sensorManager.registerListener(listener, stepSensor, SensorManager.SENSOR_DELAY_FASTEST, handler)
        try {
            latch.await(timeoutMs, TimeUnit.MILLISECONDS)
        } catch (_: InterruptedException) {
        } finally {
            sensorManager.unregisterListener(listener)
        }

        val measured = rawSteps
        return if (measured != null) {
            recordRawBootSteps(context, measured)
        } else {
            loadBaselineMap(context)
        }
    }

    fun recordRawBootSteps(context: Context, currentRawBootSteps: Int): Map<String, Any?> {
        synchronized(lock) {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val today = todayDateKey()
            val prev = parseBaseline(prefs.getString(KEY_BASELINE_JSON, null))
            val nowSec = System.currentTimeMillis() / 1000L

            val nextObj = if (prev == null || prev.optString("date") != today) {
                JSONObject().apply {
                    put("date", today)
                    put("last_raw_boot_steps", currentRawBootSteps)
                    put("today_steps", 0)
                    put("active_seconds", 0)
                    put("last_event_epoch_sec", nowSec)
                }
            } else {
                val prevRaw = if (prev.has("last_raw_boot_steps") && !prev.isNull("last_raw_boot_steps")) {
                    prev.getInt("last_raw_boot_steps")
                } else {
                    null
                }
                val delta = when {
                    prevRaw == null -> 0
                    currentRawBootSteps >= prevRaw -> currentRawBootSteps - prevRaw
                    else -> currentRawBootSteps // Device rebooted
                }
                val prevToday = prev.optInt("today_steps", 0)
                val prevActiveSec = prev.optInt("active_seconds", 0)
                val lastEpoch = prev.optLong("last_event_epoch_sec", 0L)
                val elapsed = if (lastEpoch > 0L && nowSec >= lastEpoch) (nowSec - lastEpoch).toInt() else 0

                val nextActiveSec = if (delta >= 5 && elapsed in 1..90) {
                    prevActiveSec + elapsed
                } else if (delta >= 15 && elapsed in 91..960) {
                    // Background WorkManager snapshot interval: estimate active seconds conservatively
                    prevActiveSec + (delta * 0.6).toInt().coerceAtMost(elapsed)
                } else {
                    prevActiveSec
                }

                JSONObject().apply {
                    put("date", today)
                    put("last_raw_boot_steps", currentRawBootSteps)
                    put("today_steps", prevToday + delta)
                    put("active_seconds", nextActiveSec)
                    put("last_event_epoch_sec", nowSec)
                }
            }

            prefs.edit().putString(KEY_BASELINE_JSON, nextObj.toString()).apply()
            return jsonToMap(nextObj)
        }
    }

    fun saveBaseline(
        context: Context,
        date: String,
        lastRawBootSteps: Int?,
        todaySteps: Int,
        activeSeconds: Int
    ): Map<String, Any?> {
        synchronized(lock) {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val prev = parseBaseline(prefs.getString(KEY_BASELINE_JSON, null))
            val resolvedRaw = lastRawBootSteps ?: if (prev != null && prev.optString("date") == date && prev.has("last_raw_boot_steps") && !prev.isNull("last_raw_boot_steps")) {
                prev.getInt("last_raw_boot_steps")
            } else {
                null
            }
            val resolvedSteps = if (prev != null && prev.optString("date") == date) {
                max(todaySteps, 0)
            } else {
                max(todaySteps, 0)
            }

            val obj = JSONObject().apply {
                put("date", date)
                if (resolvedRaw != null) {
                    put("last_raw_boot_steps", resolvedRaw)
                } else {
                    put("last_raw_boot_steps", JSONObject.NULL)
                }
                put("today_steps", resolvedSteps)
                put("active_seconds", max(activeSeconds, 0))
                put("last_event_epoch_sec", System.currentTimeMillis() / 1000L)
            }
            prefs.edit().putString(KEY_BASELINE_JSON, obj.toString()).apply()
            return jsonToMap(obj)
        }
    }

    fun loadBaselineMap(context: Context): Map<String, Any?>? {
        synchronized(lock) {
            val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val obj = parseBaseline(prefs.getString(KEY_BASELINE_JSON, null)) ?: return null
            return jsonToMap(obj)
        }
    }

    private fun parseBaseline(raw: String?): JSONObject? {
        if (raw.isNullOrBlank()) return null
        return runCatching { JSONObject(raw) }.getOrNull()
    }

    private fun jsonToMap(obj: JSONObject): Map<String, Any?> {
        val rawBoot = if (obj.has("last_raw_boot_steps") && !obj.isNull("last_raw_boot_steps")) {
            obj.getInt("last_raw_boot_steps")
        } else {
            null
        }
        return mapOf(
            "date" to obj.optString("date", todayDateKey()),
            "last_raw_boot_steps" to rawBoot,
            "today_steps" to obj.optInt("today_steps", 0),
            "active_seconds" to obj.optInt("active_seconds", 0)
        )
    }
}


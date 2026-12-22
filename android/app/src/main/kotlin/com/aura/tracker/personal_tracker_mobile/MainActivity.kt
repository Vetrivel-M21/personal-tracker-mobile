package com.aura.tracker.personal_tracker_mobile

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val stepChannelName = "com.aura.tracker.personal_tracker_mobile/step_counter"
    private val stepExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        StepCounterStore.schedulePeriodicWorker(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, stepChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleWorker" -> {
                        stepExecutor.execute {
                            StepCounterStore.schedulePeriodicWorker(applicationContext)
                            val snap = StepCounterStore.captureSnapshot(applicationContext)
                            runOnUiThread { result.success(snap) }
                        }
                    }

                    "captureSnapshot" -> {
                        stepExecutor.execute {
                            val snap = StepCounterStore.captureSnapshot(applicationContext)
                            runOnUiThread { result.success(snap) }
                        }
                    }

                    "recordRawBootSteps" -> {
                        val raw = call.argument<Int>("rawSteps")
                        if (raw == null) {
                            result.error("INVALID_ARGS", "rawSteps is required", null)
                        } else {
                            stepExecutor.execute {
                                val updated = StepCounterStore.recordRawBootSteps(applicationContext, raw)
                                runOnUiThread { result.success(updated) }
                            }
                        }
                    }

                    "loadBaseline" -> {
                        stepExecutor.execute {
                            val loaded = StepCounterStore.loadBaselineMap(applicationContext)
                            runOnUiThread { result.success(loaded) }
                        }
                    }

                    "saveBaseline" -> {
                        val date = call.argument<String>("date") ?: StepCounterStore.todayDateKey()
                        val lastRaw = call.argument<Int>("last_raw_boot_steps")
                        val todaySteps = call.argument<Int>("today_steps") ?: 0
                        val activeSeconds = call.argument<Int>("active_seconds") ?: 0
                        stepExecutor.execute {
                            val saved = StepCounterStore.saveBaseline(
                                applicationContext,
                                date,
                                lastRaw,
                                todaySteps,
                                activeSeconds
                            )
                            runOnUiThread { result.success(saved) }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        stepExecutor.shutdownNow()
        super.onDestroy()
    }
}

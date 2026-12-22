package com.aura.tracker.personal_tracker_mobile

import android.content.Context
import androidx.work.Worker
import androidx.work.WorkerParameters

/**
 * Periodic WorkManager task that snapshots Sensor.TYPE_STEP_COUNTER every ~15 minutes
 * so steps walked while the app is closed (and across midnight) are preserved.
 */
class StepSnapshotWorker(
    appContext: Context,
    workerParams: WorkerParameters
) : Worker(appContext, workerParams) {

    override fun doWork(): Result {
        return try {
            StepCounterStore.captureSnapshot(applicationContext, timeoutMs = 2500L)
            Result.success()
        } catch (_: Exception) {
            Result.retry()
        }
    }
}


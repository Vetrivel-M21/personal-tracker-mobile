package com.aura.tracker.personal_tracker_mobile

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Re-schedules the periodic step snapshot worker after device reboot or app update.
 */
class StepBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED || action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            StepCounterStore.schedulePeriodicWorker(context)
            StepCounterStore.captureSnapshot(context, timeoutMs = 1500L)
        }
    }
}


import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

class StepBaselineState {
  final String date;
  final int? lastRawBootSteps;
  final int todaySteps;
  final int activeSeconds;

  const StepBaselineState({
    required this.date,
    this.lastRawBootSteps,
    this.todaySteps = 0,
    this.activeSeconds = 0,
  });

  int get activeMinutes {
    final trackedMinutes = (activeSeconds / 60).floor();
    final cadenceEstimate = (todaySteps / 100).floor();
    return trackedMinutes > cadenceEstimate ? trackedMinutes : cadenceEstimate;
  }

  Map<String, dynamic> toJson() => {
        'date': date,
        'last_raw_boot_steps': lastRawBootSteps,
        'today_steps': todaySteps,
        'active_seconds': activeSeconds,
      };

  factory StepBaselineState.fromJson(Map<String, dynamic> json) {
    return StepBaselineState(
      date: json['date'] as String? ?? '',
      lastRawBootSteps: (json['last_raw_boot_steps'] as num?)?.toInt(),
      todaySteps: (json['today_steps'] as num?)?.toInt() ?? 0,
      activeSeconds: (json['active_seconds'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Computes the next daily step total from Android's cumulative boot counter,
/// safely handling midnight rollovers and device reboots.
StepBaselineState computeNextStepBaseline({
  required String todayKey,
  required StepBaselineState? previous,
  required int currentRawBootSteps,
  int elapsedSecondsSinceLastEvent = 0,
}) {
  if (previous == null || previous.date != todayKey) {
    return StepBaselineState(
      date: todayKey,
      lastRawBootSteps: currentRawBootSteps,
      todaySteps: 0,
      activeSeconds: 0,
    );
  }

  final prevRaw = previous.lastRawBootSteps;
  int delta = 0;
  if (prevRaw == null) {
    delta = 0;
  } else if (currentRawBootSteps >= prevRaw) {
    delta = currentRawBootSteps - prevRaw;
  } else {
    // Device rebooted since last reading: hardware counter reset to 0.
    delta = currentRawBootSteps;
  }

  int nextActiveSeconds = previous.activeSeconds;
  if (delta >= 5 &&
      elapsedSecondsSinceLastEvent > 0 &&
      elapsedSecondsSinceLastEvent <= 90) {
    nextActiveSeconds += elapsedSecondsSinceLastEvent;
  }

  return StepBaselineState(
    date: todayKey,
    lastRawBootSteps: currentRawBootSteps,
    todaySteps: previous.todaySteps + delta,
    activeSeconds: nextActiveSeconds,
  );
}

class StepTrackerService {
  static const _storageKey = 'activity_step_baseline_v1';
  static const MethodChannel _nativeChannel = MethodChannel(
    'com.aura.tracker.personal_tracker_mobile/step_counter',
  );

  final FlutterSecureStorage _storage;

  StepTrackerService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  static String localDateKey([DateTime? dt]) {
    final now = dt ?? DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<bool> hasPermission() async {
    if (kIsWeb) return false;
    try {
      final status = await Permission.activityRecognition.status;
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      final status = await Permission.activityRecognition.request();
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  Stream<StepCount> stepCountStream() {
    if (kIsWeb) return const Stream<StepCount>.empty();
    return Pedometer.stepCountStream;
  }

  /// Schedules the 15-minute native WorkManager snapshot job and reads an initial snapshot.
  Future<StepBaselineState?> scheduleNativeWorker() async {
    if (!_isAndroid) return null;
    try {
      final raw = await _nativeChannel.invokeMapMethod<String, dynamic>(
        'scheduleWorker',
      );
      if (raw == null) return null;
      return StepBaselineState.fromJson(raw);
    } catch (_) {
      return null;
    }
  }

  /// Captures an immediate snapshot from Android's hardware TYPE_STEP_COUNTER.
  Future<StepBaselineState?> captureNativeSnapshot() async {
    if (!_isAndroid) return null;
    try {
      final raw = await _nativeChannel.invokeMapMethod<String, dynamic>(
        'captureSnapshot',
      );
      if (raw == null) return null;
      return StepBaselineState.fromJson(raw);
    } catch (_) {
      return null;
    }
  }

  /// Atomically records a raw boot step reading in the native SharedPreferences store.
  Future<StepBaselineState?> recordRawBootStepsNative(int rawSteps) async {
    if (!_isAndroid) return null;
    try {
      final raw = await _nativeChannel.invokeMapMethod<String, dynamic>(
        'recordRawBootSteps',
        {'rawSteps': rawSteps},
      );
      if (raw == null) return null;
      return StepBaselineState.fromJson(raw);
    } catch (_) {
      return null;
    }
  }

  Future<StepBaselineState?> loadBaseline() async {
    if (_isAndroid) {
      try {
        final raw = await _nativeChannel.invokeMapMethod<String, dynamic>(
          'loadBaseline',
        );
        if (raw != null) {
          return StepBaselineState.fromJson(raw);
        }
      } catch (_) {}
    }

    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw == null || raw.isEmpty) return null;
      final parsed = StepBaselineState.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      if (_isAndroid) {
        await saveBaseline(parsed);
      }
      return parsed;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveBaseline(StepBaselineState state) async {
    if (_isAndroid) {
      try {
        await _nativeChannel.invokeMapMethod<String, dynamic>(
          'saveBaseline',
          state.toJson(),
        );
        return;
      } catch (_) {}
    }

    try {
      await _storage.write(
        key: _storageKey,
        value: jsonEncode(state.toJson()),
      );
    } catch (_) {}
  }
}

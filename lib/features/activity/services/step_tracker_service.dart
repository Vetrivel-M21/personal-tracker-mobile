import 'dart:convert';
import 'package:flutter/foundation.dart';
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
  final FlutterSecureStorage _storage;

  StepTrackerService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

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

  Future<StepBaselineState?> loadBaseline() async {
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw == null || raw.isEmpty) return null;
      return StepBaselineState.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveBaseline(StepBaselineState state) async {
    try {
      await _storage.write(
        key: _storageKey,
        value: jsonEncode(state.toJson()),
      );
    } catch (_) {}
  }
}


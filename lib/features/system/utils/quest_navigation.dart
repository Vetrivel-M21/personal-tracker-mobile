import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../workouts/models/workout_split.dart';
import '../../workouts/providers/workouts_provider.dart';
import '../../workouts/screens/log_session_screen.dart';
import '../../workouts/screens/workout_splits_screen.dart';
import '../models/hunter_models.dart';
import '../providers/hunter_provider.dart';

/// Deep-links from a Daily Quest into the matching active split day's
/// [LogSessionScreen], or falls back to [WorkoutSplitsScreen] if no
/// trainable split day is available.
Future<void> openTodayTrainingSession(
  BuildContext context,
  WidgetRef ref, {
  Quest? quest,
}) async {
  HapticFeedback.mediumImpact();

  final workoutsNotifier = ref.read(workoutsNotifierProvider.notifier);
  var activeSplit = ref.read(workoutsNotifierProvider).activeSplit;

  if (activeSplit == null) {
    await workoutsNotifier.loadWorkoutsData();
    if (!context.mounted) return;
    activeSplit = ref.read(workoutsNotifierProvider).activeSplit;
  }

  if (quest != null && quest.isPending) {
    // Transition pending quest to in_progress in the background.
    ref.read(hunterNotifierProvider.notifier).startQuest();
  }

  if (activeSplit != null && activeSplit.days.isNotEmpty) {
    final WorkoutSplitDay? matchedDay =
        activeSplit.findDayForQuest(splitDayId: quest?.splitDayId);
    if (matchedDay != null && !matchedDay.isRest && matchedDay.exercises.isNotEmpty) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LogSessionScreen(
            split: activeSplit!,
            day: matchedDay,
          ),
        ),
      );
      return;
    }
  }

  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const WorkoutSplitsScreen()),
  );
}


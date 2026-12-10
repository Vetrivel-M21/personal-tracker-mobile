import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../workouts/models/workout_split.dart';
import '../../workouts/providers/workouts_provider.dart';
import '../../workouts/screens/log_session_screen.dart';
import '../../workouts/screens/workout_splits_screen.dart';
import '../models/hunter_models.dart';
import '../providers/hunter_provider.dart';
import '../screens/hunter_quest_screen.dart';

/// Deep-links from a Daily Quest into the matching active split day's
/// [LogSessionScreen], opens [HunterQuestScreen] on scheduled rest days, or
/// falls back to [WorkoutSplitsScreen] if no trainable split day is available.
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

  final currentQuest = quest ?? ref.read(hunterNotifierProvider).todayQuest;
  if (currentQuest != null && currentQuest.isPending) {
    // Transition pending quest to in_progress in the background.
    ref.read(hunterNotifierProvider.notifier).startQuest();
  }

  if (activeSplit != null && activeSplit.days.isNotEmpty) {
    final WorkoutSplitDay? matchedDay =
        activeSplit.findDayForQuest(splitDayId: currentQuest?.splitDayId);
    if (matchedDay != null && matchedDay.isRest) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const HunterQuestScreen()),
      );
      return;
    }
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

  final questKind = currentQuest?.kind.toLowerCase() ?? '';
  final linkedDayLower = currentQuest?.linkedDayName?.toLowerCase() ?? '';
  final titleLower = currentQuest?.title.toLowerCase() ?? '';
  final isRestQuest = questKind == 'rest' ||
      linkedDayLower.contains('rest') ||
      titleLower.contains('rest');
  if (isRestQuest) {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const HunterQuestScreen()),
    );
    return;
  }

  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const WorkoutSplitsScreen()),
  );
}


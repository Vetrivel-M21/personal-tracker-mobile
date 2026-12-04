import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_tracker_mobile/core/network/api_client.dart';
import 'package:personal_tracker_mobile/features/auth/providers/auth_provider.dart';
import 'package:personal_tracker_mobile/features/system/models/hunter_models.dart';
import 'package:personal_tracker_mobile/features/system/models/level_up_event.dart';
import 'package:personal_tracker_mobile/features/system/providers/hunter_provider.dart';
import 'package:personal_tracker_mobile/features/system/services/hunter_service.dart';
import 'package:personal_tracker_mobile/features/system/widgets/level_up_overlay.dart';

class _FakeApiClient implements ApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHunterService extends HunterService {
  int _profileCallCount = 0;

  _FakeHunterService() : super(apiClient: _FakeApiClient());

  @override
  Future<Quest> getTodayQuest() async {
    return const Quest(
      id: 'q1',
      userId: 'u1',
      questDate: '2026-12-04',
      rank: 'E',
      status: 'in_progress',
      title: 'Daily Trial',
      description: 'Complete training',
      rewardXp: 150,
      items: [
        QuestItem(
          id: 'i1',
          questId: 'q1',
          description: 'Pushups',
          targetCount: 20,
          currentCount: 20,
          unit: 'reps',
          statType: 'STR',
          isCompleted: true,
        ),
      ],
    );
  }

  @override
  Future<HunterProfile> getHunterProfile() async {
    _profileCallCount++;
    if (_profileCallCount == 1) {
      return const HunterProfile(
        userId: 'u1',
        name: 'Jinwoo',
        rank: 'E',
        level: 4,
        xp: 350,
        xpIntoLevel: 50,
        xpForNextLevel: 100,
        stats: HunterStats(str: 10, agi: 10, vit: 10, end: 10, streakShields: 1),
        titles: [],
        recentXpEvents: [],
      );
    }
    return const HunterProfile(
      userId: 'u1',
      name: 'Jinwoo',
      rank: 'D',
      level: 5,
      xp: 500,
      xpIntoLevel: 0,
      xpForNextLevel: 150,
      stats: HunterStats(str: 11, agi: 11, vit: 10, end: 10, streakShields: 1),
      titles: [],
      recentXpEvents: [],
    );
  }

  @override
  Future<Map<String, dynamic>> completeQuest(String questId) async {
    return {
      'xp_earned': 150,
      'unlocked_titles': ['Iron Will'],
      'quest': {
        'id': questId,
        'user_id': 'u1',
        'quest_date': '2026-12-04',
        'rank': 'E',
        'status': 'completed',
        'title': 'Daily Trial',
        'description': 'Complete training',
        'reward_xp': 150,
        'items': [],
      },
    };
  }
}

class _NoopAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  _NoopAuthNotifier() : super(const AuthState.initial());

  @override
  Future<void> checkAuthStatus() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('LevelUpEvent model', () {
    test('detects rank up and filters non-zero stat gains', () {
      const event = LevelUpEvent(
        oldLevel: 4,
        newLevel: 5,
        oldRank: 'E',
        newRank: 'D',
        xpGained: 150,
        statGains: {'STR': 1, 'AGI': 0, 'VIT': 2},
        unlockedTitle: 'Iron Will',
      );

      expect(event.isRankUp, isTrue);
      expect(event.nonZeroStatGains, {'STR': 1, 'VIT': 2});
    });
  });

  group('HunterNotifier level-up detection', () {
    test('sets pendingLevelUp on completeQuest when level increases and clears on clearLevelUp', () async {
      final container = ProviderContainer(
        overrides: [
          hunterServiceProvider.overrideWithValue(_FakeHunterService()),
          authNotifierProvider.overrideWith((ref) => _NoopAuthNotifier()),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(hunterNotifierProvider.notifier);
      // Wait for initial load() in constructor
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(container.read(hunterNotifierProvider).profile?.level, 4);
      expect(container.read(hunterNotifierProvider).pendingLevelUp, isNull);

      final ok = await notifier.completeQuest();
      expect(ok, isTrue);

      final state = container.read(hunterNotifierProvider);
      expect(state.profile?.level, 5);
      expect(state.pendingLevelUp, isNotNull);
      expect(state.pendingLevelUp!.oldLevel, 4);
      expect(state.pendingLevelUp!.newLevel, 5);
      expect(state.pendingLevelUp!.oldRank, 'E');
      expect(state.pendingLevelUp!.newRank, 'D');
      expect(state.pendingLevelUp!.xpGained, 150);
      expect(state.pendingLevelUp!.nonZeroStatGains, {'STR': 1, 'AGI': 1});
      expect(state.pendingLevelUp!.unlockedTitle, 'Iron Will');

      notifier.clearLevelUp();
      expect(container.read(hunterNotifierProvider).pendingLevelUp, isNull);
    });
  });

  group('LevelUpOverlay widget', () {
    testWidgets('renders LEVEL UP, stat gains, title, and invokes onContinue', (tester) async {
      var continued = false;
      const event = LevelUpEvent(
        oldLevel: 2,
        newLevel: 3,
        oldRank: 'E',
        newRank: 'E',
        xpGained: 120,
        statGains: {'STR': 1, 'END': 1},
        unlockedTitle: 'First Awakening',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LevelUpOverlay(
              event: event,
              onContinue: () => continued = true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.text('LEVEL UP'), findsOneWidget);
      expect(find.text('LV. 2'), findsOneWidget);
      expect(find.text('LV. 3'), findsOneWidget);
      expect(find.text('+120 EXP'), findsOneWidget);
      expect(find.text('STR +1'), findsOneWidget);
      expect(find.text('END +1'), findsOneWidget);
      expect(find.text('TITLE UNLOCKED: First Awakening'), findsOneWidget);

      await tester.tap(find.text('CONTINUE'));
      await tester.pump();
      expect(continued, isTrue);
    });

    testWidgets('renders RANK UP instantly when reduceMotion is enabled', (tester) async {
      const event = LevelUpEvent(
        oldLevel: 4,
        newLevel: 5,
        oldRank: 'E',
        newRank: 'D',
        xpGained: 200,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: LevelUpOverlay(
                event: event,
                onContinue: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('RANK UP'), findsOneWidget);
      expect(find.text('LV. 4'), findsOneWidget);
      expect(find.text('LV. 5'), findsOneWidget);
    });
  });
}


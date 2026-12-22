import 'package:flutter_test/flutter_test.dart';
import 'package:personal_tracker_mobile/features/activity/services/step_tracker_service.dart';

void main() {
  group('StepBaselineState & computeNextStepBaseline', () {
    test('initializes fresh baseline on first reading of the day', () {
      final state = computeNextStepBaseline(
        todayKey: '2026-12-19',
        previous: null,
        currentRawBootSteps: 1200,
      );

      expect(state.date, '2026-12-19');
      expect(state.lastRawBootSteps, 1200);
      expect(state.todaySteps, 0);
      expect(state.activeSeconds, 0);
    });

    test('accumulates step delta and active seconds across readings', () {
      const prev = StepBaselineState(
        date: '2026-12-19',
        lastRawBootSteps: 1200,
        todaySteps: 50,
        activeSeconds: 30,
      );

      final next = computeNextStepBaseline(
        todayKey: '2026-12-19',
        previous: prev,
        currentRawBootSteps: 1240,
        elapsedSecondsSinceLastEvent: 25,
      );

      expect(next.todaySteps, 90);
      expect(next.lastRawBootSteps, 1240);
      expect(next.activeSeconds, 55);
    });

    test('handles device reboot where raw boot counter resets below previous', () {
      const prev = StepBaselineState(
        date: '2026-12-19',
        lastRawBootSteps: 5000,
        todaySteps: 800,
        activeSeconds: 400,
      );

      final next = computeNextStepBaseline(
        todayKey: '2026-12-19',
        previous: prev,
        currentRawBootSteps: 120,
        elapsedSecondsSinceLastEvent: 40,
      );

      expect(next.todaySteps, 920);
      expect(next.lastRawBootSteps, 120);
      expect(next.activeSeconds, 440);
    });

    test('resets daily counter on date rollover', () {
      const prev = StepBaselineState(
        date: '2026-12-18',
        lastRawBootSteps: 5000,
        todaySteps: 2500,
        activeSeconds: 1500,
      );

      final next = computeNextStepBaseline(
        todayKey: '2026-12-19',
        previous: prev,
        currentRawBootSteps: 5100,
      );

      expect(next.date, '2026-12-19');
      expect(next.todaySteps, 0);
      expect(next.lastRawBootSteps, 5100);
    });

    test('activeMinutes uses greater of tracked minutes or cadence estimate', () {
      const s = StepBaselineState(
        date: '2026-12-19',
        lastRawBootSteps: 1000,
        todaySteps: 1000,
        activeSeconds: 120,
      );
      expect(s.activeMinutes, 10);
    });
  });
}


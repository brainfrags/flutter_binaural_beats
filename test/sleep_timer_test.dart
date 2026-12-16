import 'package:fake_async/fake_async.dart';
import 'package:flutter_binaural_beats/src/sleep_timer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SleepTimer', () {
    test('fires once after the duration', () {
      fakeAsync((async) {
        var fired = 0;
        final t = SleepTimer(
          duration: const Duration(minutes: 30),
          onFinished: () => fired++,
        )..start();
        async.elapse(const Duration(minutes: 29, seconds: 59));
        expect(fired, 0);
        expect(t.remaining, const Duration(seconds: 1));
        async.elapse(const Duration(seconds: 1));
        expect(fired, 1);
        expect(t.isFinished, isTrue);
        expect(t.remaining, Duration.zero);
        async.elapse(const Duration(hours: 1));
        expect(fired, 1);
      });
    });

    test('paused time does not count', () {
      fakeAsync((async) {
        var fired = false;
        final t = SleepTimer(
          duration: const Duration(minutes: 10),
          onFinished: () => fired = true,
        )..start();
        async.elapse(const Duration(minutes: 4));
        t.pause();
        expect(t.isRunning, isFalse);
        async.elapse(const Duration(hours: 1));
        expect(fired, isFalse);
        expect(t.remaining, const Duration(minutes: 6));
        t.start();
        async.elapse(const Duration(minutes: 6));
        expect(fired, isTrue);
      });
    });

    test('cancel never fires and cannot restart', () {
      fakeAsync((async) {
        var fired = false;
        final t = SleepTimer(
          duration: const Duration(seconds: 5),
          onFinished: () => fired = true,
        )..start();
        t.cancel();
        t.start();
        async.elapse(const Duration(minutes: 1));
        expect(fired, isFalse);
        expect(t.isRunning, isFalse);
      });
    });

    test('ticks with the time left', () {
      fakeAsync((async) {
        final ticks = <Duration>[];
        SleepTimer(
          duration: const Duration(seconds: 3),
          onFinished: () {},
          onTick: ticks.add,
        ).start();
        async.elapse(const Duration(seconds: 3));
        expect(ticks.first, const Duration(seconds: 2));
        expect(ticks, contains(const Duration(seconds: 1)));
      });
    });
  });
}

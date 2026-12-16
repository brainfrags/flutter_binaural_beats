import 'dart:async';

import 'package:clock/clock.dart';

/// A countdown that calls [onFinished] once after [duration] of running
/// time. It can be paused and resumed; paused time does not count.
class SleepTimer {
  SleepTimer({
    required Duration duration,
    required this.onFinished,
    this.onTick,
    this.tickInterval = const Duration(seconds: 1),
  })  : assert(!duration.isNegative),
        _remaining = duration;

  /// Called once when the countdown reaches zero.
  final void Function() onFinished;

  /// Called every [tickInterval] while running, with the time left.
  final void Function(Duration remaining)? onTick;

  final Duration tickInterval;

  Duration _remaining;
  DateTime? _startedAt;
  Timer? _timer;
  Timer? _ticker;
  bool _finished = false;
  bool _cancelled = false;

  /// Whether the countdown is running (started, not paused, not done).
  bool get isRunning => _startedAt != null;

  /// Whether [onFinished] has been called.
  bool get isFinished => _finished;

  /// Time left on the countdown.
  Duration get remaining {
    final startedAt = _startedAt;
    if (startedAt == null) return _remaining;
    final left = _remaining - clock.now().difference(startedAt);
    return left.isNegative ? Duration.zero : left;
  }

  /// Starts or resumes the countdown. Does nothing if already running,
  /// finished or cancelled.
  void start() {
    if (isRunning || _finished || _cancelled) return;
    _startedAt = clock.now();
    _timer = Timer(_remaining, _finish);
    if (onTick != null) {
      _ticker = Timer.periodic(tickInterval, (_) => onTick!(remaining));
    }
  }

  /// Pauses the countdown, keeping the time left.
  void pause() {
    if (!isRunning) return;
    _remaining = remaining;
    _startedAt = null;
    _stopTimers();
  }

  /// Stops the countdown for good without calling [onFinished].
  void cancel() {
    pause();
    _cancelled = true;
  }

  void _finish() {
    _remaining = Duration.zero;
    _startedAt = null;
    _stopTimers();
    _finished = true;
    onFinished();
  }

  void _stopTimers() {
    _timer?.cancel();
    _timer = null;
    _ticker?.cancel();
    _ticker = null;
  }
}

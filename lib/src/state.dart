import 'frequencies.dart';

/// Playback status.
enum BinauralPlaybackStatus { stopped, playing, paused }

/// Snapshot of the player, published by [BinauralBeats.state].
class BinauralBeatsState {
  const BinauralBeatsState({
    required this.status,
    required this.frequencies,
    required this.volume,
    this.timerRemaining,
  });

  final BinauralPlaybackStatus status;

  /// Current (or last used) frequencies.
  final BinauralFrequencies frequencies;

  /// Volume 0..1 set by the app (before any ducking).
  final double volume;

  /// Time left on the sleep timer, or null when no timer runs.
  final Duration? timerRemaining;

  bool get isPlaying => status == BinauralPlaybackStatus.playing;
  bool get isPaused => status == BinauralPlaybackStatus.paused;
  bool get isStopped => status == BinauralPlaybackStatus.stopped;

  BinauralBeatsState copyWith({
    BinauralPlaybackStatus? status,
    BinauralFrequencies? frequencies,
    double? volume,
    Duration? Function()? timerRemaining,
  }) =>
      BinauralBeatsState(
        status: status ?? this.status,
        frequencies: frequencies ?? this.frequencies,
        volume: volume ?? this.volume,
        timerRemaining:
            timerRemaining != null ? timerRemaining() : this.timerRemaining,
      );

  @override
  String toString() => 'BinauralBeatsState($status, $frequencies, '
      'volume: $volume, timerRemaining: $timerRemaining)';
}

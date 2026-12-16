/// Binaural beats: two sine tones, one per ear, whose frequency difference
/// is heard as a beat.
///
/// ```dart
/// await BinauralBeats.init();
/// await BinauralBeats.play(carrier: 200, beat: 10);
/// BinauralBeats.setFrequencies(carrier: 200, beat: 6);
/// BinauralBeats.startTimer(const Duration(minutes: 30));
/// await BinauralBeats.stop();
/// ```
library;

export 'src/audio_handler.dart' show BinauralBeatsAudioHandler;
export 'src/binaural_beats.dart' show BinauralBeats;
export 'src/frequencies.dart' show BinauralFrequencies;
export 'src/options.dart'
    show BinauralAudioMode, BinauralBeatsOptions, InterruptionBehavior;
export 'src/sleep_timer.dart' show SleepTimer;
export 'src/state.dart' show BinauralBeatsState, BinauralPlaybackStatus;

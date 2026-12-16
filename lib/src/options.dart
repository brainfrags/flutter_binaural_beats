/// How binaural beats share the audio output with other apps and players.
enum BinauralAudioMode {
  /// Play together with other audio (music apps, other players in the app).
  /// Nobody is paused or lowered.
  mixWithOthers,

  /// Play and ask other audio to lower its volume (duck) while playing.
  duckOthers,

  /// Play alone: other audio is asked to pause.
  exclusive,
}

/// What to do when the system interrupts playback (a phone call, an alarm,
/// another app taking audio focus).
enum InterruptionBehavior {
  /// Pause during the interruption and resume automatically when it ends.
  pause,

  /// Keep playing. The OS may still silence audio during a phone call;
  /// playback carries on afterwards.
  keepPlaying,
}

/// Options for [BinauralBeats.init].
class BinauralBeatsOptions {
  const BinauralBeatsOptions({
    this.audioMode = BinauralAudioMode.mixWithOthers,
    this.interruptionBehavior = InterruptionBehavior.pause,
    this.pauseOnHeadphonesUnplugged = true,
    this.duckVolumeFactor = 0.3,
    this.defaultFade = const Duration(milliseconds: 800),
    this.timerFadeOut = const Duration(seconds: 10),
  }) : assert(duckVolumeFactor >= 0 && duckVolumeFactor <= 1);

  /// How playback shares the output with other audio.
  final BinauralAudioMode audioMode;

  /// What happens on a system interruption.
  final InterruptionBehavior interruptionBehavior;

  /// Pause when headphones are unplugged (binaural beats need headphones).
  final bool pauseOnHeadphonesUnplugged;

  /// Volume multiplier applied while another sound asks us to duck.
  final double duckVolumeFactor;

  /// Fade used by play / stop / pause / resume when none is given.
  final Duration defaultFade;

  /// Fade-out used when the sleep timer ends.
  final Duration timerFadeOut;
}

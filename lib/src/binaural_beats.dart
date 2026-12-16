import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'frequencies.dart';
import 'options.dart';
import 'sleep_timer.dart';
import 'state.dart';

/// Plays binaural beats: a sine tone at `carrier` Hz in the left ear and
/// one at `carrier + beat` Hz in the right ear.
///
/// Call [init] once, then [play], [setFrequencies], [setVolume], [pause],
/// [resume], [stop], and [dispose] when done. Listen to [state] for UI.
abstract final class BinauralBeats {
  static final _soloud = SoLoud.instance;

  static BinauralBeatsOptions _options = const BinauralBeatsOptions();
  static bool _initialized = false;
  static bool _ownsEngine = false;

  static AudioSession? _session;
  static bool _sessionActive = false;
  static final List<StreamSubscription<Object?>> _subscriptions = [];

  static AudioSource? _leftSource;
  static AudioSource? _rightSource;
  static SoundHandle? _group;
  static SoundHandle? _leftHandle;
  static SoundHandle? _rightHandle;

  static double _duckFactor = 1;
  static bool _pausedByInterruption = false;
  static SleepTimer? _timer;

  static Future<void> _queue = Future.value();

  static final _state = ValueNotifier<BinauralBeatsState>(
    BinauralBeatsState(
      status: BinauralPlaybackStatus.stopped,
      frequencies: BinauralFrequencies(carrier: 200, beat: 10),
      volume: 1,
    ),
  );

  /// Current player state, for building UI.
  static ValueListenable<BinauralBeatsState> get state => _state;

  /// Whether [init] has completed.
  static bool get isInitialized => _initialized;

  /// Options passed to [init].
  static BinauralBeatsOptions get options => _options;

  /// Starts the audio engine and configures the audio session.
  ///
  /// If the app already initialized `SoLoud.instance` itself, that engine is
  /// shared and [dispose] leaves it running.
  static Future<void> init([
    BinauralBeatsOptions options = const BinauralBeatsOptions(),
  ]) =>
      _serial(() async {
        if (_initialized) return;
        _options = options;

        if (!_soloud.isInitialized) {
          await _soloud.init();
          _ownsEngine = true;
        }
        _leftSource = await _soloud.loadWaveform(WaveForm.sin, false, 1, 0);
        _rightSource = await _soloud.loadWaveform(WaveForm.sin, false, 1, 0);

        if (_hasAudioSession) {
          final session = await AudioSession.instance;
          await session.configure(_sessionConfiguration(options.audioMode));
          _session = session;
          _subscriptions
            ..add(session.interruptionEventStream.listen(_onInterruption))
            ..add(session.becomingNoisyEventStream.listen((_) {
              if (_options.pauseOnHeadphonesUnplugged &&
                  _state.value.isPlaying) {
                pause();
              }
            }));
        }
        _initialized = true;
      });

  /// Starts playing, or changes the frequencies if already playing.
  ///
  /// [carrier] and [beat] are clamped to the ranges in
  /// [BinauralFrequencies]. [fadeIn] defaults to
  /// [BinauralBeatsOptions.defaultFade].
  static Future<void> play({
    required double carrier,
    required double beat,
    double? volume,
    Duration? fadeIn,
  }) =>
      _serial(() async {
        _ensureInitialized();
        final freqs = BinauralFrequencies(carrier: carrier, beat: beat);
        final vol = (volume ?? _state.value.volume).clamp(0.0, 1.0).toDouble();

        if (_group != null) {
          _applyFrequencies(freqs);
          _state.value = _state.value.copyWith(frequencies: freqs);
          if (volume != null) _applyVolume(vol, _options.defaultFade);
          _state.value = _state.value.copyWith(volume: vol);
          if (_state.value.isPaused) await _resume(fadeIn);
          return;
        }

        await _activateSession();
        // Keep the output device running while we play (avoids the device
        // being stopped when Android dozes). Restored in _stop().
        if (!kIsWeb) _soloud.setAudioDeviceIdleTimeout(null);

        _applyFrequencies(freqs);
        final left = _soloud.play(_leftSource!, volume: 0, paused: true);
        final right = _soloud.play(_rightSource!, volume: 0, paused: true);
        _soloud.setPanAbsolute(left, 1, 0);
        _soloud.setPanAbsolute(right, 0, 1);

        // Start both voices in the same audio frame so they stay in phase.
        final group = _soloud.createVoiceGroup();
        _soloud.addVoicesToGroup(group, [left, right]);
        _leftHandle = left;
        _rightHandle = right;
        _group = group;
        _soloud.setPause(group, false);

        _state.value = _state.value.copyWith(
          status: BinauralPlaybackStatus.playing,
          frequencies: freqs,
          volume: vol,
        );
        _applyVolume(vol, fadeIn ?? _options.defaultFade);
        _timer?.start();
      });

  /// Changes the frequencies. Applies immediately while playing; otherwise
  /// stores them for the next [play]/[resume].
  static void setFrequencies({double? carrier, double? beat}) {
    final freqs =
        _state.value.frequencies.copyWith(carrier: carrier, beat: beat);
    if (_group != null) _applyFrequencies(freqs);
    _state.value = _state.value.copyWith(frequencies: freqs);
  }

  /// Sets the volume (0..1), optionally fading to it.
  static void setVolume(double volume, {Duration fade = Duration.zero}) {
    final vol = volume.clamp(0.0, 1.0).toDouble();
    if (_group != null && _state.value.isPlaying) _applyVolume(vol, fade);
    _state.value = _state.value.copyWith(volume: vol);
  }

  /// Pauses with a fade-out. The sleep timer pauses too.
  static Future<void> pause({Duration? fadeOut}) => _serial(() async {
        _pausedByInterruption = false;
        await _pause(fadeOut);
      });

  /// Resumes after [pause] with a fade-in.
  static Future<void> resume({Duration? fadeIn}) => _serial(() async {
        _pausedByInterruption = false;
        await _resume(fadeIn);
      });

  /// Stops with a fade-out and cancels the sleep timer.
  static Future<void> stop({Duration? fadeOut}) =>
      _serial(() => _stop(fadeOut));

  /// Stops playback with a fade-out after [duration] of playing time.
  /// Replaces any running timer. If not playing yet, the countdown starts
  /// with the next [play].
  static void startTimer(Duration duration) {
    _timer?.cancel();
    final timer = SleepTimer(
      duration: duration,
      onFinished: () {
        _timer = null;
        _state.value = _state.value.copyWith(timerRemaining: () => null);
        stop(fadeOut: _options.timerFadeOut);
      },
      onTick: (left) =>
          _state.value = _state.value.copyWith(timerRemaining: () => left),
    );
    _timer = timer;
    _state.value = _state.value.copyWith(timerRemaining: () => duration);
    if (_state.value.isPlaying) timer.start();
  }

  /// Cancels the sleep timer.
  static void cancelTimer() {
    _timer?.cancel();
    _timer = null;
    _state.value = _state.value.copyWith(timerRemaining: () => null);
  }

  /// Stops playback, frees the tones and the session listeners, and shuts
  /// the engine down if [init] started it. [init] can be called again.
  static Future<void> dispose() => _serial(() async {
        if (!_initialized) return;
        await _stop(Duration.zero);
        for (final s in _subscriptions) {
          await s.cancel();
        }
        _subscriptions.clear();
        _session = null;
        for (final source in [_leftSource, _rightSource]) {
          if (source != null) await _soloud.disposeSource(source);
        }
        _leftSource = null;
        _rightSource = null;
        if (_ownsEngine) {
          await _soloud.deinitAsync();
          _ownsEngine = false;
        }
        _initialized = false;
      });

  // ---------------------------------------------------------------------

  static Future<void> _pause(Duration? fadeOut) async {
    final group = _group;
    if (group == null || !_state.value.isPlaying) return;
    _soloud.setPause(group, true, fade: fadeOut ?? _options.defaultFade);
    _timer?.pause();
    _state.value = _state.value.copyWith(status: BinauralPlaybackStatus.paused);
  }

  static Future<void> _resume(Duration? fadeIn) async {
    final group = _group;
    if (group == null || !_state.value.isPaused) return;
    await _activateSession();
    _soloud.setPause(group, false, fade: fadeIn ?? _options.defaultFade);
    _timer?.start();
    _state.value =
        _state.value.copyWith(status: BinauralPlaybackStatus.playing);
  }

  static Future<void> _stop(Duration? fadeOut) async {
    cancelTimer();
    _pausedByInterruption = false;
    final group = _group;
    if (group != null) {
      _group = null;
      _leftHandle = null;
      _rightHandle = null;
      final fade =
          _state.value.isPlaying ? (fadeOut ?? _options.defaultFade) : null;
      _state.value =
          _state.value.copyWith(status: BinauralPlaybackStatus.stopped);
      await _soloud.stop(group, fadeOut: fade ?? Duration.zero);
      _soloud.destroyVoiceGroup(group);
    }
    if (!kIsWeb && _soloud.isInitialized) {
      _soloud.setAudioDeviceIdleTimeout(const Duration(milliseconds: 500));
    }
    await _deactivateSession();
  }

  static void _applyFrequencies(BinauralFrequencies freqs) {
    _soloud.setWaveformFreq(_leftSource!, freqs.left);
    _soloud.setWaveformFreq(_rightSource!, freqs.right);
  }

  static void _applyVolume(double volume, Duration fade) {
    final target = volume * _duckFactor;
    for (final h in [_leftHandle, _rightHandle]) {
      if (h == null) continue;
      if (fade > Duration.zero) {
        _soloud.fadeVolume(h, target, fade);
      } else {
        _soloud.setVolume(h, target);
      }
    }
  }

  // --- audio session -----------------------------------------------------

  static AudioSessionConfiguration _sessionConfiguration(
    BinauralAudioMode mode,
  ) {
    const attributes = AndroidAudioAttributes(
      usage: AndroidAudioUsage.media,
      contentType: AndroidAudioContentType.music,
    );
    return switch (mode) {
      BinauralAudioMode.mixWithOthers => const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.mixWithOthers,
          androidAudioAttributes: attributes,
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
          androidWillPauseWhenDucked: false,
        ),
      BinauralAudioMode.duckOthers => const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.duckOthers,
          androidAudioAttributes: attributes,
          androidAudioFocusGainType:
              AndroidAudioFocusGainType.gainTransientMayDuck,
          androidWillPauseWhenDucked: false,
        ),
      BinauralAudioMode.exclusive => const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.none,
          androidAudioAttributes: attributes,
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
          androidWillPauseWhenDucked: false,
        ),
    };
  }

  /// Platforms where `audio_session` has a native side. On Windows and
  /// Linux it has none (calling it would throw), and desktop apps keep
  /// playing when minimized, so no session is needed there.
  static bool get _hasAudioSession =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  /// On Android, requesting audio focus always makes other apps pause or
  /// duck, so in [BinauralAudioMode.mixWithOthers] focus is not requested.
  static bool get _requestsFocus =>
      !(_options.audioMode == BinauralAudioMode.mixWithOthers &&
          defaultTargetPlatform == TargetPlatform.android);

  static Future<void> _activateSession() async {
    final session = _session;
    if (session == null || _sessionActive || !_requestsFocus) return;
    _sessionActive = await session.setActive(true);
  }

  static Future<void> _deactivateSession() async {
    final session = _session;
    if (session == null || !_sessionActive) return;
    _sessionActive = false;
    try {
      await session.setActive(false);
    } catch (e) {
      debugPrint('flutter_binaural_beats: setActive(false) failed: $e');
    }
  }

  static void _onInterruption(AudioInterruptionEvent event) {
    if (_group == null) return;
    if (event.type == AudioInterruptionType.duck) {
      _duckFactor = event.begin ? _options.duckVolumeFactor : 1;
      if (_state.value.isPlaying) {
        _applyVolume(_state.value.volume, const Duration(milliseconds: 300));
      }
      return;
    }
    if (_options.interruptionBehavior == InterruptionBehavior.keepPlaying) {
      return;
    }
    _serial(() async {
      if (event.begin) {
        if (_state.value.isPlaying) {
          await _pause(const Duration(milliseconds: 100));
          _pausedByInterruption = true;
          // The OS took the focus; ask for it again on resume.
          _sessionActive = false;
        }
      } else if (_pausedByInterruption) {
        _pausedByInterruption = false;
        await _resume(null);
      }
    });
  }

  // --- helpers -------------------------------------------------------------

  static void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('Call BinauralBeats.init() first.');
    }
  }

  /// Runs [action] after the previous call finished, so play/stop/pause
  /// calls made in quick succession don't interleave.
  static Future<void> _serial(Future<void> Function() action) {
    final next = _queue.then((_) => action());
    _queue = next.catchError((Object _) {});
    return next;
  }
}

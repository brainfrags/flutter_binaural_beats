import 'package:audio_service/audio_service.dart';

import 'binaural_beats.dart';

/// Connects [BinauralBeats] to `audio_service`, so playback keeps going in
/// the background and shows play/pause/stop controls in the notification,
/// lock screen and Control Center.
///
/// `audio_service` allows one handler per app. If your app has no handler
/// of its own, call [register] once at startup (Android and iOS only).
/// If it already has one, forward its play/pause/stop to [BinauralBeats]
/// instead of using this class.
class BinauralBeatsAudioHandler extends BaseAudioHandler {
  BinauralBeatsAudioHandler({MediaItem? item}) {
    mediaItem.add(item ?? defaultItem);
    BinauralBeats.state.addListener(_publish);
    _publish();
  }

  /// Shown in the notification when no [MediaItem] is given.
  static const defaultItem = MediaItem(
    id: 'binaural_beats',
    title: 'Binaural beats',
    isLive: true,
  );

  /// Registers this handler with `audio_service`. Call once, after
  /// `WidgetsFlutterBinding.ensureInitialized()`.
  static Future<BinauralBeatsAudioHandler> register({
    AudioServiceConfig config = const AudioServiceConfig(
      androidNotificationChannelId: 'flutter_binaural_beats.playback',
      androidNotificationChannelName: 'Binaural beats',
      androidNotificationOngoing: true,
    ),
    MediaItem? item,
  }) =>
      AudioService.init(
        builder: () => BinauralBeatsAudioHandler(item: item),
        config: config,
      );

  /// Play after a pause, or start again with the last frequencies.
  @override
  Future<void> play() async {
    final s = BinauralBeats.state.value;
    if (s.isPaused) {
      await BinauralBeats.resume();
    } else if (s.isStopped) {
      await BinauralBeats.play(
        carrier: s.frequencies.carrier,
        beat: s.frequencies.beat,
      );
    }
  }

  @override
  Future<void> pause() => BinauralBeats.pause();

  @override
  Future<void> stop() async {
    await BinauralBeats.stop();
    await super.stop();
  }

  @override
  Future<void> onTaskRemoved() => stop();

  void _publish() {
    final s = BinauralBeats.state.value;
    playbackState.add(
      PlaybackState(
        controls: [
          if (s.isPlaying) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
        ],
        androidCompactActionIndices: const [0, 1],
        processingState: s.isStopped
            ? AudioProcessingState.idle
            : AudioProcessingState.ready,
        playing: s.isPlaying,
      ),
    );
  }

  /// Stops listening to [BinauralBeats.state].
  void detach() => BinauralBeats.state.removeListener(_publish);
}


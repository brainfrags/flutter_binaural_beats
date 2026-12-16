# flutter_binaural_beats

Reusable Flutter feature for playing binaural beats: two sine tones, one per ear, whose frequency difference creates the beat.

- Left ear: `carrier` Hz. Right ear: `carrier + beat` Hz.
- Audio engine: [flutter_soloud](https://pub.dev/packages/flutter_soloud)
- Audio focus / mixing: [audio_session](https://pub.dev/packages/audio_session)
- Background playback: [audio_service](https://pub.dev/packages/audio_service)
- License: MIT

This package has no presets. Your app decides the values and passes them to `play`.

## Install

```yaml
dependencies:
  flutter_binaural_beats:
    git:
      url: https://github.com/brainfrags/flutter_binaural_beats
```

Requires Flutter 3.41+ (same as flutter_soloud 5.6).

## Usage

```dart
import 'package:flutter_binaural_beats/flutter_binaural_beats.dart';

await BinauralBeats.init(const BinauralBeatsOptions(
  audioMode: BinauralAudioMode.mixWithOthers,
  interruptionBehavior: InterruptionBehavior.pause,
));

await BinauralBeats.play(carrier: 200, beat: 10);   // alpha
BinauralBeats.setFrequencies(beat: 6);              // change while playing
BinauralBeats.setVolume(0.5, fade: const Duration(seconds: 1));
BinauralBeats.startTimer(const Duration(minutes: 30)); // fade out + stop

await BinauralBeats.pause();
await BinauralBeats.resume();
await BinauralBeats.stop();
await BinauralBeats.dispose();
```

Build UI from `BinauralBeats.state` (a `ValueListenable<BinauralBeatsState>`): status (stopped / playing / paused), frequencies, volume and time left on the timer.

```dart
ValueListenableBuilder(
  valueListenable: BinauralBeats.state,
  builder: (context, s, _) => Text(s.isPlaying ? 'Playing' : 'Stopped'),
);
```

## API

| Call | What it does |
|---|---|
| `init([options])` | Starts the engine (or shares one your app already started) and configures the audio session. |
| `play(carrier:, beat:, volume:, fadeIn:)` | Starts playing. If already playing, changes frequencies/volume. |
| `setFrequencies(carrier:, beat:)` | Changes frequencies while playing, or stores them for the next play. |
| `setVolume(v, fade:)` | Volume 0–1. |
| `pause({fadeOut})` / `resume({fadeIn})` | Pause and resume with fades. The timer pauses too. |
| `stop({fadeOut})` | Fades out, stops, cancels the timer. |
| `startTimer(duration)` / `cancelTimer()` | Stop with a fade-out after this much playing time. |
| `dispose()` | Frees everything. `init` can be called again. |

Input ranges (values outside are clamped): carrier 20–1500 Hz, beat 0.5–40 Hz. NaN or infinity throws `ArgumentError`.

### Options (`BinauralBeatsOptions`)

| Option | Default | Meaning |
|---|---|---|
| `audioMode` | `mixWithOthers` | `mixWithOthers`: play together with other audio. `duckOthers`: other audio gets quieter. `exclusive`: other audio pauses. |
| `interruptionBehavior` | `pause` | `pause`: pause on a call/alarm and resume when it ends. `keepPlaying`: ignore (the OS may still silence a call). |
| `pauseOnHeadphonesUnplugged` | `true` | Pause when headphones are removed. |
| `duckVolumeFactor` | `0.3` | Our volume while another sound asks us to duck. |
| `defaultFade` | 800 ms | Fade for play/pause/resume/stop. |
| `timerFadeOut` | 10 s | Fade when the timer ends. |

On Android, `mixWithOthers` does not request audio focus (any focus request makes other apps pause or duck). On Windows and Linux these options have no effect.

## Background playback

`audio_service` allows one handler per app.

- **No handler of your own:** call `BinauralBeatsAudioHandler.register()` once in `main()` before `runApp`. On Android, iOS and macOS it shows play/pause/stop in the notification and lock screen; on Windows and Linux it does nothing.
- **You already use audio_service:** forward your handler's play/pause/stop to `BinauralBeats`.

While playing, the package calls `SoLoud.instance.setAudioDeviceIdleTimeout(null)` so the output device is not stopped while the phone sleeps, and restores the default 500 ms when stopped.

### Android

`android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>

<application ...>
  <activity android:name=".MainActivity" ...> ... </activity>

  <service android:name="com.ryanheise.audioservice.AudioService"
      android:foregroundServiceType="mediaPlayback"
      android:exported="true">
    <intent-filter>
      <action android:name="android.media.browse.MediaBrowserService"/>
    </intent-filter>
  </service>

  <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"
      android:exported="true">
    <intent-filter>
      <action android:name="android.intent.action.MEDIA_BUTTON"/>
    </intent-filter>
  </receiver>
</application>
```

`MainActivity.kt`:

```kotlin
import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity()
```

### iOS

`ios/Runner/Info.plist`:

```xml
<key>UIBackgroundModes</key>
<array>
  <string>audio</string>
</array>
```

The audio session uses the `playback` category, so sound also plays with the silent switch on.

### Windows

Supported. No extra settings in the app.

- Windows development needs Visual Studio with the "Desktop development with C++" workload (normal Flutter Windows requirement).
- Playback keeps going when the window is minimized, so no background service is needed. `BinauralBeatsAudioHandler.register()` returns null and does nothing.
- `audio_session` has no Windows support, so the package skips it: `audioMode` and `interruptionBehavior` have no effect, and playback always mixes with other apps.
- No media controls in the taskbar or lock screen.
- When the PC goes to sleep, audio stops.

### macOS / Linux

macOS works like iOS (audio session and audio_service supported). Linux works like Windows (no audio session, no background service).

## Example

`example/` has presets (carrier 200 Hz: delta 2, theta 6, alpha 10, beta 18, gamma 40 Hz), sliders, volume, timer and a play button.

Platform folders are not committed. Create them first:

```sh
cd example
flutter create . --platforms=windows,android,ios
```

Then apply the Android and iOS settings above (Windows needs none) and run.

## Notes

- Use headphones: each ear must hear only its own tone.
- Frequency changes: flutter_soloud's sine generator keeps its phase and glides to the new frequency, so changes should not click. Check on a real device.

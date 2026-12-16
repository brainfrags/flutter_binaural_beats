## 0.1.0

- First version.
- `BinauralBeats` API: `init`, `play`, `setFrequencies`, `setVolume`, `pause`, `resume`, `stop`, `dispose`, `state`.
- Two sine tones from flutter_soloud, left = carrier, right = carrier + beat, started together in one voice group.
- Input ranges: carrier 20–1500 Hz, beat 0.5–40 Hz.
- Fade in / out on play, pause, resume, stop and volume changes.
- Sleep timer (`startTimer` / `cancelTimer`) that fades out and stops.
- Audio modes (mix with others / duck others / exclusive) and interruption behavior (pause and auto-resume / keep playing) via audio_session.
- Background playback and notification controls via audio_service (`BinauralBeatsAudioHandler`).
- Windows and Linux: audio_session and audio_service are skipped, so init and playback work there.
- Example app with presets, frequency sliders, volume, timer.

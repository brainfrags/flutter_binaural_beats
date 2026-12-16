import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_binaural_beats/flutter_binaural_beats.dart';

/// Example presets. The package has no presets: the app picks the values.
const double presetCarrier = 200;
const presets = <(String, double)>[
  ('Delta', 2),
  ('Theta', 6),
  ('Alpha', 10),
  ('Beta', 18),
  ('Gamma', 40),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Background playback + notification controls (Android / iOS only).
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await BinauralBeatsAudioHandler.register();
  }

  await BinauralBeats.init(
    const BinauralBeatsOptions(
      audioMode: BinauralAudioMode.mixWithOthers,
      interruptionBehavior: InterruptionBehavior.pause,
    ),
  );

  runApp(const MaterialApp(home: ExamplePage()));
}

class ExamplePage extends StatefulWidget {
  const ExamplePage({super.key});

  @override
  State<ExamplePage> createState() => _ExamplePageState();
}

class _ExamplePageState extends State<ExamplePage> {
  double _carrier = presetCarrier;
  double _beat = 10;
  Duration? _timer;

  void _setFrequencies({double? carrier, double? beat}) {
    setState(() {
      _carrier = carrier ?? _carrier;
      _beat = beat ?? _beat;
    });
    BinauralBeats.setFrequencies(carrier: _carrier, beat: _beat);
  }

  Future<void> _togglePlay(BinauralBeatsState s) async {
    if (s.isPlaying) {
      await BinauralBeats.stop();
    } else if (s.isPaused) {
      await BinauralBeats.resume();
    } else {
      if (_timer != null) BinauralBeats.startTimer(_timer!);
      await BinauralBeats.play(carrier: _carrier, beat: _beat);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Binaural beats')),
      body: ValueListenableBuilder<BinauralBeatsState>(
        valueListenable: BinauralBeats.state,
        builder: (context, s, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Use headphones.'),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final (name, beat) in presets)
                  ChoiceChip(
                    label: Text('$name ${beat.toStringAsFixed(0)} Hz'),
                    selected: _beat == beat && _carrier == presetCarrier,
                    onSelected: (_) =>
                        _setFrequencies(carrier: presetCarrier, beat: beat),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Carrier (left ear): ${_carrier.toStringAsFixed(0)} Hz'),
            Slider(
              min: BinauralFrequencies.minCarrier,
              max: BinauralFrequencies.maxCarrier,
              value: _carrier,
              onChanged: (v) => _setFrequencies(carrier: v),
            ),
            Text('Beat: ${_beat.toStringAsFixed(1)} Hz  '
                '(right ear: ${(_carrier + _beat).toStringAsFixed(1)} Hz)'),
            Slider(
              min: BinauralFrequencies.minBeat,
              max: BinauralFrequencies.maxBeat,
              value: _beat,
              onChanged: (v) => _setFrequencies(beat: v),
            ),
            Text('Volume: ${(s.volume * 100).round()}%'),
            Slider(
              value: s.volume,
              onChanged: (v) => BinauralBeats.setVolume(v),
            ),
            Row(
              children: [
                const Text('Timer: '),
                DropdownButton<Duration?>(
                  value: _timer,
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Off')),
                    DropdownMenuItem(
                      value: Duration(minutes: 1),
                      child: Text('1 min'),
                    ),
                    DropdownMenuItem(
                      value: Duration(minutes: 15),
                      child: Text('15 min'),
                    ),
                    DropdownMenuItem(
                      value: Duration(minutes: 30),
                      child: Text('30 min'),
                    ),
                    DropdownMenuItem(
                      value: Duration(minutes: 60),
                      child: Text('60 min'),
                    ),
                  ],
                  onChanged: (d) {
                    setState(() => _timer = d);
                    if (d == null) {
                      BinauralBeats.cancelTimer();
                    } else if (!s.isStopped) {
                      BinauralBeats.startTimer(d);
                    }
                  },
                ),
                const SizedBox(width: 12),
                if (s.timerRemaining != null)
                  Text(_format(s.timerRemaining!)),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: () => _togglePlay(s),
                  icon: Icon(s.isPlaying ? Icons.stop : Icons.play_arrow),
                  label: Text(s.isPlaying ? 'Stop' : 'Play'),
                ),
                const SizedBox(width: 12),
                if (s.isPlaying)
                  OutlinedButton(
                    onPressed: BinauralBeats.pause,
                    child: const Text('Pause'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _format(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

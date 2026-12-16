import 'package:flutter_binaural_beats/src/frequencies.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BinauralFrequencies', () {
    test('left is carrier, right is carrier + beat', () {
      final f = BinauralFrequencies(carrier: 200, beat: 10);
      expect(f.left, 200);
      expect(f.right, 210);
    });

    test('clamps carrier to 20..1500 Hz', () {
      expect(BinauralFrequencies(carrier: 5, beat: 10).carrier, 20);
      expect(BinauralFrequencies(carrier: 5000, beat: 10).carrier, 1500);
    });

    test('clamps beat to 0.5..40 Hz', () {
      expect(BinauralFrequencies(carrier: 200, beat: 0).beat, 0.5);
      expect(BinauralFrequencies(carrier: 200, beat: 100).beat, 40);
      expect(BinauralFrequencies(carrier: 1500, beat: 100).right, 1540);
    });

    test('rejects NaN and infinity', () {
      expect(
        () => BinauralFrequencies(carrier: double.nan, beat: 10),
        throwsArgumentError,
      );
      expect(
        () => BinauralFrequencies(carrier: 200, beat: double.infinity),
        throwsArgumentError,
      );
    });

    test('copyWith keeps the other value and clamps again', () {
      final f = BinauralFrequencies(carrier: 200, beat: 10);
      expect(f.copyWith(beat: 6), BinauralFrequencies(carrier: 200, beat: 6));
      expect(f.copyWith(carrier: 1).carrier, 20);
      expect(f.copyWith(carrier: 300).beat, 10);
    });
  });
}

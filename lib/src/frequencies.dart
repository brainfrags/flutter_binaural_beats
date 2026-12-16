/// Carrier and beat frequencies, clamped to safe ranges.
///
/// The left ear hears [left] (= carrier) and the right ear hears
/// [right] (= carrier + beat). The brain perceives the difference
/// ([beat]) as a pulsing tone.
class BinauralFrequencies {
  /// Lowest carrier frequency in Hz.
  static const double minCarrier = 20;

  /// Highest carrier frequency in Hz.
  static const double maxCarrier = 1500;

  /// Lowest beat frequency in Hz.
  static const double minBeat = 0.5;

  /// Highest beat frequency in Hz.
  static const double maxBeat = 40;

  /// Builds a pair, clamping [carrier] to [minCarrier]..[maxCarrier] and
  /// [beat] to [minBeat]..[maxBeat].
  ///
  /// Throws [ArgumentError] if either value is NaN or infinite.
  factory BinauralFrequencies({required double carrier, required double beat}) {
    _checkFinite(carrier, 'carrier');
    _checkFinite(beat, 'beat');
    return BinauralFrequencies._(
      carrier.clamp(minCarrier, maxCarrier).toDouble(),
      beat.clamp(minBeat, maxBeat).toDouble(),
    );
  }

  const BinauralFrequencies._(this.carrier, this.beat);

  /// Base frequency in Hz, played in the left ear.
  final double carrier;

  /// Beat frequency in Hz (difference between the ears).
  final double beat;

  /// Frequency of the left tone in Hz.
  double get left => carrier;

  /// Frequency of the right tone in Hz.
  double get right => carrier + beat;

  /// Returns a copy with the given values replaced (and clamped again).
  BinauralFrequencies copyWith({double? carrier, double? beat}) =>
      BinauralFrequencies(
        carrier: carrier ?? this.carrier,
        beat: beat ?? this.beat,
      );

  static void _checkFinite(double value, String name) {
    if (value.isNaN || value.isInfinite) {
      throw ArgumentError.value(value, name, 'must be a finite number');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is BinauralFrequencies &&
      other.carrier == carrier &&
      other.beat == beat;

  @override
  int get hashCode => Object.hash(carrier, beat);

  @override
  String toString() =>
      'BinauralFrequencies(carrier: $carrier Hz, beat: $beat Hz)';
}

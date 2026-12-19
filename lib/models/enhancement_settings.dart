/// Parameters controlling fog and rain visibility restoration.
class EnhancementSettings {
  const EnhancementSettings({
    this.dehaze = true,
    this.derain = false,
    this.strength = 65,
    this.naturalness = 75,
  });

  /// Whether atmospheric haze/fog removal is enabled.
  final bool dehaze;

  /// Whether rain streak/droplet attenuation is enabled.
  final bool derain;

  /// Restoration intensity from 0 to 100.
  final int strength;

  /// Color and texture preservation balance from 0 to 100.
  final int naturalness;

  /// At least one restoration target must be active before submitting a job.
  bool get isValid =>
      (dehaze || derain) &&
      strength >= 0 &&
      strength <= 100 &&
      naturalness >= 0 &&
      naturalness <= 100;

  String get modeSummary {
    if (dehaze && derain) {
      return 'Dehaze + Derain';
    }
    if (dehaze) {
      return 'Dehaze';
    }
    if (derain) {
      return 'Derain';
    }
    return 'None selected';
  }

  EnhancementSettings copyWith({
    bool? dehaze,
    bool? derain,
    int? strength,
    int? naturalness,
  }) {
    return EnhancementSettings(
      dehaze: dehaze ?? this.dehaze,
      derain: derain ?? this.derain,
      strength: (strength ?? this.strength).clamp(0, 100),
      naturalness: (naturalness ?? this.naturalness).clamp(0, 100),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'dehaze': dehaze,
      'derain': derain,
      'strength': strength,
      'naturalness': naturalness,
    };
  }

  factory EnhancementSettings.fromJson(Map<String, dynamic> json) {
    return EnhancementSettings(
      dehaze: json['dehaze'] == true,
      derain: json['derain'] == true,
      strength: _parseBoundedInt(json['strength'], fallback: 65),
      naturalness: _parseBoundedInt(json['naturalness'], fallback: 75),
    );
  }

  static int _parseBoundedInt(Object? value, {required int fallback}) {
    if (value is num) {
      return value.round().clamp(0, 100);
    }
    return fallback;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is EnhancementSettings &&
        other.dehaze == dehaze &&
        other.derain == derain &&
        other.strength == strength &&
        other.naturalness == naturalness;
  }

  @override
  int get hashCode => Object.hash(dehaze, derain, strength, naturalness);
}

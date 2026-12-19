/// Restoration modes supported by the FOGGO server-side API.
enum EnhancementMode {
  dehaze('dehaze', 'Dehaze', 'Reduce atmospheric fog, mist, and haze'),
  derain('derain', 'Derain', 'Remove rain streaks and water-droplet veil'),
  both('both', 'Fog + Rain', 'Combined dehazing and deraining restoration');

  const EnhancementMode(this.apiValue, this.label, this.description);

  final String apiValue;
  final String label;
  final String description;

  static EnhancementMode fromApi(String? value) {
    for (final mode in EnhancementMode.values) {
      if (mode.apiValue == value) {
        return mode;
      }
    }
    return EnhancementMode.both;
  }
}

/// Parameters sent to the dedicated server-side AI restoration provider.
class EnhancementSettings {
  const EnhancementSettings({
    this.mode = EnhancementMode.both,
    this.strength = 65,
    this.naturalness = 75,
  });

  final EnhancementMode mode;
  final int strength;
  final int naturalness;

  EnhancementSettings copyWith({
    EnhancementMode? mode,
    int? strength,
    int? naturalness,
  }) {
    return EnhancementSettings(
      mode: mode ?? this.mode,
      strength: (strength ?? this.strength).clamp(0, 100),
      naturalness: (naturalness ?? this.naturalness).clamp(0, 100),
    );
  }
}

/// Optional browser-side classical contrast/clarity inspection filter.
///
/// Strictly for visual preview in the browser; never represents AI restoration.
class LocalVisualPreview {
  const LocalVisualPreview({
    this.enabled = false,
    this.contrast = 20,
    this.clarity = 15,
  });

  final bool enabled;
  final int contrast;
  final int clarity;

  LocalVisualPreview copyWith({
    bool? enabled,
    int? contrast,
    int? clarity,
  }) {
    return LocalVisualPreview(
      enabled: enabled ?? this.enabled,
      contrast: (contrast ?? this.contrast).clamp(0, 100),
      clarity: (clarity ?? this.clarity).clamp(0, 100),
    );
  }

  /// Builds a 4x5 RGBA matrix for Flutter's [ColorFilter.matrix].
  List<double> buildColorMatrix() {
    final c = 1.0 + (contrast / 100.0) * 0.45;
    final offset = 128.0 * (1.0 - c) - (clarity / 100.0) * 8.0;
    final s = 1.0 + (clarity / 100.0) * 0.25;
    const rw = 0.2126;
    const gw = 0.7152;
    const bw = 0.0722;
    final sr = (1.0 - s) * rw;
    final sg = (1.0 - s) * gw;
    final sb = (1.0 - s) * bw;

    return <double>[
      (sr + s) * c,
      sg * c,
      sb * c,
      0,
      offset,
      sr * c,
      (sg + s) * c,
      sb * c,
      0,
      offset,
      sr * c,
      sg * c,
      (sb + s) * c,
      0,
      offset,
      0,
      0,
      0,
      1,
      0,
    ];
  }
}

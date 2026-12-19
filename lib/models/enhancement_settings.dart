/// Atmospheric visibility restoration modes supported by FOGGO.
enum EnhancementMode {
  dehaze(
    apiValue: 'dehaze',
    label: 'Dehaze',
    description: 'Cut atmospheric fog, mist, and low-contrast scatter.',
  ),
  derain(
    apiValue: 'derain',
    label: 'Derain',
    description: 'Remove rain streaks and water-veil occlusion.',
  ),
  both(
    apiValue: 'both',
    label: 'Dehaze + Derain',
    description: 'Joint visibility restoration for heavy storm conditions.',
  );

  const EnhancementMode({
    required this.apiValue,
    required this.label,
    required this.description,
  });

  final String apiValue;
  final String label;
  final String description;

  static EnhancementMode fromApiValue(String value) {
    for (final mode in values) {
      if (mode.apiValue == value) {
        return mode;
      }
    }
    return EnhancementMode.both;
  }
}

/// User-selected enhancement controls sent to the restoration API.
class EnhancementSettings {
  const EnhancementSettings({
    this.mode = EnhancementMode.both,
    this.strength = 68,
    this.naturalness = 72,
    this.localPreviewEnabled = false,
  });

  final EnhancementMode mode;

  /// Target fog/rain suppression intensity (`0..100`).
  final int strength;

  /// Color & tone preservation balance (`0..100`, higher = more natural).
  final int naturalness;

  /// Enables a local browser-side contrast/clarity visual adjustment preview.
  ///
  /// This is strictly a local visual preview and NEVER substitutes for
  /// server-side AI image restoration.
  final bool localPreviewEnabled;

  EnhancementSettings copyWith({
    EnhancementMode? mode,
    int? strength,
    int? naturalness,
    bool? localPreviewEnabled,
  }) {
    return EnhancementSettings(
      mode: mode ?? this.mode,
      strength: (strength ?? this.strength).clamp(0, 100),
      naturalness: (naturalness ?? this.naturalness).clamp(0, 100),
      localPreviewEnabled: localPreviewEnabled ?? this.localPreviewEnabled,
    );
  }

  Map<String, String> toFormFields() {
    return {
      'mode': mode.apiValue,
      'strength': strength.toString(),
      'naturalness': naturalness.toString(),
    };
  }
}

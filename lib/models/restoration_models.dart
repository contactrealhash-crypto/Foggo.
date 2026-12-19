import 'dart:typed_data';

enum EnhancementMode {
  dehaze('dehaze', 'Dehaze', 'Remove atmospheric fog and veil'),
  derain('derain', 'Derain', 'Suppress rain streaks and mist'),
  combined('combined', 'Fog + Rain', 'Joint dehazing and deraining');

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
    return EnhancementMode.combined;
  }
}

class EnhancementSettings {
  const EnhancementSettings({
    this.mode = EnhancementMode.combined,
    this.strength = 0.72,
    this.naturalness = 0.65,
    this.preserveHighlights = true,
  });

  final EnhancementMode mode;
  final double strength;
  final double naturalness;
  final bool preserveHighlights;

  EnhancementSettings copyWith({
    EnhancementMode? mode,
    double? strength,
    double? naturalness,
    bool? preserveHighlights,
  }) {
    return EnhancementSettings(
      mode: mode ?? this.mode,
      strength: strength ?? this.strength,
      naturalness: naturalness ?? this.naturalness,
      preserveHighlights: preserveHighlights ?? this.preserveHighlights,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'mode': mode.apiValue,
      'strength': double.parse(strength.toStringAsFixed(2)),
      'naturalness': double.parse(naturalness.toStringAsFixed(2)),
      'preserveHighlights': preserveHighlights,
    };
  }

  factory EnhancementSettings.fromJson(Map<String, dynamic> json) {
    final rawStrength = json['strength'];
    final rawNaturalness = json['naturalness'];
    final rawPreserve = json['preserveHighlights'];
    return EnhancementSettings(
      mode: EnhancementMode.fromApi(json['mode'] as String?),
      strength: rawStrength is num ? rawStrength.toDouble() : 0.72,
      naturalness: rawNaturalness is num ? rawNaturalness.toDouble() : 0.65,
      preserveHighlights: rawPreserve is bool ? rawPreserve : true,
    );
  }
}

class PreviewAdjustment {
  const PreviewAdjustment({
    this.enabled = false,
    this.contrast = 1.18,
    this.brightness = 0.02,
    this.saturation = 1.10,
  });

  final bool enabled;
  final double contrast;
  final double brightness;
  final double saturation;

  PreviewAdjustment copyWith({
    bool? enabled,
    double? contrast,
    double? brightness,
    double? saturation,
  }) {
    return PreviewAdjustment(
      enabled: enabled ?? this.enabled,
      contrast: contrast ?? this.contrast,
      brightness: brightness ?? this.brightness,
      saturation: saturation ?? this.saturation,
    );
  }
}

enum JobStatus {
  queued('queued', 'Queued'),
  processing('processing', 'Processing'),
  completed('completed', 'Restored'),
  failed('failed', 'Failed'),
  processorNotConfigured('processor_not_configured', 'Provider Unconfigured');

  const JobStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static JobStatus fromApi(String? value) {
    for (final status in JobStatus.values) {
      if (status.apiValue == value) {
        return status;
      }
    }
    return JobStatus.failed;
  }
}

class SelectedImage {
  const SelectedImage({
    required this.fileName,
    required this.mimeType,
    required this.bytes,
  });

  final String fileName;
  final String mimeType;
  final Uint8List bytes;

  int get sizeBytes => bytes.lengthInBytes;
}

class RestorationJob {
  const RestorationJob({
    required this.id,
    required this.status,
    required this.fileName,
    required this.mimeType,
    required this.originalSizeBytes,
    required this.settings,
    required this.createdAt,
    required this.updatedAt,
    required this.hasRestoredResult,
    this.restoredSizeBytes,
    this.completedAt,
    this.providerName,
    this.errorCode,
    this.errorMessage,
    this.restoredBytes,
    this.originalBytes,
  });

  final String id;
  final JobStatus status;
  final String fileName;
  final String mimeType;
  final int originalSizeBytes;
  final int? restoredSizeBytes;
  final EnhancementSettings settings;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final String? providerName;
  final String? errorCode;
  final String? errorMessage;
  final bool hasRestoredResult;
  final Uint8List? restoredBytes;
  final Uint8List? originalBytes;

  bool get canDownloadResult =>
      status == JobStatus.completed &&
      (hasRestoredResult || restoredBytes != null);

  RestorationJob copyWith({
    JobStatus? status,
    int? restoredSizeBytes,
    DateTime? updatedAt,
    DateTime? completedAt,
    String? providerName,
    String? errorCode,
    String? errorMessage,
    bool? hasRestoredResult,
    Uint8List? restoredBytes,
    Uint8List? originalBytes,
  }) {
    return RestorationJob(
      id: id,
      status: status ?? this.status,
      fileName: fileName,
      mimeType: mimeType,
      originalSizeBytes: originalSizeBytes,
      restoredSizeBytes: restoredSizeBytes ?? this.restoredSizeBytes,
      settings: settings,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
      providerName: providerName ?? this.providerName,
      errorCode: errorCode ?? this.errorCode,
      errorMessage: errorMessage ?? this.errorMessage,
      hasRestoredResult: hasRestoredResult ?? this.hasRestoredResult,
      restoredBytes: restoredBytes ?? this.restoredBytes,
      originalBytes: originalBytes ?? this.originalBytes,
    );
  }

  factory RestorationJob.fromJson(Map<String, dynamic> json) {
    final settingsMap = json['settings'] is Map<String, dynamic>
        ? json['settings'] as Map<String, dynamic>
        : <String, dynamic>{};
    final createdRaw = json['createdAt'] as String?;
    final updatedRaw = json['updatedAt'] as String?;
    final completedRaw = json['completedAt'] as String?;
    final origSize = json['originalSizeBytes'];
    final restSize = json['restoredSizeBytes'];

    return RestorationJob(
      id: (json['id'] as String?) ?? '',
      status: JobStatus.fromApi(json['status'] as String?),
      fileName: (json['fileName'] as String?) ?? 'image',
      mimeType: (json['mimeType'] as String?) ?? 'image/jpeg',
      originalSizeBytes: origSize is num ? origSize.toInt() : 0,
      restoredSizeBytes: restSize is num ? restSize.toInt() : null,
      settings: EnhancementSettings.fromJson(settingsMap),
      createdAt: DateTime.tryParse(createdRaw ?? '') ?? DateTime.now().toUtc(),
      updatedAt: DateTime.tryParse(updatedRaw ?? '') ?? DateTime.now().toUtc(),
      completedAt:
          completedRaw != null ? DateTime.tryParse(completedRaw) : null,
      providerName: json['providerName'] as String?,
      errorCode: json['errorCode'] as String?,
      errorMessage: json['errorMessage'] as String?,
      hasRestoredResult: json['hasRestoredResult'] == true,
    );
  }
}

class ApiCapabilities {
  const ApiCapabilities({
    required this.d1Configured,
    required this.r2Configured,
    required this.restorationProviderConfigured,
    required this.rateLimitBindingConfigured,
  });

  final bool d1Configured;
  final bool r2Configured;
  final bool restorationProviderConfigured;
  final bool rateLimitBindingConfigured;

  bool get readyForFullPipeline =>
      d1Configured && r2Configured && restorationProviderConfigured;

  factory ApiCapabilities.fromJson(Map<String, dynamic> json) {
    return ApiCapabilities(
      d1Configured: json['d1Configured'] == true,
      r2Configured: json['r2Configured'] == true,
      restorationProviderConfigured:
          json['restorationProviderConfigured'] == true,
      rateLimitBindingConfigured: json['rateLimitBindingConfigured'] == true,
    );
  }
}

class ApiHealthStatus {
  const ApiHealthStatus({
    required this.ok,
    required this.service,
    required this.version,
    required this.capabilities,
    required this.warnings,
    required this.sceneAnalysisNote,
  });

  final bool ok;
  final String service;
  final String version;
  final ApiCapabilities capabilities;
  final List<String> warnings;
  final String sceneAnalysisNote;

  factory ApiHealthStatus.fromJson(Map<String, dynamic> json) {
    final capMap = json['capabilities'] is Map<String, dynamic>
        ? json['capabilities'] as Map<String, dynamic>
        : <String, dynamic>{};
    final rawWarnings = json['warnings'];
    final warnings = <String>[];
    if (rawWarnings is List<dynamic>) {
      for (final item in rawWarnings) {
        if (item is String) {
          warnings.add(item);
        }
      }
    }
    return ApiHealthStatus(
      ok: json['ok'] == true,
      service: (json['service'] as String?) ?? 'foggo-api',
      version: (json['version'] as String?) ?? '0.1.0',
      capabilities: ApiCapabilities.fromJson(capMap),
      warnings: warnings,
      sceneAnalysisNote: (json['sceneAnalysisNote'] as String?) ?? '',
    );
  }
}

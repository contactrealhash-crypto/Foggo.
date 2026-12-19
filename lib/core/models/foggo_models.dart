import 'dart:typed_data';

enum RestorationMode {
  dehaze('dehaze', 'Dehaze', 'Atmospheric fog & haze'),
  derain('derain', 'Derain', 'Rain streaks & droplets'),
  both('both', 'Dehaze + Derain', 'Combined storm clearing');

  const RestorationMode(this.apiValue, this.label, this.description);

  final String apiValue;
  final String label;
  final String description;

  static RestorationMode fromApi(String? value) {
    for (final mode in values) {
      if (mode.apiValue == value) {
        return mode;
      }
    }
    return RestorationMode.both;
  }
}

class EnhancementSettings {
  const EnhancementSettings({
    this.mode = RestorationMode.both,
    this.strength = 0.65,
    this.naturalness = 0.70,
  });

  final RestorationMode mode;
  final double strength;
  final double naturalness;

  EnhancementSettings copyWith({
    RestorationMode? mode,
    double? strength,
    double? naturalness,
  }) {
    return EnhancementSettings(
      mode: mode ?? this.mode,
      strength: (strength ?? this.strength).clamp(0.0, 1.0),
      naturalness: (naturalness ?? this.naturalness).clamp(0.0, 1.0),
    );
  }
}

enum JobStatus {
  queued('queued', 'Queued'),
  processing('processing', 'Processing'),
  completed('completed', 'Completed'),
  failed('failed', 'Failed');

  const JobStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static JobStatus fromApi(String? value) {
    for (final status in values) {
      if (status.apiValue == value) {
        return status;
      }
    }
    return JobStatus.failed;
  }
}

class RestorationJob {
  const RestorationJob({
    required this.id,
    required this.status,
    required this.mode,
    required this.strength,
    required this.naturalness,
    required this.originalFilename,
    required this.originalMime,
    required this.originalSizeBytes,
    required this.createdAt,
    required this.updatedAt,
    this.restoredMime,
    this.restoredSizeBytes,
    this.providerName,
    this.processingMs,
    this.errorCode,
    this.errorMessage,
    this.completedAt,
    this.originalUrl,
    this.resultUrl,
  });

  final String id;
  final JobStatus status;
  final RestorationMode mode;
  final double strength;
  final double naturalness;
  final String originalFilename;
  final String originalMime;
  final int originalSizeBytes;
  final String? restoredMime;
  final int? restoredSizeBytes;
  final String? providerName;
  final int? processingMs;
  final String? errorCode;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final String? originalUrl;
  final String? resultUrl;

  bool get hasDownloadableResult =>
      status == JobStatus.completed &&
      resultUrl != null &&
      resultUrl!.isNotEmpty;

  factory RestorationJob.fromJson(Map<String, dynamic> json) {
    return RestorationJob(
      id: json['id'] as String? ?? '',
      status: JobStatus.fromApi(json['status'] as String?),
      mode: RestorationMode.fromApi(json['mode'] as String?),
      strength: (json['strength'] as num?)?.toDouble() ?? 0.65,
      naturalness: (json['naturalness'] as num?)?.toDouble() ?? 0.70,
      originalFilename: json['originalFilename'] as String? ?? 'image',
      originalMime: json['originalMime'] as String? ?? 'image/jpeg',
      originalSizeBytes: (json['originalSizeBytes'] as num?)?.toInt() ?? 0,
      restoredMime: json['restoredMime'] as String?,
      restoredSizeBytes: (json['restoredSizeBytes'] as num?)?.toInt(),
      providerName: json['providerName'] as String?,
      processingMs: (json['processingMs'] as num?)?.toInt(),
      errorCode: json['errorCode'] as String?,
      errorMessage: json['errorMessage'] as String?,
      createdAt: _parseDate(json['createdAt'] as String?),
      updatedAt: _parseDate(json['updatedAt'] as String?),
      completedAt: json['completedAt'] is String
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
      originalUrl: json['originalUrl'] as String?,
      resultUrl: json['resultUrl'] as String?,
    );
  }

  static DateTime _parseDate(String? raw) {
    if (raw == null) {
      return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    }
    return DateTime.tryParse(raw) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}

class HealthStatus {
  const HealthStatus({
    required this.status,
    required this.service,
    required this.version,
    required this.d1Configured,
    required this.r2Configured,
    required this.restorationProviderConfigured,
    required this.missingConfiguration,
    required this.sceneAnalysisNote,
  });

  final String status;
  final String service;
  final String version;
  final bool d1Configured;
  final bool r2Configured;
  final bool restorationProviderConfigured;
  final List<String> missingConfiguration;
  final String sceneAnalysisNote;

  bool get isFullyOperational =>
      d1Configured && r2Configured && restorationProviderConfigured;

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    final capabilities =
        json['capabilities'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final rawMissing = json['missingConfiguration'] as List<dynamic>? ??
        const <dynamic>[];
    return HealthStatus(
      status: json['status'] as String? ?? 'unknown',
      service: json['service'] as String? ?? 'foggo-api',
      version: json['version'] as String? ?? '1.0.0',
      d1Configured: capabilities['d1Configured'] as bool? ?? false,
      r2Configured: capabilities['r2Configured'] as bool? ?? false,
      restorationProviderConfigured:
          capabilities['restorationProviderConfigured'] as bool? ?? false,
      missingConfiguration: rawMissing.map((item) => item.toString()).toList(),
      sceneAnalysisNote: capabilities['sceneAnalysisWorker'] as String? ?? '',
    );
  }
}

class SelectedImage {
  const SelectedImage({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });

  final Uint8List bytes;
  final String filename;
  final String mimeType;

  int get sizeBytes => bytes.lengthInBytes;

  String get formattedSize {
    final kb = sizeBytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }
    return '${(kb / 1024).toStringAsFixed(2)} MB';
  }
}

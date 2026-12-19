import 'dart:typed_data';

import 'package:foggo/models/enhancement_settings.dart';

/// Validated image file selected by the user in the browser.
class SelectedImage {
  const SelectedImage({
    required this.filename,
    required this.mimeType,
    required this.bytes,
  });

  final String filename;
  final String mimeType;
  final Uint8List bytes;

  int get sizeBytes => bytes.length;

  String get formattedSize {
    if (sizeBytes < 1024) {
      return '$sizeBytes B';
    }
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

/// Lifecycle state of an active or historical restoration job.
enum JobStatus {
  idle('idle', 'Ready'),
  validating('validating', 'Validating'),
  uploading('uploading', 'Uploading'),
  processing('processing', 'Restoring'),
  completed('completed', 'Completed'),
  failed('failed', 'Failed'),
  notConfigured('not_configured', 'Not Configured');

  const JobStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static JobStatus fromApi(String? value) {
    switch (value) {
      case 'queued':
      case 'uploading':
        return JobStatus.uploading;
      case 'processing':
        return JobStatus.processing;
      case 'completed':
        return JobStatus.completed;
      case 'failed':
        return JobStatus.failed;
      case 'not_configured':
        return JobStatus.notConfigured;
      default:
        return JobStatus.idle;
    }
  }
}

/// Server-tracked visibility restoration job record from Cloudflare D1.
class RestorationJob {
  const RestorationJob({
    required this.id,
    required this.status,
    required this.mode,
    required this.strength,
    required this.naturalness,
    required this.originalFilename,
    required this.originalMime,
    required this.originalBytes,
    required this.createdAt,
    this.restoredMime,
    this.restoredBytes,
    this.providerName,
    this.processingMs,
    this.errorCode,
    this.errorMessage,
    this.hasResult = false,
  });

  final String id;
  final JobStatus status;
  final EnhancementMode mode;
  final int strength;
  final int naturalness;
  final String originalFilename;
  final String originalMime;
  final int originalBytes;
  final DateTime createdAt;
  final String? restoredMime;
  final int? restoredBytes;
  final String? providerName;
  final int? processingMs;
  final String? errorCode;
  final String? errorMessage;
  final bool hasResult;

  factory RestorationJob.fromJson(Map<String, dynamic> json) {
    final createdRaw = json['created_at'] as String?;
    return RestorationJob(
      id: (json['id'] as String?) ?? '',
      status: JobStatus.fromApi(json['status'] as String?),
      mode: EnhancementMode.fromApi(json['mode'] as String?),
      strength: (json['strength'] as num?)?.toInt() ?? 65,
      naturalness: (json['naturalness'] as num?)?.toInt() ?? 75,
      originalFilename: (json['original_filename'] as String?) ?? 'image',
      originalMime: (json['original_mime'] as String?) ?? 'image/jpeg',
      originalBytes: (json['original_bytes'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(createdRaw ?? '') ?? DateTime.now().toUtc(),
      restoredMime: json['restored_mime'] as String?,
      restoredBytes: (json['restored_bytes'] as num?)?.toInt(),
      providerName: json['provider_name'] as String?,
      processingMs: (json['processing_ms'] as num?)?.toInt(),
      errorCode: json['error_code'] as String?,
      errorMessage: json['error_message'] as String?,
      hasResult: (json['has_result'] as bool?) ??
          ((json['status'] as String?) == 'completed'),
    );
  }
}

/// Real-time readiness snapshot reported by GET /api/v1/health.
class ServiceHealth {
  const ServiceHealth({
    required this.apiReachable,
    required this.databaseConfigured,
    required this.storageConfigured,
    required this.providerConfigured,
    required this.maxUploadBytes,
    this.serviceVersion = '0.1.0',
    this.sceneAnalysisNote = '',
    this.errorMessage,
  });

  const ServiceHealth.unreachable(String message)
      : apiReachable = false,
        databaseConfigured = false,
        storageConfigured = false,
        providerConfigured = false,
        maxUploadBytes = 10 * 1024 * 1024,
        serviceVersion = 'unknown',
        sceneAnalysisNote = '',
        errorMessage = message;

  final bool apiReachable;
  final bool databaseConfigured;
  final bool storageConfigured;
  final bool providerConfigured;
  final int maxUploadBytes;
  final String serviceVersion;
  final String sceneAnalysisNote;
  final String? errorMessage;

  bool get isFullyOperational =>
      apiReachable &&
      databaseConfigured &&
      storageConfigured &&
      providerConfigured;

  factory ServiceHealth.fromJson(Map<String, dynamic> json) {
    final components =
        (json['components'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final db = components['database'] as Map<String, dynamic>?;
    final r2 = components['storage'] as Map<String, dynamic>?;
    final provider =
        components['restoration_provider'] as Map<String, dynamic>?;

    return ServiceHealth(
      apiReachable: true,
      databaseConfigured: (db?['configured'] as bool?) ?? false,
      storageConfigured: (r2?['configured'] as bool?) ?? false,
      providerConfigured: (provider?['configured'] as bool?) ?? false,
      maxUploadBytes:
          (json['max_upload_bytes'] as num?)?.toInt() ?? 10 * 1024 * 1024,
      serviceVersion: (json['version'] as String?) ?? '0.1.0',
      sceneAnalysisNote: (json['scene_analysis_note'] as String?) ?? '',
    );
  }
}

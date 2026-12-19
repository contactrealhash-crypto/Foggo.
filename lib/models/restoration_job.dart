import 'enhancement_settings.dart';

/// Server-reported lifecycle state for an image restoration job.
enum JobStatus {
  queued('queued', 'Queued'),
  processing('processing', 'Processing'),
  completed('completed', 'Completed'),
  failed('failed', 'Failed');

  const JobStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  bool get isTerminal => this == completed || this == failed;

  static JobStatus fromApiValue(String value) {
    for (final status in values) {
      if (status.apiValue == value) {
        return status;
      }
    }
    return JobStatus.failed;
  }
}

/// Metadata record for a visibility restoration job persisted in D1.
class RestorationJob {
  const RestorationJob({
    required this.id,
    required this.status,
    required this.mode,
    required this.strength,
    required this.naturalness,
    required this.originalFilename,
    required this.originalMimeType,
    required this.originalSizeBytes,
    required this.createdAt,
    required this.updatedAt,
    this.originalWidth,
    this.originalHeight,
    this.restoredMimeType,
    this.restoredSizeBytes,
    this.providerName,
    this.processingMs,
    this.errorCode,
    this.errorMessage,
    this.completedAt,
    this.hasRestoredResult = false,
  });

  factory RestorationJob.fromJson(Map<String, dynamic> json) {
    return RestorationJob(
      id: json['id'] as String? ?? '',
      status: JobStatus.fromApiValue(json['status'] as String? ?? 'failed'),
      mode: EnhancementMode.fromApiValue(json['mode'] as String? ?? 'both'),
      strength: (json['strength'] as num?)?.toInt() ?? 50,
      naturalness: (json['naturalness'] as num?)?.toInt() ?? 70,
      originalFilename: json['originalFilename'] as String? ?? 'image',
      originalMimeType:
          json['originalMimeType'] as String? ?? 'application/octet-stream',
      originalSizeBytes: (json['originalSizeBytes'] as num?)?.toInt() ?? 0,
      originalWidth: (json['originalWidth'] as num?)?.toInt(),
      originalHeight: (json['originalHeight'] as num?)?.toInt(),
      restoredMimeType: json['restoredMimeType'] as String?,
      restoredSizeBytes: (json['restoredSizeBytes'] as num?)?.toInt(),
      providerName: json['providerName'] as String?,
      processingMs: (json['processingMs'] as num?)?.toInt(),
      errorCode: json['errorCode'] as String?,
      errorMessage: json['errorMessage'] as String?,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      completedAt: json['completedAt'] is String
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
      hasRestoredResult: json['hasRestoredResult'] as bool? ?? false,
    );
  }

  final String id;
  final JobStatus status;
  final EnhancementMode mode;
  final int strength;
  final int naturalness;
  final String originalFilename;
  final String originalMimeType;
  final int originalSizeBytes;
  final int? originalWidth;
  final int? originalHeight;
  final String? restoredMimeType;
  final int? restoredSizeBytes;
  final String? providerName;
  final int? processingMs;
  final String? errorCode;
  final String? errorMessage;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final bool hasRestoredResult;
}

/// Readiness status of an individual backend capability (D1, R2, provider).
class CapabilityState {
  const CapabilityState({
    required this.configured,
    required this.status,
    this.binding,
    this.errorCode,
  });

  factory CapabilityState.fromJson(Map<String, dynamic> json) {
    return CapabilityState(
      configured: json['configured'] as bool? ?? false,
      status: json['status'] as String? ?? 'unknown',
      binding: json['binding'] as String?,
      errorCode: json['errorCode'] as String?,
    );
  }

  final bool configured;
  final String status;
  final String? binding;
  final String? errorCode;
}

/// Health and configuration snapshot returned by `GET /api/v1/health`.
class ServiceHealth {
  const ServiceHealth({
    required this.service,
    required this.status,
    required this.apiVersion,
    required this.database,
    required this.storage,
    required this.restorationProvider,
    required this.sceneAnalysisNote,
  });

  factory ServiceHealth.fromJson(Map<String, dynamic> json) {
    final capabilities =
        json['capabilities'] as Map<String, dynamic>? ?? <String, dynamic>{};
    return ServiceHealth(
      service: json['service'] as String? ?? 'foggo-api',
      status: json['status'] as String? ?? 'degraded',
      apiVersion: json['apiVersion'] as String? ?? 'v1',
      database: CapabilityState.fromJson(
        capabilities['database'] as Map<String, dynamic>? ??
            <String, dynamic>{},
      ),
      storage: CapabilityState.fromJson(
        capabilities['storage'] as Map<String, dynamic>? ?? <String, dynamic>{},
      ),
      restorationProvider: CapabilityState.fromJson(
        capabilities['restorationProvider'] as Map<String, dynamic>? ??
            <String, dynamic>{},
      ),
      sceneAnalysisNote:
          capabilities['sceneAnalysisNote'] as String? ??
          'Moondream scene analysis (foggo-ai) does not restore image pixels.',
    );
  }

  final String service;
  final String status;
  final String apiVersion;
  final CapabilityState database;
  final CapabilityState storage;
  final CapabilityState restorationProvider;
  final String sceneAnalysisNote;

  bool get isFullyReady =>
      database.configured &&
      storage.configured &&
      restorationProvider.configured;
}

/// Structured error returned by the `foggo-api` Cloudflare Worker.
class FoggoApiException implements Exception {
  const FoggoApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details,
    this.missing = const <String>[],
  });

  final int statusCode;
  final String code;
  final String message;
  final String? details;
  final List<String> missing;

  bool get isProcessorNotConfigured =>
      statusCode == 503 && code == 'PROCESSOR_NOT_CONFIGURED';

  bool get isBindingMissing =>
      statusCode == 503 &&
      (code == 'DATABASE_NOT_CONFIGURED' || code == 'STORAGE_NOT_CONFIGURED');

  @override
  String toString() => 'FoggoApiException($statusCode, $code): $message';
}

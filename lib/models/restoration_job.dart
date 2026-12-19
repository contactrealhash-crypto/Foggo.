import 'enhancement_settings.dart';

/// Lifecycle states reported by the `foggo-api` Worker.
enum RestorationJobStatus {
  queued,
  processing,
  completed,
  failed;

  static RestorationJobStatus fromApi(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'queued':
        return RestorationJobStatus.queued;
      case 'processing':
        return RestorationJobStatus.processing;
      case 'completed':
        return RestorationJobStatus.completed;
      case 'failed':
      default:
        return RestorationJobStatus.failed;
    }
  }

  String get label {
    switch (this) {
      case RestorationJobStatus.queued:
        return 'Queued';
      case RestorationJobStatus.processing:
        return 'Processing';
      case RestorationJobStatus.completed:
        return 'Restored';
      case RestorationJobStatus.failed:
        return 'Failed';
    }
  }
}

/// Metadata for a fog/rain restoration job persisted in Cloudflare D1.
class RestorationJob {
  const RestorationJob({
    required this.id,
    required this.status,
    required this.originalFilename,
    required this.mimeType,
    required this.sizeBytes,
    required this.settings,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
    this.restoredMimeType,
    this.restoredSizeBytes,
    this.providerName,
    this.processingMs,
    this.errorCode,
    this.errorMessage,
    this.hasResult = false,
  });

  final String id;
  final RestorationJobStatus status;
  final String originalFilename;
  final String mimeType;
  final int sizeBytes;
  final EnhancementSettings settings;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
  final String? restoredMimeType;
  final int? restoredSizeBytes;
  final String? providerName;
  final int? processingMs;
  final String? errorCode;
  final String? errorMessage;
  final bool hasResult;

  bool get canDownloadResult =>
      status == RestorationJobStatus.completed && hasResult;

  factory RestorationJob.fromJson(Map<String, dynamic> json) {
    final settingsRaw = json['settings'];
    final settingsMap = settingsRaw is Map<String, dynamic>
        ? settingsRaw
        : const <String, dynamic>{};

    return RestorationJob(
      id: (json['id'] as String?) ?? '',
      status: RestorationJobStatus.fromApi(json['status'] as String?),
      originalFilename: (json['originalFilename'] as String?) ?? 'image',
      mimeType: (json['mimeType'] as String?) ?? 'application/octet-stream',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      settings: EnhancementSettings.fromJson(settingsMap),
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now().toUtc(),
      updatedAt: _parseDate(json['updatedAt']) ?? DateTime.now().toUtc(),
      completedAt: _parseDate(json['completedAt']),
      restoredMimeType: json['restoredMimeType'] as String?,
      restoredSizeBytes: (json['restoredSizeBytes'] as num?)?.toInt(),
      providerName: json['providerName'] as String?,
      processingMs: (json['processingMs'] as num?)?.toInt(),
      errorCode: json['errorCode'] as String?,
      errorMessage: json['errorMessage'] as String?,
      hasResult: json['hasResult'] == true,
    );
  }

  static DateTime? _parseDate(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// Real-time backend capability report from `GET /api/v1/health`.
class ApiHealthStatus {
  const ApiHealthStatus({
    required this.service,
    required this.ok,
    required this.providerConfigured,
    required this.databaseConfigured,
    required this.storageConfigured,
    this.providerName,
    this.notes,
  });

  final String service;
  final bool ok;
  final bool providerConfigured;
  final bool databaseConfigured;
  final bool storageConfigured;
  final String? providerName;
  final String? notes;

  bool get isFullyOperational =>
      ok && providerConfigured && databaseConfigured && storageConfigured;

  factory ApiHealthStatus.fromJson(Map<String, dynamic> json) {
    final capabilities = json['capabilities'] is Map<String, dynamic>
        ? json['capabilities'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return ApiHealthStatus(
      service: (json['service'] as String?) ?? 'foggo-api',
      ok: json['ok'] == true,
      providerConfigured: capabilities['restorationProviderConfigured'] == true,
      databaseConfigured: capabilities['databaseConfigured'] == true,
      storageConfigured: capabilities['storageConfigured'] == true,
      providerName: capabilities['providerName'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

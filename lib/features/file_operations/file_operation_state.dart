import 'dart:typed_data';

enum FileOperationStatus {
  idle,
  validating,
  uploading,
  succeeded,
  failed,
  cancelled,
}

enum FileOperationErrorKind {
  validation,
  storageUnavailable503,
  unauthorized,
  network,
  cancelled,
  unknown,
}

class UploadFileInput {
  const UploadFileInput({
    required this.fileName,
    required this.bytes,
    this.mimeType,
  });

  final String fileName;
  final Uint8List bytes;
  final String? mimeType;

  int get sizeBytes => bytes.length;
}

class UploadValidationRules {
  const UploadValidationRules({
    this.maxFileSizeBytes = 100 * 1024 * 1024,
    this.allowEmptyFiles = false,
    this.maxFileNameLength = 255,
    this.allowedExtensions,
    this.blockedExtensions,
  });

  final int maxFileSizeBytes;
  final bool allowEmptyFiles;
  final int maxFileNameLength;
  final Set<String>? allowedExtensions;
  final Set<String>? blockedExtensions;
}

class UploadResult {
  const UploadResult({
    required this.fileName,
    required this.sizeBytes,
    required this.completedAtUtc,
    this.remoteId,
    this.remotePath,
    this.metadata = const <String, Object?>{},
  });

  final String fileName;
  final int sizeBytes;
  final DateTime completedAtUtc;
  final String? remoteId;
  final String? remotePath;
  final Map<String, Object?> metadata;
}

class FileOperationError {
  const FileOperationError({
    required this.kind,
    required this.message,
    this.statusCode,
    required this.isRetryable,
    this.cause,
  });

  final FileOperationErrorKind kind;
  final String message;
  final int? statusCode;
  final bool isRetryable;
  final Object? cause;

  factory FileOperationError.validation(String message) {
    return FileOperationError(
      kind: FileOperationErrorKind.validation,
      message: message,
      isRetryable: false,
    );
  }

  factory FileOperationError.r2Unavailable({
    String? detail,
    Object? cause,
  }) {
    final String baseMessage =
        'Cloud storage (R2) is currently unavailable (HTTP 503). '
        'Uploads are not active yet; please retry later once storage is enabled.';
    final String fullMessage = (detail == null || detail.trim().isEmpty)
        ? baseMessage
        : '$baseMessage Details: ${detail.trim()}';
    return FileOperationError(
      kind: FileOperationErrorKind.storageUnavailable503,
      message: fullMessage,
      statusCode: 503,
      isRetryable: true,
      cause: cause,
    );
  }

  factory FileOperationError.unauthorized({
    int statusCode = 401,
    String? detail,
    Object? cause,
  }) {
    final String baseMessage =
        'Upload requires authentication (HTTP $statusCode). '
        'Sign in with a valid session before retrying.';
    final String fullMessage = (detail == null || detail.trim().isEmpty)
        ? baseMessage
        : '$baseMessage Details: ${detail.trim()}';
    return FileOperationError(
      kind: FileOperationErrorKind.unauthorized,
      message: fullMessage,
      statusCode: statusCode,
      isRetryable: false,
      cause: cause,
    );
  }

  factory FileOperationError.network(
    String message, {
    Object? cause,
  }) {
    return FileOperationError(
      kind: FileOperationErrorKind.network,
      message: message,
      isRetryable: true,
      cause: cause,
    );
  }

  factory FileOperationError.unknown(
    String message, {
    int? statusCode,
    bool isRetryable = true,
    Object? cause,
  }) {
    return FileOperationError(
      kind: FileOperationErrorKind.unknown,
      message: message,
      statusCode: statusCode,
      isRetryable: isRetryable,
      cause: cause,
    );
  }
}

class FileOperationState {
  const FileOperationState({
    required this.status,
    this.activeFileName,
    this.activeFileSizeBytes,
    this.progress = 0.0,
    this.attemptCount = 0,
    this.lastResult,
    this.error,
    this.canRetry = false,
    this.updatedAtUtc,
  });

  factory FileOperationState.initial() {
    return const FileOperationState(
      status: FileOperationStatus.idle,
      progress: 0.0,
      attemptCount: 0,
      canRetry: false,
    );
  }

  final FileOperationStatus status;
  final String? activeFileName;
  final int? activeFileSizeBytes;
  final double progress;
  final int attemptCount;
  final UploadResult? lastResult;
  final FileOperationError? error;
  final bool canRetry;
  final DateTime? updatedAtUtc;

  bool get isIdle => status == FileOperationStatus.idle;
  bool get isBusy =>
      status == FileOperationStatus.validating ||
      status == FileOperationStatus.uploading;
  bool get isCompleted => status == FileOperationStatus.succeeded;
  bool get hasError => error != null;
  bool get isStorageUnavailable =>
      error?.kind == FileOperationErrorKind.storageUnavailable503;
  int get progressPercent => (progress.clamp(0.0, 1.0) * 100).round();

  FileOperationState copyWith({
    FileOperationStatus? status,
    String? activeFileName,
    int? activeFileSizeBytes,
    double? progress,
    int? attemptCount,
    UploadResult? lastResult,
    FileOperationError? error,
    bool? canRetry,
    DateTime? updatedAtUtc,
    bool clearActiveFile = false,
    bool clearLastResult = false,
    bool clearError = false,
  }) {
    return FileOperationState(
      status: status ?? this.status,
      activeFileName:
          clearActiveFile ? null : (activeFileName ?? this.activeFileName),
      activeFileSizeBytes: clearActiveFile
          ? null
          : (activeFileSizeBytes ?? this.activeFileSizeBytes),
      progress: progress ?? this.progress,
      attemptCount: attemptCount ?? this.attemptCount,
      lastResult: clearLastResult ? null : (lastResult ?? this.lastResult),
      error: clearError ? null : (error ?? this.error),
      canRetry: canRetry ?? this.canRetry,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    );
  }
}
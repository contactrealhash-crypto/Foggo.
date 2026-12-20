import 'dart:async';

import 'package:flutter/foundation.dart';

import 'file_operation_state.dart';

typedef UploadProgressCallback = void Function(double progress);

typedef UploadExecutor = Future<UploadResult> Function({
  required UploadFileInput file,
  required UploadProgressCallback onProgress,
  required bool Function() isCancelled,
});

class UploadHttpException implements Exception {
  const UploadHttpException({
    required this.statusCode,
    this.message,
    this.cause,
  });

  final int statusCode;
  final String? message;
  final Object? cause;

  @override
  String toString() {
    final String detail =
        (message == null || message!.trim().isEmpty) ? '' : ': ${message!.trim()}';
    return 'UploadHttpException(HTTP $statusCode$detail)';
  }
}

class UploadCancelledException implements Exception {
  const UploadCancelledException([this.message = 'Upload was cancelled.']);

  final String message;

  @override
  String toString() => 'UploadCancelledException($message)';
}

class UploadController extends ChangeNotifier {
  UploadController({
    required UploadExecutor uploadExecutor,
    UploadValidationRules validationRules = const UploadValidationRules(),
    DateTime Function()? clock,
  })  : _uploadExecutor = uploadExecutor,
        _validationRules = validationRules,
        _clock = clock ?? (() => DateTime.now().toUtc());

  final UploadExecutor _uploadExecutor;
  final UploadValidationRules _validationRules;
  final DateTime Function() _clock;

  FileOperationState _state = FileOperationState.initial();
  UploadFileInput? _lastInput;
  int _activeOperationId = 0;
  bool _isCancelled = false;
  bool _disposed = false;

  FileOperationState get state => _state;
  UploadFileInput? get lastInput => _lastInput;
  UploadValidationRules get validationRules => _validationRules;

  FileOperationError? validateFile(UploadFileInput input) {
    final String trimmedName = input.fileName.trim();
    if (trimmedName.isEmpty) {
      return FileOperationError.validation('File name cannot be empty.');
    }
    if (trimmedName.length > _validationRules.maxFileNameLength) {
      return FileOperationError.validation(
        'File name exceeds the maximum length of '
        '${_validationRules.maxFileNameLength} characters.',
      );
    }
    if (trimmedName.contains('/') ||
        trimmedName.contains('\\') ||
        trimmedName.contains('..')) {
      return FileOperationError.validation(
        'File name contains invalid path characters.',
      );
    }
    if (RegExp(r'[\x00-\x1F\x7F]').hasMatch(trimmedName)) {
      return FileOperationError.validation(
        'File name contains unsupported control characters.',
      );
    }
    if (!_validationRules.allowEmptyFiles && input.bytes.isEmpty) {
      return FileOperationError.validation('Cannot upload an empty file.');
    }
    if (input.sizeBytes > _validationRules.maxFileSizeBytes) {
      return FileOperationError.validation(
        'File size (${_formatBytes(input.sizeBytes)}) exceeds the limit of '
        '${_formatBytes(_validationRules.maxFileSizeBytes)}.',
      );
    }

    final String? extension = _extractExtension(trimmedName);
    final Set<String>? allowed = _validationRules.allowedExtensions;
    if (allowed != null && allowed.isNotEmpty) {
      final Set<String> normalizedAllowed =
          allowed.map((String e) => e.toLowerCase().replaceFirst('.', '')).toSet();
      if (extension == null || !normalizedAllowed.contains(extension)) {
        return FileOperationError.validation(
          'File type is not allowed. Supported extensions: '
          '${normalizedAllowed.join(', ')}.',
        );
      }
    }

    final Set<String>? blocked = _validationRules.blockedExtensions;
    if (blocked != null && blocked.isNotEmpty && extension != null) {
      final Set<String> normalizedBlocked =
          blocked.map((String e) => e.toLowerCase().replaceFirst('.', '')).toSet();
      if (normalizedBlocked.contains(extension)) {
        return FileOperationError.validation(
          'Files with .$extension extension are not permitted.',
        );
      }
    }

    return null;
  }

  Future<UploadResult?> upload(UploadFileInput input) {
    if (_state.isBusy) {
      return Future<UploadResult?>.value(null);
    }
    _lastInput = input;
    return _executeUpload(input: input, attemptNumber: 1);
  }

  Future<UploadResult?> retryLastUpload() {
    final UploadFileInput? input = _lastInput;
    if (_state.isBusy || input == null || !_state.canRetry) {
      return Future<UploadResult?>.value(null);
    }
    return _executeUpload(
      input: input,
      attemptNumber: _state.attemptCount + 1,
    );
  }

  void cancelActiveUpload() {
    if (!_state.isBusy) {
      return;
    }
    _isCancelled = true;
    _activeOperationId++;
    _emit(
      _state.copyWith(
        status: FileOperationStatus.cancelled,
        progress: 0.0,
        canRetry: _lastInput != null,
        error: const FileOperationError(
          kind: FileOperationErrorKind.cancelled,
          message: 'Upload cancelled before completion.',
          isRetryable: true,
        ),
        updatedAtUtc: _clock(),
      ),
    );
  }

  void reset() {
    _isCancelled = true;
    _activeOperationId++;
    _lastInput = null;
    _emit(FileOperationState.initial());
  }

  Future<UploadResult?> _executeUpload({
    required UploadFileInput input,
    required int attemptNumber,
  }) async {
    final int operationId = ++_activeOperationId;
    _isCancelled = false;

    _emit(
      FileOperationState(
        status: FileOperationStatus.validating,
        activeFileName: input.fileName,
        activeFileSizeBytes: input.sizeBytes,
        progress: 0.0,
        attemptCount: attemptNumber,
        lastResult: _state.lastResult,
        canRetry: false,
        updatedAtUtc: _clock(),
      ),
    );

    final FileOperationError? validationError = validateFile(input);
    if (validationError != null) {
      if (!_isCurrentOperation(operationId)) {
        return null;
      }
      _emit(
        _state.copyWith(
          status: FileOperationStatus.failed,
          progress: 0.0,
          error: validationError,
          canRetry: false,
          updatedAtUtc: _clock(),
        ),
      );
      return null;
    }

    if (!_isCurrentOperation(operationId)) {
      return null;
    }

    _emit(
      _state.copyWith(
        status: FileOperationStatus.uploading,
        progress: 0.0,
        clearError: true,
        canRetry: false,
        updatedAtUtc: _clock(),
      ),
    );

    try {
      final UploadResult result = await _uploadExecutor(
        file: input,
        onProgress: (double rawProgress) {
          if (!_isCurrentOperation(operationId)) {
            return;
          }
          final double clamped = rawProgress.isNaN
              ? 0.0
              : rawProgress.clamp(0.0, 1.0).toDouble();
          if ((clamped - _state.progress).abs() < 0.001 &&
              _state.status == FileOperationStatus.uploading) {
            return;
          }
          _emit(
            _state.copyWith(
              status: FileOperationStatus.uploading,
              progress: clamped,
              updatedAtUtc: _clock(),
            ),
          );
        },
        isCancelled: () => _isCancelled || operationId != _activeOperationId,
      );

      if (!_isCurrentOperation(operationId)) {
        return null;
      }

      _emit(
        _state.copyWith(
          status: FileOperationStatus.succeeded,
          progress: 1.0,
          lastResult: result,
          clearError: true,
          canRetry: false,
          updatedAtUtc: _clock(),
        ),
      );
      return result;
    } on UploadCancelledException {
      if (!_isCurrentOperation(operationId)) {
        return null;
      }
      _emit(
        _state.copyWith(
          status: FileOperationStatus.cancelled,
          progress: 0.0,
          canRetry: _lastInput != null,
          error: const FileOperationError(
            kind: FileOperationErrorKind.cancelled,
            message: 'Upload cancelled before completion.',
            isRetryable: true,
          ),
          updatedAtUtc: _clock(),
        ),
      );
      return null;
    } catch (error) {
      if (!_isCurrentOperation(operationId)) {
        return null;
      }
      final FileOperationError mappedError = _mapError(error);
      _emit(
        _state.copyWith(
          status: FileOperationStatus.failed,
          progress: 0.0,
          error: mappedError,
          canRetry: mappedError.isRetryable && _lastInput != null,
          updatedAtUtc: _clock(),
        ),
      );
      return null;
    }
  }

  bool _isCurrentOperation(int operationId) {
    return !_disposed && !_isCancelled && operationId == _activeOperationId;
  }

  FileOperationError _mapError(Object error) {
    if (error is UploadHttpException) {
      if (error.statusCode == 503) {
        return FileOperationError.r2Unavailable(
          detail: error.message,
          cause: error,
        );
      }
      if (error.statusCode == 401 || error.statusCode == 403) {
        return FileOperationError.unauthorized(
          statusCode: error.statusCode,
          detail: error.message,
          cause: error,
        );
      }
      final bool isServerOrRateLimit =
          error.statusCode >= 500 || error.statusCode == 429;
      final String detail =
          (error.message == null || error.message!.trim().isEmpty)
              ? 'Upload failed with HTTP ${error.statusCode}.'
              : 'Upload failed with HTTP ${error.statusCode}: ${error.message!.trim()}';
      return FileOperationError.unknown(
        detail,
        statusCode: error.statusCode,
        isRetryable: isServerOrRateLimit,
        cause: error,
      );
    }

    if (error is TimeoutException) {
      return FileOperationError.network(
        'Upload timed out before the server responded. Please retry.',
        cause: error,
      );
    }

    return FileOperationError.unknown(
      'Upload could not be completed. Please retry.',
      isRetryable: true,
      cause: error,
    );
  }

  String? _extractExtension(String fileName) {
    final int dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex == fileName.length - 1) {
      return null;
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    final double kb = bytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }
    final double mb = kb / 1024;
    if (mb < 1024) {
      return '${mb.toStringAsFixed(1)} MB';
    }
    final double gb = mb / 1024;
    return '${gb.toStringAsFixed(2)} GB';
  }

  void _emit(FileOperationState nextState) {
    if (_disposed) {
      return;
    }
    _state = nextState;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _isCancelled = true;
    _activeOperationId++;
    super.dispose();
  }
}
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:foggo/features/file_operations/file_operation_state.dart';
import 'package:foggo/features/file_operations/upload_controller.dart';

void main() {
  final DateTime fixedNow = DateTime.utc(2026, 12, 20, 12, 0, 0);

  UploadFileInput createFile({
    String fileName = 'report.pdf',
    int sizeBytes = 16,
    String? mimeType = 'application/pdf',
  }) {
    return UploadFileInput(
      fileName: fileName,
      bytes: Uint8List(sizeBytes),
      mimeType: mimeType,
    );
  }

  UploadResult createResult(UploadFileInput file) {
    return UploadResult(
      fileName: file.fileName,
      sizeBytes: file.sizeBytes,
      completedAtUtc: fixedNow,
      remoteId: 'obj-123',
      remotePath: '/uploads/${file.fileName}',
      metadata: const <String, Object?>{'source': 'test'},
    );
  }

  group('FileOperationState', () {
    test('initial state has expected defaults and getters', () {
      final FileOperationState state = FileOperationState.initial();

      expect(state.status, FileOperationStatus.idle);
      expect(state.isIdle, isTrue);
      expect(state.isBusy, isFalse);
      expect(state.isCompleted, isFalse);
      expect(state.hasError, isFalse);
      expect(state.isStorageUnavailable, isFalse);
      expect(state.progress, 0.0);
      expect(state.progressPercent, 0);
      expect(state.attemptCount, 0);
      expect(state.canRetry, isFalse);
      expect(state.activeFileName, isNull);
      expect(state.activeFileSizeBytes, isNull);
      expect(state.lastResult, isNull);
      expect(state.error, isNull);
      expect(state.updatedAtUtc, isNull);
    });

    test('copyWith clears nullable fields when clear flags are set', () {
      final UploadFileInput input = createFile();
      final UploadResult result = createResult(input);
      final FileOperationState populated = FileOperationState(
        status: FileOperationStatus.failed,
        activeFileName: input.fileName,
        activeFileSizeBytes: input.sizeBytes,
        progress: 0.456,
        attemptCount: 2,
        lastResult: result,
        error: FileOperationError.r2Unavailable(),
        canRetry: true,
        updatedAtUtc: fixedNow,
      );

      expect(populated.progressPercent, 46);
      expect(populated.hasError, isTrue);
      expect(populated.isStorageUnavailable, isTrue);

      final FileOperationState cleared = populated.copyWith(
        status: FileOperationStatus.idle,
        clearActiveFile: true,
        clearLastResult: true,
        clearError: true,
      );

      expect(cleared.isIdle, isTrue);
      expect(cleared.activeFileName, isNull);
      expect(cleared.activeFileSizeBytes, isNull);
      expect(cleared.lastResult, isNull);
      expect(cleared.error, isNull);
      expect(cleared.isStorageUnavailable, isFalse);
    });
  });

  group('UploadController', () {
    test('completes a successful upload and emits expected state transitions',
        () async {
      final List<FileOperationStatus> statuses = <FileOperationStatus>[];
      final UploadFileInput input =
          createFile(fileName: 'summary.txt', sizeBytes: 32);

      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) async {
          expect(file.fileName, 'summary.txt');
          expect(file.sizeBytes, 32);
          expect(isCancelled(), isFalse);
          onProgress(0.5);
          return createResult(file);
        },
      );
      addTearDown(controller.dispose);

      controller.addListener(() {
        statuses.add(controller.state.status);
      });

      final UploadResult? result = await controller.upload(input);

      expect(result, isNotNull);
      expect(result!.fileName, 'summary.txt');
      expect(result.sizeBytes, 32);
      expect(statuses, <FileOperationStatus>[
        FileOperationStatus.validating,
        FileOperationStatus.uploading,
        FileOperationStatus.uploading,
        FileOperationStatus.succeeded,
      ]);
      expect(controller.state.status, FileOperationStatus.succeeded);
      expect(controller.state.isCompleted, isTrue);
      expect(controller.state.isBusy, isFalse);
      expect(controller.state.progress, 1.0);
      expect(controller.state.progressPercent, 100);
      expect(controller.state.attemptCount, 1);
      expect(controller.state.lastResult, same(result));
      expect(controller.state.error, isNull);
      expect(controller.state.canRetry, isFalse);
      expect(controller.state.updatedAtUtc, fixedNow);
      expect(controller.lastInput, same(input));
    });

    test('rejects invalid filenames without invoking uploadExecutor', () async {
      int executorCalls = 0;
      final UploadController controller = UploadController(
        clock: () => fixedNow,
        validationRules: const UploadValidationRules(maxFileNameLength: 10),
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) async {
          executorCalls++;
          return createResult(file);
        },
      );
      addTearDown(controller.dispose);

      final List<String> invalidNames = <String>[
        '   ',
        'this_file_name_is_too_long.txt',
        'dir/file.txt',
        r'dir\file.txt',
        '../secret.txt',
        'bad\x00name.txt',
      ];

      for (final String name in invalidNames) {
        final UploadResult? result = await controller.upload(
          createFile(fileName: name, sizeBytes: 8),
        );

        expect(result, isNull, reason: 'Expected failure for filename "$name"');
        expect(controller.state.status, FileOperationStatus.failed);
        expect(controller.state.error?.kind, FileOperationErrorKind.validation);
        expect(controller.state.error?.isRetryable, isFalse);
        expect(controller.state.canRetry, isFalse);
      }

      expect(executorCalls, 0);
    });

    test('rejects empty and oversized files according to validation rules',
        () async {
      int executorCalls = 0;
      final UploadController controller = UploadController(
        clock: () => fixedNow,
        validationRules: const UploadValidationRules(
          maxFileSizeBytes: 10,
          allowEmptyFiles: false,
        ),
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) async {
          executorCalls++;
          return createResult(file);
        },
      );
      addTearDown(controller.dispose);

      final UploadResult? emptyResult = await controller.upload(
        createFile(fileName: 'empty.txt', sizeBytes: 0),
      );
      expect(emptyResult, isNull);
      expect(controller.state.status, FileOperationStatus.failed);
      expect(controller.state.error?.kind, FileOperationErrorKind.validation);
      expect(controller.state.error?.message, 'Cannot upload an empty file.');
      expect(controller.state.canRetry, isFalse);

      final UploadResult? oversizedResult = await controller.upload(
        createFile(fileName: 'big.bin', sizeBytes: 11),
      );
      expect(oversizedResult, isNull);
      expect(controller.state.status, FileOperationStatus.failed);
      expect(controller.state.error?.kind, FileOperationErrorKind.validation);
      expect(controller.state.error?.message, contains('exceeds the limit'));
      expect(controller.state.canRetry, isFalse);

      expect(executorCalls, 0);
    });

    test('enforces allowedExtensions and blockedExtensions rules', () async {
      final UploadController controller = UploadController(
        clock: () => fixedNow,
        validationRules: const UploadValidationRules(
          allowedExtensions: <String>{'.PDF', 'txt'},
          blockedExtensions: <String>{'.txt'},
        ),
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) async {
          return createResult(file);
        },
      );
      addTearDown(controller.dispose);

      expect(
        controller.validateFile(createFile(fileName: 'doc.PDF')),
        isNull,
      );

      final FileOperationError? disallowed =
          controller.validateFile(createFile(fileName: 'image.png'));
      expect(disallowed, isNotNull);
      expect(disallowed!.kind, FileOperationErrorKind.validation);
      expect(disallowed.message, contains('File type is not allowed'));

      final FileOperationError? blocked =
          controller.validateFile(createFile(fileName: 'notes.txt'));
      expect(blocked, isNotNull);
      expect(blocked!.kind, FileOperationErrorKind.validation);
      expect(blocked.message, contains('.txt'));
    });

    test('ignores concurrent upload requests while busy', () async {
      int executorCalls = 0;
      final Completer<UploadResult> completer = Completer<UploadResult>();

      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) {
          executorCalls++;
          return completer.future;
        },
      );
      addTearDown(controller.dispose);

      final UploadFileInput first = createFile(fileName: 'first.pdf');
      final UploadFileInput second = createFile(fileName: 'second.pdf');

      final Future<UploadResult?> firstFuture = controller.upload(first);
      final UploadResult? secondResult = await controller.upload(second);

      expect(secondResult, isNull);
      expect(executorCalls, 1);
      expect(controller.lastInput, same(first));

      completer.complete(createResult(first));
      final UploadResult? firstResult = await firstFuture;
      expect(firstResult, isNotNull);
      expect(firstResult!.fileName, 'first.pdf');
    });

    test('clamps, sanitizes NaN, and deduplicates small progress updates',
        () async {
      final List<double> recordedProgress = <double>[];
      final Completer<UploadResult> completer = Completer<UploadResult>();
      late UploadProgressCallback progressCallback;

      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) {
          progressCallback = onProgress;
          return completer.future;
        },
      );
      addTearDown(controller.dispose);

      controller.addListener(() {
        if (controller.state.status == FileOperationStatus.uploading) {
          recordedProgress.add(controller.state.progress);
        }
      });

      final UploadFileInput input = createFile();
      final Future<UploadResult?> future = controller.upload(input);

      progressCallback(double.nan);
      progressCallback(-0.5);
      progressCallback(0.25);
      progressCallback(0.2505);
      progressCallback(1.75);

      completer.complete(createResult(input));
      await future;

      expect(recordedProgress, <double>[0.0, 0.25, 1.0]);
      expect(controller.state.status, FileOperationStatus.succeeded);
      expect(controller.state.progress, 1.0);
    });

    test('maps HTTP 503 to storageUnavailable503 and allows retry', () async {
      int attempts = 0;
      final UploadFileInput input =
          createFile(fileName: 'archive.zip', sizeBytes: 24);

      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) async {
          attempts++;
          if (attempts == 1) {
            throw const UploadHttpException(
              statusCode: 503,
              message: 'R2 inactive',
            );
          }
          onProgress(0.6);
          return createResult(file);
        },
      );
      addTearDown(controller.dispose);

      final UploadResult? firstResult = await controller.upload(input);

      expect(firstResult, isNull);
      expect(controller.state.status, FileOperationStatus.failed);
      expect(controller.state.isStorageUnavailable, isTrue);
      expect(
        controller.state.error?.kind,
        FileOperationErrorKind.storageUnavailable503,
      );
      expect(controller.state.error?.statusCode, 503);
      expect(controller.state.error?.isRetryable, isTrue);
      expect(controller.state.error?.message, contains('R2 inactive'));
      expect(controller.state.canRetry, isTrue);
      expect(controller.state.attemptCount, 1);

      final UploadResult? retryResult = await controller.retryLastUpload();

      expect(retryResult, isNotNull);
      expect(attempts, 2);
      expect(controller.state.status, FileOperationStatus.succeeded);
      expect(controller.state.attemptCount, 2);
      expect(controller.state.error, isNull);
      expect(controller.state.canRetry, isFalse);
    });

    test('maps HTTP 401 and 403 to unauthorized and disables retry', () async {
      int attempts = 0;
      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) async {
          attempts++;
          throw const UploadHttpException(
            statusCode: 401,
            message: 'OIDC not configured',
          );
        },
      );
      addTearDown(controller.dispose);

      final UploadResult? result = await controller.upload(createFile());

      expect(result, isNull);
      expect(controller.state.status, FileOperationStatus.failed);
      expect(controller.state.error?.kind, FileOperationErrorKind.unauthorized);
      expect(controller.state.error?.statusCode, 401);
      expect(controller.state.error?.isRetryable, isFalse);
      expect(controller.state.error?.message, contains('OIDC not configured'));
      expect(controller.state.canRetry, isFalse);

      final UploadResult? retryResult = await controller.retryLastUpload();
      expect(retryResult, isNull);
      expect(attempts, 1);
    });

    test('maps TimeoutException to retryable network error', () async {
      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) async {
          throw TimeoutException('Request timed out');
        },
      );
      addTearDown(controller.dispose);

      final UploadResult? result = await controller.upload(createFile());

      expect(result, isNull);
      expect(controller.state.status, FileOperationStatus.failed);
      expect(controller.state.error?.kind, FileOperationErrorKind.network);
      expect(controller.state.error?.isRetryable, isTrue);
      expect(controller.state.canRetry, isTrue);
    });

    test('cancels active upload, ignores late callbacks, and supports retry',
        () async {
      int attempts = 0;
      final Completer<UploadResult> firstCompleter = Completer<UploadResult>();
      late UploadProgressCallback firstOnProgress;
      late bool Function() firstIsCancelled;

      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) {
          attempts++;
          if (attempts == 1) {
            firstOnProgress = onProgress;
            firstIsCancelled = isCancelled;
            return firstCompleter.future;
          }
          onProgress(1.0);
          return Future<UploadResult>.value(createResult(file));
        },
      );
      addTearDown(controller.dispose);

      final UploadFileInput input =
          createFile(fileName: 'video.mp4', sizeBytes: 64);
      final Future<UploadResult?> uploadFuture = controller.upload(input);

      expect(controller.state.status, FileOperationStatus.uploading);
      expect(firstIsCancelled(), isFalse);

      controller.cancelActiveUpload();

      expect(firstIsCancelled(), isTrue);
      expect(controller.state.status, FileOperationStatus.cancelled);
      expect(controller.state.progress, 0.0);
      expect(controller.state.error?.kind, FileOperationErrorKind.cancelled);
      expect(controller.state.canRetry, isTrue);

      firstOnProgress(0.8);
      firstCompleter.complete(createResult(input));
      final UploadResult? cancelledResult = await uploadFuture;

      expect(cancelledResult, isNull);
      expect(controller.state.status, FileOperationStatus.cancelled);

      final UploadResult? retriedResult = await controller.retryLastUpload();
      expect(retriedResult, isNotNull);
      expect(controller.state.status, FileOperationStatus.succeeded);
      expect(controller.state.attemptCount, 2);
    });

    test('handles UploadCancelledException thrown by uploadExecutor', () async {
      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) async {
          throw const UploadCancelledException('Aborted by transport');
        },
      );
      addTearDown(controller.dispose);

      final UploadResult? result = await controller.upload(createFile());

      expect(result, isNull);
      expect(controller.state.status, FileOperationStatus.cancelled);
      expect(controller.state.error?.kind, FileOperationErrorKind.cancelled);
      expect(controller.state.canRetry, isTrue);
    });

    test('reset cancels active upload, clears lastInput, and restores initial state',
        () async {
      final Completer<UploadResult> completer = Completer<UploadResult>();
      late bool Function() capturedIsCancelled;

      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) {
          capturedIsCancelled = isCancelled;
          return completer.future;
        },
      );
      addTearDown(controller.dispose);

      final UploadFileInput input = createFile();
      final Future<UploadResult?> uploadFuture = controller.upload(input);

      expect(controller.state.isBusy, isTrue);
      expect(controller.lastInput, same(input));

      controller.reset();

      expect(capturedIsCancelled(), isTrue);
      expect(controller.lastInput, isNull);
      expect(controller.state.status, FileOperationStatus.idle);
      expect(controller.state.isIdle, isTrue);
      expect(controller.state.canRetry, isFalse);

      completer.complete(createResult(input));
      expect(await uploadFuture, isNull);
      expect(controller.state.isIdle, isTrue);
    });

    test('dispose cancels active operation and ignores late callbacks without error',
        () async {
      final Completer<UploadResult> completer = Completer<UploadResult>();
      late UploadProgressCallback capturedOnProgress;
      late bool Function() capturedIsCancelled;

      final UploadController controller = UploadController(
        clock: () => fixedNow,
        uploadExecutor: ({
          required UploadFileInput file,
          required UploadProgressCallback onProgress,
          required bool Function() isCancelled,
        }) {
          capturedOnProgress = onProgress;
          capturedIsCancelled = isCancelled;
          return completer.future;
        },
      );

      final UploadFileInput input = createFile();
      final Future<UploadResult?> uploadFuture = controller.upload(input);

      expect(controller.state.isBusy, isTrue);
      expect(capturedIsCancelled(), isFalse);

      controller.dispose();

      expect(capturedIsCancelled(), isTrue);
      expect(() => capturedOnProgress(0.9), returnsNormally);

      completer.complete(createResult(input));
      final UploadResult? result = await uploadFuture;
      expect(result, isNull);
    });
  });
}
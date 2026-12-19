import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'web_file_bridge.dart';

class _BrowserFoggoFileBridge implements FoggoFileBridge {
  @override
  bool get supportsBrowserFileApi => true;

  @override
  Future<PickedFilePayload?> pickImageFile() async {
    final completer = Completer<PickedFilePayload?>();
    final input = web.document.createElement('input') as web.HTMLInputElement
      ..type = 'file'
      ..accept = 'image/jpeg,image/png,image/webp'
      ..multiple = false;

    late final JSFunction changeHandler;
    late final JSFunction cancelHandler;

    void cleanup() {
      input.removeEventListener('change', changeHandler);
      input.removeEventListener('cancel', cancelHandler);
      input.remove();
    }

    changeHandler = ((web.Event _) {
      unawaited(
        _readSelectedFile(input).then((payload) {
          cleanup();
          if (!completer.isCompleted) {
            completer.complete(payload);
          }
        }).catchError((Object _) {
          cleanup();
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        }),
      );
    }).toJS;

    cancelHandler = ((web.Event _) {
      cleanup();
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    }).toJS;

    input.addEventListener('change', changeHandler);
    input.addEventListener('cancel', cancelHandler);
    input.click();

    return completer.future;
  }

  Future<PickedFilePayload?> _readSelectedFile(
    web.HTMLInputElement input,
  ) async {
    final file = input.files?.item(0);
    if (file == null) {
      return null;
    }
    return _readBrowserFile(file);
  }

  Future<PickedFilePayload> _readBrowserFile(web.File file) async {
    final jsBuffer = await file.arrayBuffer().toDart;
    final bytes = jsBuffer.toDart.asUint8List();
    return PickedFilePayload(
      fileName: file.name,
      declaredMimeType: file.type,
      bytes: bytes,
    );
  }

  @override
  void Function() registerWindowDropZone({
    required void Function(bool isDragging) onDragStateChanged,
    required void Function(PickedFilePayload payload) onFileDropped,
    required void Function(String message) onError,
  }) {
    var dragDepth = 0;

    final onDragEnter = ((web.Event event) {
      event.preventDefault();
      dragDepth += 1;
      onDragStateChanged(true);
    }).toJS;

    final onDragOver = ((web.Event event) {
      event.preventDefault();
      final dragEvent = event as web.DragEvent;
      final dt = dragEvent.dataTransfer;
      if (dt != null) {
        dt.dropEffect = 'copy';
      }
    }).toJS;

    final onDragLeave = ((web.Event event) {
      event.preventDefault();
      dragDepth = dragDepth > 0 ? dragDepth - 1 : 0;
      if (dragDepth == 0) {
        onDragStateChanged(false);
      }
    }).toJS;

    final onDrop = ((web.Event event) {
      event.preventDefault();
      dragDepth = 0;
      onDragStateChanged(false);

      final dragEvent = event as web.DragEvent;
      final files = dragEvent.dataTransfer?.files;
      final file = files?.item(0);
      if (file == null) {
        onError('No image file detected in dropped content.');
        return;
      }

      unawaited(
        _readBrowserFile(file).then(onFileDropped).catchError((Object _) {
          onError('Unable to read dropped file from browser.');
        }),
      );
    }).toJS;

    web.window.addEventListener('dragenter', onDragEnter);
    web.window.addEventListener('dragover', onDragOver);
    web.window.addEventListener('dragleave', onDragLeave);
    web.window.addEventListener('drop', onDrop);

    return () {
      web.window.removeEventListener('dragenter', onDragEnter);
      web.window.removeEventListener('dragover', onDragOver);
      web.window.removeEventListener('dragleave', onDragLeave);
      web.window.removeEventListener('drop', onDrop);
    };
  }

  @override
  bool downloadBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) {
    final blob = web.Blob(
      <web.BlobPart>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = fileName
      ..style.display = 'none';

    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(url);
    return true;
  }
}

FoggoFileBridge createPlatformFileBridge() => _BrowserFoggoFileBridge();

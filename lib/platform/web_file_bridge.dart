import 'dart:typed_data';

import 'web_file_bridge_stub.dart'
    if (dart.library.js_interop) 'web_file_bridge_web.dart' as impl;

class PickedFilePayload {
  const PickedFilePayload({
    required this.fileName,
    required this.declaredMimeType,
    required this.bytes,
  });

  final String fileName;
  final String declaredMimeType;
  final Uint8List bytes;
}

abstract class FoggoFileBridge {
  bool get supportsBrowserFileApi;

  Future<PickedFilePayload?> pickImageFile();

  void Function() registerWindowDropZone({
    required void Function(bool isDragging) onDragStateChanged,
    required void Function(PickedFilePayload payload) onFileDropped,
    required void Function(String message) onError,
  });

  bool downloadBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  });
}

FoggoFileBridge createFoggoFileBridge() => impl.createPlatformFileBridge();

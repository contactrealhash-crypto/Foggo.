import 'dart:typed_data';

import 'web_file_bridge.dart';

class _StubFoggoFileBridge implements FoggoFileBridge {
  @override
  bool get supportsBrowserFileApi => false;

  @override
  Future<PickedFilePayload?> pickImageFile() async {
    return null;
  }

  @override
  void Function() registerWindowDropZone({
    required void Function(bool isDragging) onDragStateChanged,
    required void Function(PickedFilePayload payload) onFileDropped,
    required void Function(String message) onError,
  }) {
    return () {};
  }

  @override
  bool downloadBytes({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) {
    return false;
  }
}

FoggoFileBridge createPlatformFileBridge() => _StubFoggoFileBridge();

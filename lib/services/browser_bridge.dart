import 'dart:typed_data';

import 'package:foggo/services/browser_bridge_stub.dart'
    if (dart.library.js_interop) 'package:foggo/services/browser_bridge_web.dart'
    as impl;

/// Raw file payload returned from a browser file picker or drop event.
class BrowserPickedFile {
  const BrowserPickedFile({
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  final String name;
  final String mimeType;
  final Uint8List bytes;
}

/// Platform-safe browser file picking, drag-and-drop, and download bridge.
abstract final class BrowserBridge {
  static Future<BrowserPickedFile?> pickImageFile() => impl.pickImageFile();

  static void Function() attachDropHandlers({
    required void Function(bool isDragging) onDragStateChanged,
    required void Function(BrowserPickedFile file) onFileDropped,
  }) {
    return impl.attachDropHandlers(
      onDragStateChanged: onDragStateChanged,
      onFileDropped: onFileDropped,
    );
  }

  static void downloadBytes({
    required Uint8List bytes,
    required String filename,
    required String mimeType,
  }) {
    impl.downloadBytes(
      bytes: bytes,
      filename: filename,
      mimeType: mimeType,
    );
  }
}

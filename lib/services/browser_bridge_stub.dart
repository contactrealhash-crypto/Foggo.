import 'dart:typed_data';

import 'package:foggo/services/browser_bridge.dart';

Future<BrowserPickedFile?> pickImageFile() async => null;

void Function() attachDropHandlers({
  required void Function(bool isDragging) onDragStateChanged,
  required void Function(BrowserPickedFile file) onFileDropped,
}) {
  return () {};
}

void downloadBytes({
  required Uint8List bytes,
  required String filename,
  required String mimeType,
}) {}

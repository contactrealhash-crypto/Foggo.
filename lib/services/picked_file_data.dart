import 'dart:typed_data';

/// Raw file payload returned by the browser file picker or drag-and-drop event
/// before running [ImageValidator].
class PickedFileData {
  const PickedFileData({
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  final String name;
  final String mimeType;
  final Uint8List bytes;
}

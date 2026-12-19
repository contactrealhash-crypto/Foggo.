import 'dart:typed_data';

/// Validated image payload held in memory for preview and upload.
class LocalImageAsset {
  const LocalImageAsset({
    required this.filename,
    required this.mimeType,
    required this.bytes,
    this.width,
    this.height,
  });

  final String filename;
  final String mimeType;
  final Uint8List bytes;
  final int? width;
  final int? height;

  int get sizeBytes => bytes.length;

  String get formatLabel {
    switch (mimeType) {
      case 'image/jpeg':
        return 'JPEG';
      case 'image/png':
        return 'PNG';
      case 'image/webp':
        return 'WebP';
      default:
        return mimeType.toUpperCase();
    }
  }

  String get formattedSize {
    if (sizeBytes < 1024) {
      return '$sizeBytes B';
    }
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String? get formattedDimensions {
    if (width == null || height == null) {
      return null;
    }
    return '$width × $height px';
  }
}

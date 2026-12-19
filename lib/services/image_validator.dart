import 'dart:typed_data';

import 'package:foggo/models/restoration_models.dart';

/// Result of validating a candidate image file before upload.
class ImageValidationResult {
  const ImageValidationResult.valid(this.image) : errorMessage = null;

  const ImageValidationResult.invalid(this.errorMessage) : image = null;

  final SelectedImage? image;
  final String? errorMessage;

  bool get isValid => image != null;
}

/// Validates JPG, PNG, and WebP files by size, MIME, and magic bytes.
abstract final class ImageValidator {
  static const int defaultMaxBytes = 10 * 1024 * 1024;

  static const Set<String> allowedMimeTypes = <String>{
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  static ImageValidationResult validate({
    required String filename,
    required Uint8List bytes,
    String? declaredMimeType,
    int maxBytes = defaultMaxBytes,
  }) {
    if (bytes.isEmpty) {
      return const ImageValidationResult.invalid(
        'The selected file is empty.',
      );
    }
    if (bytes.length > maxBytes) {
      final limitMb = (maxBytes / (1024 * 1024)).toStringAsFixed(0);
      return ImageValidationResult.invalid(
        'File exceeds the $limitMb MB maximum upload size.',
      );
    }

    final detectedMime = detectMimeFromMagicBytes(bytes);
    if (detectedMime == null) {
      return const ImageValidationResult.invalid(
        'Unsupported or corrupted file. Please choose a valid JPG, PNG, or '
        'WebP image.',
      );
    }

    final normalizedDeclared = _normalizeMime(declaredMimeType);
    if (normalizedDeclared != null &&
        normalizedDeclared.isNotEmpty &&
        normalizedDeclared != detectedMime) {
      return const ImageValidationResult.invalid(
        'File header does not match its declared image type.',
      );
    }

    final cleanName = sanitizeFilename(filename, detectedMime);
    return ImageValidationResult.valid(
      SelectedImage(
        filename: cleanName,
        mimeType: detectedMime,
        bytes: bytes,
      ),
    );
  }

  /// Inspects leading magic bytes to verify JPEG, PNG, or WebP format.
  static String? detectMimeFromMagicBytes(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return null;
  }

  static String? _normalizeMime(String? mime) {
    if (mime == null) {
      return null;
    }
    final lower = mime.trim().toLowerCase();
    if (lower == 'image/jpg') {
      return 'image/jpeg';
    }
    return lower;
  }

  static String sanitizeFilename(String rawName, String mimeType) {
    final trimmed = rawName.trim();
    final stripped = trimmed.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final ext = extensionForMime(mimeType);
    if (stripped.isEmpty || stripped == '.' || stripped == '..') {
      return 'foggo_image.$ext';
    }
    return stripped.length > 96 ? stripped.substring(0, 96) : stripped;
  }

  static String extensionForMime(String mimeType) {
    switch (mimeType) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      default:
        return 'jpg';
    }
  }
}

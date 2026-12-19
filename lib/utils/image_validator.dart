import 'dart:typed_data';

class ImageValidationResult {
  const ImageValidationResult.valid({
    required this.detectedMimeType,
    required this.sanitizedFileName,
  })  : isValid = true,
        errorMessage = null;

  const ImageValidationResult.invalid(this.errorMessage)
      : isValid = false,
        detectedMimeType = null,
        sanitizedFileName = null;

  final bool isValid;
  final String? detectedMimeType;
  final String? sanitizedFileName;
  final String? errorMessage;
}

class ImageValidator {
  static const int maxFileSizeBytes = 10 * 1024 * 1024;
  static const Set<String> allowedMimeTypes = <String>{
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  static ImageValidationResult validate({
    required String fileName,
    required Uint8List bytes,
    String? declaredMimeType,
  }) {
    if (bytes.isEmpty) {
      return const ImageValidationResult.invalid(
        'Selected file is empty. Choose a valid JPG, PNG, or WebP image.',
      );
    }

    if (bytes.lengthInBytes > maxFileSizeBytes) {
      return ImageValidationResult.invalid(
        'Image exceeds the 10 MB limit '
        '(${formatBytes(bytes.lengthInBytes)}).',
      );
    }

    final detectedMime = detectMimeTypeFromMagicBytes(bytes);
    if (detectedMime == null || !allowedMimeTypes.contains(detectedMime)) {
      return const ImageValidationResult.invalid(
        'Unsupported or corrupted image format. '
        'Only genuine JPG, PNG, and WebP files are accepted.',
      );
    }

    final normalizedDeclared = declaredMimeType?.toLowerCase().trim();
    if (normalizedDeclared != null &&
        normalizedDeclared.isNotEmpty &&
        normalizedDeclared != 'application/octet-stream') {
      final canonicalDeclared = normalizedDeclared == 'image/jpg'
          ? 'image/jpeg'
          : normalizedDeclared;
      if (allowedMimeTypes.contains(canonicalDeclared) &&
          canonicalDeclared != detectedMime) {
        return ImageValidationResult.invalid(
          'File extension or MIME type ($canonicalDeclared) does not match '
          'actual image bytes ($detectedMime).',
        );
      }
    }

    final sanitized = sanitizeFileName(fileName, detectedMime);
    return ImageValidationResult.valid(
      detectedMimeType: detectedMime,
      sanitizedFileName: sanitized,
    );
  }

  static String? detectMimeTypeFromMagicBytes(Uint8List bytes) {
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

  static String sanitizeFileName(String rawName, String mimeType) {
    final trimmed = rawName.trim();
    final baseName = trimmed.split(RegExp(r'[/\\]')).last;
    final cleaned = baseName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final fallbackExt = extensionForMime(mimeType);

    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') {
      return 'foggo_image.$fallbackExt';
    }

    final capped = cleaned.length > 96 ? cleaned.substring(0, 96) : cleaned;
    if (!capped.contains('.')) {
      return '$capped.$fallbackExt';
    }
    return capped;
  }

  static String extensionForMime(String mimeType) {
    switch (mimeType) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      case 'image/jpeg':
      default:
        return 'jpg';
    }
  }

  static String restoredDownloadName(String originalFileName, String mimeType) {
    final sanitized = sanitizeFileName(originalFileName, mimeType);
    final dotIndex = sanitized.lastIndexOf('.');
    final stem = dotIndex > 0 ? sanitized.substring(0, dotIndex) : sanitized;
    final ext = extensionForMime(mimeType);
    return '${stem}_foggo_restored.$ext';
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

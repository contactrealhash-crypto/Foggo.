import 'dart:typed_data';

import '../config/app_config.dart';
import '../models/selected_image.dart';

/// Result of validating a candidate image file before upload.
class ImageValidationResult {
  const ImageValidationResult.valid(this.image) : errorMessage = null;
  const ImageValidationResult.invalid(this.errorMessage) : image = null;

  final SelectedImage? image;
  final String? errorMessage;

  bool get isValid => image != null && errorMessage == null;
}

/// Validates JPG, PNG, and WebP images by size, filename, and magic bytes.
class ImageValidator {
  const ImageValidator._();

  static ImageValidationResult validate({
    required String fileName,
    required Uint8List bytes,
    String? declaredMimeType,
    int maxBytes = AppConfig.maxUploadBytes,
  }) {
    final trimmedName = fileName.trim();
    if (trimmedName.isEmpty) {
      return const ImageValidationResult.invalid(
        'File name is missing. Select a valid JPG, PNG, or WebP image.',
      );
    }

    if (bytes.isEmpty) {
      return const ImageValidationResult.invalid(
        'The selected file is empty.',
      );
    }

    if (bytes.lengthInBytes > maxBytes) {
      final limitMb = (maxBytes / (1024 * 1024)).toStringAsFixed(0);
      return ImageValidationResult.invalid(
        'Image exceeds the $limitMb MB maximum upload size.',
      );
    }

    final detectedMime = detectMimeFromMagicBytes(bytes);
    if (detectedMime == null) {
      return const ImageValidationResult.invalid(
        'Unsupported image signature. Only JPG, PNG, and WebP files are '
        'accepted.',
      );
    }

    if (declaredMimeType != null && declaredMimeType.isNotEmpty) {
      final normalizedDeclared = _normalizeMime(declaredMimeType);
      if (!AppConfig.allowedMimeTypes.contains(normalizedDeclared)) {
        return const ImageValidationResult.invalid(
          'Unsupported MIME type. Only JPG, PNG, and WebP files are accepted.',
        );
      }
      if (normalizedDeclared != detectedMime) {
        return ImageValidationResult.invalid(
          'File content ($detectedMime) does not match declared type '
          '($normalizedDeclared).',
        );
      }
    }

    final ext = _extractExtension(trimmedName);
    if (ext != null && !AppConfig.allowedExtensions.contains(ext)) {
      return const ImageValidationResult.invalid(
        'Unsupported file extension. Use .jpg, .jpeg, .png, or .webp.',
      );
    }

    return ImageValidationResult.valid(
      SelectedImage(
        fileName: _sanitizeDisplayName(trimmedName),
        mimeType: detectedMime,
        bytes: bytes,
      ),
    );
  }

  /// Sniffs JPEG, PNG, or WebP binary headers.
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

  static String _normalizeMime(String mime) {
    final lower = mime.trim().toLowerCase();
    if (lower == 'image/jpg') {
      return 'image/jpeg';
    }
    return lower;
  }

  static String? _extractExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == fileName.length - 1) {
      return null;
    }
    return fileName.substring(dotIndex + 1).toLowerCase();
  }

  static String _sanitizeDisplayName(String fileName) {
    final base = fileName.split(RegExp(r'[\\/]')).last;
    final cleaned = base.replaceAll(RegExp(r'[^\w.\- ]'), '_').trim();
    if (cleaned.isEmpty) {
      return 'image';
    }
    return cleaned.length > 120 ? cleaned.substring(0, 120) : cleaned;
  }
}

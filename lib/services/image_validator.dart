import 'dart:typed_data';

import '../models/image_asset.dart';

/// Result of client-side image validation before preview or upload.
class ImageValidationResult {
  const ImageValidationResult.valid(this.asset) : errorMessage = null;

  const ImageValidationResult.invalid(this.errorMessage) : asset = null;

  final LocalImageAsset? asset;
  final String? errorMessage;

  bool get isValid => asset != null;
}

/// Validates uploaded images using magic-byte signatures, size bounds,
/// and header dimension parsing for JPEG, PNG, and WebP.
class ImageValidator {
  const ImageValidator({this.maxBytes = 10 * 1024 * 1024});

  final int maxBytes;

  static const Set<String> allowedMimeTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  ImageValidationResult validate({
    required String filename,
    required Uint8List bytes,
    String? declaredMimeType,
  }) {
    final trimmedName = filename.trim();
    if (trimmedName.isEmpty) {
      return const ImageValidationResult.invalid(
        'Selected file has an empty filename.',
      );
    }
    if (bytes.isEmpty) {
      return const ImageValidationResult.invalid(
        'Selected file is empty (0 bytes).',
      );
    }
    if (bytes.length > maxBytes) {
      final limitMb = (maxBytes / (1024 * 1024)).toStringAsFixed(0);
      return ImageValidationResult.invalid(
        'File exceeds the $limitMb MB maximum upload limit.',
      );
    }

    final detectedMime = detectMimeType(bytes);
    if (detectedMime == null) {
      return const ImageValidationResult.invalid(
        'Unsupported or corrupted image. Upload a valid JPG, PNG, or WebP file.',
      );
    }

    final normalizedDeclared = _normalizeMime(declaredMimeType);
    if (normalizedDeclared != null &&
        normalizedDeclared.isNotEmpty &&
        normalizedDeclared != detectedMime) {
      return ImageValidationResult.invalid(
        'File content ($detectedMime) does not match declared type '
        '($normalizedDeclared).',
      );
    }

    final dimensions = parseDimensions(bytes, detectedMime);
    return ImageValidationResult.valid(
      LocalImageAsset(
        filename: trimmedName,
        mimeType: detectedMime,
        bytes: bytes,
        width: dimensions?.$1,
        height: dimensions?.$2,
      ),
    );
  }

  /// Inspects magic bytes to determine real image format.
  static String? detectMimeType(Uint8List bytes) {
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

  /// Parses image width and height from PNG, JPEG, or WebP headers.
  static (int, int)? parseDimensions(Uint8List bytes, String mimeType) {
    switch (mimeType) {
      case 'image/png':
        return _parsePngDimensions(bytes);
      case 'image/jpeg':
        return _parseJpegDimensions(bytes);
      case 'image/webp':
        return _parseWebpDimensions(bytes);
      default:
        return null;
    }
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

  static (int, int)? _parsePngDimensions(Uint8List bytes) {
    if (bytes.length < 24) {
      return null;
    }
    final data = ByteData.sublistView(bytes);
    final width = data.getUint32(16, Endian.big);
    final height = data.getUint32(20, Endian.big);
    if (width == 0 || height == 0) {
      return null;
    }
    return (width, height);
  }

  static (int, int)? _parseJpegDimensions(Uint8List bytes) {
    var offset = 2;
    while (offset + 4 < bytes.length) {
      if (bytes[offset] != 0xFF) {
        offset++;
        continue;
      }
      final marker = bytes[offset + 1];
      offset += 2;
      if (marker == 0xD8 || marker == 0xD9 || marker == 0x01) {
        continue;
      }
      if (offset + 2 > bytes.length) {
        return null;
      }
      final segmentLength = (bytes[offset] << 8) | bytes[offset + 1];
      if (segmentLength < 2 || offset + segmentLength > bytes.length) {
        return null;
      }
      final isSof = (marker >= 0xC0 && marker <= 0xC3) ||
          (marker >= 0xC5 && marker <= 0xC7) ||
          (marker >= 0xC9 && marker <= 0xCB) ||
          (marker >= 0xCD && marker <= 0xCF);
      if (isSof && segmentLength >= 7) {
        final height = (bytes[offset + 3] << 8) | bytes[offset + 4];
        final width = (bytes[offset + 5] << 8) | bytes[offset + 6];
        if (width > 0 && height > 0) {
          return (width, height);
        }
        return null;
      }
      offset += segmentLength;
    }
    return null;
  }

  static (int, int)? _parseWebpDimensions(Uint8List bytes) {
    if (bytes.length < 30) {
      return null;
    }
    final chunk = String.fromCharCodes(bytes.sublist(12, 16));
    if (chunk == 'VP8X' && bytes.length >= 30) {
      final width =
          1 + (bytes[24] | (bytes[25] << 8) | (bytes[26] << 16));
      final height =
          1 + (bytes[27] | (bytes[28] << 8) | (bytes[29] << 16));
      return (width, height);
    }
    if (chunk == 'VP8 ' && bytes.length >= 30) {
      final width = (bytes[26] | (bytes[27] << 8)) & 0x3FFF;
      final height = (bytes[28] | (bytes[29] << 8)) & 0x3FFF;
      if (width > 0 && height > 0) {
        return (width, height);
      }
    }
    if (chunk == 'VP8L' && bytes.length >= 25) {
      final b0 = bytes[21];
      final b1 = bytes[22];
      final b2 = bytes[23];
      final b3 = bytes[24];
      final width = 1 + (((b1 & 0x3F) << 8) | b0);
      final height = 1 + (((b3 & 0x0F) << 10) | (b2 << 2) | ((b1 & 0xC0) >> 6));
      return (width, height);
    }
    return null;
  }
}

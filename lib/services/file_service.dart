import 'dart:typed_data';

import '../services/api_client.dart';

class FileServiceException implements Exception {
  final String message;
  final int? statusCode;
  final Object? cause;

  const FileServiceException(
    this.message, {
    this.statusCode,
    this.cause,
  });

  @override
  String toString() {
    if (statusCode != null) {
      return 'FileServiceException($statusCode): $message';
    }
    return 'FileServiceException: $message';
  }
}

class FileRecord {
  final String id;
  final String name;
  final int? size;
  final String? mimeType;
  final String? folderId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final Map<String, dynamic> raw;

  const FileRecord({
    required this.id,
    required this.name,
    this.size,
    this.mimeType,
    this.folderId,
    this.createdAt,
    this.updatedAt,
    required this.raw,
  });

  factory FileRecord.fromJson(Map<String, dynamic> json) {
    final id = _readString(json, const ['id', 'file_id', 'fileId']);
    final name = _readString(json, const ['name', 'filename', 'file_name', 'original_name']);

    if (id == null || id.isEmpty) {
      throw const FileServiceException(
        'Invalid file record received from backend: missing id.',
      );
    }

    return FileRecord(
      id: id,
      name: (name != null && name.isNotEmpty) ? name : id,
      size: _readInt(json, const ['size', 'size_bytes', 'bytes', 'content_length']),
      mimeType: _readString(json, const ['mime_type', 'mimeType', 'content_type', 'contentType']),
      folderId: _readString(json, const ['folder_id', 'folderId', 'parent_id', 'parentId']),
      createdAt: _readDateTime(json, const ['created_at', 'createdAt']),
      updatedAt: _readDateTime(json, const ['updated_at', 'updatedAt']),
      raw: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

class FolderRecord {
  final String id;
  final String name;
  final String? parentId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final Map<String, dynamic> raw;

  const FolderRecord({
    required this.id,
    required this.name,
    this.parentId,
    this.createdAt,
    this.updatedAt,
    required this.raw,
  });

  factory FolderRecord.fromJson(Map<String, dynamic> json) {
    final id = _readString(json, const ['id', 'folder_id', 'folderId']);
    final name = _readString(json, const ['name', 'folder_name', 'title']);

    if (id == null || id.isEmpty) {
      throw const FileServiceException(
        'Invalid folder record received from backend: missing id.',
      );
    }

    return FolderRecord(
      id: id,
      name: (name != null && name.isNotEmpty) ? name : 'Untitled Folder',
      parentId: _readString(json, const ['parent_id', 'parentId']),
      createdAt: _readDateTime(json, const ['created_at', 'createdAt']),
      updatedAt: _readDateTime(json, const ['updated_at', 'updatedAt']),
      raw: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

class FileService {
  final ApiClient _apiClient;

  const FileService(this._apiClient);

  Future<List<FileRecord>> listFiles({String? folderId}) async {
    final trimmedFolderId = folderId?.trim();
    final path = (trimmedFolderId != null && trimmedFolderId.isNotEmpty)
        ? '/api/files?folder_id=${Uri.encodeQueryComponent(trimmedFolderId)}'
        : '/api/files';

    final response = await _apiClient.getJson(path);
    _throwIfErrorPayload(response);

    final items = _extractList(
      response,
      const ['files', 'items', 'data', 'results'],
    );

    return items.map(FileRecord.fromJson).toList(growable: false);
  }

  Future<List<FolderRecord>> listFolders({String? parentId}) async {
    final trimmedParentId = parentId?.trim();
    final path = (trimmedParentId != null && trimmedParentId.isNotEmpty)
        ? '/api/folders?parent_id=${Uri.encodeQueryComponent(trimmedParentId)}'
        : '/api/folders';

    final response = await _apiClient.getJson(path);
    _throwIfErrorPayload(response);

    final items = _extractList(
      response,
      const ['folders', 'items', 'data', 'results'],
    );

    return items.map(FolderRecord.fromJson).toList(growable: false);
  }

  Future<FolderRecord> createFolder(String name, {String? parentId}) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw const FileServiceException('Folder name cannot be empty.');
    }

    final body = <String, dynamic>{
      'name': trimmedName,
      if (parentId != null && parentId.trim().isNotEmpty)
        'parent_id': parentId.trim(),
    };

    final response = await _apiClient.postJson('/api/folders', body);
    _throwIfErrorPayload(response);

    final folderJson = _extractMap(
      response,
      const ['folder', 'data', 'item'],
    );
    return FolderRecord.fromJson(folderJson);
  }

  Future<FileRecord> uploadFile(
    Uint8List bytes,
    String filename, {
    String? folderId,
  }) async {
    final trimmedFilename = filename.trim();
    if (trimmedFilename.isEmpty) {
      throw const FileServiceException('Filename cannot be empty.');
    }

    final fields = <String, String>{
      if (folderId != null && folderId.trim().isNotEmpty)
        'folder_id': folderId.trim(),
    };

    // Backend errors (including 503 when R2 storage binding is not yet enabled)
    // are intentionally propagated directly from ApiClient without claiming
    // the file was stored.
    final response = await _apiClient.uploadBytes(
      '/api/uploads',
      bytes,
      trimmedFilename,
      fields: fields,
    );
    _throwIfErrorPayload(response);

    final fileJson = _extractMap(
      response,
      const ['file', 'data', 'item', 'upload'],
    );
    return FileRecord.fromJson(fileJson);
  }

  Future<Uint8List> downloadFile(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const FileServiceException('File id cannot be empty.');
    }

    final encodedId = Uri.encodeComponent(trimmedId);
    return _apiClient.downloadBytes('/api/files/$encodedId/download');
  }

  Future<void> deleteFile(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const FileServiceException('File id cannot be empty.');
    }

    final encodedId = Uri.encodeComponent(trimmedId);
    final response = await _apiClient.deleteJson('/api/files/$encodedId');
    _throwIfErrorPayload(response);
  }
}

void _throwIfErrorPayload(dynamic response) {
  if (response is! Map) {
    return;
  }

  final map = _asStringKeyedMap(response);
  final status = _readInt(map, const ['status', 'statusCode', 'status_code']);
  final errorValue = map['error'];

  if (errorValue is String && errorValue.trim().isNotEmpty) {
    throw FileServiceException(
      errorValue.trim(),
      statusCode: status,
    );
  }

  if (errorValue is Map) {
    final errorMap = _asStringKeyedMap(errorValue);
    final message = _readString(errorMap, const ['message', 'detail', 'error']) ??
        'Backend returned an error response.';
    final nestedStatus =
        _readInt(errorMap, const ['status', 'statusCode', 'status_code']) ?? status;
    throw FileServiceException(
      message,
      statusCode: nestedStatus,
    );
  }

  if (status != null && status >= 400) {
    final message = _readString(map, const ['message', 'detail']) ??
        'Request failed with status $status.';
    throw FileServiceException(
      message,
      statusCode: status,
    );
  }
}

List<Map<String, dynamic>> _extractList(
  dynamic response,
  List<String> candidateKeys,
) {
  if (response is List) {
    return _toMapList(response);
  }

  if (response is Map) {
    final map = _asStringKeyedMap(response);
    for (final key in candidateKeys) {
      final value = map[key];
      if (value is List) {
        return _toMapList(value);
      }
      if (value is Map) {
        final nestedMap = _asStringKeyedMap(value);
        for (final nestedKey in candidateKeys) {
          final nestedValue = nestedMap[nestedKey];
          if (nestedValue is List) {
            return _toMapList(nestedValue);
          }
        }
      }
    }
  }

  throw const FileServiceException(
    'Unexpected response format from backend: expected a list of records.',
  );
}

Map<String, dynamic> _extractMap(
  dynamic response,
  List<String> candidateKeys,
) {
  if (response is Map) {
    final map = _asStringKeyedMap(response);
    for (final key in candidateKeys) {
      final value = map[key];
      if (value is Map) {
        return _asStringKeyedMap(value);
      }
    }
    return map;
  }

  throw const FileServiceException(
    'Unexpected response format from backend: expected a JSON object.',
  );
}

List<Map<String, dynamic>> _toMapList(List<dynamic> rawList) {
  final result = <Map<String, dynamic>>[];
  for (final entry in rawList) {
    if (entry is Map) {
      result.add(_asStringKeyedMap(entry));
    }
  }
  return result;
}

Map<String, dynamic> _asStringKeyedMap(Map<dynamic, dynamic> source) {
  final result = <String, dynamic>{};
  source.forEach((key, value) {
    result[key.toString()] = value;
  });
  return result;
}

String? _readString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String) {
      return value;
    }
    if (value is num || value is bool) {
      return value.toString();
    }
  }
  return null;
}

int? _readInt(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null) {
        return parsed;
      }
    }
  }
  return null;
}

DateTime? _readDateTime(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(value.trim());
      if (parsed != null) {
        return parsed;
      }
    } else if (value is int) {
      // Handle both epoch milliseconds and epoch seconds defensively.
      if (value > 1000000000000) {
        return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
      }
      if (value > 0) {
        return DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true);
      }
    }
  }
  return null;
}
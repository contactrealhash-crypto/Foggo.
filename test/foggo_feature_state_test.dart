// Pure Dart unit tests for isolated FOGGO Flutter Web state and controller logic.
// Self-contained: compiles without depending on unmerged specialist PRs and uses
// web-compatible APIs only (no dart:io, no secrets, no fake credentials).

import 'dart:collection';
import 'package:flutter_test/flutter_test.dart';

enum FoggoAuthStatus {
  unconfiguredOidc,
  unauthenticated,
  authenticated,
}

enum FoggoStorageStatus {
  unavailableR2Inactive,
  available,
}

enum FoggoSortField {
  name,
  sizeBytes,
  updatedAt,
}

class FoggoDriveItem {
  const FoggoDriveItem({
    required this.id,
    required this.name,
    required this.path,
    required this.isFolder,
    required this.sizeBytes,
    required this.updatedAtUtc,
    this.mimeType,
  });

  final String id;
  final String name;
  final String path;
  final bool isFolder;
  final int sizeBytes;
  final DateTime updatedAtUtc;
  final String? mimeType;
}

class FoggoApiOutcome<T> {
  const FoggoApiOutcome._({
    this.data,
    this.statusCode,
    this.userMessage,
    this.isRetryable = false,
  });

  const FoggoApiOutcome.success(T data, {int statusCode = 200})
      : this._(data: data, statusCode: statusCode);

  const FoggoApiOutcome.failure({
    required int statusCode,
    required String userMessage,
    bool isRetryable = false,
  }) : this._(
          statusCode: statusCode,
          userMessage: userMessage,
          isRetryable: isRetryable,
        );

  final T? data;
  final int? statusCode;
  final String? userMessage;
  final bool isRetryable;

  bool get isSuccess => data != null && userMessage == null;
}

class FoggoFeatureState {
  const FoggoFeatureState({
    this.apiBaseUrl = 'https://foggo-api.foggo-ai.workers.dev',
    this.authStatus = FoggoAuthStatus.unconfiguredOidc,
    this.storageStatus = FoggoStorageStatus.unavailableR2Inactive,
    this.currentPath = '/',
    this.items = const <FoggoDriveItem>[],
    this.selectedIds = const <String>{},
    this.searchQuery = '',
    this.sortField = FoggoSortField.name,
    this.sortAscending = true,
    this.isLoading = false,
    this.lastStatusCode,
    this.bannerMessage,
  });

  final String apiBaseUrl;
  final FoggoAuthStatus authStatus;
  final FoggoStorageStatus storageStatus;
  final String currentPath;
  final List<FoggoDriveItem> items;
  final Set<String> selectedIds;
  final String searchQuery;
  final FoggoSortField sortField;
  final bool sortAscending;
  final bool isLoading;
  final int? lastStatusCode;
  final String? bannerMessage;

  bool get canCallProtectedApi => authStatus == FoggoAuthStatus.authenticated;

  bool get canTransferFiles =>
      canCallProtectedApi && storageStatus == FoggoStorageStatus.available;

  FoggoFeatureState copyWith({
    FoggoAuthStatus? authStatus,
    FoggoStorageStatus? storageStatus,
    String? currentPath,
    List<FoggoDriveItem>? items,
    Set<String>? selectedIds,
    String? searchQuery,
    FoggoSortField? sortField,
    bool? sortAscending,
    bool? isLoading,
    int? lastStatusCode,
    String? bannerMessage,
    bool clearBanner = false,
  }) {
    return FoggoFeatureState(
      apiBaseUrl: apiBaseUrl,
      authStatus: authStatus ?? this.authStatus,
      storageStatus: storageStatus ?? this.storageStatus,
      currentPath: currentPath ?? this.currentPath,
      items: items ?? this.items,
      selectedIds: selectedIds ?? this.selectedIds,
      searchQuery: searchQuery ?? this.searchQuery,
      sortField: sortField ?? this.sortField,
      sortAscending: sortAscending ?? this.sortAscending,
      isLoading: isLoading ?? this.isLoading,
      lastStatusCode: lastStatusCode ?? this.lastStatusCode,
      bannerMessage: clearBanner ? null : (bannerMessage ?? this.bannerMessage),
    );
  }
}

class FoggoFeatureController {
  FoggoFeatureController({FoggoFeatureState? initialState})
      : _state = initialState ?? const FoggoFeatureState();

  FoggoFeatureState _state;

  FoggoFeatureState get state => _state;

  static String normalizePath(String rawPath) {
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty || trimmed == '/') {
      return '/';
    }
    final segments = trimmed
        .split('/')
        .where((segment) => segment.isNotEmpty && segment != '.')
        .toList();
    final resolved = <String>[];
    for (final segment in segments) {
      if (segment == '..') {
        if (resolved.isNotEmpty) {
          resolved.removeLast();
        }
      } else {
        resolved.add(segment);
      }
    }
    return resolved.isEmpty ? '/' : '/${resolved.join('/')}';
  }

  void setCurrentPath(String path) {
    _state = _state.copyWith(
      currentPath: normalizePath(path),
      selectedIds: const <String>{},
    );
  }

  void setSearchQuery(String query) {
    _state = _state.copyWith(searchQuery: query.trim());
  }

  void setSort(FoggoSortField field, {bool? ascending}) {
    final nextAscending = ascending ??
        (_state.sortField == field ? !_state.sortAscending : true);
    _state = _state.copyWith(
      sortField: field,
      sortAscending: nextAscending,
    );
  }

  void toggleSelection(String id) {
    final next = Set<String>.from(_state.selectedIds);
    if (!next.add(id)) {
      next.remove(id);
    }
    _state = _state.copyWith(selectedIds: Set<String>.unmodifiable(next));
  }

  void clearSelection() {
    if (_state.selectedIds.isEmpty) return;
    _state = _state.copyWith(selectedIds: const <String>{});
  }

  void applyItems(List<FoggoDriveItem> items) {
    final validIds = items.map((item) => item.id).toSet();
    final retainedSelection = _state.selectedIds
        .where(validIds.contains)
        .toSet();
    _state = _state.copyWith(
      items: List<FoggoDriveItem>.unmodifiable(items),
      selectedIds: Set<String>.unmodifiable(retainedSelection),
      isLoading: false,
      clearBanner: true,
    );
  }

  FoggoApiOutcome<void> handleTransferHttpStatus(int statusCode) {
    if (statusCode == 401 || statusCode == 403) {
      _state = _state.copyWith(
        authStatus: FoggoAuthStatus.unauthenticated,
        isLoading: false,
        lastStatusCode: statusCode,
        bannerMessage:
            'Protected API requires a valid OIDC JWT before accessing drive actions.',
      );
      return FoggoApiOutcome<void>.failure(
        statusCode: statusCode,
        userMessage: _state.bannerMessage!,
        isRetryable: false,
      );
    }
    if (statusCode == 503) {
      _state = _state.copyWith(
        storageStatus: FoggoStorageStatus.unavailableR2Inactive,
        isLoading: false,
        lastStatusCode: statusCode,
        bannerMessage:
            'File upload and download are temporarily unavailable (503: R2 storage is not activated).',
      );
      return FoggoApiOutcome<void>.failure(
        statusCode: statusCode,
        userMessage: _state.bannerMessage!,
        isRetryable: true,
      );
    }
    if (statusCode >= 200 && statusCode < 300) {
      _state = _state.copyWith(
        storageStatus: FoggoStorageStatus.available,
        isLoading: false,
        lastStatusCode: statusCode,
        clearBanner: true,
      );
      return FoggoApiOutcome<void>.success(null, statusCode: statusCode);
    }
    _state = _state.copyWith(
      isLoading: false,
      lastStatusCode: statusCode,
      bannerMessage: 'Request failed with HTTP $statusCode.',
    );
    return FoggoApiOutcome<void>.failure(
      statusCode: statusCode,
      userMessage: _state.bannerMessage!,
      isRetryable: statusCode >= 500,
    );
  }

  List<FoggoDriveItem> get visibleItems {
    final query = _state.searchQuery.toLowerCase();
    final filtered = _state.items.where((item) {
      if (query.isEmpty) return true;
      return item.name.toLowerCase().contains(query) ||
          item.path.toLowerCase().contains(query);
    }).toList();

    filtered.sort((a, b) {
      // Folders always precede files for predictable drive navigation.
      if (a.isFolder != b.isFolder) {
        return a.isFolder ? -1 : 1;
      }
      int comparison;
      switch (_state.sortField) {
        case FoggoSortField.name:
          comparison = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case FoggoSortField.sizeBytes:
          comparison = a.sizeBytes.compareTo(b.sizeBytes);
          break;
        case FoggoSortField.updatedAt:
          comparison = a.updatedAtUtc.compareTo(b.updatedAtUtc);
          break;
      }
      return _state.sortAscending ? comparison : -comparison;
    });

    return List<FoggoDriveItem>.unmodifiable(filtered);
  }
}

class BoundedLruCache<K, V> {
  BoundedLruCache({required this.maxEntries}) : assert(maxEntries > 0);

  final int maxEntries;
  final LinkedHashMap<K, V> _entries = LinkedHashMap<K, V>();

  int get length => _entries.length;

  V? get(K key) {
    final value = _entries.remove(key);
    if (value != null) {
      _entries[key] = value;
    }
    return value;
  }

  void put(K key, V value) {
    _entries.remove(key);
    _entries[key] = value;
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  void clear() => _entries.clear();
}

void main() {
  group('FoggoFeatureState defaults and honest capability gates', () {
    test('starts with unconfigured OIDC and inactive R2 storage', () {
      const state = FoggoFeatureState();

      expect(state.apiBaseUrl, 'https://foggo-api.foggo-ai.workers.dev');
      expect(state.authStatus, FoggoAuthStatus.unconfiguredOidc);
      expect(state.storageStatus, FoggoStorageStatus.unavailableR2Inactive);
      expect(state.canCallProtectedApi, isFalse);
      expect(state.canTransferFiles, isFalse);
      expect(state.currentPath, '/');
    });

    test('disables file transfer when authenticated but R2 is inactive', () {
      const state = FoggoFeatureState(
        authStatus: FoggoAuthStatus.authenticated,
        storageStatus: FoggoStorageStatus.unavailableR2Inactive,
      );

      expect(state.canCallProtectedApi, isTrue);
      expect(state.canTransferFiles, isFalse);
    });

    test('enables file transfer only when authenticated and R2 is available', () {
      const state = FoggoFeatureState(
        authStatus: FoggoAuthStatus.authenticated,
        storageStatus: FoggoStorageStatus.available,
      );

      expect(state.canCallProtectedApi, isTrue);
      expect(state.canTransferFiles, isTrue);
    });
  });

  group('FoggoFeatureController path normalization and HTTP status handling', () {
    test('normalizes empty, relative, and parent-traversal paths safely', () {
      expect(FoggoFeatureController.normalizePath(''), '/');
      expect(FoggoFeatureController.normalizePath('   /  '), '/');
      expect(FoggoFeatureController.normalizePath('/docs//2026/./q4/'), '/docs/2026/q4');
      expect(FoggoFeatureController.normalizePath('/docs/2026/../archive'), '/docs/archive');
      expect(FoggoFeatureController.normalizePath('/../../etc'), '/etc');
    });

    test('handles 503 response by marking R2 unavailable and retryable', () {
      final controller = FoggoFeatureController(
        initialState: const FoggoFeatureState(
          authStatus: FoggoAuthStatus.authenticated,
          storageStatus: FoggoStorageStatus.available,
        ),
      );

      final outcome = controller.handleTransferHttpStatus(503);

      expect(outcome.isSuccess, isFalse);
      expect(outcome.statusCode, 503);
      expect(outcome.isRetryable, isTrue);
      expect(
        controller.state.storageStatus,
        FoggoStorageStatus.unavailableR2Inactive,
      );
      expect(controller.state.bannerMessage, contains('503'));
    });

    test('handles 401 response by marking session unauthenticated', () {
      final controller = FoggoFeatureController(
        initialState: const FoggoFeatureState(
          authStatus: FoggoAuthStatus.authenticated,
        ),
      );

      final outcome = controller.handleTransferHttpStatus(401);

      expect(outcome.isSuccess, isFalse);
      expect(outcome.statusCode, 401);
      expect(outcome.isRetryable, isFalse);
      expect(controller.state.authStatus, FoggoAuthStatus.unauthenticated);
      expect(controller.state.bannerMessage, contains('OIDC JWT'));
    });
  });

  group('FoggoFeatureController filtering, sorting, and selection', () {
    final sampleItems = <FoggoDriveItem>[
      FoggoDriveItem(
        id: 'file-b',
        name: 'budget.csv',
        path: '/budget.csv',
        isFolder: false,
        sizeBytes: 2048,
        updatedAtUtc: DateTime.utc(2026, 12, 18, 10, 0),
        mimeType: 'text/csv',
      ),
      FoggoDriveItem(
        id: 'folder-a',
        name: 'Archive',
        path: '/Archive',
        isFolder: true,
        sizeBytes: 0,
        updatedAtUtc: DateTime.utc(2026, 12, 19, 12, 0),
      ),
      FoggoDriveItem(
        id: 'file-a',
        name: 'Architecture.pdf',
        path: '/Architecture.pdf',
        isFolder: false,
        sizeBytes: 512000,
        updatedAtUtc: DateTime.utc(2026, 12, 20, 0, 15),
        mimeType: 'application/pdf',
      ),
    ];

    test('places folders before files and sorts by selected field', () {
      final controller = FoggoFeatureController();
      controller.applyItems(sampleItems);

      expect(
        controller.visibleItems.map((item) => item.id).toList(),
        <String>['folder-a', 'file-a', 'file-b'],
      );

      controller.setSort(FoggoSortField.sizeBytes, ascending: true);
      expect(
        controller.visibleItems.map((item) => item.id).toList(),
        <String>['folder-a', 'file-b', 'file-a'],
      );

      controller.setSort(FoggoSortField.sizeBytes);
      expect(
        controller.visibleItems.map((item) => item.id).toList(),
        <String>['folder-a', 'file-a', 'file-b'],
      );
    });

    test('filters case-insensitively and prunes stale selection on refresh', () {
      final controller = FoggoFeatureController();
      controller.applyItems(sampleItems);
      controller.toggleSelection('file-a');
      controller.toggleSelection('file-b');
      expect(controller.state.selectedIds, <String>{'file-a', 'file-b'});

      controller.setSearchQuery('arch');
      expect(
        controller.visibleItems.map((item) => item.id).toList(),
        <String>['folder-a', 'file-a'],
      );

      controller.applyItems(<FoggoDriveItem>[sampleItems.first]);
      expect(controller.state.selectedIds, <String>{'file-b'});

      controller.setCurrentPath('/Archive');
      expect(controller.state.currentPath, '/Archive');
      expect(controller.state.selectedIds, isEmpty);
    });
  });

  group('BoundedLruCache memory-cap behavior', () {
    test('evicts least recently used entry when exceeding maxEntries', () {
      final cache = BoundedLruCache<String, int>(maxEntries: 2);
      cache.put('a', 1);
      cache.put('b', 2);

      // Touch 'a' so 'b' becomes least recently used.
      expect(cache.get('a'), 1);

      cache.put('c', 3);
      expect(cache.length, 2);
      expect(cache.get('b'), isNull);
      expect(cache.get('a'), 1);
      expect(cache.get('c'), 3);
    });
  });
}
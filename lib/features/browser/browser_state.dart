/// Framework-agnostic state models for the FOGGO File Browser and Search
/// feature.
///
/// Integration notes:
/// - Pure Dart only (web-compatible; no `dart:io`, no Flutter widget imports,
///   and no dependencies on unmerged PRs).
/// - Repository/API adapters from other squads should map backend DTOs into
///   [BrowserEntry] and [BrowserBreadcrumb], and surface HTTP 401 (unconfigured
///   OIDC JWT) or HTTP 503 (R2 storage not yet activated) using [BrowserError].

/// Distinguishes folders from files in the browser listing.
enum BrowserItemKind {
  folder,
  file,
}

/// Supported fields for sorting browser entries.
enum BrowserSortField {
  name,
  modifiedAt,
  sizeBytes,
  kind,
}

/// Sort direction for [BrowserSortOrder].
enum BrowserSortDirection {
  ascending,
  descending,
}

/// Immutable sort configuration for the file browser.
class BrowserSortOrder {
  const BrowserSortOrder({
    this.field = BrowserSortField.name,
    this.direction = BrowserSortDirection.ascending,
    this.foldersFirst = true,
  });

  final BrowserSortField field;
  final BrowserSortDirection direction;
  final bool foldersFirst;

  BrowserSortOrder copyWith({
    BrowserSortField? field,
    BrowserSortDirection? direction,
    bool? foldersFirst,
  }) {
    return BrowserSortOrder(
      field: field ?? this.field,
      direction: direction ?? this.direction,
      foldersFirst: foldersFirst ?? this.foldersFirst,
    );
  }

  /// Returns a copy with [direction] flipped between ascending and descending.
  BrowserSortOrder toggledDirection() {
    return copyWith(
      direction: direction == BrowserSortDirection.ascending
          ? BrowserSortDirection.descending
          : BrowserSortDirection.ascending,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is BrowserSortOrder &&
            other.field == field &&
            other.direction == direction &&
            other.foldersFirst == foldersFirst);
  }

  @override
  int get hashCode => Object.hash(field, direction, foldersFirst);

  @override
  String toString() {
    return 'BrowserSortOrder(field: $field, direction: $direction, '
        'foldersFirst: $foldersFirst)';
  }
}

/// Minimal typed representation of a file or folder shown in the browser.
class BrowserEntry {
  const BrowserEntry({
    required this.id,
    required this.name,
    required this.kind,
    this.parentId,
    this.sizeBytes,
    this.mimeType,
    this.modifiedAt,
    this.path,
  });

  final String id;
  final String name;
  final BrowserItemKind kind;
  final String? parentId;
  final int? sizeBytes;
  final String? mimeType;
  final DateTime? modifiedAt;
  final String? path;

  bool get isFolder => kind == BrowserItemKind.folder;
  bool get isFile => kind == BrowserItemKind.file;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is BrowserEntry &&
            other.id == id &&
            other.name == name &&
            other.kind == kind &&
            other.parentId == parentId &&
            other.sizeBytes == sizeBytes &&
            other.mimeType == mimeType &&
            other.modifiedAt == modifiedAt &&
            other.path == path);
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        kind,
        parentId,
        sizeBytes,
        mimeType,
        modifiedAt,
        path,
      );

  @override
  String toString() {
    return 'BrowserEntry(id: $id, name: $name, kind: $kind, '
        'parentId: $parentId, sizeBytes: $sizeBytes)';
  }
}

/// A single segment in the folder navigation breadcrumb trail.
///
/// A `null` [id] represents the root drive.
class BrowserBreadcrumb {
  const BrowserBreadcrumb({
    required this.id,
    required this.label,
  });

  final String? id;
  final String label;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is BrowserBreadcrumb &&
            other.id == id &&
            other.label == label);
  }

  @override
  int get hashCode => Object.hash(id, label);

  @override
  String toString() => 'BrowserBreadcrumb(id: $id, label: $label)';
}

/// Lifecycle status for browser data loading.
enum BrowserLoadStatus {
  idle,
  loading,
  refreshing,
  ready,
  error,
}

/// Categorized error kinds aligned with FOGGO backend realities.
enum BrowserErrorKind {
  /// Protected API rejected the request (e.g., OIDC JWT missing/unconfigured).
  unauthorized,

  /// Backend storage is unavailable (e.g., R2 not activated, HTTP 503).
  serviceUnavailable,

  /// Requested folder or resource does not exist (HTTP 404).
  notFound,

  /// Transport or connectivity failure.
  network,

  /// Fallback for unexpected errors.
  unknown,
}

/// Structured, UI-friendly error state for the file browser.
class BrowserError {
  const BrowserError({
    required this.kind,
    required this.message,
    this.statusCode,
    this.recoverable = true,
  });

  final BrowserErrorKind kind;
  final String message;
  final int? statusCode;
  final bool recoverable;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is BrowserError &&
            other.kind == kind &&
            other.message == message &&
            other.statusCode == statusCode &&
            other.recoverable == recoverable);
  }

  @override
  int get hashCode => Object.hash(kind, message, statusCode, recoverable);

  @override
  String toString() {
    return 'BrowserError(kind: $kind, statusCode: $statusCode, '
        'recoverable: $recoverable, message: $message)';
  }
}

const Object _unset = Object();

/// Immutable snapshot of the file browser state.
class BrowserState {
  BrowserState({
    this.status = BrowserLoadStatus.idle,
    this.currentFolderId,
    List<BrowserBreadcrumb> breadcrumbs = const <BrowserBreadcrumb>[
      BrowserBreadcrumb(id: null, label: 'My Drive'),
    ],
    this.query = '',
    this.sortOrder = const BrowserSortOrder(),
    List<BrowserEntry> entries = const <BrowserEntry>[],
    Set<String> selectedIds = const <String>{},
    this.error,
    this.lastUpdatedAt,
  })  : breadcrumbs = List<BrowserBreadcrumb>.unmodifiable(breadcrumbs),
        entries = List<BrowserEntry>.unmodifiable(entries),
        selectedIds = Set<String>.unmodifiable(selectedIds);

  final BrowserLoadStatus status;
  final String? currentFolderId;
  final List<BrowserBreadcrumb> breadcrumbs;
  final String query;
  final BrowserSortOrder sortOrder;
  final List<BrowserEntry> entries;
  final Set<String> selectedIds;
  final BrowserError? error;
  final DateTime? lastUpdatedAt;

  bool get isIdle => status == BrowserLoadStatus.idle;
  bool get isLoading => status == BrowserLoadStatus.loading;
  bool get isRefreshing => status == BrowserLoadStatus.refreshing;
  bool get isReady => status == BrowserLoadStatus.ready;
  bool get hasError => status == BrowserLoadStatus.error && error != null;

  bool get hasActiveQuery => query.trim().isNotEmpty;
  bool get hasSelection => selectedIds.isNotEmpty;
  int get selectedCount => selectedIds.length;

  /// Entries filtered by [query] and sorted by [sortOrder].
  List<BrowserEntry> get visibleEntries {
    final String normalizedQuery = query.trim().toLowerCase();
    final List<BrowserEntry> filtered = normalizedQuery.isEmpty
        ? List<BrowserEntry>.of(entries)
        : entries
            .where(
              (BrowserEntry entry) =>
                  entry.name.toLowerCase().contains(normalizedQuery) ||
                  (entry.path?.toLowerCase().contains(normalizedQuery) ?? false),
            )
            .toList(growable: false);

    filtered.sort((BrowserEntry a, BrowserEntry b) => _compareEntries(a, b));
    return List<BrowserEntry>.unmodifiable(filtered);
  }

  /// True when the browser has loaded and has no visible entries.
  bool get isEmpty => isReady && visibleEntries.isEmpty;

  /// True when the current folder has no items and no search query is active.
  bool get isEmptyFolder => isEmpty && !hasActiveQuery;

  /// True when a search query is active and matched zero entries.
  bool get isEmptySearch => isEmpty && hasActiveQuery;

  int _compareEntries(BrowserEntry a, BrowserEntry b) {
    if (sortOrder.foldersFirst && a.isFolder != b.isFolder) {
      return a.isFolder ? -1 : 1;
    }

    int comparison;
    switch (sortOrder.field) {
      case BrowserSortField.name:
        comparison = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      case BrowserSortField.modifiedAt:
        final int aMillis = a.modifiedAt?.millisecondsSinceEpoch ?? -1;
        final int bMillis = b.modifiedAt?.millisecondsSinceEpoch ?? -1;
        comparison = aMillis.compareTo(bMillis);
      case BrowserSortField.sizeBytes:
        final int aSize = a.sizeBytes ?? -1;
        final int bSize = b.sizeBytes ?? -1;
        comparison = aSize.compareTo(bSize);
      case BrowserSortField.kind:
        comparison = a.kind.index.compareTo(b.kind.index);
    }

    if (comparison == 0) {
      comparison = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    }
    if (comparison == 0) {
      comparison = a.id.compareTo(b.id);
    }

    return sortOrder.direction == BrowserSortDirection.ascending
        ? comparison
        : -comparison;
  }

  BrowserState copyWith({
    BrowserLoadStatus? status,
    Object? currentFolderId = _unset,
    List<BrowserBreadcrumb>? breadcrumbs,
    String? query,
    BrowserSortOrder? sortOrder,
    List<BrowserEntry>? entries,
    Set<String>? selectedIds,
    Object? error = _unset,
    Object? lastUpdatedAt = _unset,
  }) {
    return BrowserState(
      status: status ?? this.status,
      currentFolderId: identical(currentFolderId, _unset)
          ? this.currentFolderId
          : currentFolderId as String?,
      breadcrumbs: breadcrumbs ?? this.breadcrumbs,
      query: query ?? this.query,
      sortOrder: sortOrder ?? this.sortOrder,
      entries: entries ?? this.entries,
      selectedIds: selectedIds ?? this.selectedIds,
      error: identical(error, _unset) ? this.error : error as BrowserError?,
      lastUpdatedAt: identical(lastUpdatedAt, _unset)
          ? this.lastUpdatedAt
          : lastUpdatedAt as DateTime?,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is BrowserState &&
            other.status == status &&
            other.currentFolderId == currentFolderId &&
            _listEquals(other.breadcrumbs, breadcrumbs) &&
            other.query == query &&
            other.sortOrder == sortOrder &&
            _listEquals(other.entries, entries) &&
            _setEquals(other.selectedIds, selectedIds) &&
            other.error == error &&
            other.lastUpdatedAt == lastUpdatedAt);
  }

  @override
  int get hashCode => Object.hash(
        status,
        currentFolderId,
        Object.hashAll(breadcrumbs),
        query,
        sortOrder,
        Object.hashAll(entries),
        Object.hashAll(selectedIds),
        error,
        lastUpdatedAt,
      );

  @override
  String toString() {
    return 'BrowserState(status: $status, currentFolderId: $currentFolderId, '
        'query: "$query", sortOrder: $sortOrder, entries: ${entries.length}, '
        'selectedIds: ${selectedIds.length}, error: $error)';
  }
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _setEquals<T>(Set<T> a, Set<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (final T item in a) {
    if (!b.contains(item)) return false;
  }
  return true;
}
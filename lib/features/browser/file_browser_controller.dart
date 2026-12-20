import 'dart:async';

import 'browser_state.dart';

/// Request payload passed to [BrowserDataSource.listEntries].
class BrowserListRequest {
  const BrowserListRequest({
    this.folderId,
    this.query = '',
    this.sortOrder = const BrowserSortOrder(),
  });

  final String? folderId;
  final String query;
  final BrowserSortOrder sortOrder;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is BrowserListRequest &&
            other.folderId == folderId &&
            other.query == query &&
            other.sortOrder == sortOrder);
  }

  @override
  int get hashCode => Object.hash(folderId, query, sortOrder);
}

/// Result payload returned by [BrowserDataSource.listEntries].
class BrowserListResult {
  const BrowserListResult({
    required this.entries,
    this.breadcrumbs,
    this.fetchedAt,
  });

  final List<BrowserEntry> entries;

  /// Optional authoritative breadcrumb trail returned by the backend.
  /// When `null`, the controller retains its locally maintained breadcrumbs.
  final List<BrowserBreadcrumb>? breadcrumbs;

  final DateTime? fetchedAt;
}

/// Typed exception thrown by [BrowserDataSource] implementations.
///
/// Integration point:
/// - Map HTTP 401/403 from `https://foggo-api.foggo-ai.workers.dev` (e.g.
///   unconfigured OIDC JWT) to [BrowserErrorKind.unauthorized].
/// - Map HTTP 503 (e.g. R2 storage not yet activated) to
///   [BrowserErrorKind.serviceUnavailable].
/// - Map HTTP 404 to [BrowserErrorKind.notFound].
class BrowserDataSourceException implements Exception {
  const BrowserDataSourceException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.recoverable = true,
  });

  final BrowserErrorKind kind;
  final String message;
  final int? statusCode;
  final bool recoverable;

  BrowserError toBrowserError() {
    return BrowserError(
      kind: kind,
      message: message,
      statusCode: statusCode,
      recoverable: recoverable,
    );
  }

  @override
  String toString() {
    return 'BrowserDataSourceException(kind: $kind, statusCode: $statusCode, '
        'message: $message)';
  }
}

/// Minimal data-source contract for the File Browser.
///
/// Integration point:
/// Implement this interface in the API/repository layer once the FOGGO
/// Workers API client and OIDC authentication PRs are merged.
abstract interface class BrowserDataSource {
  Future<BrowserListResult> listEntries(BrowserListRequest request);
}

/// Listener signature for framework-agnostic state observation.
typedef BrowserStateListener = void Function(BrowserState state);

/// Framework-agnostic controller managing folder navigation, search query,
/// sorting, selection, loading, error, and empty states.
///
/// Integration points:
/// - Flutter UI can subscribe via [stream] (`StreamBuilder`) or wrap
///   [addListener]/[removeListener] in a `ChangeNotifier` or `ValueNotifier`
///   adapter without coupling this controller to Flutter widgets.
/// - Safe against out-of-order async responses via monotonic request tokens.
class FileBrowserController {
  FileBrowserController({
    required BrowserDataSource dataSource,
    BrowserState? initialState,
  })  : _dataSource = dataSource,
        _state = initialState ?? BrowserState();

  final BrowserDataSource _dataSource;
  final StreamController<BrowserState> _stateController =
      StreamController<BrowserState>.broadcast();
  final List<BrowserStateListener> _listeners = <BrowserStateListener>[];

  BrowserState _state;
  int _requestToken = 0;
  bool _disposed = false;

  /// Current immutable browser state snapshot.
  BrowserState get state => _state;

  /// Broadcast stream of state updates.
  Stream<BrowserState> get stream => _stateController.stream;

  /// Registers a synchronous state listener.
  void addListener(BrowserStateListener listener) {
    _assertNotDisposed();
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  /// Removes a previously registered state listener.
  void removeListener(BrowserStateListener listener) {
    _listeners.remove(listener);
  }

  /// Loads entries for the current folder, query, and sort order.
  ///
  /// Set [refresh] to `true` to keep existing entries visible while fetching
  /// updated data (`BrowserLoadStatus.refreshing`).
  Future<void> load({bool refresh = false}) async {
    _assertNotDisposed();
    final int token = ++_requestToken;
    final BrowserLoadStatus nextStatus =
        refresh && _state.entries.isNotEmpty
            ? BrowserLoadStatus.refreshing
            : BrowserLoadStatus.loading;

    _emit(
      _state.copyWith(
        status: nextStatus,
        error: null,
      ),
    );

    final BrowserListRequest request = BrowserListRequest(
      folderId: _state.currentFolderId,
      query: _state.query,
      sortOrder: _state.sortOrder,
    );

    try {
      final BrowserListResult result = await _dataSource.listEntries(request);
      if (_disposed || token != _requestToken) {
        return;
      }

      final Set<String> validIds =
          result.entries.map((BrowserEntry e) => e.id).toSet();
      final Set<String> retainedSelection =
          _state.selectedIds.where(validIds.contains).toSet();

      _emit(
        _state.copyWith(
          status: BrowserLoadStatus.ready,
          entries: result.entries,
          breadcrumbs: result.breadcrumbs ?? _state.breadcrumbs,
          selectedIds: retainedSelection,
          error: null,
          lastUpdatedAt: result.fetchedAt ?? DateTime.now().toUtc(),
        ),
      );
    } on BrowserDataSourceException catch (e) {
      if (_disposed || token != _requestToken) {
        return;
      }
      _emit(
        _state.copyWith(
          status: BrowserLoadStatus.error,
          error: e.toBrowserError(),
        ),
      );
    } catch (e) {
      if (_disposed || token != _requestToken) {
        return;
      }
      _emit(
        _state.copyWith(
          status: BrowserLoadStatus.error,
          error: BrowserError(
            kind: BrowserErrorKind.unknown,
            message: 'Unable to load files: $e',
          ),
        ),
      );
    }
  }

  /// Navigates into [folderId] (or root when `null`) and loads its entries.
  Future<void> openFolder(String? folderId, {String? folderName}) async {
    _assertNotDisposed();
    final List<BrowserBreadcrumb> nextBreadcrumbs = _buildBreadcrumbsForFolder(
      folderId: folderId,
      folderName: folderName,
    );

    _emit(
      _state.copyWith(
        currentFolderId: folderId,
        breadcrumbs: nextBreadcrumbs,
        selectedIds: const <String>{},
        error: null,
      ),
    );

    await load();
  }

  /// Navigates to a folder already present in [BrowserState.breadcrumbs].
  Future<void> navigateToBreadcrumb(String? folderId) async {
    _assertNotDisposed();
    final int index = _state.breadcrumbs.indexWhere(
      (BrowserBreadcrumb crumb) => crumb.id == folderId,
    );

    final List<BrowserBreadcrumb> nextBreadcrumbs = index >= 0
        ? _state.breadcrumbs.sublist(0, index + 1)
        : <BrowserBreadcrumb>[
            const BrowserBreadcrumb(id: null, label: 'My Drive'),
            if (folderId != null)
              BrowserBreadcrumb(id: folderId, label: folderId),
          ];

    _emit(
      _state.copyWith(
        currentFolderId: folderId,
        breadcrumbs: nextBreadcrumbs,
        selectedIds: const <String>{},
        error: null,
      ),
    );

    await load();
  }

  /// Navigates up one level in the breadcrumb trail, if not already at root.
  Future<void> navigateUp() async {
    _assertNotDisposed();
    if (_state.breadcrumbs.length <= 1) {
      return;
    }
    final BrowserBreadcrumb parent =
        _state.breadcrumbs[_state.breadcrumbs.length - 2];
    await navigateToBreadcrumb(parent.id);
  }

  /// Updates the search query.
  ///
  /// When [reload] is `true`, triggers a data-source fetch; when `false`,
  /// client-side filtering via [BrowserState.visibleEntries] updates
  /// immediately without a network round-trip.
  Future<void> setQuery(String query, {bool reload = true}) async {
    _assertNotDisposed();
    if (_state.query == query) {
      return;
    }

    _emit(
      _state.copyWith(
        query: query,
        selectedIds: const <String>{},
      ),
    );

    if (reload) {
      await load(refresh: _state.entries.isNotEmpty);
    }
  }

  /// Clears the active search query.
  Future<void> clearQuery({bool reload = true}) async {
    await setQuery('', reload: reload);
  }

  /// Updates the active sort order.
  ///
  /// Defaults to client-side re-sorting ([reload] = `false`) since
  /// [BrowserState.visibleEntries] applies [BrowserSortOrder] deterministically.
  Future<void> setSortOrder(
    BrowserSortOrder sortOrder, {
    bool reload = false,
  }) async {
    _assertNotDisposed();
    if (_state.sortOrder == sortOrder) {
      return;
    }

    _emit(_state.copyWith(sortOrder: sortOrder));

    if (reload) {
      await load(refresh: _state.entries.isNotEmpty);
    }
  }

  /// Selects [field] for sorting, flipping direction if already active.
  Future<void> toggleSortField(
    BrowserSortField field, {
    bool reload = false,
  }) async {
    final BrowserSortOrder nextOrder = _state.sortOrder.field == field
        ? _state.sortOrder.toggledDirection()
        : _state.sortOrder.copyWith(
            field: field,
            direction: BrowserSortDirection.ascending,
          );
    await setSortOrder(nextOrder, reload: reload);
  }

  /// Toggles selection membership for [entryId].
  void toggleSelection(String entryId) {
    _assertNotDisposed();
    final Set<String> next = Set<String>.of(_state.selectedIds);
    if (!next.add(entryId)) {
      next.remove(entryId);
    }
    _emit(_state.copyWith(selectedIds: next));
  }

  /// Replaces the current selection with a single [entryId].
  void selectOnly(String entryId) {
    _assertNotDisposed();
    _emit(_state.copyWith(selectedIds: <String>{entryId}));
  }

  /// Selects all currently visible entries.
  void selectAllVisible() {
    _assertNotDisposed();
    final Set<String> allVisibleIds =
        _state.visibleEntries.map((BrowserEntry e) => e.id).toSet();
    _emit(_state.copyWith(selectedIds: allVisibleIds));
  }

  /// Clears all selected entries.
  void clearSelection() {
    _assertNotDisposed();
    if (_state.selectedIds.isEmpty) {
      return;
    }
    _emit(_state.copyWith(selectedIds: const <String>{}));
  }

  /// Retries the most recent load operation after an error.
  Future<void> retry() async {
    await load(refresh: _state.entries.isNotEmpty);
  }

  /// Releases resources and stops emitting state updates.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _listeners.clear();
    _stateController.close();
  }

  List<BrowserBreadcrumb> _buildBreadcrumbsForFolder({
    required String? folderId,
    String? folderName,
  }) {
    if (folderId == null) {
      return const <BrowserBreadcrumb>[
        BrowserBreadcrumb(id: null, label: 'My Drive'),
      ];
    }

    final int existingIndex = _state.breadcrumbs.indexWhere(
      (BrowserBreadcrumb crumb) => crumb.id == folderId,
    );
    if (existingIndex >= 0) {
      return _state.breadcrumbs.sublist(0, existingIndex + 1);
    }

    String label = folderName ?? folderId;
    if (folderName == null) {
      for (final BrowserEntry entry in _state.entries) {
        if (entry.id == folderId) {
          label = entry.name;
          break;
        }
      }
    }

    return <BrowserBreadcrumb>[
      ..._state.breadcrumbs,
      BrowserBreadcrumb(id: folderId, label: label),
    ];
  }

  void _emit(BrowserState nextState) {
    if (_disposed || nextState == _state) {
      return;
    }
    _state = nextState;
    if (!_stateController.isClosed) {
      _stateController.add(nextState);
    }
    for (final BrowserStateListener listener
        in List<BrowserStateListener>.of(_listeners)) {
      listener(nextState);
    }
  }

  void _assertNotDisposed() {
    if (_disposed) {
      throw StateError('FileBrowserController has already been disposed.');
    }
  }
}
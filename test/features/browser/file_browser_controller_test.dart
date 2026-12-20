import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:foggo/features/browser/browser_state.dart';
import 'package:foggo/features/browser/file_browser_controller.dart';

typedef _ListEntriesHandler = Future<BrowserListResult> Function(
  BrowserListRequest request,
);

class FakeBrowserDataSource implements BrowserDataSource {
  FakeBrowserDataSource({
    _ListEntriesHandler? handler,
  }) : _handler = handler;

  _ListEntriesHandler? _handler;
  final List<BrowserListRequest> requests = <BrowserListRequest>[];

  set handler(_ListEntriesHandler? value) {
    _handler = value;
  }

  @override
  Future<BrowserListResult> listEntries(BrowserListRequest request) {
    requests.add(request);
    final _ListEntriesHandler? currentHandler = _handler;
    if (currentHandler != null) {
      return currentHandler(request);
    }
    return Future<BrowserListResult>.value(
      const BrowserListResult(entries: <BrowserEntry>[]),
    );
  }
}

void main() {
  final DateTime t1 = DateTime.utc(2026, 1, 10, 12, 0);
  final DateTime t2 = DateTime.utc(2026, 2, 15, 12, 0);
  final DateTime t3 = DateTime.utc(2026, 3, 20, 12, 0);

  final BrowserEntry folderBeta = BrowserEntry(
    id: 'f-beta',
    name: 'Beta',
    kind: BrowserItemKind.folder,
    modifiedAt: t2,
    path: '/Beta',
  );

  final BrowserEntry folderAlpha = BrowserEntry(
    id: 'f-alpha',
    name: 'alpha',
    kind: BrowserItemKind.folder,
    modifiedAt: t1,
    path: '/alpha',
  );

  final BrowserEntry fileZebra = BrowserEntry(
    id: 'doc-z',
    name: 'zebra.txt',
    kind: BrowserItemKind.file,
    sizeBytes: 100,
    modifiedAt: t3,
    mimeType: 'text/plain',
    path: '/docs/zebra.txt',
  );

  final BrowserEntry fileApple = BrowserEntry(
    id: 'doc-a',
    name: 'Apple.pdf',
    kind: BrowserItemKind.file,
    sizeBytes: 500,
    modifiedAt: t1,
    mimeType: 'application/pdf',
    path: '/archive/Apple.pdf',
  );

  final List<BrowserEntry> sampleEntries = <BrowserEntry>[
    fileZebra,
    folderBeta,
    fileApple,
    folderAlpha,
  ];

  group('BrowserState sorting, filtering, and empty states', () {
    test('sorts folders first by name ascending case-insensitively by default', () {
      final BrowserState state = BrowserState(
        status: BrowserLoadStatus.ready,
        entries: sampleEntries,
      );

      expect(
        state.visibleEntries.map((BrowserEntry e) => e.id).toList(),
        <String>['f-alpha', 'f-beta', 'doc-a', 'doc-z'],
      );
    });

    test('sorts by sizeBytes descending with foldersFirst disabled', () {
      final BrowserState state = BrowserState(
        status: BrowserLoadStatus.ready,
        entries: sampleEntries,
        sortOrder: const BrowserSortOrder(
          field: BrowserSortField.sizeBytes,
          direction: BrowserSortDirection.descending,
          foldersFirst: false,
        ),
      );

      expect(
        state.visibleEntries.map((BrowserEntry e) => e.id).toList(),
        <String>['doc-a', 'doc-z', 'f-beta', 'f-alpha'],
      );
    });

    test('sorts by modifiedAt ascending and kind descending', () {
      final BrowserState byModified = BrowserState(
        status: BrowserLoadStatus.ready,
        entries: sampleEntries,
        sortOrder: const BrowserSortOrder(
          field: BrowserSortField.modifiedAt,
          direction: BrowserSortDirection.ascending,
          foldersFirst: false,
        ),
      );

      expect(
        byModified.visibleEntries.map((BrowserEntry e) => e.id).toList(),
        <String>['f-alpha', 'doc-a', 'f-beta', 'doc-z'],
      );

      final BrowserState byKindDesc = byModified.copyWith(
        sortOrder: const BrowserSortOrder(
          field: BrowserSortField.kind,
          direction: BrowserSortDirection.descending,
          foldersFirst: false,
        ),
      );

      expect(
        byKindDesc.visibleEntries.map((BrowserEntry e) => e.id).toList(),
        <String>['doc-z', 'doc-a', 'f-beta', 'f-alpha'],
      );
    });

    test('filters visibleEntries by name and path case-insensitively', () {
      final BrowserState byName = BrowserState(
        status: BrowserLoadStatus.ready,
        entries: sampleEntries,
        query: '  APPLE ',
      );
      expect(
        byName.visibleEntries.map((BrowserEntry e) => e.id).toList(),
        <String>['doc-a'],
      );

      final BrowserState byPath = byName.copyWith(query: '/docs/');
      expect(
        byPath.visibleEntries.map((BrowserEntry e) => e.id).toList(),
        <String>['doc-z'],
      );
    });

    test('distinguishes isEmptyFolder and isEmptySearch', () {
      final BrowserState emptyFolder = BrowserState(
        status: BrowserLoadStatus.ready,
        entries: const <BrowserEntry>[],
      );
      expect(emptyFolder.isEmpty, isTrue);
      expect(emptyFolder.isEmptyFolder, isTrue);
      expect(emptyFolder.isEmptySearch, isFalse);

      final BrowserState emptySearch = BrowserState(
        status: BrowserLoadStatus.ready,
        entries: sampleEntries,
        query: 'no-match',
      );
      expect(emptySearch.isEmpty, isTrue);
      expect(emptySearch.isEmptyFolder, isFalse);
      expect(emptySearch.isEmptySearch, isTrue);
    });
  });

  group('FileBrowserController sort order', () {
    test('setSortOrder updates client-side without reloading by default', () async {
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) async => BrowserListResult(entries: sampleEntries),
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(dataSource.requests, hasLength(1));

      await controller.setSortOrder(
        const BrowserSortOrder(
          field: BrowserSortField.name,
          direction: BrowserSortDirection.descending,
        ),
      );

      expect(dataSource.requests, hasLength(1));
      expect(
        controller.state.visibleEntries.map((BrowserEntry e) => e.id).toList(),
        <String>['f-beta', 'f-alpha', 'doc-z', 'doc-a'],
      );
    });

    test('setSortOrder with reload true triggers refreshing fetch', () async {
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) async => BrowserListResult(entries: sampleEntries),
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.load();
      final List<BrowserLoadStatus> statuses = <BrowserLoadStatus>[];
      controller.addListener((BrowserState s) => statuses.add(s.status));

      const BrowserSortOrder nextOrder = BrowserSortOrder(
        field: BrowserSortField.sizeBytes,
        direction: BrowserSortDirection.descending,
      );
      await controller.setSortOrder(nextOrder, reload: true);

      expect(dataSource.requests, hasLength(2));
      expect(dataSource.requests.last.sortOrder, nextOrder);
      expect(statuses, contains(BrowserLoadStatus.refreshing));
      expect(controller.state.isReady, isTrue);
    });

    test('toggleSortField flips direction on same field and resets to ascending on new field', () async {
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource();
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      expect(controller.state.sortOrder.field, BrowserSortField.name);
      expect(controller.state.sortOrder.direction, BrowserSortDirection.ascending);

      await controller.toggleSortField(BrowserSortField.name);
      expect(controller.state.sortOrder.field, BrowserSortField.name);
      expect(controller.state.sortOrder.direction, BrowserSortDirection.descending);

      await controller.toggleSortField(BrowserSortField.modifiedAt);
      expect(controller.state.sortOrder.field, BrowserSortField.modifiedAt);
      expect(controller.state.sortOrder.direction, BrowserSortDirection.ascending);
    });
  });

  group('FileBrowserController selection', () {
    test('supports toggleSelection, selectOnly, selectAllVisible, and clearSelection', () async {
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) async => BrowserListResult(entries: sampleEntries),
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.load();

      controller.toggleSelection('doc-a');
      controller.toggleSelection('f-alpha');
      expect(controller.state.selectedIds, <String>{'doc-a', 'f-alpha'});
      expect(controller.state.hasSelection, isTrue);
      expect(controller.state.selectedCount, 2);

      controller.toggleSelection('doc-a');
      expect(controller.state.selectedIds, <String>{'f-alpha'});

      controller.selectOnly('doc-z');
      expect(controller.state.selectedIds, <String>{'doc-z'});

      await controller.setQuery('alpha', reload: false);
      expect(controller.state.selectedIds, isEmpty);

      controller.selectAllVisible();
      expect(controller.state.selectedIds, <String>{'f-alpha'});

      controller.clearSelection();
      expect(controller.state.selectedIds, isEmpty);
      expect(controller.state.hasSelection, isFalse);
    });

    test('load retains only selection IDs that still exist in the result', () async {
      int callCount = 0;
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) async {
          callCount++;
          if (callCount == 1) {
            return BrowserListResult(entries: <BrowserEntry>[fileApple, fileZebra]);
          }
          return BrowserListResult(entries: <BrowserEntry>[fileZebra]);
        },
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.load();
      controller.selectAllVisible();
      expect(controller.state.selectedIds, <String>{'doc-a', 'doc-z'});

      await controller.load(refresh: true);
      expect(controller.state.selectedIds, <String>{'doc-z'});
    });
  });

  group('FileBrowserController query', () {
    test('setQuery reloads by default and clearQuery resets query', () async {
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) async => BrowserListResult(entries: sampleEntries),
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.load();
      await controller.setQuery('zebra');

      expect(controller.state.query, 'zebra');
      expect(controller.state.hasActiveQuery, isTrue);
      expect(dataSource.requests, hasLength(2));
      expect(dataSource.requests.last.query, 'zebra');

      await controller.setQuery('zebra');
      expect(dataSource.requests, hasLength(2));

      await controller.clearQuery();
      expect(controller.state.query, '');
      expect(controller.state.hasActiveQuery, isFalse);
      expect(dataSource.requests, hasLength(3));
      expect(dataSource.requests.last.query, '');
    });

    test('setQuery with reload false filters immediately without data-source call', () async {
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) async => BrowserListResult(entries: sampleEntries),
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(dataSource.requests, hasLength(1));

      await controller.setQuery('beta', reload: false);
      expect(dataSource.requests, hasLength(1));
      expect(
        controller.state.visibleEntries.map((BrowserEntry e) => e.id).toList(),
        <String>['f-beta'],
      );
    });
  });

  group('FileBrowserController folder navigation', () {
    test('openFolder, navigateUp, and navigateToBreadcrumb manage breadcrumbs and folderId', () async {
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (BrowserListRequest req) async {
          if (req.folderId == null) {
            return BrowserListResult(entries: <BrowserEntry>[folderAlpha, fileApple]);
          }
          if (req.folderId == 'f-alpha') {
            return BrowserListResult(entries: <BrowserEntry>[folderBeta]);
          }
          return const BrowserListResult(entries: <BrowserEntry>[]);
        },
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.load();
      controller.selectOnly('doc-a');

      await controller.openFolder('f-alpha');
      expect(controller.state.currentFolderId, 'f-alpha');
      expect(controller.state.selectedIds, isEmpty);
      expect(
        controller.state.breadcrumbs,
        const <BrowserBreadcrumb>[
          BrowserBreadcrumb(id: null, label: 'My Drive'),
          BrowserBreadcrumb(id: 'f-alpha', label: 'alpha'),
        ],
      );

      await controller.openFolder('f-beta', folderName: 'Beta Custom');
      expect(controller.state.currentFolderId, 'f-beta');
      expect(
        controller.state.breadcrumbs,
        const <BrowserBreadcrumb>[
          BrowserBreadcrumb(id: null, label: 'My Drive'),
          BrowserBreadcrumb(id: 'f-alpha', label: 'alpha'),
          BrowserBreadcrumb(id: 'f-beta', label: 'Beta Custom'),
        ],
      );

      await controller.navigateUp();
      expect(controller.state.currentFolderId, 'f-alpha');
      expect(controller.state.breadcrumbs, hasLength(2));

      await controller.navigateToBreadcrumb(null);
      expect(controller.state.currentFolderId, isNull);
      expect(
        controller.state.breadcrumbs,
        const <BrowserBreadcrumb>[
          BrowserBreadcrumb(id: null, label: 'My Drive'),
        ],
      );

      final int requestsAtRoot = dataSource.requests.length;
      await controller.navigateUp();
      expect(dataSource.requests.length, requestsAtRoot);
    });

    test('uses authoritative breadcrumbs from BrowserListResult when provided', () async {
      const List<BrowserBreadcrumb> serverCrumbs = <BrowserBreadcrumb>[
        BrowserBreadcrumb(id: null, label: 'My Drive'),
        BrowserBreadcrumb(id: 'parent-1', label: 'Projects'),
        BrowserBreadcrumb(id: 'child-2', label: 'Specs'),
      ];
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) async => const BrowserListResult(
          entries: <BrowserEntry>[],
          breadcrumbs: serverCrumbs,
        ),
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.openFolder('child-2');
      expect(controller.state.breadcrumbs, serverCrumbs);
    });
  });

  group('FileBrowserController stale async responses', () {
    test('ignores out-of-order earlier success and error responses', () async {
      final Completer<BrowserListResult> firstRequest =
          Completer<BrowserListResult>();
      final Completer<BrowserListResult> secondRequest =
          Completer<BrowserListResult>();
      int callCount = 0;

      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) {
          callCount++;
          return callCount == 1 ? firstRequest.future : secondRequest.future;
        },
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      final Future<void> f1 = controller.openFolder('f-alpha', folderName: 'Alpha');
      final Future<void> f2 = controller.openFolder('f-beta', folderName: 'Beta');

      secondRequest.complete(
        BrowserListResult(
          entries: <BrowserEntry>[fileZebra],
          fetchedAt: t3,
        ),
      );
      await f2;

      expect(controller.state.isReady, isTrue);
      expect(controller.state.currentFolderId, 'f-beta');
      expect(controller.state.entries, <BrowserEntry>[fileZebra]);
      expect(controller.state.lastUpdatedAt, t3);

      firstRequest.complete(
        BrowserListResult(
          entries: <BrowserEntry>[fileApple],
          fetchedAt: t1,
        ),
      );
      await f1;

      expect(controller.state.isReady, isTrue);
      expect(controller.state.currentFolderId, 'f-beta');
      expect(controller.state.entries, <BrowserEntry>[fileZebra]);
      expect(controller.state.lastUpdatedAt, t3);
    });

    test('ignores stale error from superseded request', () async {
      final Completer<BrowserListResult> firstRequest =
          Completer<BrowserListResult>();
      final Completer<BrowserListResult> secondRequest =
          Completer<BrowserListResult>();
      int callCount = 0;

      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) {
          callCount++;
          return callCount == 1 ? firstRequest.future : secondRequest.future;
        },
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      final Future<void> f1 = controller.load();
      final Future<void> f2 = controller.load();

      secondRequest.complete(BrowserListResult(entries: <BrowserEntry>[fileApple]));
      await f2;

      firstRequest.completeError(
        const BrowserDataSourceException(
          kind: BrowserErrorKind.serviceUnavailable,
          message: 'R2 inactive',
          statusCode: 503,
        ),
      );
      await f1;

      expect(controller.state.isReady, isTrue);
      expect(controller.state.hasError, isFalse);
      expect(controller.state.entries, <BrowserEntry>[fileApple]);
    });
  });

  group('FileBrowserController errors and retry', () {
    test('maps BrowserDataSourceException to structured BrowserError and recovers on retry', () async {
      bool shouldFail = true;
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) async {
          if (shouldFail) {
            throw const BrowserDataSourceException(
              kind: BrowserErrorKind.unauthorized,
              message: 'OIDC JWT missing',
              statusCode: 401,
              recoverable: true,
            );
          }
          return BrowserListResult(entries: <BrowserEntry>[fileApple]);
        },
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(controller.state.hasError, isTrue);
      expect(controller.state.status, BrowserLoadStatus.error);
      expect(
        controller.state.error,
        const BrowserError(
          kind: BrowserErrorKind.unauthorized,
          message: 'OIDC JWT missing',
          statusCode: 401,
          recoverable: true,
        ),
      );

      shouldFail = false;
      await controller.retry();
      expect(controller.state.isReady, isTrue);
      expect(controller.state.hasError, isFalse);
      expect(controller.state.error, isNull);
      expect(controller.state.entries, <BrowserEntry>[fileApple]);
    });

    test('maps unexpected exceptions to BrowserErrorKind.unknown', () async {
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) async => throw FormatException('bad payload'),
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(controller.state.hasError, isTrue);
      expect(controller.state.error?.kind, BrowserErrorKind.unknown);
      expect(controller.state.error?.message, contains('bad payload'));
    });
  });

  group('FileBrowserController disposal', () {
    test('closes stream, ignores in-flight completion, and throws StateError on subsequent calls', () async {
      final Completer<BrowserListResult> pending = Completer<BrowserListResult>();
      final FakeBrowserDataSource dataSource = FakeBrowserDataSource(
        handler: (_) => pending.future,
      );
      final FileBrowserController controller = FileBrowserController(
        dataSource: dataSource,
      );

      final List<BrowserState> listenerStates = <BrowserState>[];
      void listener(BrowserState state) => listenerStates.add(state);
      controller.addListener(listener);

      bool streamClosed = false;
      final StreamSubscription<BrowserState> sub = controller.stream.listen(
        (_) {},
        onDone: () => streamClosed = true,
      );
      addTearDown(sub.cancel);

      final Future<void> loadFuture = controller.load();
      expect(controller.state.isLoading, isTrue);
      final int countBeforeDispose = listenerStates.length;

      controller.dispose();
      controller.dispose();

      pending.complete(BrowserListResult(entries: sampleEntries));
      await loadFuture;
      await Future<void>.delayed(Duration.zero);

      expect(streamClosed, isTrue);
      expect(listenerStates.length, countBeforeDispose);
      expect(controller.state.isLoading, isTrue);

      expect(() => controller.addListener(listener), throwsStateError);
      expect(() => controller.toggleSelection('doc-a'), throwsStateError);
      expect(() => controller.selectOnly('doc-a'), throwsStateError);
      expect(() => controller.selectAllVisible(), throwsStateError);
      expect(() => controller.clearSelection(), throwsStateError);

      await expectLater(controller.load(), throwsStateError);
      await expectLater(controller.openFolder('f-alpha'), throwsStateError);
      await expectLater(controller.navigateToBreadcrumb(null), throwsStateError);
      await expectLater(controller.navigateUp(), throwsStateError);
      await expectLater(controller.setQuery('x'), throwsStateError);
      await expectLater(controller.clearQuery(), throwsStateError);
      await expectLater(
        controller.setSortOrder(const BrowserSortOrder()),
        throwsStateError,
      );
      await expectLater(
        controller.toggleSortField(BrowserSortField.name),
        throwsStateError,
      );
      await expectLater(controller.retry(), throwsStateError);
    });
  });
}
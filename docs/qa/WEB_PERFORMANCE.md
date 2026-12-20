'# FOGGO Flutter Web — QA & Web Performance Checklist

Last updated: 2026-12-20 (UTC)
Target app: FOGGO Flutter Web Cloud Drive
Backend endpoint: `https://foggo-api.foggo-ai.workers.dev`

> **Status note:** No website is deployed yet, and no tests, builds, or deployments have been executed as part of creating this checklist. Protected backend endpoints currently require an unconfigured OIDC JWT, and R2 storage is not activated (upload/download endpoints may return HTTP `503`).

---

## 1. Bundle Size & Web Compilation

- [ ] **Web-only APIs:** Confirm zero imports of `dart:io` across `lib/` and `test/`. Use `package:http` / `dart:js_interop` / `package:web` where browser APIs are required.
- [ ] **Tree-shake icons:** Keep `--tree-shake-icons` enabled on release builds (default in `flutter build web --release`) and avoid dynamically constructing `IconData`.
- [ ] **Renderer strategy:** Evaluate Flutter Web renderer (`--wasm` / Skwasm with CanvasKit fallback) and track initial JS/Wasm payload sizes in CI artifacts.
- [ ] **Font subsetting:** Ship only required font weights and families; avoid bundling unused custom font files in `pubspec.yaml`.
- [ ] **Source maps:** Keep production source maps out of public CDN bundles unless uploaded privately to an error tracker.
- [ ] **Target budgets (initial load, Brotli-compressed):**
  - Application JS/Wasm bundle (`main.dart.js` / `main.dart.wasm`): track baseline and fail CI on unexpected >10% regressions.
  - Time to First Meaningful Paint (cold cache on throttled 4G): < 3.0s once deployed.

---

## 2. Lazy Loading & Virtualization

- [ ] **Deferred routes & heavy features:** Use Dart `deferred as` imports for non-critical views (e.g., file previewers, settings, diagnostics) so the initial drive shell loads quickly.
- [ ] **Virtualized file lists:** Render directory listings exclusively with `ListView.builder`, `GridView.builder`, or `SliverList` / `SliverGrid` — never `Column` inside `SingleChildScrollView` for unbounded drive items.
- [ ] **Stable keys & itemExtent:** Provide `ValueKey(item.id)` and `itemExtent` / `prototypeItem` where row heights are uniform to avoid unnecessary layout passes.
- [ ] **Cursor pagination:** Load drive listings incrementally as the user scrolls rather than fetching entire directory trees into memory.

---

## 3. Images & Media

- [ ] **Bounded decode dimensions:** Always pass `cacheWidth` / `cacheHeight` on `Image.network` or `ResizeImage` for thumbnails so full-resolution images are not decoded into GPU memory.
- [ ] **Honest placeholder & error states:** Show lightweight vector/shimmer placeholders while loading and explicit fallback UI when R2 is inactive (`503`) or preview generation is unavailable.
- [ ] **Avoid inline base64 blobs:** Do not embed large base64 images in Dart code or JSON metadata responses.
- [ ] **Explicit image cache limits:** Configure `PaintingBinding.instance.imageCache.maximumSize` and `maximumSizeBytes` for web sessions with large media folders.

---

## 4. Semantics & Accessibility Performance

- [ ] **Semantics tree discipline:** Flutter Web builds a shadow DOM semantics tree when assistive technology is active. Avoid deeply nested, redundant `Semantics` widgets inside large scrollable lists.
- [ ] **Merge & exclude decorative nodes:** Use `MergeSemantics` for composite file rows (icon + filename + metadata) and `ExcludeSemantics` for purely decorative dividers/icons to keep DOM node count low.
- [ ] **Keyboard navigation:** Ensure every interactive control (breadcrumbs, sort headers, row actions, modals) is reachable via `Tab` / `Shift+Tab` with visible focus indicators and predictable `FocusTraversalGroup` order.
- [ ] **Honest ARIA & status announcements:** Announce degraded states (unconfigured OIDC JWT, `503` R2 unavailable) using `Semantics(liveRegion: true)` without spamming screen readers on every rebuild.
- [ ] **Responsive layout & zoom:** Verify usability from 320px mobile web viewports to desktop ultrawide screens, and at 200% browser zoom without clipped text or horizontal overflow.

---

## 5. Memory Management

- [ ] **Dispose all resources:** Verify every `TextEditingController`, `ScrollController`, `FocusNode`, `AnimationController`, `StreamSubscription`, and `Timer` is disposed in `State.dispose()` or controller teardown.
- [ ] **Bounded in-memory caches:** Cap metadata and thumbnail caches with an LRU eviction policy (see `BoundedLruCache` unit test pattern in `test/foggo_feature_state_test.dart`) so long-lived browser tabs do not leak memory.
- [ ] **Revoke object URLs:** If using browser `Blob` / `URL.createObjectURL` for future downloads once R2 is activated, always call `URL.revokeObjectURL` immediately after handoff.
- [ ] **Heap snapshot check:** Before release, record Chrome DevTools Memory heap snapshots before and after navigating 20+ folders to confirm retained object counts plateau.

---

## 6. Network & Backend Honesty

- [ ] **Single configured origin:** Point API clients to `https://foggo-api.foggo-ai.workers.dev` via compile-time configuration (`--dart-define`), never hardcoding secrets or fake credentials.
- [ ] **Graceful 401/403 & 503 handling:**
  - Treat `401`/`403` as unauthenticated / unconfigured OIDC JWT — do not retry in a tight loop.
  - Treat `503` on upload/download as R2 storage unavailable — surface an honest, non-destructive banner and allow manual retry with backoff.
- [ ] **Request deduplication & cancellation:** Debounce search inputs (e.g., 250–300ms) and cancel or ignore stale in-flight responses when the user changes directories.
- [ ] **Compression & caching:** Verify Brotli/Gzip encoding on static web assets and appropriate `Cache-Control` headers once hosting is configured.

---

## 7. Local & CI Verification Commands

Run these commands locally or in CI (not yet executed in this environment):

1. Static analysis:
   `flutter analyze`
2. Pure Dart unit tests:
   `flutter test test/foggo_feature_state_test.dart`
3. Release web build check:
   `flutter build web --release`
4. Bundle & runtime profiling (once deployed or served locally via `flutter run -d chrome --profile`):
   - Chrome DevTools Performance tab (frame timing, scripting vs. rendering)
   - Chrome DevTools Network tab (payload sizes, compression, 401/503 handling)
   - Chrome DevTools Lighthouse (Performance, Accessibility, Best Practices)
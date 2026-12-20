
# FOGGO Flutter Web — Release Checklist

- **Project:** FOGGO Flutter Web Cloud-Drive App
- **Backend API:** `https://foggo-api.foggo-ai.workers.dev`
- **Target Hosting:** Cloudflare Pages (Flutter Web SPA) + Cloudflare Workers (API)
- **Last Updated:** 2026-12-20 (UTC)
- **Current Status:** Pre-release / Not Deployed (no builds, tests, or deployments have been executed)

---

## 1. Exact Release Blockers (Must Be Resolved Before Production Release)

Do not promote to production until every blocker below is resolved and verified:

1. **Unmerged Specialist PRs:** The `main` branch currently contains only the Flutter foundation. Feature, UI, state, and integration PRs from specialist squads are still under review and not merged.
2. **Unconfigured OIDC JWT Authentication:** Protected endpoints on `https://foggo-api.foggo-ai.workers.dev` require an OIDC JWT, which is not yet configured. End-to-end authenticated flows cannot be validated until OIDC issuer, audience, and client settings are provisioned.
3. **Cloudflare R2 Not Activated:** R2 object storage is not activated for the Worker backend. File upload and download endpoints may return `503 Service Unavailable`.
4. **No Live Website / Cloudflare Pages Project Provisioned:** No Cloudflare Pages site, custom domain, or DNS/HTTPS routing is deployed yet.

---

## 2. Branch, Code & Compatibility Gate

- [ ] All required specialist PRs are reviewed, approved, and merged into `main`.
- [ ] Codebase uses web-compatible Flutter/Dart APIs only (confirm zero `dart:io` imports anywhere in `lib/`).
- [ ] No secrets, API keys, OIDC client secrets, or fake credentials exist in the repository or build output.
- [ ] UI remains honest, accessible, and responsive across desktop and mobile viewports:
  - [ ] Unconfigured auth states clearly inform the user instead of faking sign-in.
  - [ ] `503` responses from R2 upload/download endpoints surface clear, non-destructive user messaging.
  - [ ] Keyboard navigation, focus order, semantic labels, and color contrast meet accessibility standards.

---

## 3. Build & Automated Verification Gate

> Note: No commands below have been executed as part of authoring this checklist.

- [ ] `flutter pub get` completes cleanly with locked dependencies.
- [ ] `flutter analyze` passes with zero errors or unaddressed warnings.
- [ ] `flutter test` passes for all unit and widget tests.
- [ ] `flutter build web --release` succeeds with target `--dart-define` environment values.
- [ ] `build/web/` artifact contains `index.html`, compiled JS/Wasm assets, and static resources with no debug artifacts.

---

## 4. Environment Configuration Gate

- [ ] Cloudflare Pages **Production** and **Preview** environment variables are configured (no secrets placed in public `--dart-define` client variables).
- [ ] `FOGGO_API_BASE_URL` is set to `https://foggo-api.foggo-ai.workers.dev` (or the verified custom API domain once provisioned).
- [ ] OIDC public client parameters (`FOGGO_OIDC_ISSUER`, `FOGGO_OIDC_CLIENT_ID`, redirect URI) are configured once OIDC is provisioned.
- [ ] Cloudflare Worker secrets and bindings (OIDC verification config, R2 bucket binding, `ALLOWED_ORIGINS` CORS allowlist) are configured and verified.

---

## 5. Domain, DNS & HTTPS Gate

- [ ] Custom domain attached to Cloudflare Pages project (and API domain/route if applicable).
- [ ] DNS records are proxied through Cloudflare with valid propagation.
- [ ] SSL/TLS encryption mode is set to **Full (Strict)**.
- [ ] **Always Use HTTPS** and **Automatic HTTPS Rewrites** are enabled.
- [ ] Security headers (`_headers` in `build/web/`) are present: `Content-Security-Policy`, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, and `Strict-Transport-Security`.
- [ ] SPA fallback routing is configured so deep links resolve to `/index.html` with HTTP 200.

---

## 6. Post-Deployment Smoke Test Gate

- [ ] Root URL loads over HTTPS with HTTP 200 and zero uncaught browser console errors.
- [ ] Deep-link route refresh (e.g., `/drive`, `/settings`) renders the Flutter Web app without a 404.
- [ ] Worker API base URL (`https://foggo-api.foggo-ai.workers.dev`) responds to public/health checks and returns expected CORS headers for the Pages origin.
- [ ] Unauthenticated request to a protected API endpoint returns `401 Unauthorized` (confirming JWT enforcement).
- [ ] **Blocked until OIDC is configured:** Sign-in, token refresh, and authenticated API calls succeed end-to-end.
- [ ] **Blocked until R2 is activated:** File upload, metadata listing, and file download succeed without `503` errors.

---

## 7. Observability & Rollback Readiness Gate

- [ ] Cloudflare Pages Web Analytics and deployment logs are enabled and accessible to the release team.
- [ ] Cloudflare Worker logs (`wrangler tail`) and Workers Analytics dashboards (request volume, 4xx/5xx rate, latency) are verified.
- [ ] Last known-good Cloudflare Pages deployment ID is recorded before promotion.
- [ ] Last known-good Cloudflare Worker version/deployment ID is recorded before promotion.
- [ ] Rollback procedure in `docs/release/DEPLOYMENT_RUNBOOK.md` has been reviewed by the on-call engineer.

---

## 8. Release Sign-Off

| Role | Name | Status | Date (UTC) |
| :--- | :--- | :--- | :--- |
| Release Manager | TBD | Pending | — |
| Frontend (Flutter Web) Lead | TBD | Pending | — |
| Backend (Worker API) Lead | TBD | Pending | — |
| Security & QA Reviewer | TBD | Pending | — |

# FOGGO Flutter Web — Deployment Runbook

- **Project:** FOGGO Flutter Web Cloud-Drive App
- **Backend API:** `https://foggo-api.foggo-ai.workers.dev`
- **Target Hosting:** Cloudflare Pages (Frontend) + Cloudflare Workers (API)
- **Last Updated:** 2026-12-20 (UTC)
- **Deployment State:** Not Deployed (no live website exists; no builds, tests, or deployments have been executed)

---

## 1. Architecture & Scope

This runbook covers building, configuring, deploying, verifying, monitoring, and rolling back:

1. **Frontend:** Flutter Web single-page application (SPA) deployed as static assets to **Cloudflare Pages**.
2. **Backend:** Cloudflare Worker API currently addressable at `https://foggo-api.foggo-ai.workers.dev`.

All Flutter/Dart code must use web-compatible APIs only (never `dart:io`).

---

## 2. Exact Blockers & Preconditions

Before executing a production deployment, confirm the status of these known blockers:

1. **Unmerged Specialist PRs:** `main` currently holds only the Flutter foundation. Merge all required specialist PRs before cutting a release branch.
2. **OIDC JWT Not Configured:** Protected Worker API endpoints require an OIDC JWT that is not yet configured. Do not claim authenticated end-to-end functionality until OIDC is provisioned on both the Worker and the frontend.
3. **R2 Not Activated:** Cloudflare R2 is not activated for the Worker backend. Upload and download endpoints may return `503 Service Unavailable`. Ensure the UI handles `503` honestly if deploying a non-production preview prior to R2 activation.
4. **Cloudflare Pages Project Not Created:** No live website is deployed yet. Initial setup requires creating the Cloudflare Pages project, linking the repository or configuring Wrangler CI, and provisioning DNS/HTTPS.

---

## 3. Environment Configuration

### 3.1 Frontend (Flutter Web — Build-Time `--dart-define`)

Never embed secrets or private credentials in Flutter Web builds; all `--dart-define` values are bundled into client-side assets.

| Variable | Example / Target Value | Notes |
| :--- | :--- | :--- |
| `FOGGO_API_BASE_URL` | `https://foggo-api.foggo-ai.workers.dev` | Worker API origin (update if custom API domain is added) |
| `FOGGO_APP_ENV` | `production` or `preview` | Controls environment labeling/diagnostics |
| `FOGGO_OIDC_ISSUER` | *(TBD — blocked on OIDC setup)* | Public OIDC issuer URL |
| `FOGGO_OIDC_CLIENT_ID` | *(TBD — blocked on OIDC setup)* | Public SPA client ID (PKCE, no client secret) |

Configure these in **Cloudflare Pages -> Settings -> Environment variables** separately for **Production** and **Preview**.

### 3.2 Backend (Cloudflare Worker API)

Manage sensitive values via `wrangler secret put <NAME>` (never commit to `wrangler.toml` or Git):

- OIDC verification settings (issuer/JWKS URI, expected audience) — *pending OIDC configuration*.
- `ALLOWED_ORIGINS` — set to the deployed Cloudflare Pages origin(s) for CORS.
- R2 bucket binding in `wrangler.toml` — *pending Cloudflare R2 activation*.

---

## 4. Build Procedure (Flutter Web)

Run from the Flutter project root using a web-enabled Flutter SDK:

1. Verify dependencies and static analysis:
   - `flutter pub get`
   - `flutter analyze`
   - `flutter test`
2. Verify no `dart:io` imports exist in `lib/`.
3. Build the release bundle:
   - `flutter build web --release --dart-define=FOGGO_API_BASE_URL=https://foggo-api.foggo-ai.workers.dev --dart-define=FOGGO_APP_ENV=production`
4. Confirm `build/web/index.html` and compiled assets exist in `build/web/`.

---

## 5. Deployment Procedure

### 5.1 Cloudflare Pages (Frontend)

**Option A — Git-Integrated CI/CD (Recommended):**
1. In Cloudflare Dashboard, create a Pages project linked to the repository.
2. Set production branch to `main`.
3. Configure the build command to run the Flutter Web release build with `--dart-define` flags from Pages environment variables.
4. Set build output directory to `build/web`.
5. Push or merge to `main` to trigger a production deployment; open PRs generate isolated Preview URLs.

**Option B — Direct CLI Deployment (Wrangler):**
1. Authenticate Wrangler with an authorized Cloudflare API token (do not store tokens in the repo).
2. Run:
   - `npx wrangler pages deploy build/web --project-name=foggo-web --branch=main`
3. Record the returned deployment ID and URL.

**SPA Routing:**
- Ensure Cloudflare Pages serves `index.html` for client-side routes (either via default SPA fallback when no `404.html` is present or via a `_redirects` rule in `build/web/`).

### 5.2 Cloudflare Worker API (Backend)

1. From the Worker package directory, verify `wrangler.toml` bindings and secrets.
2. Run:
   - `npx wrangler deploy`
3. Record the deployed Worker version ID for rollback tracking.

---

## 6. Domain, DNS & HTTPS Configuration

1. **Attach Custom Domain:** In Cloudflare Pages -> Custom domains, add the target domain (e.g., `app.<domain>`).
2. **DNS:** Confirm Cloudflare creates/proxies the `CNAME` record pointing to `<project>.pages.dev`.
3. **TLS/HTTPS:**
   - Set Cloudflare SSL/TLS mode to **Full (Strict)**.
   - Enable **Always Use HTTPS** and **Automatic HTTPS Rewrites**.
   - Enable HSTS only after verifying HTTPS works across all subdomains.
4. **Security Headers:** Include a `_headers` file in `build/web/` setting:
   - `X-Content-Type-Options: nosniff`
   - `Referrer-Policy: strict-origin-when-cross-origin`
   - `Content-Security-Policy` allowing `connect-src` to `https://foggo-api.foggo-ai.workers.dev` (and the OIDC issuer once configured).

---

## 7. Post-Deployment Smoke Tests

Execute immediately after deployment (do not mark release complete until applicable checks pass):

1. **Frontend Availability:**
   - `curl -I https://<pages-domain>/` returns `HTTP/2 200` with expected security headers.
   - Open the site in a desktop and mobile browser; verify the app renders with zero uncaught console errors.
2. **SPA Deep-Link Routing:**
   - Navigate directly to a non-root route and reload; verify HTTP 200 and proper Flutter Web rendering.
3. **API Connectivity & CORS:**
   - Verify browser requests from the Pages origin to `https://foggo-api.foggo-ai.workers.dev` receive valid CORS headers.
   - Confirm an unauthenticated call to a protected endpoint returns `401 Unauthorized`.
4. **Protected Flows (Blocked until OIDC is configured):**
   - Complete OIDC sign-in, verify JWT is attached to API requests, and confirm protected endpoints return `200`.
5. **Storage Flows (Blocked until R2 is activated):**
   - If R2 is not yet activated, verify upload/download attempts gracefully display an honest error state on `503`.
   - Once R2 is activated, upload a small test file, verify listing, download it, and confirm byte-for-byte integrity.

---

## 8. Observability & Monitoring

- **Cloudflare Pages:** Monitor deployment build logs, HTTP status codes, and Cloudflare Web Analytics for traffic and load performance.
- **Cloudflare Worker API:**
  - Stream live logs during rollout: `npx wrangler tail`
  - Monitor Workers Analytics for request rate, `4xx`/`5xx` error rates, CPU time, and p95/p99 latency.
- **Alerting Thresholds (Recommended):**
  - Alert on sustained `5xx` rate > 1% on the Worker API (excluding expected `503` on R2 endpoints prior to R2 activation).
  - Alert on elevated `401`/`403` spikes after OIDC is enabled.

---

## 9. Rollback Procedure

### 9.1 Frontend Rollback (Cloudflare Pages)

- **Dashboard (Fastest):**
  1. Open **Cloudflare Dashboard -> Workers & Pages -> `foggo-web` -> Deployments**.
  2. Locate the last known-good production deployment ID.
  3. Open the deployment menu and select **Rollback to this deployment**.
- **Git / CLI Alternative:**
  1. Revert the offending commit on `main` and push, or re-run `npx wrangler pages deploy` from the last known-good Git tag.

### 9.2 Backend Rollback (Cloudflare Worker API)

1. List recent versions: `npx wrangler deployments list`
2. Roll back to the previous known-good version: `npx wrangler rollback`
3. If a secret or binding change caused the incident, restore the previous secret value via `npx wrangler secret put <NAME>`.

### 9.3 Post-Rollback Verification

Re-run Section 7 smoke tests (frontend availability, SPA routing, API connectivity) and confirm error rates return to baseline in Cloudflare Analytics and `wrangler tail`.

---

## 10. Status & Honesty Statement

As of **2026-12-20 (UTC)**, no FOGGO Flutter Web website is deployed, no builds or smoke tests have been executed, specialist PRs remain unmerged on `main`, OIDC JWT authentication is unconfigured, and Cloudflare R2 is not activated.
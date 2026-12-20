'# FOGGO Flutter Web Threat Model

## Scope and Current System Reality

- **Client**: FOGGO Flutter Web application (browser-executed public client; no website is deployed yet).
- **Backend**: Cloudflare Workers API at `https://foggo-api.foggo-ai.workers.dev`.
- **Current Constraints**:
  - Protected APIs require an OIDC JWT, and OIDC is not yet configured.
  - Cloudflare R2 storage is not yet activated; upload and download endpoints may return `503`.
  - No fake OAuth flows, hardcoded tokens, or placeholder secrets are permitted.

---

## 1. JWT and OIDC Authentication

**Threats**
- Forged or tampered JWTs, algorithm confusion (`alg: none`, symmetric/asymmetric key confusion), and expired or replayed tokens.
- Access token exfiltration via XSS if tokens are persisted in browser `localStorage` or `sessionStorage`.
- Fail-open behavior when OIDC configuration is missing or incomplete.

**Controls**
- Fail closed on the backend: reject protected requests when OIDC issuer/JWKS configuration is absent.
- Verify JWT signature against the configured OIDC provider JWKS, and strictly validate `iss`, `aud`, `exp`, `nbf`, and allowed asymmetric signing algorithms.
- Use OIDC Authorization Code Flow with PKCE for Flutter Web once an identity provider is configured.
- Keep access tokens short-lived and prefer in-memory storage or `HttpOnly; Secure; SameSite=Strict` session cookies over `localStorage`.
- Keep the Flutter Web `AuthGate` provider-neutral with explicit `configurationNeeded` and `unauthenticated` states.

---

## 2. CORS (Cross-Origin Resource Sharing)

**Threats**
- Malicious third-party origins reading authenticated API responses or invoking state-changing endpoints from a victim's browser.
- Overly permissive wildcard configurations (`Access-Control-Allow-Origin: *`) combined with credentials.

**Controls**
- Maintain an explicit allowlist of deployed Flutter Web origins on the Workers API once a site is deployed; do not use `*` for credentialed requests.
- Restrict `Access-Control-Allow-Methods` and `Access-Control-Allow-Headers` to only what the API requires (for example, `Authorization`, `Content-Type`).
- Validate the `Origin` header on both preflight (`OPTIONS`) and actual requests, and return `Vary: Origin`.

---

## 3. User Scoping and Authorization

**Threats**
- Insecure Direct Object Reference (IDOR) allowing one user to list, read, overwrite, or delete another user's files or metadata.
- Client-controlled user identifiers in query strings, headers, or JSON bodies being trusted by the backend.

**Controls**
- Derive the acting user identity exclusively from the verified JWT `sub` claim (and `iss` if multiple issuers are ever supported).
- Scope all metadata queries and R2 object key prefixes to the authenticated user's `sub`.
- Return consistent `403` or `404` responses for unauthorized object access without revealing whether another user's object exists.

---

## 4. R2 Storage Privacy

**Threats**
- Public bucket exposure or unauthenticated direct access to user files.
- Predictable object keys enabling enumeration or path traversal (`../`) across user prefixes.
- Information disclosure when R2 is unactivated (`503`) or misconfigured.

**Controls**
- Keep the R2 bucket private once activated (no public `r2.dev` or unauthenticated custom-domain exposure).
- Mediate all reads and writes through authenticated Worker endpoints or short-lived, single-object, user-scoped presigned URLs.
- Store objects under opaque server-generated IDs within a user-scoped prefix; treat user-supplied filenames as untrusted metadata only.
- Return generic `503` error responses when R2 is unavailable, without exposing bucket names, account IDs, or internal stack traces.

---

## 5. Upload Limits and Content Safety

**Threats**
- Oversized uploads or request floods exhausting Worker CPU/memory or inflating R2 storage costs.
- Stored XSS or content-type spoofing if uploaded HTML, SVG, or script files are rendered inline in a browser.

**Controls**
- Enforce maximum per-file size limits, per-user storage quotas, and per-user/IP rate limits at the Worker edge.
- Validate `Content-Length` before accepting uploads and reject malformed or oversized multipart/stream payloads early.
- Serve downloaded files with `Content-Disposition: attachment` and `X-Content-Type-Options: nosniff` so uploaded files are never executed inline as active web content.

---

## 6. Secrets Management

**Threats**
- Leaking OIDC client secrets, signing keys, or R2 credentials in git history or compiled Flutter Web JavaScript bundles.
- Developers introducing fake credentials or bypass flags that accidentally reach production.

**Controls**
- Treat Flutter Web as a public client: never embed client secrets, API keys, or private credentials in Dart code, environment defines, or web assets.
- Store all backend secrets exclusively in Cloudflare Workers Secrets / encrypted bindings, separated by environment.
- Prohibit hardcoded credentials or mock auth bypasses in source control; rotate any credential immediately if exposure is suspected.
# Security patterns for common Flutter production bugs

These are not theoretical best practices — each one maps to a well-known, realistic Flutter production bug pattern. Regressions like these ship in real apps; check for them explicitly, don't assume "someone would have caught it."

## 1. Auth interceptor must actually be attached (past incident: never attached in production)

The bug: `AuthInterceptor` existed, was `@injectable`, was even unit-tested in isolation — but was never added to the real `Dio` instance's interceptor list. Every authenticated request silently went out with no Bearer token, and it went unnoticed because most endpoints didn't hard-fail on missing auth.

**Check**: in `lib/core/network/dio_client.dart`, every interceptor class defined in `interceptors/` must appear inside the `dio.interceptors.addAll([...])` (or equivalent) call. Grep for interceptor class names and confirm each one is both defined AND referenced in the attach call — not just imported.

## 2. Logging interceptor must redact sensitive fields

The bug: raw request/response bodies were logged to the dev console, including sensitive personal data the app collected from users.

**Pattern**: the logging interceptor must maintain an explicit redaction list (field names or JSON paths) and redact before logging, never log `response.data` or `request.data` directly without passing through the redactor first.

**Check**: grep for `print(`, `debugPrint(`, or `logger.` calls anywhere near Dio interceptor code, and confirm they reference a redacted/sanitized variable, not the raw payload. If a new feature introduces a new sensitive field (health data, biometric data, financial info), the redaction list needs to be extended — flag this explicitly rather than assuming the existing list covers it.

## 3. Temp files must be deleted after use

The bug: user-submitted photos (e.g. captured for identity verification) were written to temp storage and never deleted, persisting indefinitely.

**Pattern**: any code path that writes to a temp directory (`path_provider`'s `getTemporaryDirectory()` or similar) must have a corresponding cleanup call — either immediately after use, or registered in the feature's `dispose()`/completion callback via `lib/core/storage/temp_file_cleanup.dart`.

**Check**: grep for `getTemporaryDirectory`, `File(...).writeAsBytes`, or camera/image-picker temp output usage. For each write, confirm a matching delete call exists in the same feature.

## 4. The 401 interceptor must exclude the login endpoint

The bug: the refresh-token interceptor fired on 401 responses from ANY endpoint, including the login endpoint itself — a failed login attempt could trigger an infinite refresh loop / deadlock.

**Pattern**: whichever interceptor sits in the third slot must exclude the login/auth endpoint(s) from its 401 handling. This kit ships two:

- **`session_expiry_interceptor.dart`** (default) — on a 401/403 outside `sessionExpiryExcludedPaths` it marks the session unauthenticated and the router redirects to `/login`. A failed login returns 401 legitimately; without the exclusion it would knock the user off the login screen.
- **`refresh_token_interceptor.dart`** (opt-in swap, for backends with refresh tokens) — on a 401 outside `refreshExcludedPaths` it refreshes and retries once; without the exclusion a failed login loops forever.

**Check**: whichever one is attached in `dio_client.dart` has an explicit path exclusion check (`sessionExpiryExcludedPaths` / `refreshExcludedPaths`) that includes at least `/auth/login`, and the pure predicate (`isSessionExpired` / `shouldAttemptRefresh`) is unit-tested for that exclusion.

## 5. Backend error messages must not leak infrastructure details

The bug: a backend SQL error on an endpoint returned a raw database error message to the client, exposing DB host/port/schema name.

**Pattern**: this is primarily a backend fix, but the client-side repository layer should never surface a raw error body to the UI. Map backend errors through `Result.failure(Failure)` with a generic, user-safe message, and log the raw detail (redacted per pattern #2) only for developer diagnostics.

**Check**: grep repository error-handling code for places where `e.response?.data` or a raw error string is passed directly into UI-facing state/text, rather than through a `Failure` mapping function.

## 6. App-lifetime singletons that cache user data must reset on logout (past incident: one officer's data shown to the next on a shared device)

The bug: `FormQueueCubit` was registered as an app-lifetime singleton
(`@lazySingleton`) and held a queue of submissions, each baking in the
signed-in user's own auth token plus, for some items, a full base64
photo. Nothing cleared that queue on logout. On a device shared between
users (field officers handing a phone around), the second user to log in
saw the first user's queued and failed items, and a "retry" action would
resubmit one under the *first* user's stale token — misattributing a
legal record.

**Pattern**: any `@singleton`/`@lazySingleton` (or otherwise
app-lifetime) object that caches data belonging to the signed-in user —
a submission queue, a cached result, a draft, a partially-filled form —
must subscribe to the app's auth signal (`AuthStatusNotifier`) and reset
itself to its empty state when status becomes `unauthenticated`. That one
hook covers both a deliberate logout and a forced session-expiry logout,
since both flow through the same notifier — no direct feature-to-`auth`
coupling needed. Separately: each piece of persisted state (e.g. the
stored auth token) must have exactly one owner that clears it. Two
components both clearing the same key is a latent bug the first time one
changes without the other.

**Check**: list every `@singleton`/`@lazySingleton` that isn't pure
infrastructure (Dio, Hive, Logger, observers). For each one that stores
request payloads, user input, results, or drafts, confirm it listens to
`AuthStatusNotifier` and resets on `unauthenticated`. Confirm token
clearing lives in `AuthStatusNotifier.markUnauthenticated()` only.

## 7. Flow/state logging must never log a state object's fields (freezed `toString()` leaks)

A freezed state's generated `toString()` embeds every field — an auth
token, a base64 image, a user's personal data. `AppBlocObserver` logs
only class and state *type names* (`AuthCubit: AuthInitial ->
AuthAuthenticated`), never `change.nextState` itself. Same redaction
principle as pattern #2, applied to app-flow logging instead of the
network layer.

**Check**: `app_bloc_observer.dart` / `app_navigator_observer.dart` — no
`_logger` call interpolates a state instance, a `Change`, a bloc's
`state`, or a route's `extra`; only `runtimeType` / route `name`.

## 8. Unbounded local lists of user data must have a retention cap (web target especially)

`siap_jalan` moved local storage from `flutter_secure_storage` +
`shared_preferences` to a single `hive_ce` box. On the web target that
box is IndexedDB — unencrypted, readable by any script on the origin.
The box then grew a `result_history` list (psychological readings) and a
`demography_draft` (name, age, gender). A list that only ever appends is
a plaintext footprint that grows without limit.

**Pattern**: any locally-persisted list of user-authored or
user-describing data (results, submissions, drafts, a history timeline)
gets a hard cap — keep the N most recent, drop the rest on each write.
Client-side encryption is not the fix here: the realistic threat is XSS,
which holds the key too. A retention cap plus a `Content-Security-Policy`
`<meta>` tag in `web/index.html` (bounded `script-src` / `connect-src`)
is the proportionate mitigation for a personal-device flow. See
`docs/PWA-CHECKLIST.md`.

**Check**: for each `HiveClient` key that stores a growing list, confirm
the write path trims to a fixed maximum. Confirm `web/index.html` has a
CSP meta tag if the app ships a web target and stores anything
user-identifying locally.

## Audit checklist summary (for the security-auditor subagent)

1. `dio_client.dart` — every interceptor defined is also attached.
2. `logging_interceptor.dart` — redaction list exists and covers any new sensitive fields introduced by recent changes.
3. Any new temp-file write has a matching cleanup call.
4. `refresh_token_interceptor.dart` / `session_expiry_interceptor.dart` — login/auth endpoints explicitly excluded from any retry-or-redirect-on-401 logic.
5. Repository error handling — no raw backend error strings surfaced directly to UI, except a vetted `MessageFailure` (see `core/failure.dart`).
6. App-lifetime singletons holding user data — reset on `AuthStatusNotifier` `unauthenticated`; token clearing owned by `markUnauthenticated()` alone.
7. Flow/state logging — type names and route names only, never state fields or route `extra`.
8. Locally-persisted lists of user data — capped to a fixed maximum; CSP meta tag present in `web/index.html` for a web target that stores user-identifying data.

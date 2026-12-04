---
name: flutter-starter-kit-conventions
description: Use this skill whenever working in a Flutter project built on our progressive-disclosure starter kit — adding a new feature/screen (always data/domain/presentation, never a flat shortcut), wiring state management (Cubit), dependency injection (get_it/injectable), routing (go_router), network calls (Dio), local storage (hive_ce), or the generic theme scaffold. Always consult this before creating new features, editing app/di.dart, app/router.dart, or anything under lib/core/ or lib/features/. Also use it when the user asks "how do I add a screen", "how does DI work here", "what's our folder structure", or mentions Result<F,S>, hive_ce, Melos, or past architectural decisions in docs/decisions/. Note: this starter kit does not use or depend on any specific opinionated design system — do not suggest adding one unless the user explicitly asks.
---

# Flutter starter kit conventions

This starter kit follows **progressive disclosure**: Layer 0–3 are mandatory defaults every project has. Layer 4 (multi-package monorepo) is opt-in and should NOT be assumed unless the project has already run the `upgrade_to_monorepo` migration (check for a root `melos.yaml` — its absence means the project is single-package).

Full rationale for these conventions lives in the ADRs under `docs/decisions/` in the project repo — read them only if you need the "why", not the "how". For the "where" and the step-by-step "how", the project ships `docs/ai/CODEMAP.md`, `docs/ai/RECIPES.md` and `docs/ai/INVARIANTS.md`; prefer those over re-deriving from source, and use `graphify query/path/explain` (graph in the project's own `graphify-out/`) for structural questions.

## Golden rule: prefer the generator, never hand-wire ceremony

Before manually creating DI registrations, route entries, or boilerplate:
1. Check for a `mason.yaml` and a `bricks/feature/` directory in the project root.
2. If present, run `mason make feature --feature_name <name>` from the project root and inspect the output — this is the canonical way to scaffold, not a fallback. `project_name` is read from `pubspec.yaml` by a pre_gen hook, so it isn't passed (generating from outside the project with `-o` needs `FEATURE_PROJECT_NAME=<pkg>` in the env instead).
3. Only hand-write the files below if no generator exists yet in this project.

## Folder structure (Layer 0, single package)

See `references/folder-structure.md` for the full annotated tree. Summary:

```
lib/features/<feature_name>/data/{models, repositories}
lib/features/<feature_name>/domain/repositories
lib/features/<feature_name>/presentation/{cubit, pages}
lib/core/{result.dart, network/, storage/, services/}
lib/app/{router.dart, di.dart, theme/, pages/, widgets/}
```

**Not everything is a feature.** Two things that look like they need a
`features/` module do not:
- **A cross-feature capability with no screen** (geolocation, printing, a
  share sheet) goes in `lib/core/services/` as a single `@lazySingleton`
  returning `Result<Failure, S>`, called directly from whatever cubits
  need it — same as `HiveClient` or the shared `Dio`. It becomes a
  feature only if it grows its own screen.
- **Device / platform identity** (a device-id provider, a device-metadata
  collector, a platform-support classifier) goes in `lib/core/device/` —
  same shape as `services/`. Two downstream apps built this folder
  independently.
- **Typed asset paths** go in `lib/app/assets.dart` (or
  `lib/core/constants/`), so a widget references `Assets.logo`, never a
  bare `'assets/…'` string literal.
- **A static screen with no data/domain/network** (a consent gate, an
  "unsupported device" notice, an about page) goes in `lib/app/pages/`
  as a plain widget — no cubit, no repository, no three-layer folders.
  Cross-feature UI atoms shared by several features go in
  `lib/app/widgets/`. Three empty folders around a hardcoded-text screen
  is ceremony with no payoff; both downstream apps made this call
  independently.

**`data/domain/presentation` is the fixed default for every feature — no exceptions, no flat variant.** This is a deliberate consistency decision: one pattern everywhere beats a judgment call on whether a given feature "deserves" the full layering. Do not propose a flattened/shortcut structure for a "simple" feature, even a single-field CRUD screen — always generate all three layers.

Because this is non-negotiable, the ceremony MUST come from the `feature` Mason brick, never from manual typing across three folders. If no brick exists yet in the project, still create all three layers by hand — never skip `domain/` "to save time."

## State management

- Default to `Cubit`, not full `Bloc`, unless the feature has genuinely branching event-driven logic that benefits from named events.
- One Cubit per feature, named `<Feature>Cubit`, emitting a sealed state class (use `freezed` 3.x syntax — the old `@freezed` class syntax will fail to build; use the sealed class + factory constructor syntax).
- **`emit()` after `close()` throws `StateError` — it does not no-op.** Any Cubit method with a real `await` before an `emit()` must guard with `if (isClosed) return;` right after the await (the user can navigate away and dispose the Cubit mid-request). The `feature` brick's cubit template already does this — keep it when editing.
- **A Cubit that owns a `Timer`/`StreamSubscription` must cancel it in `close()`.** An `if (isClosed) return;` inside a timer callback stops `emit`, not the timer itself.
- **Pure animation is not state.** A decorative ticker (e.g. an animated "…" ellipsis) belongs in a small `StatefulWidget` with its own `Timer`, not a DI-registered `Cubit`. Routing an animation tick through injection was a real past antipattern (`DotsCubit`) — don't reintroduce it. "Every stateful thing gets a Cubit" is not the rule; "has dependencies or business logic or needs a unit test" is the line.

## Adding a plugin dependency

Before `flutter pub add <plugin>` for anything that touches a platform channel (Bluetooth, camera, geolocation, printing, biometrics, file pickers):

1. Check the plugin's pub.dev page for a **web** platform implementation. Some plugins comment out their `web:` registration entirely.
2. If there is no web implementation and this project targets web (or might), every public method/getter that reaches the plugin must check `kIsWeb` first and return a graceful failure (`Result.failure(...)`, `false`, `null`) before touching the channel. Guard per member, not once in the constructor — each entry point can be called independently.
3. `MissingPluginException` (thrown when a channel isn't registered) is **not** a `PlatformException`, so the plugin's own internal `try/catch` won't catch it — it propagates as an uncaught error. This has crashed DI construction at app startup before (`GeolocationService` building `Geocoding()` as a field initializer on web). Found only by running on web, never by `flutter analyze`/`flutter test`.
4. A cross-feature capability with no screen of its own goes in `lib/core/services/`, returning `Result<Failure, S>` like every repository — not a `features/` module. It becomes a feature only if it grows its own screen.
5. **Construct the plugin object lazily, on first use — never as a field initializer or in the constructor.** `injectable`'s "does DI resolve" check validates the dependency *graph*, not each node's runtime constructor. A plugin whose constructor throws on an unsupported platform (e.g. `geocoding`'s `Geocoding()` on web) will crash app startup the instant anything resolves the wrapper transitively, before any screen renders — and `flutter analyze` / `flutter test` never see it. Build it on the first method call and wrap that call so only that one method degrades, not app start.
6. **Any `await` into a platform channel needs an explicit timeout.** A slow GPS fix, a stalled Bluetooth scan, a hung file picker — with no bound, every caller hangs on the platform's own undocumented default. Add a `Duration` timeout and map `TimeoutException` to its own `Failure` message, distinct from permission-denied (a timeout means "try again / move somewhere with signal", a denial means "grant a permission" — different advice for the user).

## Error handling — Result<F,S>

Every repository method that can fail returns `Result<Failure, S>`, never throws to the UI layer, never returns `null` to mean "failed". Example:

```dart
Future<Result<Failure, User>> getUser(String id) async {
  try {
    final response = await dio.get('/users/$id');
    return Result.success(User.fromJson(response.data));
  } on DioException catch (e) {
    return Result.failure(mapDioError(e));
  } catch (e, stackTrace) {
    // anything a DioException handler wouldn't catch (a bad cast, a
    // malformed body) — log it, don't swallow it. `unexpectedError`
    // (lib/core/logging/) does the log + generic Failure in one call.
    return unexpectedError(_logger, 'UserRepository.getUser', e, stackTrace);
  }
}
```

Cubits pattern-match on `Result` and never let a raw exception reach the page. The generic `catch` branch is not optional — a bare `catch (_)` that returns a failure with no log has shipped a real silent-failure bug (ADR-0011).

## Dependency injection — get_it + injectable

- Every repository/service/cubit gets `@injectable` or `@lazySingleton` — never manual `getIt.registerFactory(...)` calls unless the generator truly can't express it (rare, and requires a comment explaining why).
- After adding a new `@injectable` class, run `dart run build_runner build --delete-conflicting-outputs` and verify `lib/app/di.config.dart` regenerated before considering the task done.
- Never edit `di.config.dart` by hand — it's generated.
- **Critical regression to avoid**: a well-known Flutter bug pattern is an app shipping where `AuthInterceptor` was defined and injected but never actually added to the `Dio` instance via `dio.interceptors.add(...)`, so zero authenticated requests ever carried a Bearer token. When touching `lib/core/network/dio_client.dart`, always verify every interceptor class that exists also appears in the `interceptors.addAll([...])` list.

## Routing — go_router

- Each feature owns its routes in `lib/features/<name>/presentation/<name>_routes.dart`: an `abstract final class <Name>Routes` with `path`, `name` and a `routes` list. `lib/app/router.dart` spreads every feature's list (`...<Name>Routes.routes,`); the `feature` brick writes both the file and that line. Navigate by name (`context.goNamed(<Name>Routes.name)`); another feature may import `<name>_routes.dart` for this, and nothing else from that feature's `presentation/`.
- The auth guard is the pure function `authRedirect(AuthStatus, String)` in `router.dart`, tested in `test/app/auth_redirect_test.dart`. Its `AuthStatus.unknown` early return keeps a logged-in user from being bounced to `/login` on cold start. Do not "simplify" that guard away; it fixes a real production bug.
- Do not create a second `GoRouter` instance or a parallel navigation mechanism. Static screens in `lib/app/pages/` get a plain `GoRoute` directly in `router.dart`.
- **A route that reads `GoRouterState.extra` (or a path/query param it can't function without) must validate it in `redirect` before `builder` runs** — use the shipped `requireExtra<T>(state, fallback: '/...')` helper in `router.dart`. `state.extra` is memory-only and does not survive a web reload / deep link / back-forward to a stale entry; a `builder` that force-unwraps `extra!` crashes uncaught inside `build`, where `errorBuilder` can't catch it. See `docs/PWA-CHECKLIST.md`.

## Network — Dio + interceptors

`lib/core/network/dio_client.dart` ships with three interceptors by default. When adding a new feature that calls the network, do NOT add ad-hoc logging or another Dio instance. Instead:
- Use the shared `dioClient` from DI.
- If a request/response body can contain sensitive fields (health data, test answers, personal documents, tokens), confirm the logging interceptor's redaction list in `references/security-patterns.md` includes those field names — extend the redaction list rather than disabling logging entirely.

## Local storage — hive_ce

- Use `hive_ce`, never `hive` (abandoned upstream).
- Any feature that writes files to temporary storage (photos, scanned documents, cached media) MUST register a cleanup call in the feature's disposal/completion path. See `references/security-patterns.md` for the exact pattern — this is a well-known Flutter bug pattern: user-submitted files left undeleted in temp storage indefinitely.

## Design system — generic, no prescribed visual identity

This starter kit does NOT ship or depend on any specific design system product. `lib/app/theme/` contains only a minimal scaffold:
- A placeholder `ColorScheme` via `ColorScheme.fromSeed(...)`, clearly marked as a starting point, not a final identity. Always derive the whole scheme from one seed — never hand-assign a partial `ColorScheme`, which leaves half the M3 roles on Flutter defaults.
- **`AppSpacing`** (`lib/app/theme/app_spacing.dart`) — a fixed, valueless step scale (`xs` 4 … `xxl` 48), read as `context.spacing.md`. This is the one shipped `ThemeExtension`. It carries no colour or typography, so it is a consistency mechanism, not a visual identity (ADR-0013). `context.spacing` falls back to `AppSpacing.standard()` when the theme has no `AppSpacing`, so it is always safe to call, including in a bare-`MaterialApp` widget test.

- Never hardcode spacing numbers in widgets — use `context.spacing.*`. A private helper with no `BuildContext` takes an `AppSpacing` parameter. Same for colours/radii: route through the project's own `ColorScheme`/`ThemeExtension` tokens, whatever the developer defined. Don't assume palette or token names beyond what's in `lib/app/theme/`.
- Do not import, reference, or suggest adding any opinionated component library unless the user explicitly asks for it as an external dependency.
- If the project defines its own color tokens, suggest a WCAG AA (4.5:1) contrast check for new colors — a recommendation, not a gate. One catch worth flagging when it applies: a brand accent used as **foreground** (text, stroke, icon) on the page surface, rather than as a fill behind white, often fails AA even when the same colour passes as a button fill. Downstream (`etle_mobile` ADR-0023) this is handled with a runtime helper that lightens the accent until it clears 4.5:1 against the surface, dark mode only.

### Status / semantic colour tokens — a shape to copy, not shipped code

Two downstream redesigns independently built the same thing for lifecycle
states (a submission's `pending`/`sent`/`failed`, an assignment's
`draft`/`active`/`done`): one token per state carrying a colour, an icon,
and a label, resolved from the backend's unstructured status string by
**keyword match with an explicit `unknown` fallback** — never exact
string equality, which breaks the first time the backend rewords a
status. This is more domain-shaped than spacing (which states an app has
is an app decision), so the kit doesn't ship it — build it per project as
its own `ThemeExtension` when a screen needs it.

## Testing

- Golden tests MUST configure `FontLoader` explicitly in `setUpAll` — without it, golden tests are blind to font/typography regressions and will pass even when text rendering is broken.
- Every new feature needs at minimum: one Cubit unit test (success + failure Result paths, plus the "closed while the request is in flight" case the brick generates) and one widget test for the main page.
- `test/architecture/` enforces feature shape, layer boundaries, no hand-written DI and the 500-code-line limit. If one of those tests fails, fix the code, don't loosen the test; a real exception needs an ADR and the user's agreement.
- Run `dart run tool/verify.dart` before calling any change done: it runs format, analyze and test with the SDK pinned in `.fvmrc`.

## When something doesn't fit this pattern

If a feature genuinely needs to deviate from these conventions (e.g., a third-party SDK forces a different DI pattern), don't silently improvise — flag it to the user explicitly and suggest it become a documented exception: a new ADR in `docs/decisions/`, the same way any deliberate deviation from the default pattern should be captured.

## Reference files

- `references/folder-structure.md` — full annotated Layer 0 tree with example files
- `references/security-patterns.md` — the exact interceptor/redaction/cleanup code patterns tied to known past incidents (Findings #3, #4, #11 and the AuthInterceptor/RefreshTokenInterceptor bugs)

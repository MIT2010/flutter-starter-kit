# Recipes

Exact steps for the changes this project sees most. Each recipe ends with
`dart run tool/verify.dart` and `graphify update .`; that step is not
repeated below. Mirror `lib/features/example_feature/` whenever a recipe
leaves a detail open.

## Add a feature (a screen with data)

1. `mason make feature --feature_name <name>` from the project root.
   It writes all three layers, the cubit, the page, `<name>_routes.dart`,
   test skeletons, and adds the route set to `lib/app/router.dart`.
2. `dart run build_runner build --delete-conflicting-outputs`.
3. Fill in, in this order: the model fields (`data/models/`), the
   repository interface (`domain/`), the implementation (`data/`), the
   cubit states and methods, the page.
4. Tests: cubit success + failure + closed-during-await, the page widget
   test, a golden if the screen is stable.

Static screen with no data (consent, about)? Put a plain widget in
`lib/app/pages/` and a `GoRoute` in `router.dart` instead.
Capability with no screen (GPS, printing)? `lib/core/services/`, see below.

## Add an endpoint to an existing feature

1. Model: add or extend a `@freezed` class in `data/models/` with
   `fromJson`.
2. Interface: add `Future<Result<Failure, T>> name(...)` to the feature's
   `domain/repositories/` class.
3. Implementation, same shape as `ExampleFeatureRepositoryImpl`:
   ```dart
   try {
     final response = await _dio.get<Map<String, dynamic>>('/path');
     return Result.success(Model.fromJson(response.data!));
   } on DioException catch (e) {
     return Result.failure(mapDioError(e));
   } catch (e, stackTrace) {
     return unexpectedError(_logger, 'FeatureRepository.name', e, stackTrace);
   }
   ```
4. If the request or response carries a sensitive field (token, password,
   NIK, health data, answers), add its key to `sensitiveFieldNames` in
   `lib/core/network/interceptors/logging_interceptor.dart`.
5. Backend `message` written for users? Return `MessageFailure` only for
   that vetted field; everything else stays generic (ADR-0005).
6. Cubit method: `emit(loading)`, `await`, `if (isClosed) return;`,
   `switch` on the result, emit success or failure.
7. Build runner, then tests for both result branches.

## Add or change a route

- A feature's routes live in its `presentation/<name>_routes.dart` as
  `<Name>Routes.path`, `<Name>Routes.name` and `<Name>Routes.routes`.
  Add a `GoRoute` there; the router already spreads the list.
- Navigate by name: `context.goNamed(<Name>Routes.name)`. Another feature
  may import `<name>_routes.dart` for this; that file is the feature's
  public navigation API.
- Give every `GoRoute` a `name:`; navigation logging depends on it.
- Reading `state.extra` or a required parameter? Validate it in the route's
  `redirect` with `requireExtra<T>(state, fallback: '/')` before `builder`
  runs.
- Never create a second `GoRouter`, and don't touch the
  `AuthStatus.unknown` early return in `authRedirect`.

## Store something locally

1. Add a key constant to `HiveClient` (next to `authTokenKey`) and, if it
   is used in several places, typed `get`/`set` helpers there.
2. Call `HiveClient` from a repository in `data/`, never from a cubit or
   page.
3. User data that must not survive logout: clear it where
   `AuthRepositoryImpl.logout` clears the token.
4. An unbounded list (drafts, queued submissions): cap it and drop the
   oldest entries.

## Write files to temp storage

Delete them on every completion path (success, failure, cancel) through
`TempFileCleanup.deleteFile`, and say where in the repository's doc comment
so the auditor can find it.

## Add a cross-feature service (no screen)

`lib/core/services/<name>_service.dart`, `@lazySingleton`, methods return
`Result<Failure, S>`. For a platform plugin: check its web support and
guard with `kIsWeb`; construct the plugin object lazily on first use;
put an explicit timeout on every platform-channel `await` and map
`TimeoutException` to its own `Failure`.

## Add an interceptor

1. Write it in `lib/core/network/interceptors/`, `@lazySingleton`.
2. Add it to the constructor and to the `ourInterceptors` list in
   `NetworkModule.dio`, bump `expectedInterceptorCount`, and update
   `test/core/network/dio_client_test.dart`, all in one commit.
3. If it reacts to 401, exclude the login path the way
   `sessionExpiryExcludedPaths` does, and test that a failed login passes
   through untouched.

## Switch to refresh tokens

Follow ADR-0012: replace `SessionExpiryInterceptor` with
`RefreshTokenInterceptor` in `NetworkModule.dio`, keep the count and the
test in step, set the refresh endpoint, and keep `/auth/login` and
`/auth/refresh` in `refreshExcludedPaths`.

## Add a dependency

`flutter pub add <package>` (never a version typed from memory), then
check it on pub.dev: last publish date, web support if this app targets
web. Platform plugin? See "Add a cross-feature service". Record a
non-obvious choice in an ADR.

## Brand colour from the backend

`buildAppTheme(brightness:, seedColor:)` derives the whole `ColorScheme`
from one seed. Hold the colour in a cubit or `ValueNotifier` above
`MaterialApp` (loaded from remote config or the user's partner/device
data, with the bundled placeholder as the fallback before it arrives),
and rebuild `theme`/`darkTheme` from it. Don't patch individual
`ColorScheme` roles.

## Move the auth token to secure storage

The kit keeps the token in the Hive box (ADR-0002). When the token
unlocks personal data (a profile, ID numbers, health or test results),
move it: add `flutter_secure_storage`, a `TokenStorage` in
`lib/core/storage/` loaded once with `@preResolve` and cached so
`AuthInterceptor` stays synchronous, keep the legacy key name if users of
an old app must stay signed in, and leave only non-sensitive flags in
Hive. Check the web behaviour of the plugin first. Write the ADR. A
throwaway session credential with no account behind it can stay in Hive;
say so in an ADR too.

## Give the app its own look

Load `flutter-expressive-ui` first. Replace the seed in
`app_color_scheme.dart`, add the project's tokens as `ThemeExtension`s next
to `AppSpacing`, keep widgets reading tokens rather than raw values, and
write the ADR ("visual identity replaces the placeholder").

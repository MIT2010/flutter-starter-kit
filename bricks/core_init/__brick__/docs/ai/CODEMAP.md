# Code map

Where things live, so an agent can open the right file first. For "how
does X connect to Y", ask graphify (`graphify path "X" "Y"`); this map only
names the places.

## Entry points

| File | What it does |
|---|---|
| `lib/main.dart` | `configureDependencies()`, resolves auth status, runs `MyApp` with `appRouter` and `buildAppTheme` |
| `lib/app/di.dart` | `getIt` + `@InjectableInit`; the generated half is `di.config.dart` (never edit) |
| `lib/app/router.dart` | The one `GoRouter`: auth redirect guard, the list of feature route sets, `requireExtra<T>()` |
| `lib/app/auth_status_notifier.dart` | `AuthStatus { unknown, authenticated, unauthenticated }`; the router listens to it |

## `lib/app/` — wiring and app-wide UI

| Path | Holds |
|---|---|
| `theme/app_theme.dart` | `buildAppTheme(brightness:)` |
| `theme/app_color_scheme.dart` | `appColorScheme(brightness:)`, a `ColorScheme.fromSeed` placeholder |
| `theme/app_spacing.dart` | `AppSpacing` scale, read as `context.spacing.md` |
| `widgets/` | Cross-feature UI atoms, e.g. `confirmDialog()` |
| `pages/` | Static screens with no data (consent, about, unsupported device); create when needed |

## `lib/core/` — shared infrastructure, never imports a feature

| Path | Holds |
|---|---|
| `result.dart` | `Result<F, S>` with `Success` / `ResultFailure` |
| `failure.dart` | `sealed class Failure`: `NetworkFailure`, `ServerFailure`, `CacheFailure`, `UnauthorizedFailure`, `UnknownFailure`, `MessageFailure` |
| `config/app_config.dart` | `AppConfig.flavor`, `apiBaseUrl`, `enableNetworkLogging`, `enableAppFlowLogging` from `config/<flavor>.json` |
| `network/dio_client.dart` | `NetworkModule.dio`: the one `Dio` and the one interceptor list (`expectedInterceptorCount`) |
| `network/dio_error_mapper.dart` | `mapDioError(DioException) → Failure` |
| `network/interceptors/` | `AuthInterceptor`, `LoggingInterceptor` (`sensitiveFieldNames`, `redactSensitiveData`), `SessionExpiryInterceptor` (default), `RefreshTokenInterceptor` (opt-in) |
| `storage/hive_client.dart` | `StorageModule.appBox`, `HiveClient` (the only class that touches Hive; key constants live here) |
| `storage/temp_file_cleanup.dart` | `TempFileCleanup.deleteFile` / `clearAll` for anything written to temp |
| `logging/` | `LoggingModule` (logger), `AppBlocObserver`, `AppNavigatorObserver`, `unexpectedError()` |
| `services/` | Cross-feature capabilities with no screen (GPS, printing, share); create when needed |
| `device/` | Device identity / metadata / platform support; create when needed |

## `lib/features/<name>/` — the product

```
data/models/              freezed DTOs with fromJson
data/repositories/        <Name>RepositoryImpl, @LazySingleton(as: <Name>Repository)
domain/repositories/      abstract <Name>Repository, returns Result<Failure, S>
presentation/cubit/       <Name>Cubit + sealed <Name>State
presentation/pages/       <Name>Page, the routed screen
presentation/widgets/     page-private widgets split out to stay under 500 lines
presentation/<name>_routes.dart   <Name>Routes: path, name, routes list (the feature's public navigation API)
```

Shipped features: `auth` (login, logout, token storage; locally simulated
login, see ADR-0007) and `example_feature` (the living reference: a real
network call through every layer). Copy `example_feature` when unsure.

## Tests

| Path | Covers |
|---|---|
| `test/architecture/` | Feature shape, layer boundaries, no hand DI, 500-line limit |
| `test/core/network/dio_client_test.dart` | Every interceptor attached |
| `test/core/network/interceptors/` | Redaction, 401 handling, login exclusion, refresh flow |
| `test/features/<name>/` | Cubit (success + failure), page widget test, goldens |
| `test/flutter_test_config.dart` | Loads real fonts for goldens |

## Outside `lib/`

| Path | Holds |
|---|---|
| `config/*.json` | Flavor values for `--dart-define-from-file` |
| `docs/decisions/` | ADRs; add one for every deliberate deviation |
| `docs/ai/` | This map, recipes, invariants, workflow |
| `tool/verify.dart` | Format, analyze, test with the pinned SDK |
| `.claude/` | Commands, agents, skills, hooks for AI agents |
| `.graphifyignore` | What graphify leaves out of the code graph |

# Invariants

Rules that must hold after every change, each with the test that fails
when it breaks. If you need to break one, stop and ask; if the user agrees,
write an ADR and change the test in the same commit.

| # | Invariant | Why | Guarded by |
|---|---|---|---|
| 1 | Every feature has `data/`, `domain/`, `presentation/` | One shape everywhere; no "simple enough" judgment calls | `test/architecture/layer_boundaries_test.dart` |
| 2 | `domain/` and `presentation/` never import `data/repositories/` | Pages and cubits depend on the interface; DI supplies the implementation, tests supply a mock | same |
| 3 | A feature reaches another feature only through its `domain/` or its `<name>_routes.dart` | Features stay independently changeable | same |
| 4 | `core/` never imports `features/` | Shared infrastructure can't depend on the product | same |
| 5 | `presentation/` never imports `dio` or `hive_ce` | Network and storage stay behind repositories | same |
| 6 | No `getIt.register...` in feature code; only `app/di.dart` imports `di.config.dart` | DI is generated, so a missed registration is a build error, not a runtime crash | same |
| 7 | ≤ 500 code lines per hand-written `.dart` file, tests included | Files an agent can read whole | `test/architecture/file_length_test.dart` |
| 8 | Every interceptor class is in the one list in `NetworkModule.dio` | An unattached `AuthInterceptor` once shipped zero authenticated requests | `test/core/network/dio_client_test.dart` |
| 9 | Request/response logs redact `sensitiveFieldNames`; extend the set, never disable logging | Tokens and passwords leaked into logs before | `test/core/network/interceptors/logging_interceptor_test.dart` |
| 10 | Every automatic 401 handler excludes the login endpoint | A failed login (a legitimate 401) must not loop a refresh or bounce the login screen | `session_expiry_interceptor_test.dart`, `refresh_token_interceptor_test.dart` |
| 11 | The router guard returns `null` while `AuthStatus.unknown` | Logged-in users were sent to `/login` on cold start | `test/app/auth_redirect_test.dart` |
| 12 | Repositories return `Result<Failure, S>`; unknown errors go through `unexpectedError()` | No exceptions or raw backend strings reach the UI | `test/core/result_test.dart`, `test/core/logging/unexpected_error_test.dart`, `test/features/auth/data/auth_repository_impl_test.dart` |
| 13 | `if (isClosed) return;` after every `await` that precedes an `emit` | `emit` after `close` throws | `example_feature_cubit_test.dart` (copy the case into each new cubit test) |
| 14 | Anything written to temp storage has a `TempFileCleanup` call on its completion path | User files were left in temp indefinitely | `test/core/storage/temp_file_cleanup_test.dart` + `starter-kit-security-auditor` |
| 15 | An app-lifetime singleton that caches user data resets on `AuthStatus.unauthenticated` | Officer A's queued data was visible to officer B on a shared device | `starter-kit-security-auditor` (no generic test; add one per singleton) |
| 16 | A route that reads `state.extra` validates it in `redirect` with `requireExtra<T>()` | `extra` is lost on a web reload; `extra!` crashed inside `build` | `test/app/router_helpers_test.dart` |
| 17 | Golden tests load real fonts | Otherwise goldens pass with broken typography | `test/flutter_test_config.dart` |

Rows 14 and 15 rely on review rather than a generic test. When a change
touches temp files or a singleton that holds user data, run `/review`.

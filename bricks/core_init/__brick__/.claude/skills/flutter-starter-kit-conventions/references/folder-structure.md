# Layer 0 folder structure (single package, default)

```
my_app/
├── .fvmrc                          # Flutter version pin — do not remove
├── pubspec.yaml                    # single package, no workspace/melos fields
├── mason.yaml                      # brick registry (feature, core_init, security_interceptor_check)
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── router.dart             # go_router, single instance; spreads each feature's <Name>Routes.routes; authRedirect() guard
│   │   ├── di.dart                 # get_it setup entrypoint — calls generated di.config.dart
│   │   ├── di.config.dart          # GENERATED — never hand-edit
│   │   ├── pages/                  # static screens with no data/domain (consent, unsupported-device) — added by downstream apps as needed
│   │   ├── widgets/
│   │   │   └── confirm_dialog.dart # confirmDialog() → Future<bool>, dismiss = false (ADR-0014); other shared atoms added as needed
│   │   ├── assets.dart             # typed asset paths — added once the app has assets
│   │   └── theme/
│   │       ├── app_spacing.dart          # AppSpacing ThemeExtension — valueless step scale, read as context.spacing.md (ADR-0013)
│   │       ├── app_theme.dart            # buildAppTheme(brightness:) — wires the ColorScheme + AppSpacing
│   │       └── app_color_scheme.dart     # placeholder ColorScheme.fromSeed — replace freely
│   ├── core/
│   │   ├── result.dart             # Result<F,S> sealed class
│   │   ├── failure.dart            # Failure hierarchy + MessageFailure
│   │   ├── services/               # cross-feature capabilities with no screen (geolocation, printing) — @lazySingleton returning Result<Failure, S> — added as needed
│   │   ├── device/                 # device / platform identity (device-id, metadata, support gate) — added as needed
│   │   ├── logging/
│   │   │   ├── app_logger.dart               # shared Logger (DI)
│   │   │   ├── unexpected_error.dart          # unexpectedError(): log + generic Failure for a catch branch (ADR-0014)
│   │   │   ├── app_bloc_observer.dart
│   │   │   └── app_navigator_observer.dart
│   │   ├── network/
│   │   │   ├── dio_client.dart     # shared Dio instance
│   │   │   └── interceptors/
│   │   │       ├── auth_interceptor.dart
│   │   │       ├── logging_interceptor.dart          # redacts sensitive fields
│   │   │       ├── session_expiry_interceptor.dart   # DEFAULT 3rd: 401 → mark unauthenticated → redirect
│   │   │       └── refresh_token_interceptor.dart    # opt-in swap for backends with refresh tokens (ADR-0012)
│   │   └── storage/
│   │       ├── hive_client.dart
│   │       └── temp_file_cleanup.dart          # call this after any temp file use
│   └── features/
│       └── <feature_name>/
│           ├── data/
│           │   ├── models/
│           │   │   └── <feature>_model.dart        # freezed data class
│           │   └── repositories/
│           │       └── <feature>_repository_impl.dart  # implements domain interface, returns Result<Failure, T>
│           ├── domain/
│           │   └── repositories/
│           │       └── <feature>_repository.dart    # abstract interface — this is what cubit depends on
│           └── presentation/
│               ├── <feature>_routes.dart       # <Feature>Routes: path, name, routes — the feature's public navigation API
│               ├── cubit/
│               │   ├── <feature>_cubit.dart
│               │   └── <feature>_state.dart        # freezed 3.x sealed class syntax
│               ├── pages/
│               │   └── <feature>_page.dart
│               └── widgets/                        # page-private widgets, split out to stay under 500 code lines
├── test/
│   ├── architecture/                         # feature shape, layer boundaries, no hand DI, 500-line limit
│   └── features/<feature_name>/
│       ├── <feature>_cubit_test.dart
│       └── <feature>_page_test.dart          # golden test w/ explicit FontLoader setup
├── tool/verify.dart                          # format + analyze + test with the .fvmrc SDK
├── CLAUDE.md                                 # AI entry point; AGENTS.md points here
├── .claude/                                  # commands, agents, skills, hooks
├── .graphifyignore                           # keeps generated code out of graphify-out/
├── docs/
│   ├── QUICKSTART.md
│   ├── ai/                                   # CODEMAP, RECIPES, INVARIANTS, WORKFLOW
│   └── decisions/
│       ├── ADR-001-<example-decision>.md   # e.g. why this DI package, why this storage package
│       └── ADR-002-<example-decision>.md   # one ADR per deliberate architectural choice
└── .github/workflows/ci.yml
```

## Consistency rule — no exceptions, no flat variant

Every feature, no matter how small, gets the full `data/domain/presentation` structure. There is no "this feature is too simple for domain/" judgment call — that judgment call was tried and rejected as a source of inconsistency across the codebase. A single-field toggle feature and a complex multi-source feature use the identical three-folder shape; only the amount of code inside differs.

This is safe to require everywhere only because the `feature` Mason brick (or the `feature-scaffolder` subagent as fallback) generates all three layers in one pass — a human should never be manually creating this structure from scratch, and never skip `domain/` "since it's just one interface method."

## Where non-feature code goes

`core_init` ships none of these directories — downstream apps add them
when a real need appears. The rule is what does *not* belong in
`features/`:

- **`lib/core/services/`** — a capability used by several features that
  has no screen of its own: geolocation, a thermal printer, a share
  sheet. One `@lazySingleton`, returns `Result<Failure, S>` like a
  repository, called straight from the cubits that need it. It graduates
  to a `features/` module only if it grows its own page.
- **`lib/core/device/`** — device / platform identity: a device-id
  provider, a device-metadata collector, a platform-support classifier.
  Same shape as `services/`. Two downstream apps built this folder
  independently (ADR-0014).
- **`lib/app/pages/`** — a static screen with hardcoded text and no
  data, domain, or network: a consent gate, an "unsupported device"
  notice, an about page. A plain widget wired into `router.dart`. Three
  empty layer folders around it would be ceremony with nothing to layer.
- **`lib/app/widgets/`** — a UI atom (`AppButton`, `AppCard`) shared by
  two or more features. A widget used by only one feature stays under
  that feature's own `presentation/widgets/`.

`etle_mobile` and `siap_jalan` both landed on this split independently
during their migrations — see their ADRs and `docs/MIGRATION-PLAYBOOK.md`.

## Layer 4 (advanced, opt-in) — do not assume unless present

If the project root has a `melos.yaml` AND a `packages/` directory, the project has already migrated to multi-package (Layer 4). In that case:
- Shared code lives in `packages/core`, `packages/shared_ui`, etc.
- Apps live in `apps/<app_name>/`.
- Run `melos bootstrap` after any pubspec change, not plain `flutter pub get`.

Never introduce `melos.yaml` or a `packages/` split into a project that doesn't already have one without the user explicitly asking for the `upgrade_to_monorepo` migration — see the relevant ADR in the project's `docs/decisions/` for the checklist of when that migration is justified.

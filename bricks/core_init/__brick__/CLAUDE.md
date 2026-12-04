# {{project_name}}

{{description}}

A Flutter app generated from `flutter-starter-kit`. This file is the entry
point for AI agents working in this repo. Read it fully, then follow the
links only when the task needs them.

| Need | Read |
|---|---|
| Where a file or concept lives | `docs/ai/CODEMAP.md` |
| Step-by-step for a common task (feature, endpoint, route, storage key, interceptor) | `docs/ai/RECIPES.md` |
| Rules that must never break, and the test that guards each | `docs/ai/INVARIANTS.md` |
| The mandatory tool workflow and shared context, in detail | `docs/ai/WORKFLOW.md` |
| Why a decision was made | `docs/decisions/ADR-*.md` |
| Full architecture walkthrough | `docs/ARCHITECTURE.md` |

## Mandatory workflow (every task, however small)

Before writing code:

1. **Shared context.** If `~/Documents/Claude Workspace/KONTEKS-AKTIF.md`
   exists, it was loaded at session start; treat it as the latest state.
   For "lanjutkan pekerjaan" or similar, run `/lanjutkan`.
2. **Obsidian.** Search the vault (`mcp__obsidian__search_simple`, then
   `vault_read`) for this project's STATE note
   (`01 - Proyek/{{project_name}}/{{project_name}} - STATE.md`), earlier decisions, and
   related case studies in `14 - Engineering Journal/`. Don't re-derive what
   is already written down.
3. **graphify.** For any structural question ("what uses X", "how does X
   reach Y"), run `graphify query "<question>"`, `graphify path "<A>" "<B>"`
   or `graphify explain "<X>"` from this folder before Grep/Read. The graph
   lives in `graphify-out/` (gitignored); build it with `graphify update .`
   if it is missing. Grep is fine for finding a literal string.
4. **Skills.** Load the skill the task calls for (table below) before
   working your own way.

After the change:

5. `dart run tool/verify.dart` must end with every step `PASS`. Quote the
   summary. Never call a task done without it.
6. `graphify update .` so the graph matches the code.
7. Write anything worth remembering across sessions to Obsidian (use the
   `humanizer` skill for prose), and run `/simpan-konteks` before ending a
   session or switching accounts.

If Obsidian, graphify or the Claude Workspace folder is not reachable on
this machine, say so in one line and continue with the remaining steps.
Never skip them silently.

## Ground rules

1. **Every feature is `data/domain/presentation`.** No flat variant, even
   for a one-field screen. Generate it: `mason make feature --feature_name
   <name>`. Exceptions are listed in `docs/ai/CODEMAP.md` (`core/services/`,
   `core/device/`, `app/pages/`, `app/widgets/`).
2. **Ceremony comes from generators.** DI is `@injectable` /
   `@lazySingleton` + `build_runner`; never `getIt.register...` in feature
   code; never edit `*.config.dart`, `*.g.dart`, `*.freezed.dart`.
3. **Failures are values.** Repositories return `Result<Failure, S>`, never
   throw to a cubit, never return `null` for "failed". Unknown errors go
   through `unexpectedError()`; raw backend strings never reach the UI
   unless wrapped in `MessageFailure` on purpose (ADR-0005).
4. **Cubit by default.** One cubit per feature, sealed state, and
   `if (isClosed) return;` after every `await` that precedes an `emit`.
5. **One `Dio`, one `GoRouter`.** Every interceptor is attached in the one
   list in `dio_client.dart`; every 401 handler excludes the login endpoint;
   the router guard treats `AuthStatus.unknown` as "wait", not "logged out".
6. **No design system in the kit.** Only `ColorScheme.fromSeed` and the
   `AppSpacing` scale (`context.spacing.md`). This project may add its own
   visual identity; when it does, record it in an ADR.
7. **≤ 500 lines of code per hand-written `.dart` file**, tests included
   (comments and blank lines don't count). Split before crossing it.
8. **Deviations get an ADR** in `docs/decisions/`. Don't improvise
   silently around a rule; flag it to the user.

`test/architecture/` fails CI when rule 1 (feature shape and layer
boundaries), rule 2 (hand-written DI) or rule 7 (file length) breaks. The
other rules are guarded by the tests listed in `docs/ai/INVARIANTS.md`.

## Commands, agents and skills

Slash commands (`.claude/commands/`):

| Command | Does |
|---|---|
| `/lanjutkan` | Resume unfinished work: reads git, PRs, STATE note, shared context; reports and asks before continuing |
| `/simpan-konteks` | Save where work stands: graphify update, STATE note, `KONTEKS-AKTIF.md`, `LOG-SESI.md` |
| `/fitur-baru <name> <what it does>` | Scaffold a feature with the brick, fill in logic, write tests |
| `/verifikasi` | Run `tool/verify.dart` and summarise failures |
| `/review` | Architecture review of the diff, plus the security audit when network/storage/auth/DI changed |

Agents (`.claude/agents/`), used by the commands or directly:

| Agent | Use for |
|---|---|
| `feature-scaffolder` | New feature, screen, cubit or module |
| `flutter-test-writer` | Cubit, repository, widget and golden tests in the kit's style |
| `architecture-reviewer` | Read-only review of a diff against these rules |
| `starter-kit-security-auditor` | Read-only audit of network, logging, storage, auth, DI changes |
| `ui-designer` | Design recommendation first, then the Flutter UI |
| `ui-reviewer` | Design critique and WCAG AA audit of Flutter widgets |
| `migration-porter` | Porting an existing app onto this kit with identical behaviour |

Plugins declared in `.claude/settings.json` add more agents: from
`pr-review-toolkit`, `silent-failure-hunter` (swallowed errors, empty
catches), `pr-test-analyzer` (test gaps in a PR), `type-design-analyzer`
and `code-simplifier`; from `feature-dev`, `code-explorer` and
`code-architect` for planning a large feature. Use them alongside the
project agents, not instead of them: the project agents know this kit's
rules.

Skills, by task:

| Task | Skill |
|---|---|
| Anything in `lib/` (features, DI, routing, network, storage) | `flutter-starter-kit-conventions` (in `.claude/skills/`) |
| Any UI: new screen, widget, polish, "make it look better" | `flutter-expressive-ui` (in `.claude/skills/`) first, then `ui-ux-pro-max` for palette/fonts, `frontend-design` for a stronger identity |
| Design tokens / a component system | `design-system` (workspace skill; its `references/token-architecture.md` applies to Flutter `ThemeExtension`s, its scripts are CSS/slides only) |
| Design review, accessibility, handoff, microcopy | `design:design-critique`, `design:accessibility-review`, `design:design-handoff`, `design:ux-copy` |
| Tests | `dart-flutter:flutter-add-widget-test`, `dart-flutter:dart-add-unit-test`, `engineering:testing-strategy` |
| Layout bugs, runtime errors | `dart-flutter:flutter-fix-layout-issues`, `dart-flutter:dart-fix-runtime-errors`, `engineering:debug` |
| Localization, JSON models, responsive layout | `dart-flutter:flutter-setup-localization`, `dart-flutter:flutter-implement-json-serialization`, `dart-flutter:flutter-build-responsive-layout` |
| Code structure questions | `graphify` |
| ADRs, README, Obsidian notes | `humanizer` before the final draft |

Skills outside `.claude/skills/` come from plugins or the user's workspace;
if one isn't available in this session, say so and continue without it.

## Environment

- Flutter is pinned in `.fvmrc`. Use the FVM SDK
  (`C:/fvm/versions/<version>/bin/flutter` on this team's Windows machines,
  or `fvm flutter`). A newer `flutter` on PATH corrupts the lockfile and
  build_runner output. `tool/verify.dart` picks the right one for you.
- On Windows, a space in the project path or the pub cache path breaks
  native-asset builds (`hive_ce_flutter` compiles zlib): set
  `PUB_CACHE=C:\pub-cache`. See `docs/QUICKSTART.md`.
- Codegen: `dart run build_runner build --delete-conflicting-outputs` after
  touching any `@freezed`, `@JsonSerializable`, or `@injectable` class.
- Commit messages: one short subject line, optionally one or two short
  sentences, no quote characters.

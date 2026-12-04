# Workflow and shared context

The short version is in `CLAUDE.md`. This file explains each tool, where
its data lives, and what to do when it isn't there.

## The loop

```
/lanjutkan  →  Obsidian  →  graphify  →  skill  →  change  →  tool/verify.dart  →  graphify update  →  Obsidian  →  /simpan-konteks
```

Every task goes through it, including one-line fixes. Skipping a step
because the task "looked small" is how earlier sessions lost context.

## Shared context across accounts

The team uses several Claude accounts on one machine. Session history does
not move between accounts, so the state of the work is kept in files that
every account reads.

| Where | What | Who writes it |
|---|---|---|
| `~/Documents/Claude Workspace/KONTEKS-AKTIF.md` | What is in progress across all projects, under 60 lines. Loaded automatically at session start by the SessionStart hook | `/simpan-konteks` |
| `~/Documents/Claude Workspace/LOG-SESI.md` | One line per session, newest first | `/simpan-konteks` |
| `~/Documents/Claude Workspace/PROYEK.md` | Every project's path and notes; add this project when it is created | once, by hand or the post-generation checklist |
| Obsidian `01 - Proyek/{{project_name}}/{{project_name}} - STATE.md` | This project's detailed state: last task, next step, open decisions, warnings, last verification result | `/simpan-konteks` |
| Obsidian `14 - Engineering Journal/` | Findings and decisions worth remembering, case studies | by hand, through `humanizer` |
| `docs/decisions/` | Decisions about this codebase (the source of truth for the project) | ADR per decision |

Machine-specific paths: everything under `~/Documents/Claude Workspace/`
is optional. If the folder is missing (another machine, CI, a new
contributor), skip those steps and say so; nothing in the build depends
on it.

### STATE note format

`/simpan-konteks` writes, and `/lanjutkan` reads, this exact shape:

```markdown
---
project: {{project_name}}
updated: YYYY-MM-DD
branch: <branch>
---

## Tugas terakhir
<one or two sentences>

## Langkah berikutnya
- <the next concrete step>

## Keputusan terbuka
- <question waiting on the user, or "tidak ada">

## Peringatan
- <"don't merge X before Y", fragile areas, or "tidak ada">

## Verifikasi terakhir
<command> → <result>, YYYY-MM-DD
```

Git is the source of truth for code state. When the note and git disagree
(the note says a PR is open, git says it was merged), trust git and fix the
note.

## Obsidian

The vault is reached through the `mcp__obsidian__*` tools. Search before
deciding anything structural: `search_simple` with the project name or the
concept, then `vault_read`. Case studies in `14 - Engineering Journal/Case
Studies/` describe past production bugs this kit already guards against;
read the relevant one before changing a guard.

Don't duplicate ADRs into the vault. The vault holds what crosses
projects or isn't formal yet.

## graphify

The code graph is per project, in `graphify-out/` (gitignored; build it
with `graphify update .`, a few seconds for a project this size).
`.graphifyignore` keeps generated Dart, platform runners, assets and
`.claude/` out of it.

| Question | Command |
|---|---|
| "How does the login flow reach the token storage?" | `graphify path "LoginPage" "HiveClient"` |
| "What uses `mapDioError`?" | `graphify query "what calls mapDioError"` |
| "Explain the session-expiry handling" | `graphify explain "SessionExpiryInterceptor"` |
| Where is the string `auth_token`? | Grep; a literal search doesn't need the graph |

Comparing with another project? Merge on demand into a scratch file:
`graphify merge-graphs ../other/graphify-out/graph.json graphify-out/graph.json --out <scratch>/merged.json`,
then pass `--graph <scratch>/merged.json` to `query`, `path` or `explain`.

## Verification

`dart run tool/verify.dart` runs the CI gates with the SDK from `.fvmrc`
and prints a PASS/FAIL summary. Quote that summary when reporting a task.
A failing step is reported as failing, with its output, not described as
"mostly working".

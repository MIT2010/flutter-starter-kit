# ADR-0017: The project ships a working layer for AI agents

## Status

Accepted

## Context

Most of the work on projects built from this kit is done with an AI
coding agent. Before this change the agent got the code and the ADRs and
nothing else. In practice that meant a few recurring problems:

- Each session re-derived where things live and how a feature is wired,
  by grepping the whole tree.
- Rules such as "presentation never imports a concrete repository" or
  "500 lines per file" lived in prose. They held only while somebody
  remembered them.
- The team works across several Claude accounts on one machine. Session
  history does not carry over between accounts, so "where were we" was
  lost at every switch unless someone wrote it down by hand.
- The workspace kept one code graph for every project together. Updating
  it took about 8.5 minutes, even with nothing changed, so it was often
  skipped and went stale.

## Decision

Every generated project carries the following.

- `CLAUDE.md` as the agent entry point (`AGENTS.md` points to it for
  other tools), with the mandatory loop: Obsidian, graphify, the right
  skill, the change, `tool/verify.dart`, `graphify update .`, write back.
- `docs/ai/`: a code map, recipes for common changes, the invariants with
  the test that guards each one, and the workflow for shared context.
- `test/architecture/`, which turns the structural rules into failing
  tests: feature shape, layer boundaries, hand-written DI, file length.
- `tool/verify.dart`, one command that runs the CI gates with the SDK
  from `.fvmrc`.
- `.claude/`, containing:
  - the project skills (`flutter-starter-kit-conventions`,
    `flutter-expressive-ui`);
  - agents for scaffolding, tests, architecture review, security audit,
    UI design, UI review and migration;
  - slash commands, including `/lanjutkan` and `/simpan-konteks`, which
    read and write the shared context;
  - hooks that print the project state at session start, format edited
    Dart files, and refresh the code graph when an agent stops;
  - the recommended plugins.
- A graphify graph per project (`graphify-out/`, gitignored), kept small
  by `.graphifyignore`. Building it takes seconds. Comparing two projects
  means merging their graphs into a scratch file on demand.

Third-party skills with no license file stay in the user's workspace and
are only referenced by name. The kit copies only skills it owns.

## Consequences

- An agent can find its way around from `CLAUDE.md` and `docs/ai/`
  without reading every file, and a broken structural rule fails CI.
- The AI layer is documentation that has to stay true. A change to a
  convention updates `CLAUDE.md`, `docs/ai/`, the skill and the agents in
  the same commit (see the kit's `docs/MAINTAINING.md`).
- Everything under `~/Documents/Claude Workspace/` and the Obsidian vault
  is optional. On a machine without them, the commands say so and carry
  on, and nothing in the build depends on them.
- The format hook costs about three seconds per edit, because it starts
  the pinned `dart`.

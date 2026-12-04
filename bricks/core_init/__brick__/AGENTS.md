# AGENTS.md

Instructions for AI coding agents live in [CLAUDE.md](CLAUDE.md). Read it
first; it applies to every agent, not only Claude.

Short version: every feature is `data/domain/presentation` and generated
with `mason make feature`; repositories return `Result<Failure, S>`; run
`dart run tool/verify.dart` and get every step to `PASS` before calling a
task done. The detailed map is under `docs/ai/`.

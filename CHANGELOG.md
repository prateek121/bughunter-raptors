# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.0.0/), and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] — 2026-12-01

### Added
- Initial release: four native editions of the BugHunter Raptors bundle.
  - **CursorHawk** — Cursor: `~/.cursor/skills`, `/`-commands, an Agent-Requested rule, and `mcp.json`.
  - **GrokFalcon** — xAI Grok Build: `~/.grok/skills`, `/cbh-*` command-skills, a router rule, and
    `config.toml` MCP.
  - **GeminiOsprey** — Google Gemini CLI: a self-contained extension (skills + command TOMLs +
    `GEMINI.md` + bundled HackerOne MCP).
  - **CodexEagle** — OpenAI Codex CLI: `~/.codex/skills`, `$cbh-*` skills, `/prompts:*`, an `AGENTS.md`
    block, and `config.toml` MCP.
- 86 Agent Skills (85 hunt/platform/recon/reporting skills + a new `bughunter-router` routing skill)
  and 16 workflow commands, shared across all editions.
- A shared converter (`build/convert.py`) that renders the commands into each tool's native format, and
  idempotent MCP-config mergers for JSON and TOML.
- Idempotent, back-up-on-write installers with `--uninstall` for every edition; HackerOne MCP vendored,
  Burp MCP opt-in.
- A full test suite (`tests/run.sh`): shell syntax, Python compile, skill frontmatter (strict YAML +
  Codex byte limit), Gemini TOML validity, converter idempotency, MCP-merge idempotency, a no-branding
  guard, and an install → re-install → uninstall lifecycle.

[Unreleased]: https://github.com/prateek121/bughunter-raptors/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/prateek121/bughunter-raptors/releases/tag/v1.0.0

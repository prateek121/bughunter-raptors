# Contributing to BugHunter Raptors

Thanks for your interest in improving BugHunter Raptors. This project packages one bug-hunting &
external red-team skill bundle natively for four agent harnesses (Cursor, Grok Build, Gemini CLI,
Codex). Contributions that add skills, fix detections, improve an edition's native integration, or
harden the installers are all welcome.

## Ground rules

- **Authorized use only.** Everything here is for assets you own or are authorized to assess. Do not
  contribute content whose only purpose is attacking third parties without authorization, weaponizing
  0-days, post-exploitation/persistence tooling, malware, or mass-targeting infrastructure. See
  [`SECURITY.md`](SECURITY.md).
- Be respectful — see the [Code of Conduct](CODE_OF_CONDUCT.md).
- By contributing you agree your work is licensed under the project's [MIT License](LICENSE).

## Project layout

```
shared/skills/      the 86 Agent Skills — the source of truth, installed by every edition
shared/commands/    the 16 workflow commands — source for the converter
shared/mcp/         the vendored HackerOne MCP server
build/              the converter (convert.py) + idempotent MCP-config mergers + installer helpers
editions/<Edition>/ per-tool installer, native context/rule, and generated command artifacts
tests/              the test suite
```

## Making changes

### Add or edit a skill
1. Create/edit `shared/skills/<name>/SKILL.md`. Required frontmatter: `name` (lowercase-hyphen, ≤64
   chars) and `description` (≤1024 **bytes** — Codex rejects longer). If a `description` contains `: `,
   the converter will quote it, but keep the source clean.
2. Skills install verbatim into every edition, so no per-tool work is needed.

### Add or edit a command
1. Edit `shared/commands/<name>.md` (markdown + `name`/`description` frontmatter).
2. Regenerate every edition's native command artifacts:
   ```bash
   python3 build/convert.py
   ```
3. Commit the regenerated files under `editions/*/generated/` together with the source change.

### Change an installer or MCP wiring
Edit `editions/<Edition>/install.sh` and/or `build/merge_mcp_*.py`. Keep installers **idempotent** and
non-destructive (back up before overwrite; never clobber a user's own skills or MCP servers).

## Before you open a PR — run the tests

```bash
bash tests/run.sh
```

This checks shell syntax, Python compile, skill frontmatter (strict YAML + Codex byte limit), Gemini
TOML validity, converter idempotency, MCP-merge idempotency, the no-branding guard, and a full
install → re-install → uninstall lifecycle in a throwaway `HOME`. Everything must be green.

`python3` (3.11+) is required; `pyyaml` is used for strict YAML if installed, otherwise a dependency-free
fallback runs.

## Commit & PR conventions

- Keep commits focused; describe the *why*.
- If you added a user-facing change, add a line under `## [Unreleased]` in [`CHANGELOG.md`](CHANGELOG.md).
- Add yourself to [`AUTHORS`](AUTHORS) in your first PR.

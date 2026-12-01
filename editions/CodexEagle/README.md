# 🦅 CodexEagle — BugHunter Raptors for Codex CLI

The BugHunter Raptors bundle, wired into **OpenAI's Codex CLI** (`codex`) native primitives: **skills**,
an **`AGENTS.md`** router block, legacy **custom prompts**, and **`config.toml` MCP servers**.

## What it installs

| Piece | Where | How Codex uses it |
|---|---|---|
| 86 knowledge skills | `~/.codex/skills/` | invoke a specific one with `$skill-name`; `/skills` picker lists them; load by topic |
| 16 `cbh-*` command-skills | `~/.codex/skills/cbh-*/` | `$cbh-hunt`, `$cbh-recon`, … (the supported, non-deprecated path) |
| 16 custom prompts | `~/.codex/prompts/` | `/prompts:hunt`, `/prompts:recon`, … (works today; Codex marks prompts deprecated in favour of skills) |
| router block | `~/.codex/AGENTS.md` | engagement frame + router, merged into every session (idempotent markers) |
| MCP (opt-in) | `~/.codex/config.toml` → `[mcp_servers.*]` | HackerOne (+ Burp) |

Both a **skill** and a **prompt** are shipped for each command: skills are the forward-looking path
(`$cbh-*`), prompts (`/prompts:*`) are the familiar slash form while they still work.

## Install

```bash
bash editions/CodexEagle/install.sh --with-mcp
```

Useful flags:

```bash
bash editions/CodexEagle/install.sh --agents                 # also mirror skills into ~/.agents/skills (shared Codex/OpenCode path)
bash editions/CodexEagle/install.sh --register-explicit      # append [[skills.config]] path entries (for builds that don't auto-scan ~/.codex/skills)
bash editions/CodexEagle/install.sh --with-mcp --h1-user USER --h1-token TOKEN
bash editions/CodexEagle/install.sh --with-mcp --with-burp --burp-jar ~/.BurpSuite/mcp-proxy/mcp-proxy-all.jar
bash editions/CodexEagle/install.sh --uninstall
```

`CODEX_HOME` is honoured (defaults to `~/.codex`).

## Verify

```bash
codex          # then inside the TUI:
/skills        # expect 86 skills + 16 cbh-*
/mcp           # expect hackerone (and burp) if you used --with-mcp
```

Describe a target to load a `hunt-*` skill by topic, or run a workflow with `$cbh-hunt` / `/prompts:hunt`.
MCP can also be wired via the CLI:

```bash
codex mcp add hackerone -- python3 /ABS/PATH/bughunter-raptors/shared/mcp/hackerone/server.py
```

## Notes

- **Codex is the strict parser.** It hard-rejects skill descriptions over 1024 bytes and invalid YAML.
  All 118 shipped frontmatters are verified ≤1024 bytes and strict-YAML-valid (the converter quotes any
  `description` containing `: `), so Codex loads them without truncation.
- Codex's exact default skills directory isn't pinned in its public docs; this installer uses
  `~/.codex/skills/`. If your Codex build doesn't auto-discover it, re-run with `--register-explicit` to
  add `[[skills.config]]` path entries, or with `--agents` to also populate `~/.agents/skills/`.
- The `AGENTS.md` block is wrapped in `<!-- BEGIN/END BUGHUNTER-RAPTORS -->` markers, so re-running
  refreshes it in place and `--uninstall` strips exactly that block, leaving the rest of your global
  `AGENTS.md` intact. Codex's default `project_doc_max_bytes` is 32 KiB — the block is ~2 KB.

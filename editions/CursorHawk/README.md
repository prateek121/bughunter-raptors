# 🦅 CursorHawk — BugHunter Raptors for Cursor

The BugHunter Raptors bundle, wired into **Cursor's** native primitives: **Agent Skills**, **custom
commands**, a **project/user rule**, and **`mcp.json`**.

## What it installs

| Piece | Where | How Cursor uses it |
|---|---|---|
| 86 Agent Skills | `~/.cursor/skills/` | auto-load by `description` as you work (Cursor reads `SKILL.md` natively) |
| 16 commands | `~/.cursor/commands/` | type `/` in Agent chat → `/hunt`, `/recon`, `/report`, … |
| `bughunter-router` rule | `~/.cursor/rules/bughunter-router.mdc` | an **Agent-Requested** rule — pulled in whenever you describe a security task |
| MCP (opt-in) | `~/.cursor/mcp.json` | HackerOne (+ Burp) MCP servers |

## Install

```bash
bash editions/CursorHawk/install.sh --with-mcp
```

Useful flags:

```bash
bash editions/CursorHawk/install.sh --project /path/to/repo      # install into that repo's .cursor/ instead of ~/.cursor
bash editions/CursorHawk/install.sh --with-mcp --h1-user USER --h1-token TOKEN
bash editions/CursorHawk/install.sh --with-mcp --with-burp --burp-jar ~/.BurpSuite/mcp-proxy/mcp-proxy-all.jar
bash editions/CursorHawk/install.sh --uninstall
```

## Verify

1. Restart Cursor (or reload the window) so it rescans skills/commands.
2. In Agent chat, type `/` — you should see the 16 commands.
3. Describe a target in plain English — e.g. *"test this endpoint for SSRF"* — and watch the matching
   `hunt-ssrf` skill load by itself.
4. If you enabled MCP: **Cursor Settings → MCP** should list `hackerone` (and `burp`).

## Notes

- **Skills are the main event.** Cursor loads `SKILL.md` from `~/.cursor/skills/` (and `.cursor/skills`
  / `.agents/skills`). Setting `disable-model-invocation: true` in a skill makes it behave like a manual
  slash command; these skills keep auto-invocation on so they load by topic.
- **Commands run as guided workflows** — Cursor executes their shell blocks through its own terminal
  with your approval. The deterministic `cbh`/engine backing is not present (see the top-level README).
- The router rule is **Agent-Requested** (`alwaysApply: false` + a description): Cursor pulls it in when
  the task matches, so it doesn't bloat every unrelated chat.

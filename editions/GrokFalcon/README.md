# 🦅 GrokFalcon — BugHunter Raptors for Grok Build

The BugHunter Raptors bundle, wired into **xAI's Grok Build CLI** (`grok`) native primitives:
**skills**, **rules**, and **`config.toml` MCP servers**. Grok Build has first-class skills — this is
the closest-to-native of the four ports.

## What it installs

| Piece | Where | How Grok uses it |
|---|---|---|
| 86 knowledge skills | `~/.grok/skills/` | auto-match your prompt against each skill's `description` / `when-to-use` |
| 16 `cbh-*` command-skills | `~/.grok/skills/cbh-*/` | user-invocable slash commands: `/cbh-hunt`, `/cbh-recon`, … (`disable-model-invocation: true`) |
| `bughunter-raptors` rule | `~/.grok/rules/bughunter-raptors.md` | loaded as a project instruction file for every session |
| MCP (opt-in) | `~/.grok/config.toml` → `[mcp_servers.*]` | HackerOne (+ Burp) |

The 16 workflow commands are shipped as **skills** (not legacy `commands/*.md`) because Grok's skill
format is the documented path for anything that takes an argument (`argument-hint`), and skills get both
auto- and manual (`/name`) invocation.

## Install

```bash
bash editions/GrokFalcon/install.sh --with-mcp
```

Useful flags:

```bash
bash editions/GrokFalcon/install.sh --project /path/to/repo      # install into <repo>/.grok instead of ~/.grok
bash editions/GrokFalcon/install.sh --with-mcp --h1-user USER --h1-token TOKEN
bash editions/GrokFalcon/install.sh --with-mcp --with-burp --burp-jar ~/.BurpSuite/mcp-proxy/mcp-proxy-all.jar
bash editions/GrokFalcon/install.sh --uninstall
```

`GROK_HOME` is honoured (defaults to `~/.grok`).

## Verify

```bash
grok inspect           # lists discovered skills, rules, and MCP servers
```

You should see the 86 skills + 16 `cbh-*` (source `user`), the `bughunter-raptors` rule, and the
`hackerone` MCP server. Then describe a target — matched skills auto-load — or run `/cbh-hunt acme.com`.

MCP can also be added via the CLI instead of the installer:

```bash
grok mcp add hackerone -- python3 /ABS/PATH/bughunter-raptors/shared/mcp/hackerone/server.py
```

## Notes

- Grok de-dups skills by `name` across its search path (`./.grok` → repo → `~/.grok` → bundled), so a
  project copy overrides a user copy cleanly.
- Grok also scans `.cursor/skills` and `.agents/skills` in compatibility mode — so if you've installed
  another edition, Grok may discover those too (harmless; same skills).
- MCP tool names appear as `hackerone__<tool>` / `burp__<tool>`. stderr logs land in
  `~/.grok/logs/mcp/<server>.stderr.log`.

# 🦅 GeminiOsprey — BugHunter Raptors for Gemini CLI

The BugHunter Raptors bundle, packaged as a **single self-contained Gemini CLI extension**
(`bughunter-osprey`) that bundles skills + commands + context + a vendored MCP server — the cleanest way
to ship everything to Gemini in one unit.

## What it installs

Everything lands under `~/.gemini/extensions/bughunter-osprey/`:

| Piece | In the extension | How Gemini uses it |
|---|---|---|
| `gemini-extension.json` | manifest | declares the extension, its `mcpServers`, and optional HackerOne settings |
| `GEMINI.md` | context | the engagement frame + router, loaded with the extension |
| 86 Agent Skills | `skills/` | auto-load by `description` (`skills/<name>/SKILL.md`) |
| 16 commands | `commands/*.toml` | `/hunt`, `/recon`, `/report`, … (args via `{{args}}`, shell via `!{…}`) |
| HackerOne MCP | `mcp/hackerone/` | bundled and referenced via `${extensionPath}` — fully portable |

## Install

```bash
bash editions/GeminiOsprey/install.sh
```

Useful flags:

```bash
bash editions/GeminiOsprey/install.sh --h1-user USER --h1-token TOKEN   # bake HackerOne creds into the manifest
bash editions/GeminiOsprey/install.sh --link                           # also run `gemini extensions link` (dev mode)
bash editions/GeminiOsprey/install.sh --with-burp --burp-jar ~/.BurpSuite/mcp-proxy/mcp-proxy-all.jar   # add Burp to ~/.gemini/settings.json
bash editions/GeminiOsprey/install.sh --uninstall
```

The installer **copy-installs** the extension, so it works even if the `gemini` binary isn't on PATH yet
— the extension loads as soon as you install Gemini CLI. `GEMINI_HOME` is honoured (defaults to
`~/.gemini`).

## Verify

```bash
gemini extensions list        # expect: bughunter-osprey
```

In an interactive `gemini` session: type `/` to see the commands, run `/memory show` to confirm the
`GEMINI.md` context is loaded, and describe a target to watch a `hunt-*` skill auto-load.

## Notes

- **Burp lives in `~/.gemini/settings.json`, not the extension** — an extension manifest can't carry an
  external jar path cleanly, and a broken MCP entry would fail the whole extension load. `--with-burp`
  writes it to your settings instead. HackerOne is bundled inside the extension and works with no key
  (public tools); add creds with `--h1-user/--h1-token` to unlock private-program tools.
- Extension commands have the lowest precedence; on a name clash with a built-in, Gemini prefixes them
  (e.g. `/bughunter-osprey.report`).
- Shell blocks in a command are proposed through Gemini's `!{…}` mechanism and **ask before running**.

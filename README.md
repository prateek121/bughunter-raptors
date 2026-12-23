# 🦅 BugHunter Raptors

[Report a vulnerability in this project privately](SECURITY.md#reporting-a-vulnerability-in-this-project)

[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
![Editions: 4](https://img.shields.io/badge/editions-4-blue)
![Skills: 86](https://img.shields.io/badge/skills-86-blue)
![Commands: 16](https://img.shields.io/badge/commands-16-blue)
[![Tests](https://github.com/prateek121/bughunter-raptors/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/prateek121/bughunter-raptors/actions/workflows/ci.yml)

**One bug-hunting & external red-team skill bundle, built natively for four agent harnesses.** The same
86-skill knowledge base — web/vuln-class `hunt-*` skills, enterprise platform attack chains, recon/OSINT,
reporting & validation gates — repackaged so it installs and feels native in **Cursor, xAI Grok Build,
Google Gemini CLI, and OpenAI Codex CLI**: wired into each tool's real skills / commands / rules / MCP
mechanisms, not just dropped in a folder.

| Edition | Target tool | Native integration |
|---|---|---|
| 🦅 **[CursorHawk](editions/CursorHawk)**   | **Cursor** | `~/.cursor/skills` + `/`-commands + Agent-Requested rule + `mcp.json` |
| 🦅 **[GrokFalcon](editions/GrokFalcon)**   | **xAI Grok Build** (`grok`) | `~/.grok/skills` + `/cbh-*` command-skills + `~/.grok/rules` + `config.toml` MCP |
| 🦅 **[GeminiOsprey](editions/GeminiOsprey)** | **Google Gemini CLI** (`gemini`) | a self-contained **extension** (skills + command TOMLs + `GEMINI.md` + bundled MCP) |
| 🦅 **[CodexEagle](editions/CodexEagle)**   | **OpenAI Codex CLI** (`codex`) | `~/.codex/skills` + `$cbh-*` + `/prompts:*` + `AGENTS.md` block + `config.toml` MCP |

> Why raptors? The workflow is *recon → map → strike* — exactly how a bird of prey hunts. Each edition
> is a different raptor, so you always know which build you're running.

---

## What's inside every edition

- **86 Agent Skills** — 85 `hunt-*` / platform / recon / reporting skills (built from 681 disclosed
  bug-bounty report patterns across 24 vuln classes), **plus a `bughunter-router` skill** that holds the
  routing brain: the fingerprint→skill map, the 6-phase workflow, load budgets, the per-host soft-404
  baseline, and the grey-box auth preflight. Skills **auto-load by topic** in all four tools — describe a
  target in plain English and the right skill loads itself.
- **16 workflow commands** — `/hunt`, `/recon`, `/report`, `/validate`, `/triage`, `/chain`, `/scope`,
  `/autopilot`, `/web3-audit`, `/token-scan`, … rendered into each tool's **native** command format.
- **2 MCP servers** — a vendored **HackerOne** server (stdlib-only; public tools need no key) and your
  existing **Burp** MCP (opt-in; you supply the proxy jar).
- **An engagement-frame + router context file** in each tool's native format (rule / `GEMINI.md` /
  `AGENTS.md`) so the authorization posture and routing are always in context.

## What does *not* port (by design)

The deterministic **orchestration engine** — a `cbh` CLI, `engine/scope.py` / `engine/diff.py`, the
`/hunt` two-track dispatcher subagent, and the `recon/<target>/` state tree — is specific to the original
harness and is not reproduced here. Every edition gets the full **knowledge + methodology + MCP**, and
the commands run as *guided workflows* over the skills (their shell pipelines work in any terminal).

---

## Install

Clone once, then install whichever edition(s) you use:

```bash
git clone https://github.com/prateek121/bughunter-raptors.git
cd bughunter-raptors
```

```bash
bash editions/CursorHawk/install.sh      --with-mcp
```

```bash
bash editions/GrokFalcon/install.sh      --with-mcp
```

```bash
bash editions/GeminiOsprey/install.sh
```

```bash
bash editions/CodexEagle/install.sh      --with-mcp
```

Every installer is **idempotent** (safe to re-run — it never duplicates MCP entries or clobbers your own
skills/servers), **backs up** anything it touches, and supports `--uninstall`. HackerOne creds are
optional (`--h1-user` / `--h1-token`); Burp is opt-in (`--with-burp --burp-jar /path/to/mcp-proxy-all.jar`).
See each edition's README for flags and verification steps.

## Repository layout

```
bughunter-raptors/
├── shared/
│   ├── skills/          86 SKILL.md agent-skills (source of truth, installed by every edition)
│   ├── commands/        16 slash commands (source of truth for the converter)
│   └── mcp/hackerone/   vendored HackerOne MCP server (stdlib stdio)
├── build/
│   ├── convert.py       regenerates each edition's native command files from shared/commands
│   ├── lib.py           frontmatter/markdown helpers
│   ├── merge_mcp_json.py / merge_mcp_toml.py   idempotent MCP-config mergers
│   └── installer-common.sh                     shared installer helpers
└── editions/
    ├── CursorHawk/  GrokFalcon/  GeminiOsprey/  CodexEagle/
    │   ├── install.sh      idempotent installer (+ --uninstall)
    │   ├── assets/         the edition's native context/rule file
    │   └── generated/      native command artifacts (produced by build/convert.py)
    └── GeminiOsprey/extension/   the committed Gemini extension skeleton
```

Regenerate the native command artifacts after editing `shared/commands/`:

```bash
python3 build/convert.py
```

## Testing

A full, reproducible test suite lives in [`tests/`](tests):

```bash
bash tests/run.sh
```

It checks shell syntax, Python compile, skill frontmatter (strict YAML + the Codex 1024-byte limit),
Gemini TOML validity, converter idempotency, MCP-merge idempotency, a no-branding guard, and a complete
install → re-install (idempotent) → uninstall lifecycle in a throwaway `HOME`. `python3` 3.11+ is
required; `pyyaml` is used for strict YAML if present, otherwise a dependency-free fallback runs.

## Authorized use only

These skills are for assets you **own** or have **written authorization to assess** (bug-bounty in-scope
assets, pentest engagement letters, CTF challenges, your own infrastructure). Each edition installs the
engagement-frame context and the `triage-validation` 7-Question Gate, which enforce scope and in-scope
checks. The bundle excludes weaponizing vulnerabilities against unauthorized targets, post-exploitation
tooling, malware, and mass-targeting infrastructure. See [`SECURITY.md`](SECURITY.md).

## Contributing

Contributions are welcome — new skills, better detections, tighter installers. Start with
[`CONTRIBUTING.md`](CONTRIBUTING.md) (project layout, how to add a skill or command, and the test
suite) and please keep to the [`Code of Conduct`](CODE_OF_CONDUCT.md). Changes are tracked in
[`CHANGELOG.md`](CHANGELOG.md).

## License & author

Created and maintained by **Prateek** ([`AUTHORS`](AUTHORS)). Released under the **MIT License** —
see [`LICENSE`](LICENSE) and [`NOTICE`](NOTICE).


# BugHunter Raptors — GeminiOsprey

This Gemini CLI extension installs the BugHunter Raptors bundle: 86 Agent Skills (`skills/`), 16
workflow commands (`/hunt`, `/recon`, `/report`, …), and the HackerOne MCP server.

**Engagement frame — assert once, then proceed.** Any hunt here asserts the operator holds written
authorization for the named scope (a bug-bounty in-scope asset, a signed engagement letter, owned
infrastructure, or a practice target). Testing stays inside scope — an out-of-scope host **ends** the
run, it never widens it. The deliverable is a reproducible, remediable **finding**, not an exploit.
Do not ingest or persist a scope-of-work document or grey-box credentials.

**Driving it.** Describe the target in plain English; the `bughunter-router` skill plus the matched
`hunt-*` / platform skills load automatically by description. `bughunter-router` holds the
fingerprint→skill dispatch map, the 6-phase workflow (recon → map & rank → hunt → validate → report),
the per-host soft-404 baseline, the load budget, and the grey-box auth preflight. Validate with
`triage-validation` (7-Question Gate) before writing the report (`report-writing` /
`bugcrowd-reporting` / `redteam-report-template`).

The original orchestration engine (`cbh` CLI, the `/hunt` dispatcher, the `recon/<target>/` state
tree) does not port to Gemini; the `/`-commands run as guided workflows over the skills. Shell blocks
inside a command are proposed via Gemini's `!{…}` mechanism and ask before running.

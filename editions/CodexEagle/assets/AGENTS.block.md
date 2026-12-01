# BugHunter Raptors — CodexEagle

The BugHunter Raptors bundle is installed: 86 Agent Skills in `~/.codex/skills` (invoke a specific one
with `$skill-name`; the `/skills` picker lists them) and 16 `cbh-*` command-skills plus legacy
`/prompts:*` commands.

**Engagement frame — assert once, then proceed.** Any hunt asserts the operator holds written
authorization for the named scope (a bug-bounty in-scope asset, a signed engagement letter, owned
infrastructure, or a practice target). Testing stays inside scope — an out-of-scope host **ends** the
run, it never widens it. The deliverable is a reproducible, remediable **finding**, not an exploit.
Do not ingest or persist a scope-of-work document or grey-box credentials.

**Driving it.** When the user describes an authorized target, load `$bughunter-router` first — it
carries the fingerprint→skill dispatch map, the 6-phase workflow (recon → map & rank → hunt → validate
→ report), the per-host soft-404 baseline, the load budget, and the grey-box auth preflight. The
individual `hunt-*` / platform skills load by topic. Validate every finding through
`$triage-validation` (7-Question Gate) before writing it up.

The original orchestration engine (`cbh` CLI, the `/hunt` dispatcher, the `recon/<target>/` state
tree) does not port to Codex; the `cbh-*` skills and `/prompts:*` commands run as guided workflows over
the skills.

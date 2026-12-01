# BugHunter Raptors — GrokFalcon

The BugHunter Raptors bundle is installed in this Grok workspace: 86 Agent Skills in
`skills/` and 16 `/cbh-*` command-skills. `grok inspect` lists them.

**Engagement frame (assert once, then proceed).** Any hunt here asserts the operator holds written
authorization for the named scope — a bug-bounty in-scope asset, a signed engagement letter, owned
infrastructure, or a practice target. Testing stays inside scope; an out-of-scope host **ends** the
run, it never widens it. The deliverable is a reproducible, remediable **finding**, not an exploit.
Do not ingest or persist a scope-of-work document or grey-box credentials.

**How to drive it.** Describe the target in plain English; the `bughunter-router` skill and the matched
`hunt-*` / platform skills load automatically by description. `bughunter-router` carries the
fingerprint→skill dispatch map, the 6-phase workflow (recon → map & rank → hunt → validate → report),
the per-host soft-404 baseline, load budgets, and the grey-box auth preflight. Validate every finding
through `triage-validation` (7-Question Gate) before writing it up with `report-writing` /
`bugcrowd-reporting` / `redteam-report-template`.

The original orchestration engine (`cbh` CLI, the `/hunt` dispatcher, the `recon/<target>/` state
tree) does not port and is not present here; the `/cbh-*` commands run as guided workflows over the
skills.

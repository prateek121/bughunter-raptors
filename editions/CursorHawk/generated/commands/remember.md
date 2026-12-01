# /remember

> **Guided workflow.** The deterministic backing for this command (a `cbh` CLI, `engine/scope.py`, `engine/diff.py`, the `/hunt` dispatcher and the `recon/<target>/` state tree) belongs to the original engine and is **not** present here. Run it as a guided workflow: the shell pipelines below work in any terminal, and the `hunt-*` skills it names auto-load by topic in this harness. Scope discipline and the `triage-validation` 7-Question Gate still apply.

**Arguments for this run:** whatever you type after `/remember` (this harness exposes it as the text following the command).


> **Capture is opt-in.** During an engine/autopilot run started with `--use-memory`,
> every confirmed finding is written to the ledger
> (`~/.bughunter/memory/findings.jsonl`) with no action from you. **A default
> run (no `--use-memory`) persists nothing target-identifying across engagements** —
> that is the data-isolation default. `/remember` is only for adding an **optional
> manual note** — a technique detail or follow-up idea — that automatic capture would
> not include.

## Usage

```
/remember   # then describe the note; it is appended to the target's rollup
```

## What It Is Not

This is no longer the primary way findings enter memory — the engine captures those
deterministically. Use it sparingly for human context.

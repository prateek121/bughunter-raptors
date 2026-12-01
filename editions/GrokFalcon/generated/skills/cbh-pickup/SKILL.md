---
name: cbh-pickup
description: "Pick up a previous hunt on a target — shows hunt history and untested surface from the autopilot ledger. Usage: /pickup target.com"
user-invocable: true
disable-model-invocation: true
argument-hint: "<target | finding | path>"
---

# /pickup

> **Guided workflow.** The deterministic backing for this command (a `cbh` CLI, `engine/scope.py`, `engine/diff.py`, the `/hunt` dispatcher and the `recon/<target>/` state tree) belongs to the original engine and is **not** present here. Run it as a guided workflow: the shell pipelines below work in any terminal, and the `hunt-*` skills it names auto-load by topic in this harness. Scope discipline and the `triage-validation` 7-Question Gate still apply.

**Arguments for this run:** whatever you type after `/pickup` (this harness exposes it as `/cbh-pickup <args>`).


Pick up where you left off on a target.

> **Renamed from `/resume`** — `/resume` is a command reserved in some harnesses.

## What This Does

1. Reads the target rollup from `~/.bughunter/memory/targets/<host>.json`.
2. Shows hunt history (sessions, last seen, tech stack).
3. Lists confirmed findings and the endpoints already tested.

## Usage

```
/pickup target.com
```

## Implementation

The agent reads the rollup directly:

```bash
python3 -c "import sys; sys.path.insert(0,'engine'); import memory, json; print(json.dumps(memory.rollup('target.com'), indent=2))"
```

## If No Previous Hunt

```
No ledger data for target.com. Run /recon then /autopilot target.com --use-memory first (a default autopilot writes nothing to the ledger).
```

> **Note — cross-engagement recall is opt-in.** The target rollup `/pickup` reads
> is written only when the engine ran with `--use-memory`. A **default** engine run
> intentionally persists **nothing** target-identifying across engagements (no
> hostnames, URLs, or findings pooled), so `/pickup` will show no prior data for it.
> Re-run with `--use-memory` when you deliberately want persistent per-target recall.

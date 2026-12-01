---
name: cbh-autopilot
description: "Run autonomous hunt loop on a target — scope check → recon → rank surface → hunt → validate → report with configurable checkpoints. Usage: /autopilot target.com [--paranoid|--normal|--yolo]"
user-invocable: true
disable-model-invocation: true
argument-hint: "<target | finding | path>"
---

# /autopilot

> **Guided workflow.** The deterministic backing for this command (a `cbh` CLI, `engine/scope.py`, `engine/diff.py`, the `/hunt` dispatcher and the `recon/<target>/` state tree) belongs to the original engine and is **not** present here. Run it as a guided workflow: the shell pipelines below work in any terminal, and the `hunt-*` skills it names auto-load by topic in this harness. Scope discipline and the `triage-validation` 7-Question Gate still apply.

**Arguments for this run:** whatever you type after `/autopilot` (this harness exposes it as `/cbh-autopilot <args>`).


Autonomous hunt loop with deterministic scope safety and configurable checkpoints.

## Usage

```
/autopilot target.com                    # default: --paranoid mode
/autopilot target.com --normal           # batch checkpoint after validation
/autopilot target.com --yolo             # minimal checkpoints (still requires report approval)
/autopilot target.com --quick            # fast surface scan, fewer checks, lower token use
/autopilot targets.txt                   # multiple targets — one domain per line in the file
```

## Session Isolation (Important)

**Start a fresh agent session per target.** The agent accumulates context across a session —
testing multiple targets in one session causes cross-contamination where findings, payloads,
and tech stack assumptions from target A bleed into target B.

Best practice:
```bash
# Terminal 1: target A
agent  →  /autopilot targetA.com

# Terminal 2: target B (separate process)
agent  →  /autopilot targetB.com
```

If you must test multiple targets in one session, run `/pickup target.com` at the start of
each target switch to reload the correct context.

## Token Optimization

Use `--quick` for faster, lower-cost scans (skips deep fuzzing and extended nuclei templates):
```
/autopilot target.com --quick    # ~40% fewer tokens, covers main attack surface
/hunt target.com --vuln-class idor   # single bug class — lowest token use
```

For long hunts, run `/compact` (if your harness has it) periodically to compress context
without losing findings.

## What This Does

Runs the full hunt cycle without stopping for approval at each step:

```
1. SCOPE     Load and confirm program scope
2. RECON     Run recon (or use cached if < 7 days old)
3. RANK      Prioritize attack surface (deterministic engine ranking)
4. HUNT      Test P1 endpoints systematically
5. VALIDATE  7-Question Gate on findings
6. REPORT    Draft reports for validated findings
7. CHECKPOINT  Present to human for review
```

## Safety Guarantees

- **Every URL** is checked against the scope allowlist before any request
- **Reports are NEVER auto-submitted** — always requires explicit approval
- **PUT/DELETE/PATCH** require human approval in --yolo mode (safe methods only)
- **Circuit breaker** stops hammering if 5 consecutive 403/429/timeout on same host
- **Rate limited** at 1 req/sec (testing) and 10 req/sec (recon)

## Checkpoint Modes

| Mode | When it stops | Best for |
|---|---|---|
| `--paranoid` | Every finding + partial signal | New targets, learning the surface |
| `--normal` | After validation batch | Systematic coverage |
| `--yolo` | After full surface exhausted | Familiar targets, experienced hunters |

## Ledger memory (token saving)

The autonomous loop can consult the **autopilot ledger** to skip provably-wasteful agent
calls — an item already **confirmed** on a prior run (carried forward, not re-tested) or a
vuln_class with strong **negative** history on this tech stack (`dead-class`).

- **`--paranoid` (default) / `--normal`:** memory is **off** — full coverage, no skips.
- **`--quick` / `--yolo`:** the command passes `--use-memory` to the engine — skips on.
- A vuln_class never hunted on this stack is **never** skipped, and every skip is logged
  (`hunt: skipped via ledger (...)`). Coverage is never silently reduced.
- Capture is automatic only when memory is on (`--quick`/`--yolo`, which pass
  `--use-memory`); a default run writes nothing to the ledger. Manage size with `/memory-gc`.

## After Autopilot

- Run `/remember` to log successful patterns to hunt memory
- Run `/pickup target.com` next time to pick up where you left off (only finds data from runs with memory on)
- Check the ledger (`~/.bughunter/memory/findings.jsonl`) or run `/memory-gc` for its size

> **Cross-engagement persistence is opt-in (`--use-memory`).** By default the engine
> pools **nothing** target-identifying across engagements; the ledger (and so `/pickup`)
> is populated only on runs started with `--use-memory`. For leak-proof cross-target
> learning without storing any host/URL, use `--use-metrics` (generic hit-rate
> counters keyed by tech-stack + vuln-class only).

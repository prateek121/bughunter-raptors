#!/usr/bin/env python3
"""BugHunter Raptors — command converter.

Reads the slash commands in ../shared/commands and emits each edition's NATIVE
command format into editions/<Edition>/generated/:

  CursorHawk    .cursor/commands/<name>.md          (Cursor custom commands)
  GrokFalcon    .grok/skills/cbh-<name>/SKILL.md     (Grok command-as-skill, /name invocable)
  GeminiOsprey  commands/<name>.toml                 (Gemini custom command TOML)
  CodexEagle    prompts/<name>.md  + skills/cbh-<name>/SKILL.md

The 85 agent-skills port verbatim (they are already SKILL.md) and are copied by
each edition's installer from ../shared/skills, so they are NOT regenerated here.
This script also writes shared/skills-manifest.json and a Codex-strict report.

Pure stdlib. Run: python3 build/convert.py
"""
from __future__ import annotations

import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

import lib  # noqa: E402

SHARED = os.path.join(ROOT, "shared")
COMMANDS = os.path.join(SHARED, "commands")
SKILLS = os.path.join(SHARED, "skills")
EDITIONS = os.path.join(ROOT, "editions")

CODEX_DESC_LIMIT = 1024  # Codex hard-rejects skill descriptions over 1024 chars.


def fresh(path: str) -> str:
    if os.path.isdir(path):
        shutil.rmtree(path)
    os.makedirs(path, exist_ok=True)
    return path


def arg_hint_for(doc: lib.Doc, token: str) -> str:
    """Human-readable arg hint using each tool's placeholder convention."""
    return (
        f"whatever you type after `/{doc.name}` "
        f"(this harness exposes it as {token})."
    )


# ----------------------------------------------------------------------------- Cursor
def build_cursor(cmds: list[lib.Doc]) -> int:
    out = fresh(os.path.join(EDITIONS, "CursorHawk", "generated", "commands"))
    for d in cmds:
        hint = arg_hint_for(d, "the text following the command")
        text = lib.preamble(d, hint) + "\n\n" + d.body + "\n"
        with open(os.path.join(out, f"{d.name}.md"), "w", encoding="utf-8") as f:
            f.write(text)
    return len(cmds)


# ----------------------------------------------------------------------------- Grok Build
def _command_skill(d: lib.Doc, token: str) -> str:
    """Render a command as a user-invocable, model-non-invocable skill.

    Works for Grok Build and Codex, which both recommend skills over legacy
    command files for anything that takes arguments.
    """
    hint = arg_hint_for(d, token)
    fm = (
        "---\n"
        f"name: cbh-{d.name}\n"
        f"description: {lib.yaml_dq(d.description)}\n"
        "user-invocable: true\n"
        "disable-model-invocation: true\n"
        'argument-hint: "<target | finding | path>"\n'
        "---\n\n"
    )
    return fm + lib.preamble(d, hint) + "\n\n" + d.body + "\n"


def build_grok(cmds: list[lib.Doc]) -> int:
    base = fresh(os.path.join(EDITIONS, "GrokFalcon", "generated", "skills"))
    for d in cmds:
        sd = os.path.join(base, f"cbh-{d.name}")
        os.makedirs(sd, exist_ok=True)
        with open(os.path.join(sd, "SKILL.md"), "w", encoding="utf-8") as f:
            f.write(_command_skill(d, "`/cbh-" + d.name + " <args>`"))
    return len(cmds)


# ----------------------------------------------------------------------------- Gemini CLI
def build_gemini(cmds: list[lib.Doc]) -> int:
    out = fresh(os.path.join(EDITIONS, "GeminiOsprey", "generated", "commands"))
    for d in cmds:
        hint = arg_hint_for(d, "{{args}}")
        prompt_body = (
            lib.preamble(d, hint)
            + "\n\nIf the user supplied arguments, treat them as the target/scope: {{args}}\n\n"
            + d.body
            + "\n"
        )
        toml = (
            f"# BugHunter Raptors - GeminiOsprey :: /{d.name}\n"
            f"description = \"{lib.toml_escape_basic(d.description)[:1000]}\"\n"
            f"prompt = {lib.toml_multiline(prompt_body)}\n"
        )
        with open(os.path.join(out, f"{d.name}.toml"), "w", encoding="utf-8") as f:
            f.write(toml)
    return len(cmds)


# ----------------------------------------------------------------------------- Codex CLI
def build_codex(cmds: list[lib.Doc]) -> int:
    # (a) legacy custom prompts (work today; deprecated in favour of skills)
    pout = fresh(os.path.join(EDITIONS, "CodexEagle", "generated", "prompts"))
    for d in cmds:
        hint = arg_hint_for(d, "$ARGUMENTS")
        fm = (
            "---\n"
            f"description: {lib.yaml_dq(d.description[:1000])}\n"
            'argument-hint: "<target | finding | path>"\n'
            "---\n\n"
        )
        body = (
            lib.preamble(d, hint)
            + "\n\nArguments passed to this prompt: $ARGUMENTS\n\n"
            + d.body
            + "\n"
        )
        with open(os.path.join(pout, f"{d.name}.md"), "w", encoding="utf-8") as f:
            f.write(fm + body)
    # (b) the same commands as native skills ($cbh-<name>), the supported path
    sout = fresh(os.path.join(EDITIONS, "CodexEagle", "generated", "skills"))
    for d in cmds:
        sd = os.path.join(sout, f"cbh-{d.name}")
        os.makedirs(sd, exist_ok=True)
        with open(os.path.join(sd, "SKILL.md"), "w", encoding="utf-8") as f:
            f.write(_command_skill(d, "`$cbh-" + d.name + "`"))
    return len(cmds)


# ----------------------------------------------------------------------------- skills audit
def audit_skills() -> dict:
    skills = lib.load_skills(SKILLS)
    manifest = []
    over = []
    for s in skills:
        blen = len(s.description.encode("utf-8"))
        manifest.append({"name": s.name, "description": s.description, "desc_bytes": blen,
                         "extra_keys": [k for k in s.frontmatter if k not in ("name", "description")]})
        if blen > CODEX_DESC_LIMIT:
            over.append((s.name, blen))
    report = {"skill_count": len(skills), "codex_over_limit": over}
    with open(os.path.join(SHARED, "skills-manifest.json"), "w", encoding="utf-8") as f:
        json.dump({"generated_by": "build/convert.py", "skills": manifest}, f, indent=2)
    return report


def main() -> int:
    cmds = lib.load_commands(COMMANDS)
    for d in cmds:
        d.body = lib.dedupe_h1(d.body, d.name)
    n_cur = build_cursor(cmds)
    n_grok = build_grok(cmds)
    n_gem = build_gemini(cmds)
    n_cod = build_codex(cmds)
    rep = audit_skills()
    print(f"commands converted: {len(cmds)}")
    print(f"  CursorHawk   .cursor/commands/*.md           -> {n_cur}")
    print(f"  GrokFalcon   .grok/skills/cbh-*/SKILL.md      -> {n_grok}")
    print(f"  GeminiOsprey commands/*.toml                 -> {n_gem}")
    print(f"  CodexEagle   prompts/*.md + skills/cbh-*      -> {n_cod}")
    print(f"skills audited: {rep['skill_count']}")
    if rep["codex_over_limit"]:
        print("  WARNING: descriptions over Codex 1024-byte limit:")
        for name, blen in rep["codex_over_limit"]:
            print(f"    {name}: {blen}")
    else:
        print("  all skill descriptions <= 1024 bytes (Codex-safe)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

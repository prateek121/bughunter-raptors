#!/usr/bin/env python3
"""BugHunter Raptors — build validation tests (pure stdlib).

Checks that every edition's artifacts are well-formed and that the build is
reproducible and unbranded. Run via `tests/run.sh` or directly:

    python3 tests/validate.py

Exit code 0 = all checks passed, 1 = at least one failed.
"""
from __future__ import annotations

import glob
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKILLS = os.path.join(ROOT, "shared", "skills")
COMMANDS = os.path.join(ROOT, "shared", "commands")
CODEX_LIMIT = 1024

try:
    import tomllib
except ModuleNotFoundError:  # pragma: no cover
    tomllib = None
try:
    import yaml  # type: ignore
    HAVE_YAML = True
except ModuleNotFoundError:
    HAVE_YAML = False

_results: list[tuple[bool, str]] = []


def check(cond: bool, label: str, detail: str = "") -> None:
    _results.append((bool(cond), label + (f" — {detail}" if detail and not cond else "")))


def _frontmatter(path: str):
    t = open(path, encoding="utf-8").read()
    if not t.startswith("---"):
        return None, ""
    end = t.find("\n---", 3)
    return (t[3:end], t) if end != -1 else (None, t)


def test_skill_frontmatter() -> None:
    files = glob.glob(f"{SKILLS}/*/SKILL.md") + glob.glob(f"{ROOT}/editions/*/generated/skills/*/SKILL.md")
    bad_yaml, missing, oversize, unquoted = [], [], [], []
    for f in files:
        fm, _ = _frontmatter(f)
        if fm is None:
            missing.append(f)
            continue
        mname = re.search(r"^name:\s*(.+)$", fm, re.M)
        mdesc = re.search(r"^description:\s*(.+)$", fm, re.M)
        if not mname or not mdesc:
            missing.append(f)
            continue
        desc = mdesc.group(1).strip()
        if len(desc.encode("utf-8")) > CODEX_LIMIT:
            oversize.append(os.path.basename(os.path.dirname(f)))
        if HAVE_YAML:
            try:
                d = yaml.safe_load(fm)
                if not isinstance(d, dict) or not d.get("name") or not d.get("description"):
                    bad_yaml.append(f)
            except Exception:
                bad_yaml.append(f)
        else:
            # Fallback: a plain (unquoted) scalar containing ": " breaks strict YAML.
            for key in ("name", "description"):
                m = re.search(rf"^{key}:\s*(.*)$", fm, re.M)
                if m:
                    v = m.group(1).strip()
                    quoted = len(v) >= 2 and v[0] in "\"'" and v[-1] == v[0]
                    if not quoted and ": " in v:
                        unquoted.append(f)
    check(len(files) >= 102, f"skill frontmatter: discovered {len(files)} SKILL.md (>=102)")
    check(not missing, "skill frontmatter: all have name + description", f"{len(missing)} missing")
    check(not oversize, "skill descriptions <= 1024 bytes (Codex-safe)", ",".join(oversize))
    if HAVE_YAML:
        check(not bad_yaml, "skill frontmatter: strict YAML (pyyaml)", f"{len(bad_yaml)} bad")
    else:
        check(not unquoted, "skill frontmatter: no unquoted ': ' scalars (YAML-safe)", f"{len(unquoted)} bad")


def test_gemini_toml() -> None:
    if tomllib is None:
        check(False, "gemini TOML: tomllib unavailable (need Python 3.11+)")
        return
    files = glob.glob(f"{ROOT}/editions/GeminiOsprey/generated/commands/*.toml")
    bad = []
    for f in files:
        try:
            d = tomllib.load(open(f, "rb"))
            if "prompt" not in d or "description" not in d:
                bad.append(f)
        except Exception:
            bad.append(f)
    check(len(files) == 16, f"gemini TOML: 16 command files ({len(files)})")
    check(not bad, "gemini TOML: all parse with prompt+description", f"{len(bad)} bad")


def test_counts() -> None:
    check(len(glob.glob(f"{SKILLS}/*/SKILL.md")) == 86, "shared skills: 86 (85 + bughunter-router)")
    check(len(glob.glob(f"{COMMANDS}/*.md")) == 16, "shared commands: 16")
    check(len(glob.glob(f"{ROOT}/editions/CursorHawk/generated/commands/*.md")) == 16, "CursorHawk: 16 commands")
    check(len(glob.glob(f"{ROOT}/editions/GrokFalcon/generated/skills/cbh-*/SKILL.md")) == 16, "GrokFalcon: 16 cbh skills")
    check(len(glob.glob(f"{ROOT}/editions/GeminiOsprey/generated/commands/*.toml")) == 16, "GeminiOsprey: 16 command TOMLs")
    check(len(glob.glob(f"{ROOT}/editions/CodexEagle/generated/prompts/*.md")) == 16, "CodexEagle: 16 prompts")
    check(len(glob.glob(f"{ROOT}/editions/CodexEagle/generated/skills/cbh-*/SKILL.md")) == 16, "CodexEagle: 16 cbh skills")


def _tree_hash(base: str) -> str:
    h = hashlib.sha256()
    for f in sorted(glob.glob(f"{base}/editions/*/generated/**/*", recursive=True)):
        if os.path.isfile(f):
            h.update(f.encode()); h.update(open(f, "rb").read())
    return h.hexdigest()


def test_converter_idempotent() -> None:
    before = _tree_hash(ROOT)
    r = subprocess.run([sys.executable, os.path.join(ROOT, "build", "convert.py")],
                       capture_output=True, text=True)
    after = _tree_hash(ROOT)
    check(r.returncode == 0, "converter: runs clean", r.stderr[-200:])
    check(before == after, "converter: idempotent (re-run produces identical tree)")


def test_mcp_merge_json() -> None:
    with tempfile.TemporaryDirectory() as d:
        cfg = os.path.join(d, "mcp.json")
        servers = json.dumps({"hackerone": {"command": "python3", "args": ["x"]}})
        script = os.path.join(ROOT, "build", "merge_mcp_json.py")
        for _ in range(2):
            subprocess.run([sys.executable, script, cfg, servers], capture_output=True)
        data = json.load(open(cfg))
        check(list(data.get("mcpServers", {})) == ["hackerone"], "merge_mcp_json: idempotent (no duplicate server)")
        # preserve a pre-existing unrelated server
        d2 = json.load(open(cfg)); d2["mcpServers"]["mine"] = {"command": "x"}; json.dump(d2, open(cfg, "w"))
        subprocess.run([sys.executable, script, cfg, servers], capture_output=True)
        data = json.load(open(cfg))
        check("mine" in data["mcpServers"], "merge_mcp_json: preserves user's own servers")


def test_mcp_merge_toml() -> None:
    if tomllib is None:
        check(False, "merge_mcp_toml: tomllib unavailable"); return
    with tempfile.TemporaryDirectory() as d:
        cfg = os.path.join(d, "config.toml")
        servers = json.dumps({"hackerone": {"command": "python3", "args": ["x"]}})
        script = os.path.join(ROOT, "build", "merge_mcp_toml.py")
        for _ in range(2):
            subprocess.run([sys.executable, script, cfg, servers], capture_output=True)
        txt = open(cfg).read()
        check(txt.count("[mcp_servers.hackerone]") == 1, "merge_mcp_toml: idempotent (single table)")
        check(tomllib.load(open(cfg, "rb")).get("mcp_servers", {}).get("hackerone") is not None,
              "merge_mcp_toml: produces valid TOML")


def test_no_branding() -> None:
    forbidden = re.compile(r"[Cc]laude|elementalsouls|Sachin", re.M)
    hits = []
    for dp, dirs, files in os.walk(ROOT):
        dirs[:] = [x for x in dirs if x not in (".git", "tests", "__pycache__")]
        for fn in files:
            p = os.path.join(dp, fn)
            if fn.endswith((".pyc",)):
                continue
            try:
                t = open(p, encoding="utf-8", errors="ignore").read()
            except Exception:
                continue
            if forbidden.search(t):
                hits.append(os.path.relpath(p, ROOT))
    check(not hits, "no AI/upstream branding (Claude/elementalsouls/Sachin) anywhere", ",".join(hits[:5]))


def main() -> int:
    for t in (test_skill_frontmatter, test_gemini_toml, test_counts,
              test_converter_idempotent, test_mcp_merge_json, test_mcp_merge_toml, test_no_branding):
        t()
    passed = sum(1 for ok, _ in _results if ok)
    for ok, label in _results:
        print(f"  {'PASS' if ok else 'FAIL'}  {label}")
    print(f"\nvalidate.py: {passed}/{len(_results)} checks passed"
          + ("" if passed == len(_results) else "  <<< FAILURES"))
    return 0 if passed == len(_results) else 1


if __name__ == "__main__":
    raise SystemExit(main())

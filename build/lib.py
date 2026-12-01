"""Shared helpers for the BugHunter Raptors converter.

Pure stdlib. Parses the command/skill markdown (YAML-ish frontmatter + body)
without a YAML dependency, since the frontmatter here is flat `key: value` pairs.
"""
from __future__ import annotations

import os
import re
from dataclasses import dataclass, field

FM_RE = re.compile(r"^---\s*\n(.*?)\n---\s*\n?", re.S)


@dataclass
class Doc:
    path: str
    name: str
    description: str
    frontmatter: dict = field(default_factory=dict)
    body: str = ""


def _strip_quotes(v: str) -> str:
    v = v.strip()
    if len(v) >= 2 and v[0] == v[-1] and v[0] in "\"'":
        return v[1:-1]
    return v


def parse(path: str) -> Doc:
    """Parse a frontmatter markdown file into a Doc."""
    text = open(path, encoding="utf-8").read()
    m = FM_RE.match(text)
    fm: dict = {}
    body = text
    if m:
        block = m.group(1)
        body = text[m.end():]
        for line in block.splitlines():
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            km = re.match(r"^([A-Za-z0-9_-]+):\s*(.*)$", line)
            if km:
                fm[km.group(1)] = _strip_quotes(km.group(2))
    name = fm.get("name") or os.path.splitext(os.path.basename(path))[0]
    desc = fm.get("description", "").strip()
    return Doc(path=path, name=name, description=desc, frontmatter=fm, body=body.strip("\n"))


def load_commands(commands_dir: str) -> list[Doc]:
    docs = []
    for fn in sorted(os.listdir(commands_dir)):
        if fn.endswith(".md"):
            docs.append(parse(os.path.join(commands_dir, fn)))
    return docs


def load_skills(skills_dir: str) -> list[Doc]:
    docs = []
    for d in sorted(os.listdir(skills_dir)):
        sp = os.path.join(skills_dir, d, "SKILL.md")
        if os.path.isfile(sp):
            docs.append(parse(sp))
    return docs


def toml_escape_basic(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def toml_multiline(s: str) -> str:
    """Emit a value as a TOML multiline string.

    Prefer a literal ('''...''') string so backticks/backslashes in the markdown
    body survive untouched. Fall back to an escaped basic string only if the body
    itself contains the literal-string terminator.
    """
    if "'''" not in s:
        # Leading newline after ''' is trimmed by TOML, which is what we want.
        return "'''\n" + s + "\n'''"
    esc = s.replace("\\", "\\\\").replace('"""', '\\"\\"\\"')
    return '"""\n' + esc + '\n"""'


ENGINE_NOTE = (
    "> **Guided workflow.** The deterministic backing for this command (a `cbh` CLI, "
    "`engine/scope.py`, `engine/diff.py`, the `/hunt` dispatcher and the `recon/<target>/` state "
    "tree) belongs to the original engine and is **not** present here. Run it as a guided workflow: "
    "the shell pipelines below work in any terminal, and the `hunt-*` skills it names auto-load by "
    "topic in this harness. Scope discipline and the `triage-validation` 7-Question Gate still apply."
)


def preamble(doc: Doc, arg_hint: str) -> str:
    """Standard header prepended to every ported command body."""
    return (
        f"# /{doc.name}\n\n"
        f"{ENGINE_NOTE}\n\n"
        f"**Arguments for this run:** {arg_hint}\n"
    )


def yaml_dq(s: str) -> str:
    """Return a YAML double-quoted scalar that is valid even when the text
    contains ': ', '#', quotes or backslashes. Collapses newlines to spaces."""
    s = " ".join(s.split())
    s = s.replace("\\", "\\\\").replace('"', '\\"')
    return '"' + s + '"'


def dedupe_h1(body: str, name: str) -> str:
    """Drop a leading `# /name` / `# name` heading so the ported preamble's own
    H1 is not duplicated."""
    lines = body.split("\n")
    i = 0
    while i < len(lines) and not lines[i].strip():
        i += 1
    if i < len(lines):
        h = lines[i].strip().lower()
        if h in (f"# /{name.lower()}", f"# {name.lower()}"):
            return "\n".join(lines[i + 1:]).lstrip("\n")
    return body


def slugify(name: str) -> str:
    s = re.sub(r"[^a-z0-9-]+", "-", name.lower()).strip("-")
    return s[:64]

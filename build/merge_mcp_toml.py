#!/usr/bin/env python3
"""Idempotently append MCP server tables to a TOML config.

Used for Grok Build (~/.grok/config.toml) and Codex (~/.codex/config.toml), whose
MCP tables are both [mcp_servers.<name>]. We emit the table by hand (no TOML
writer dependency) and skip any server whose table header already exists, so the
command is safe to re-run and never rewrites a user's existing config.

Usage:
    python3 merge_mcp_toml.py <config.toml> '<servers-json>'

<servers-json> maps server-name -> {command, args:[...], env:{...}, cwd, ...}.
"""
from __future__ import annotations

import json
import os
import re
import sys


def toml_str(v: str) -> str:
    return '"' + v.replace("\\", "\\\\").replace('"', '\\"') + '"'


def toml_value(v) -> str:
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, list):
        return "[" + ", ".join(toml_value(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{ " + ", ".join(f"{k} = {toml_value(val)}" for k, val in v.items()) + " }"
    return toml_str(str(v))


def render_table(name: str, defn: dict) -> str:
    lines = [f"[mcp_servers.{name}]"]
    # Deterministic, readable ordering.
    order = ["command", "args", "env", "cwd", "enabled",
             "startup_timeout_sec", "tool_timeout_sec", "url", "headers"]
    for k in order:
        if k in defn:
            lines.append(f"{k} = {toml_value(defn[k])}")
    for k, v in defn.items():
        if k not in order:
            lines.append(f"{k} = {toml_value(v)}")
    return "\n".join(lines) + "\n"


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__, file=sys.stderr)
        return 2
    config, servers_json = sys.argv[1], sys.argv[2]
    servers = json.loads(servers_json)
    existing = ""
    if os.path.isfile(config):
        existing = open(config, encoding="utf-8").read()

    blocks, added, skipped = [], [], []
    for name, defn in servers.items():
        header = re.compile(r"^\s*\[mcp_servers\.%s\]\s*$" % re.escape(name), re.M)
        if header.search(existing):
            skipped.append(name)
            continue
        blocks.append(render_table(name, defn))
        added.append(name)

    if blocks:
        os.makedirs(os.path.dirname(os.path.abspath(config)), exist_ok=True)
        with open(config, "a", encoding="utf-8") as f:
            if existing and not existing.endswith("\n"):
                f.write("\n")
            f.write("\n# --- BugHunter Raptors MCP servers ---\n")
            f.write("\n".join(blocks))
        print(f"  + appended MCP servers: {', '.join(added)}")
    if skipped:
        print(f"  = kept existing table(s): {', '.join(skipped)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

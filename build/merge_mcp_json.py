#!/usr/bin/env python3
"""Idempotently merge MCP server definitions into a JSON config.

Used for Cursor (~/.cursor/mcp.json) and Gemini (~/.gemini/settings.json).

Usage:
    python3 merge_mcp_json.py <config.json> '<servers-json>' [--key mcpServers]

<servers-json> is a JSON object mapping server-name -> server-def. Existing
servers with the same name are left untouched unless --force is given. The file
is created if missing; unrelated keys are preserved.
"""
from __future__ import annotations

import argparse
import json
import os
import sys


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("config")
    ap.add_argument("servers")
    ap.add_argument("--key", default="mcpServers")
    ap.add_argument("--force", action="store_true")
    args = ap.parse_args()

    servers = json.loads(args.servers)
    data = {}
    if os.path.isfile(args.config):
        try:
            data = json.load(open(args.config, encoding="utf-8"))
        except json.JSONDecodeError as e:
            print(f"error: {args.config} is not valid JSON ({e}); not modifying.", file=sys.stderr)
            return 2
    block = data.setdefault(args.key, {})
    added, skipped = [], []
    for name, defn in servers.items():
        if name in block and not args.force:
            skipped.append(name)
            continue
        block[name] = defn
        added.append(name)
    os.makedirs(os.path.dirname(os.path.abspath(args.config)), exist_ok=True)
    with open(args.config, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2)
        f.write("\n")
    if added:
        print(f"  + wrote MCP servers: {', '.join(added)}")
    if skipped:
        print(f"  = kept existing (use --force to overwrite): {', '.join(skipped)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

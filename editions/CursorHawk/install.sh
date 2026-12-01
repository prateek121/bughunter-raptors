#!/usr/bin/env bash
# CursorHawk — BugHunter Raptors edition for Cursor.
# Installs 86 Agent Skills + 16 custom commands into Cursor, and optionally wires
# the Burp + HackerOne MCP servers into Cursor's mcp.json.
#
#   bash install.sh                     # global: ~/.cursor/{skills,commands}
#   bash install.sh --project /path     # project: <path>/.cursor/{skills,commands,rules}
#   bash install.sh --with-mcp          # also write ~/.cursor/mcp.json (HackerOne)
#   bash install.sh --with-mcp --with-burp --burp-jar /path/to/mcp-proxy-all.jar
#   bash install.sh --h1-user USER --h1-token TOKEN --with-mcp
#   bash install.sh --uninstall
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../build/installer-common.sh"
REPO="$(bhr_repo_root)"
ED="$REPO/editions/CursorHawk"

SCOPE="global"; PROJECT=""; WITH_MCP=0; export BHR_WITH_BURP=0; UNINSTALL=0
export HACKERONE_API_USERNAME="${HACKERONE_API_USERNAME:-}" HACKERONE_API_TOKEN="${HACKERONE_API_TOKEN:-}"
export BURP_MCP_JAR="${BURP_MCP_JAR:-}"
while [ $# -gt 0 ]; do case "$1" in
  --project) SCOPE="project"; PROJECT="$2"; shift 2;;
  --with-mcp) WITH_MCP=1; shift;;
  --with-burp) BHR_WITH_BURP=1; shift;;
  --burp-jar) export BURP_MCP_JAR="$2"; BHR_WITH_BURP=1; shift 2;;
  --h1-user) export HACKERONE_API_USERNAME="$2"; shift 2;;
  --h1-token) export HACKERONE_API_TOKEN="$2"; shift 2;;
  --uninstall) UNINSTALL=1; shift;;
  -h|--help) sed -n '2,12p' "$0"; exit 0;;
  *) bhr_err "unknown arg: $1"; exit 1;;
esac; done

if [ "$SCOPE" = "project" ]; then
  [ -n "$PROJECT" ] && [ -d "$PROJECT" ] || { bhr_err "--project needs an existing directory"; exit 1; }
  BASE="$(cd "$PROJECT" && pwd)/.cursor"
else
  BASE="$HOME/.cursor"
fi
SKILLS_DIR="$BASE/skills"; CMD_DIR="$BASE/commands"; RULES_DIR="$BASE/rules"; MCP_JSON="$BASE/mcp.json"

bhr_say ""; bhr_say "🦅  CursorHawk — BugHunter Raptors for Cursor"
bhr_say "    scope: $SCOPE   target: $BASE"; bhr_say ""

if [ "$UNINSTALL" = "1" ]; then
  for d in "$SKILLS_DIR" "$CMD_DIR"; do
    [ -d "$d" ] || continue
    ( cd "$d" && for s in "$REPO/shared/skills"/*/ "$ED/generated/skills"/*/ ; do :; done ) 2>/dev/null || true
  done
  # Remove only the skills/commands we ship (names known from the repo).
  for s in "$REPO/shared/skills"/*/ ; do rm -rf "$SKILLS_DIR/$(basename "$s")"; done
  for c in "$ED/generated/commands"/*.md ; do rm -f "$CMD_DIR/$(basename "$c")"; done
  rm -f "$RULES_DIR/bughunter-router.mdc"
  bhr_ok "removed CursorHawk skills, commands and router rule from $BASE"
  bhr_warn "left $MCP_JSON untouched — edit it by hand to drop the burp/hackerone servers."
  exit 0
fi

# 1. Skills (86: 85 upstream + bughunter-router)  -> Cursor auto-loads SKILL.md by description
bhr_copy_skills "$REPO/shared/skills" "$SKILLS_DIR"

# 2. Commands (16)  -> invoked as /<name> in Agent chat
bhr_copy_files "$ED/generated/commands" "$CMD_DIR" "*.md"

# 3. Router rule (Agent-Requested) so the engagement frame is always available
mkdir -p "$RULES_DIR"
bhr_backup "$RULES_DIR/bughunter-router.mdc"
cp "$ED/assets/bughunter-router.mdc" "$RULES_DIR/bughunter-router.mdc"
bhr_ok "installed router rule -> $RULES_DIR/bughunter-router.mdc"

# 4. MCP (optional)
if [ "$WITH_MCP" = "1" ]; then
  bhr_need_python
  H1="$REPO/shared/mcp/hackerone/server.py"
  SERVERS="$(bhr_mcp_servers_json "$H1")"
  bhr_backup "$MCP_JSON"
  python3 "$REPO/build/merge_mcp_json.py" "$MCP_JSON" "$SERVERS" --key mcpServers
  bhr_ok "wired MCP into $MCP_JSON"
  [ "$BHR_WITH_BURP" = "1" ] && [ -z "$BURP_MCP_JAR" ] && bhr_warn "Burp wired with placeholder jar path — edit $MCP_JSON and set the real --sse-url jar."
fi

bhr_say ""
bhr_ok "CursorHawk installed."
bhr_say "    Open Cursor, start Agent, and describe a target in plain English —"
bhr_say "    the matching hunt-* skill loads by itself. Type / to see the commands."
bhr_say ""

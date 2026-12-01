#!/usr/bin/env bash
# GrokFalcon — BugHunter Raptors edition for xAI's Grok Build CLI (`grok`).
# Installs 86 Agent Skills + 16 command-skills into Grok's native skill tree, a
# global router rule, and optionally the Burp + HackerOne MCP servers into
# ~/.grok/config.toml.
#
#   bash install.sh                     # user scope: ~/.grok (GROK_HOME)
#   bash install.sh --project /path     # project scope: <path>/.grok
#   bash install.sh --with-mcp          # append MCP tables (HackerOne)
#   bash install.sh --with-mcp --with-burp --burp-jar /path/to/mcp-proxy-all.jar
#   bash install.sh --h1-user USER --h1-token TOKEN --with-mcp
#   bash install.sh --uninstall
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../build/installer-common.sh"
REPO="$(bhr_repo_root)"
ED="$REPO/editions/GrokFalcon"
GROK_HOME="${GROK_HOME:-$HOME/.grok}"

SCOPE="user"; PROJECT=""; WITH_MCP=0; export BHR_WITH_BURP=0; UNINSTALL=0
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
  -h|--help) sed -n '2,13p' "$0"; exit 0;;
  *) bhr_err "unknown arg: $1"; exit 1;;
esac; done

if [ "$SCOPE" = "project" ]; then
  [ -n "$PROJECT" ] && [ -d "$PROJECT" ] || { bhr_err "--project needs an existing directory"; exit 1; }
  BASE="$(cd "$PROJECT" && pwd)/.grok"
else
  BASE="$GROK_HOME"
fi
SKILLS_DIR="$BASE/skills"; RULES_DIR="$BASE/rules"; CONFIG_TOML="$BASE/config.toml"

bhr_say ""; bhr_say "🦅  GrokFalcon — BugHunter Raptors for Grok Build"
bhr_say "    scope: $SCOPE   target: $BASE"; bhr_say ""

if [ "$UNINSTALL" = "1" ]; then
  for s in "$REPO/shared/skills"/*/ ; do rm -rf "$SKILLS_DIR/$(basename "$s")"; done
  for s in "$ED/generated/skills"/*/ ; do rm -rf "$SKILLS_DIR/$(basename "$s")"; done
  rm -f "$RULES_DIR/bughunter-raptors.md"
  bhr_ok "removed GrokFalcon skills + router rule from $BASE"
  bhr_warn "left $CONFIG_TOML untouched — delete the burp/hackerone [mcp_servers.*] tables by hand if desired."
  exit 0
fi

# 1. Skills: 86 knowledge skills + 16 cbh-* command-skills (/cbh-<name> invocable)
bhr_copy_skills "$REPO/shared/skills" "$SKILLS_DIR"
bhr_copy_skills "$ED/generated/skills" "$SKILLS_DIR"

# 2. Router rule (loaded for every project under this scope)
mkdir -p "$RULES_DIR"
bhr_backup "$RULES_DIR/bughunter-raptors.md"
cp "$ED/assets/bughunter-raptors.md" "$RULES_DIR/bughunter-raptors.md"
bhr_ok "installed router rule -> $RULES_DIR/bughunter-raptors.md"

# 3. MCP (optional) — appends [mcp_servers.hackerone] (+ burp) to config.toml
if [ "$WITH_MCP" = "1" ]; then
  bhr_need_python
  H1="$REPO/shared/mcp/hackerone/server.py"
  SERVERS="$(bhr_mcp_servers_json "$H1")"
  bhr_backup "$CONFIG_TOML"
  python3 "$REPO/build/merge_mcp_toml.py" "$CONFIG_TOML" "$SERVERS"
  bhr_ok "wired MCP into $CONFIG_TOML"
  bhr_info "or use the CLI: grok mcp add hackerone -- python3 \"$H1\""
  [ "$BHR_WITH_BURP" = "1" ] && [ -z "$BURP_MCP_JAR" ] && bhr_warn "Burp wired with placeholder jar path — edit $CONFIG_TOML."
fi

bhr_say ""
bhr_ok "GrokFalcon installed."
bhr_say "    Verify with:  grok inspect        (lists skills, rules, mcp servers)"
bhr_say "    Then describe a target — matched skills auto-load. Run a command with /cbh-hunt, /cbh-recon …"
bhr_say ""

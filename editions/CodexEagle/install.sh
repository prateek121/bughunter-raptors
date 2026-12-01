#!/usr/bin/env bash
# CodexEagle — BugHunter Raptors edition for OpenAI's Codex CLI (`codex`).
# Installs 86 Agent Skills + 16 cbh-* command-skills into ~/.codex/skills, the 16
# legacy /prompts:* commands, an idempotent AGENTS.md block, and optionally the
# Burp + HackerOne MCP servers in ~/.codex/config.toml.
#
#   bash install.sh                      # ~/.codex/{skills,prompts}, AGENTS.md block
#   bash install.sh --agents             # also mirror skills into ~/.agents/skills
#   bash install.sh --register-explicit  # append [[skills.config]] path entries (for builds that don't auto-scan ~/.codex/skills)
#   bash install.sh --with-mcp           # append [mcp_servers.hackerone] (+ burp) to config.toml
#   bash install.sh --with-mcp --with-burp --burp-jar /path/to/mcp-proxy-all.jar
#   bash install.sh --h1-user U --h1-token T --with-mcp
#   bash install.sh --uninstall
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../build/installer-common.sh"
REPO="$(bhr_repo_root)"
ED="$REPO/editions/CodexEagle"
CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
SKILLS_DIR="$CODEX_HOME/skills"; PROMPTS_DIR="$CODEX_HOME/prompts"
CONFIG_TOML="$CODEX_HOME/config.toml"; AGENTS_MD="$CODEX_HOME/AGENTS.md"

ALSO_AGENTS=0; REGISTER=0; WITH_MCP=0; export BHR_WITH_BURP=0; UNINSTALL=0
export HACKERONE_API_USERNAME="${HACKERONE_API_USERNAME:-}" HACKERONE_API_TOKEN="${HACKERONE_API_TOKEN:-}"
export BURP_MCP_JAR="${BURP_MCP_JAR:-}"
while [ $# -gt 0 ]; do case "$1" in
  --agents) ALSO_AGENTS=1; shift;;
  --register-explicit) REGISTER=1; shift;;
  --with-mcp) WITH_MCP=1; shift;;
  --with-burp) BHR_WITH_BURP=1; shift;;
  --burp-jar) export BURP_MCP_JAR="$2"; BHR_WITH_BURP=1; shift 2;;
  --h1-user) export HACKERONE_API_USERNAME="$2"; shift 2;;
  --h1-token) export HACKERONE_API_TOKEN="$2"; shift 2;;
  --uninstall) UNINSTALL=1; shift;;
  -h|--help) sed -n '2,16p' "$0"; exit 0;;
  *) bhr_err "unknown arg: $1"; exit 1;;
esac; done

bhr_say ""; bhr_say "🦅  CodexEagle — BugHunter Raptors for Codex CLI"
bhr_say "    target: $CODEX_HOME"; bhr_say ""

mark_begin="<!-- BEGIN BUGHUNTER-RAPTORS -->"; mark_end="<!-- END BUGHUNTER-RAPTORS -->"

if [ "$UNINSTALL" = "1" ]; then
  for s in "$REPO/shared/skills"/*/ "$ED/generated/skills"/*/ ; do rm -rf "$SKILLS_DIR/$(basename "$s")"; done
  if [ "$ALSO_AGENTS" = "1" ]; then for s in "$REPO/shared/skills"/*/ "$ED/generated/skills"/*/ ; do rm -rf "$HOME/.agents/skills/$(basename "$s")"; done; fi
  for p in "$ED/generated/prompts"/*.md ; do rm -f "$PROMPTS_DIR/$(basename "$p")"; done
  if [ -f "$AGENTS_MD" ]; then
    python3 - "$AGENTS_MD" "$mark_begin" "$mark_end" <<'PY'
import re,sys
p,b,e=sys.argv[1:4]; t=open(p).read()
t=re.sub(re.escape(b)+r".*?"+re.escape(e)+r"\n?", "", t, flags=re.S)
open(p,"w").write(t)
PY
    bhr_ok "stripped router block from $AGENTS_MD"
  fi
  bhr_ok "removed CodexEagle skills + prompts"
  bhr_warn "left $CONFIG_TOML untouched — remove the burp/hackerone [mcp_servers.*] tables by hand if desired."
  exit 0
fi

# 1. Skills: 86 knowledge + 16 cbh-* command-skills
bhr_copy_skills "$REPO/shared/skills" "$SKILLS_DIR"
bhr_copy_skills "$ED/generated/skills" "$SKILLS_DIR"
if [ "$ALSO_AGENTS" = "1" ]; then
  bhr_copy_skills "$REPO/shared/skills" "$HOME/.agents/skills"
  bhr_copy_skills "$ED/generated/skills" "$HOME/.agents/skills"
fi

# 2. Legacy custom prompts (/prompts:<name>) — functional today, deprecated in favour of skills
bhr_copy_files "$ED/generated/prompts" "$PROMPTS_DIR" "*.md"

# 3. AGENTS.md router block (idempotent)
mkdir -p "$CODEX_HOME"
BLOCK="$(printf '%s\n%s\n%s\n' "$mark_begin" "$(cat "$ED/assets/AGENTS.block.md")" "$mark_end")"
if [ -f "$AGENTS_MD" ] && grep -q "$mark_begin" "$AGENTS_MD"; then
  bhr_backup "$AGENTS_MD"
  python3 - "$AGENTS_MD" "$mark_begin" "$mark_end" "$BLOCK" <<'PY'
import re,sys
p,b,e,block=sys.argv[1:5]; t=open(p).read()
t=re.sub(re.escape(b)+r".*?"+re.escape(e), block, t, flags=re.S)
open(p,"w").write(t)
PY
  bhr_ok "refreshed router block in $AGENTS_MD"
else
  [ -f "$AGENTS_MD" ] && bhr_backup "$AGENTS_MD"
  printf '\n%s\n' "$BLOCK" >> "$AGENTS_MD"
  bhr_ok "added router block to $AGENTS_MD"
fi

# 4. Optional explicit skill registration for Codex builds that don't auto-scan ~/.codex/skills
if [ "$REGISTER" = "1" ]; then
  bhr_backup "$CONFIG_TOML"
  python3 - "$CONFIG_TOML" "$SKILLS_DIR" <<'PY'
import os,sys,re
cfg,skills=sys.argv[1],sys.argv[2]
have=open(cfg).read() if os.path.isfile(cfg) else ""
names=sorted(d for d in os.listdir(skills) if os.path.isfile(os.path.join(skills,d,"SKILL.md")))
out=["\n# --- BugHunter Raptors skills (explicit registration) ---"]
added=0
for n in names:
    path=os.path.join(skills,n,"SKILL.md")
    if path in have:  # already registered
        continue
    out.append(f'[[skills.config]]\npath = "{path}"\nenabled = true')
    added+=1
if added:
    os.makedirs(os.path.dirname(os.path.abspath(cfg)),exist_ok=True)
    open(cfg,"a").write("\n".join(out)+"\n")
print(f"  + registered {added} skill path(s) in {cfg}")
PY
fi

# 5. MCP (optional)
if [ "$WITH_MCP" = "1" ]; then
  bhr_need_python
  H1="$REPO/shared/mcp/hackerone/server.py"
  SERVERS="$(bhr_mcp_servers_json "$H1")"
  bhr_backup "$CONFIG_TOML"
  python3 "$REPO/build/merge_mcp_toml.py" "$CONFIG_TOML" "$SERVERS"
  bhr_ok "wired MCP into $CONFIG_TOML"
  bhr_info "or use the CLI: codex mcp add hackerone -- python3 \"$H1\""
  [ "$BHR_WITH_BURP" = "1" ] && [ -z "$BURP_MCP_JAR" ] && bhr_warn "Burp wired with placeholder jar path — edit $CONFIG_TOML."
fi

bhr_say ""
bhr_ok "CodexEagle installed."
bhr_say "    Verify:  codex  then  /skills        (expect 86 skills + 16 cbh-*)"
bhr_say "    Describe a target — skills load by topic — or run a workflow with \$cbh-hunt / /prompts:hunt"
bhr_say ""

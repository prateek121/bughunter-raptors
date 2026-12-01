#!/usr/bin/env bash
# GeminiOsprey — BugHunter Raptors edition for Google's Gemini CLI (`gemini`).
# Assembles and installs a self-contained Gemini CLI *extension* (bughunter-osprey)
# bundling 86 Agent Skills, 16 command TOMLs, the GEMINI.md context, and the
# HackerOne MCP server.
#
#   bash install.sh                      # install to ~/.gemini/extensions/bughunter-osprey
#   bash install.sh --link               # also run `gemini extensions link` (dev mode) if gemini is present
#   bash install.sh --h1-user U --h1-token T
#   bash install.sh --with-burp --burp-jar /path/to/mcp-proxy-all.jar   # add Burp to ~/.gemini/settings.json
#   bash install.sh --uninstall
set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../build/installer-common.sh"
REPO="$(bhr_repo_root)"
ED="$REPO/editions/GeminiOsprey"
EXT_NAME="bughunter-osprey"
GEMINI_HOME="${GEMINI_HOME:-$HOME/.gemini}"
DEST="$GEMINI_HOME/extensions/$EXT_NAME"

DO_LINK=0; export BHR_WITH_BURP=0; UNINSTALL=0
export HACKERONE_API_USERNAME="${HACKERONE_API_USERNAME:-}" HACKERONE_API_TOKEN="${HACKERONE_API_TOKEN:-}"
export BURP_MCP_JAR="${BURP_MCP_JAR:-}"
while [ $# -gt 0 ]; do case "$1" in
  --with-mcp) shift;;   # accepted for cross-edition flag parity; HackerOne MCP is always bundled here
  --link) DO_LINK=1; shift;;
  --with-burp) BHR_WITH_BURP=1; shift;;
  --burp-jar) export BURP_MCP_JAR="$2"; BHR_WITH_BURP=1; shift 2;;
  --h1-user) export HACKERONE_API_USERNAME="$2"; shift 2;;
  --h1-token) export HACKERONE_API_TOKEN="$2"; shift 2;;
  --uninstall) UNINSTALL=1; shift;;
  -h|--help) sed -n '2,13p' "$0"; exit 0;;
  *) bhr_err "unknown arg: $1"; exit 1;;
esac; done

bhr_say ""; bhr_say "🦅  GeminiOsprey — BugHunter Raptors for Gemini CLI"
bhr_say "    extension: $DEST"; bhr_say ""

if [ "$UNINSTALL" = "1" ]; then
  if command -v gemini >/dev/null 2>&1; then gemini extensions uninstall "$EXT_NAME" >/dev/null 2>&1 || true; fi
  rm -rf "$DEST"
  bhr_ok "removed extension $EXT_NAME"
  bhr_warn "if you added Burp to $GEMINI_HOME/settings.json, remove it by hand."
  exit 0
fi
bhr_need_python

# 1. Assemble the extension directory fresh.
bhr_backup "$DEST"
rm -rf "$DEST"; mkdir -p "$DEST"
cp "$ED/extension/gemini-extension.json" "$DEST/"
cp "$ED/extension/GEMINI.md" "$DEST/"
bhr_copy_files "$ED/generated/commands" "$DEST/commands" "*.toml"
bhr_copy_skills "$REPO/shared/skills" "$DEST/skills"
mkdir -p "$DEST/mcp/hackerone"; cp -R "$REPO/shared/mcp/hackerone/." "$DEST/mcp/hackerone/"
bhr_ok "bundled HackerOne MCP into extension"

# 2. Patch HackerOne creds into the extension manifest if provided.
if [ -n "$HACKERONE_API_USERNAME" ] || [ -n "$HACKERONE_API_TOKEN" ]; then
  python3 - "$DEST/gemini-extension.json" "$HACKERONE_API_USERNAME" "$HACKERONE_API_TOKEN" <<'PY'
import json, sys
p, u, t = sys.argv[1], sys.argv[2], sys.argv[3]
d = json.load(open(p))
d["mcpServers"]["hackerone"]["env"] = {"HACKERONE_API_USERNAME": u, "HACKERONE_API_TOKEN": t}
json.dump(d, open(p, "w"), indent=2); open(p,"a").write("\n")
PY
  bhr_ok "wrote HackerOne credentials into the extension manifest"
fi

# 3. Optional Burp MCP -> ~/.gemini/settings.json (extensions can't carry an external jar path cleanly).
if [ "$BHR_WITH_BURP" = "1" ]; then
  SETTINGS="$GEMINI_HOME/settings.json"
  JAR="${BURP_MCP_JAR:-/path/to/mcp-proxy-all.jar}"
  URL="${BURP_MCP_SSE_URL:-http://127.0.0.1:9876}"
  SERVERS="$(python3 - "$JAR" "$URL" <<'PY'
import json,sys
print(json.dumps({"burp":{"command":"java","args":["-jar",sys.argv[1],"--sse-url",sys.argv[2]]}}))
PY
)"
  bhr_backup "$SETTINGS"
  python3 "$REPO/build/merge_mcp_json.py" "$SETTINGS" "$SERVERS" --key mcpServers
  [ -z "$BURP_MCP_JAR" ] && bhr_warn "Burp wired with placeholder jar path — edit $SETTINGS."
fi

# 4. Optional dev link (if gemini present).
if [ "$DO_LINK" = "1" ] && command -v gemini >/dev/null 2>&1; then
  gemini extensions link "$DEST" >/dev/null 2>&1 && bhr_ok "ran: gemini extensions link" || bhr_warn "gemini extensions link failed — the copy-install above still works."
fi

bhr_say ""
bhr_ok "GeminiOsprey installed."
if command -v gemini >/dev/null 2>&1; then
  bhr_say "    Verify:  gemini extensions list      (expect: $EXT_NAME)"
else
  bhr_warn "gemini CLI not on PATH — the extension is in place and will load once you install Gemini CLI."
fi
bhr_say "    Then describe a target — skills auto-load — or run /hunt, /recon, /report …"
bhr_say ""

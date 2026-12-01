#!/usr/bin/env bash
# Shared helpers sourced by each edition's install.sh.
# POSIX-ish bash; targets macOS /bin/bash 3.2 and modern bash/zsh alike.
set -euo pipefail

BHR_TS="$(date +%Y%m%d-%H%M%S)"

# Resolve the repo root from an edition installer located at editions/<X>/install.sh
bhr_repo_root() {
  local here; here="$(cd "$(dirname "${BASH_SOURCE[1]}")" && pwd)"
  cd "$here/../.." && pwd
}

bhr_say()  { printf '%s\n' "$*"; }
bhr_info() { printf '  \033[36m%s\033[0m\n' "$*"; }
bhr_ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
bhr_warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }
bhr_err()  { printf '  \033[31m✗\033[0m %s\n' "$*" >&2; }

# Back up a file or directory before overwriting it.
bhr_backup() {
  local p="$1"
  if [ -e "$p" ] && [ ! -L "$p" ]; then
    local b="${p%/}.bhr-bak-${BHR_TS}"
    cp -R "$p" "$b"
    bhr_info "backed up existing $(basename "$p") -> $b"
  fi
}

# Copy every skill directory from SRC into DEST (merge; existing same-name dirs
# are replaced only for the skills we ship, so a user's unrelated skills survive).
bhr_copy_skills() {
  local src="$1" dest="$2" n=0
  mkdir -p "$dest"
  local d
  for d in "$src"/*/ ; do
    [ -d "$d" ] || continue
    local name; name="$(basename "$d")"
    rm -rf "$dest/$name"
    cp -R "$d" "$dest/$name"
    n=$((n+1))
  done
  bhr_ok "installed $n skills -> $dest"
}

# Copy a flat set of files (commands/prompts) into DEST.
bhr_copy_files() {
  local src="$1" dest="$2" pat="$3" n=0
  mkdir -p "$dest"
  local f
  for f in "$src"/$pat ; do
    [ -e "$f" ] || continue
    cp "$f" "$dest/"
    n=$((n+1))
  done
  bhr_ok "installed $n file(s) -> $dest"
}

# python3 must exist for config merging + the HackerOne MCP server.
bhr_need_python() {
  command -v python3 >/dev/null 2>&1 || { bhr_err "python3 not found on PATH (needed for config merge + HackerOne MCP)"; return 1; }
}

# Build the JSON for the two MCP servers shared by every edition.
# $1 = absolute path to the vendored hackerone server.py
# Honours env: BURP_MCP_JAR, BURP_MCP_SSE_URL, HACKERONE_API_USERNAME, HACKERONE_API_TOKEN, BHR_WITH_BURP
bhr_mcp_servers_json() {
  local h1="$1"
  local burp_jar="${BURP_MCP_JAR:-/path/to/mcp-proxy-all.jar}"
  local burp_url="${BURP_MCP_SSE_URL:-http://127.0.0.1:9876}"
  local h1u="${HACKERONE_API_USERNAME:-}"
  local h1t="${HACKERONE_API_TOKEN:-}"
  python3 - "$h1" "$burp_jar" "$burp_url" "$h1u" "$h1t" "${BHR_WITH_BURP:-0}" <<'PY'
import json, sys
h1, burp_jar, burp_url, h1u, h1t, with_burp = sys.argv[1:7]
servers = {
  "hackerone": {
    "command": "python3",
    "args": [h1],
    "env": {"HACKERONE_API_USERNAME": h1u, "HACKERONE_API_TOKEN": h1t},
  }
}
if with_burp == "1":
    servers["burp"] = {
      "command": "java",
      "args": ["-jar", burp_jar, "--sse-url", burp_url],
    }
print(json.dumps(servers))
PY
}

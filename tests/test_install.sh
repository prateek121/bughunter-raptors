#!/usr/bin/env bash
# BugHunter Raptors — installer lifecycle test.
# Installs all four editions into a throwaway HOME and asserts: correct counts,
# valid MCP configs, idempotent re-runs, user content preserved, clean uninstall.
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAIL=0
pass() { printf '  PASS  %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; FAIL=1; }
chk()  { if eval "$2"; then pass "$1"; else fail "$1"; fi; }

SB="$(mktemp -d)"
trap 'rm -rf "$SB"' EXIT
export HOME="$SB"
export HACKERONE_API_USERNAME="" HACKERONE_API_TOKEN=""

echo "[install] fresh install of all four editions into $SB"
for e in CursorHawk GrokFalcon GeminiOsprey CodexEagle; do
  if bash "$REPO/editions/$e/install.sh" --with-mcp >/dev/null 2>&1; then pass "$e installs"; else fail "$e installs"; fi
done

GEXT="$SB/.gemini/extensions/bughunter-osprey"
chk "Cursor: 86 skills"        "[ \$(ls '$SB/.cursor/skills' 2>/dev/null | wc -l) -eq 86 ]"
chk "Cursor: 16 commands"      "[ \$(ls '$SB/.cursor/commands' 2>/dev/null | wc -l) -eq 16 ]"
chk "Cursor: router rule"      "[ -f '$SB/.cursor/rules/bughunter-router.mdc' ]"
chk "Grok: 102 skills"         "[ \$(ls '$SB/.grok/skills' 2>/dev/null | wc -l) -eq 102 ]"
chk "Gemini: 86 ext skills"    "[ \$(ls '$GEXT/skills' 2>/dev/null | wc -l) -eq 86 ]"
chk "Gemini: 16 ext commands"  "[ \$(ls '$GEXT/commands' 2>/dev/null | wc -l) -eq 16 ]"
chk "Gemini: bundled MCP"      "[ -f '$GEXT/mcp/hackerone/server.py' ]"
chk "Codex: 102 skills"        "[ \$(ls '$SB/.codex/skills' 2>/dev/null | wc -l) -eq 102 ]"
chk "Codex: 16 prompts"        "[ \$(ls '$SB/.codex/prompts' 2>/dev/null | wc -l) -eq 16 ]"
chk "Codex: AGENTS.md block"   "grep -q 'BEGIN BUGHUNTER-RAPTORS' '$SB/.codex/AGENTS.md'"

echo "[config] validity"
python3 - "$SB" <<'PY' && pass "all MCP configs parse (JSON + TOML)" || fail "all MCP configs parse (JSON + TOML)"
import json,tomllib,sys
sb=sys.argv[1]
json.load(open(f"{sb}/.cursor/mcp.json"))
m=json.load(open(f"{sb}/.gemini/extensions/bughunter-osprey/gemini-extension.json")); assert m["name"]=="bughunter-osprey"
tomllib.load(open(f"{sb}/.grok/config.toml","rb"))["mcp_servers"]["hackerone"]
tomllib.load(open(f"{sb}/.codex/config.toml","rb"))["mcp_servers"]["hackerone"]
PY

echo "[idempotency] seed user content, re-run, assert preserved + no duplication"
mkdir -p "$SB/.cursor/skills/my-own-skill"; printf -- '---\nname: my-own-skill\ndescription: mine\n---\nx' > "$SB/.cursor/skills/my-own-skill/SKILL.md"
python3 - "$SB" <<'PY'
import json;p=f"{__import__('sys').argv[1]}/.cursor/mcp.json";d=json.load(open(p));d["mcpServers"]["mine"]={"command":"echo"};json.dump(d,open(p,"w"))
PY
printf '\n[mcp_servers.my-grok]\ncommand = "echo"\n' >> "$SB/.grok/config.toml"
for e in CursorHawk GrokFalcon CodexEagle; do bash "$REPO/editions/$e/install.sh" --with-mcp --with-burp >/dev/null 2>&1; done
chk "re-run: no duplicate Grok hackerone table" "[ \$(grep -c '\[mcp_servers.hackerone\]' '$SB/.grok/config.toml') -eq 1 ]"
chk "re-run: one AGENTS.md block"               "[ \$(grep -c 'BEGIN BUGHUNTER-RAPTORS' '$SB/.codex/AGENTS.md') -eq 1 ]"
chk "re-run: user's my-own-skill preserved"     "[ -d '$SB/.cursor/skills/my-own-skill' ]"
chk "re-run: user's my-grok table preserved"    "grep -q '\[mcp_servers.my-grok\]' '$SB/.grok/config.toml'"
chk "re-run: user's cursor 'mine' server kept"  "python3 -c \"import json;print('mine' in json.load(open('$SB/.cursor/mcp.json'))['mcpServers'])\" | grep -q True"
chk "re-run: Grok config still valid TOML"      "python3 -c \"import tomllib;tomllib.load(open('$SB/.grok/config.toml','rb'))\""

echo "[uninstall] remove ours, keep user content"
for e in CursorHawk GrokFalcon GeminiOsprey; do bash "$REPO/editions/$e/install.sh" --uninstall >/dev/null 2>&1; done
bash "$REPO/editions/CodexEagle/install.sh" --uninstall >/dev/null 2>&1
chk "uninstall: Cursor commands gone"           "[ \$(ls '$SB/.cursor/commands' 2>/dev/null | wc -l) -eq 0 ]"
chk "uninstall: Grok skills gone"               "[ \$(ls '$SB/.grok/skills' 2>/dev/null | wc -l) -eq 0 ]"
chk "uninstall: Gemini extension gone"          "[ ! -d '$GEXT' ]"
chk "uninstall: Codex skills gone"              "[ \$(ls '$SB/.codex/skills' 2>/dev/null | wc -l) -eq 0 ]"
chk "uninstall: AGENTS.md block stripped"       "[ \$(grep -c 'BEGIN BUGHUNTER-RAPTORS' '$SB/.codex/AGENTS.md' 2>/dev/null) -eq 0 ]"
chk "uninstall: user's my-own-skill survives"   "[ -d '$SB/.cursor/skills/my-own-skill' ]"
chk "uninstall: user's cursor 'mine' server survives" "python3 -c \"import json;print('mine' in json.load(open('$SB/.cursor/mcp.json'))['mcpServers'])\" | grep -q True"

echo
[ "$FAIL" -eq 0 ] && echo "test_install.sh: all checks passed" || echo "test_install.sh: FAILURES <<<"
exit $FAIL

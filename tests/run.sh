#!/usr/bin/env bash
# BugHunter Raptors — full test suite.
# Runs: shell syntax, python compile, build validation, and installer lifecycle.
#
#   bash tests/run.sh
#
# Exit 0 = everything passed. Requires python3 (3.11+ for tomllib). pyyaml is
# used for strict YAML if present; otherwise a dependency-free fallback runs.
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"
RC=0
hr() { printf '\n\033[1m== %s ==\033[0m\n' "$1"; }

hr "1/4  shell syntax (installers + helpers)"
for f in build/installer-common.sh editions/*/install.sh tests/*.sh; do
  if bash -n "$f"; then echo "  PASS  bash -n $f"; else echo "  FAIL  bash -n $f"; RC=1; fi
done

hr "2/4  python compile (build + vendored)"
if python3 - <<'PY'
import py_compile, glob, sys
bad = []
for f in (glob.glob("build/*.py") + glob.glob("tests/*.py")
          + glob.glob("shared/mcp/**/*.py", recursive=True)
          + glob.glob("shared/skills/**/*.py", recursive=True)):
    try:
        py_compile.compile(f, doraise=True)
    except Exception as e:
        bad.append(f"{f}: {e}")
print("\n".join(f"  FAIL  {b}" for b in bad) or "  PASS  all python compiles")
sys.exit(1 if bad else 0)
PY
then :; else RC=1; fi

hr "3/4  build validation (frontmatter / TOML / converter / mcp-merge / branding)"
python3 tests/validate.py || RC=1

hr "4/4  installer lifecycle (install / idempotency / uninstall in a sandbox HOME)"
bash tests/test_install.sh || RC=1

hr "RESULT"
if [ "$RC" -eq 0 ]; then
  printf '\033[32m  ✓ ALL TESTS PASSED\033[0m\n'
else
  printf '\033[31m  ✗ TEST FAILURES — see above\033[0m\n'
fi
exit $RC

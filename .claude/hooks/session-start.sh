#!/bin/bash
# Installs Harvey into .venv in Claude Code cloud sessions, so pytest runs
# without a manual install. Same install as CI: pip install -e ".[dev]".
# Playwright's browser is not installed here: the unit suite does not need it.
set -euo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

cd "${CLAUDE_PROJECT_DIR:-.}"

# Reinstall only when this script or pyproject.toml has changed. The install
# is editable, so code changes need no reinstall. The hash file lives in .venv
# (gitignored), so it disappears with the packages in a fresh container.
hashes=.venv/.session-start.sha256
if ! sha256sum --check --status "$hashes" 2>/dev/null; then
  rm -f "$hashes"
  [ -x .venv/bin/python ] || python3 -m venv .venv
  .venv/bin/python -m pip install --quiet --disable-pip-version-check -e ".[dev]" "setuptools>=68" wheel
  sha256sum .claude/hooks/session-start.sh pyproject.toml > "$hashes" || rm -f "$hashes"
fi

# Put the venv first on PATH so plain harvey and pytest work.
if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  echo "export PATH=\"$PWD/.venv/bin:\$PATH\"" >> "$CLAUDE_ENV_FILE"
fi

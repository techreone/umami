#!/usr/bin/env bash
# Vercel build entrypoint for umami.
#
# Vercel's runtime has a pnpm on PATH (10.x) but umami pins engines.pnpm=12.3.4
# and pnpm refuses to run with a mismatched version. We install the pinned pnpm
# locally and put it first on PATH, then run the same steps as `pnpm run build`
# (minus the biome format step, which needs a .gitignore Vercel doesn't upload).
set -euo pipefail

echo "== node: $(node -v) | npm: $(npm -v) | cwd: $PWD"
echo "== installing pinned pnpm 12.3.4 outside the workspace"
PNPM_HOME_DIR="$(mktemp -d)"
( cd "$PNPM_HOME_DIR" && npm i pnpm@12.3.4 --no-save --no-audit --no-fund ) 2>&1 | tail -3

export PATH="$PNPM_HOME_DIR/node_modules/.bin:$PATH"
echo "== pnpm: $(pnpm -v)"
which pnpm

# Vercel does not upload .gitignore, but biome runs with vcs.useIgnoreFile:true
# and aborts when no ignore file exists. Recreate a minimal one in the sandbox.
if [ ! -f .gitignore ]; then
  printf 'node_modules\n.next\nout\ndist\ncoverage\nplaywright-report\ntest-results\n' > .gitignore
fi

run() {
  echo "== $*"
  "$@"
}

run pnpm run build:db
run pnpm run check:db
run pnpm run build:tracker:script
run pnpm run build:recorder
run pnpm run build:geo
run pnpm run build:openapi
run pnpm run build:packages
run pnpm run build:app
run node scripts/postbuild.js
echo "== build finished"

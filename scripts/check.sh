#!/bin/bash
# The workshop pass CI runs on Node 14, the Node of a Volumio 3 player: every
# script parses, every JSON file parses, every JavaScript file parses,
# Volumio's test suite passes, the overlay's version is built on the version
# of Volumio's folder, the alsa-lib payload a zip carries is the pinned shim
# release, and the overlay is compared with the files of soloist_connect/ it
# replaces so drift is visible. Run it before a commit:
#
#   scripts/check.sh
set -euo pipefail
ROOT=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"

echo "check: node $(node --version)"

echo "check: shell syntax"
for f in soloist_connect/*.sh buster/plugin/*.sh scripts/*.sh; do
  bash -n "$f"
done

echo "check: json"
for f in soloist_connect/package.json soloist_connect/UIConfig.json soloist_connect/config.json \
         soloist_connect/i18n/*.json buster/plugin/package.json; do
  node -e 'JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"))' "$f"
done

# Fatal: the overlay's version is <Volumio's version>-buster.<n>, so a build
# always says which version of Volumio's plugin it is made from.
echo "check: version"
field() { node -p "JSON.parse(require('fs').readFileSync(process.argv[1], 'utf8'))$2" "$1"; }
UPSTREAM_VERSION=$(field "$ROOT/soloist_connect/package.json" .version)
VERSION=$(field "$ROOT/buster/plugin/package.json" .version)
N=${VERSION#"$UPSTREAM_VERSION-buster."}
if [ "$N" = "$VERSION" ] || ! [[ "$N" =~ ^[1-9][0-9]*$ ]]; then
  echo "  buster/plugin/package.json is $VERSION; on Volumio's $UPSTREAM_VERSION it is $UPSTREAM_VERSION-buster.<n>" >&2
  exit 1
fi
echo "  $VERSION on Volumio's $UPSTREAM_VERSION"

# Fatal: the payload a zip carries is the shim release the pin names, by
# digest, and the SOURCE.md it carries states that version.
echo "check: shim release pin"
scripts/shim-release.sh verify

echo "check: javascript"
for f in soloist_connect/index.js soloist_connect/test/*.js; do
  node --check "$f"
done

echo "check: tests"
# The suite loads index.js, which needs the runtime dependencies. They are
# installed here for the test run only, into the gitignored node_modules of
# the working tree; nothing of this reaches a zip. --production is the
# spelling npm 6 (Node 14) accepts.
if [ ! -d soloist_connect/node_modules/kew ]; then
  ( cd soloist_connect && npm install --production --no-audit --no-fund --loglevel=error >/dev/null )
fi
( cd soloist_connect && node test/queue-mode.test.js | grep -v '^PASS ' )

# Reported, never fatal: the overlay is reconciled by hand, best effort, and
# buster/BASE is moved to the commit whose soloist_connect/ it was reconciled
# with.
echo "check: buster overlay against its base"
BASE=$(tr -d '[:space:]' < buster/BASE)
if git cat-file -e "$BASE^{commit}" 2>/dev/null; then
  drift=0
  while IFS= read -r f; do
    [ -e "soloist_connect/$f" ] || continue
    if ! git diff --quiet "$BASE" HEAD -- "soloist_connect/$f"; then
      echo "  DRIFT: soloist_connect/$f changed since ${BASE:0:7}; reconcile buster/plugin/$f, then move buster/BASE"
      drift=1
    fi
  done < <(cd buster/plugin && find . -type f | sed 's|^\./||')
  if [ "$drift" = 0 ]; then
    echo "  no drift since ${BASE:0:7}"
  fi
else
  echo "  base $BASE is not in this clone; skipped"
fi

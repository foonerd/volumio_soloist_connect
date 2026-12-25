#!/bin/bash
# Assemble the Volumio 3 plugin zip: the trees as they are in git, nothing
# added.
#
#   scripts/package.sh [--shim <dir>]
#
# The zip is soloist_connect/, Volumio's plugin folder at the commit UPSTREAM
# names, with buster/plugin/ laid over it. The version is the overlay's:
# <Volumio's version>-buster.<n>, where Volumio's version is the one
# soloist_connect/package.json carries. Any other form stops the build here.
#
# --shim <dir>: the shim payload fetched from the release the pin names,
# by scripts/shim-release.sh fetch <dir>. The alsa-lib payload in the tree
# being zipped must be that release byte for byte. CI passes this so a zip
# never carries a library that is not a published shim release.
#
# The zip holds exactly what `volumio plugin install` consumes on a player:
# the plugin folder with package.json at its root. No node_modules, no
# package-lock.json, no build metadata. The player's own helper installs the
# dependencies.
#
# A tree that names the other platform does not ship: the zip may not say
# "Volumio 4" or "bookworm" anywhere.
# Output: dist/soloist_connect-<version>.zip.
set -euo pipefail
ROOT=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"
NAME=soloist_connect
SHIM_DIR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --shim)
      [ $# -ge 2 ] || { echo "package: --shim needs a directory" >&2; exit 2; }
      SHIM_DIR=$2
      shift
      ;;
    *) echo "package: unknown argument '$1' (--shim <dir>)" >&2; exit 2 ;;
  esac
  shift
done

field() { node -p "JSON.parse(require('fs').readFileSync(process.argv[1], 'utf8'))$2" "$1"; }

STAGE=$ROOT/dist/stage/$NAME
rm -rf "$ROOT/dist/stage"
mkdir -p "$STAGE" "$ROOT/dist"

# The committed trees only: what git holds at HEAD, not what a workstation
# left in the working tree.
git -C "$ROOT" archive --format=tar HEAD "$NAME" | tar -C "$ROOT/dist/stage" -xf -
UPSTREAM_VERSION=$(field "$STAGE/package.json" .version)
git -C "$ROOT" archive --format=tar HEAD buster/plugin | tar -C "$ROOT/dist/stage" -xf -
OVERLAY=$ROOT/dist/stage/buster/plugin
tar -C "$OVERLAY" -cf - . | tar -C "$STAGE" -xf -
rm -rf "$ROOT/dist/stage/buster"
VERSION=$(field "$STAGE/package.json" .version)

N=${VERSION#"$UPSTREAM_VERSION-buster."}
if [ "$N" = "$VERSION" ] || ! [[ "$N" =~ ^[1-9][0-9]*$ ]]; then
  echo "package: buster/plugin/package.json carries $VERSION; on Volumio's $UPSTREAM_VERSION the version is $UPSTREAM_VERSION-buster.<n>" >&2
  exit 1
fi

# The shim payload in the tree is the release the pin names, byte for byte.
if [ -n "$SHIM_DIR" ]; then
  if [ ! -f "$STAGE/alsa-lib/RELEASE" ]; then
    echo "package: the tree has no alsa-lib/RELEASE; scripts/shim-release.sh pin <tag> writes it, and it is committed with the payload" >&2
    exit 1
  fi
  for arch in amd64 arm64 armhf; do
    for f in libpulse.so.0 SOURCE_REVISION; do
      if [ ! -f "$SHIM_DIR/$arch/$f" ]; then
        echo "package: $SHIM_DIR/$arch/$f is missing; scripts/shim-release.sh fetch $SHIM_DIR fetches the pinned release" >&2
        exit 1
      fi
      if ! cmp -s "$SHIM_DIR/$arch/$f" "$STAGE/alsa-lib/$arch/$f"; then
        echo "package: alsa-lib/$arch/$f as committed is not the shim release the pin names; scripts/shim-release.sh pin <tag> moves both together" >&2
        exit 1
      fi
    done
  done
  echo "package: alsa-lib payload is shim release $(head -n 1 "$STAGE/alsa-lib/RELEASE")"
fi

# The other platform's name must not appear anywhere in this tree.
FORBIDDEN='volumio ?4\b|volumio4|bookworm'
if grep -rIl -i -E "$FORBIDDEN" "$STAGE" >/dev/null; then
  echo "package: the tree names the other platform; not shipping:" >&2
  grep -rIn -i -E "$FORBIDDEN" "$STAGE" >&2
  exit 1
fi

# The package.json fields Volumio's plugin tooling expects, checked here first.
node -e '
  const p = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
  const fail = (m) => { console.error("package: package.json: " + m); process.exit(1); };
  for (const k of ["name", "version", "description", "author", "license", "repository"]) if (!p[k]) fail("missing " + k);
  if (!/^\d+\.\d+\.\d+-buster\.[1-9]\d*$/.test(p.version)) fail("version must be <three numbers>-buster.<n>: " + p.version);
  const v = p.volumio_info || {};
  if (!v.prettyName || !v.plugin_type || !v.icon || !v.details) fail("volumio_info needs prettyName, plugin_type, icon, details");
  for (const a of v.architectures || []) if (!["amd64", "armhf", "i386"].includes(a)) fail("architecture " + a + " is not a Volumio plugin architecture (amd64, armhf, i386)");
  if (!Array.isArray(v.os) || v.os.length !== 1 || v.os[0] !== "buster") fail("os must be exactly [\"buster\"]; got " + JSON.stringify(v.os));
  if (!p.engines || !p.engines.node || !p.engines.volumio) fail("engines.node and engines.volumio are required");
' "$STAGE/package.json"

ZIP=$ROOT/dist/$NAME-$VERSION.zip
rm -f "$ZIP"
( cd "$STAGE" && zip -qr "$ZIP" . )
rm -rf "$ROOT/dist/stage"
echo "package: $ZIP: $(stat -c %s "$ZIP") bytes, sha256 $(sha256sum "$ZIP" | cut -d' ' -f1)"

#!/bin/bash
# The Pulse shim this build carries, taken from the shim's release line:
#
#   scripts/shim-release.sh pin <tag>
#   scripts/shim-release.sh fetch [dir]
#   scripts/shim-release.sh verify [dir]
#
# The shim is libpulse.so.0, developed and released in
# github.com/foonerd/alsa_soloist_connect. A release there is the tag
# shim-v<version>: one archive per architecture,
# soloist-shim-<version>-<arch>.tar.gz, holding libpulse.so.0,
# SOURCE_REVISION and LICENSE, with the digests in SHA256SUMS. The payload a
# zip carries is the first two, under alsa-lib/<arch>/.
#
# The alsa-lib/ a zip carries is soloist_connect/alsa-lib/ with
# buster/plugin/alsa-lib/ laid over it, as scripts/package.sh assembles it.
# The pin is the file RELEASE in that folder: the tag on the first line, then
# the digest of each archive and of each payload file. soloist_connect/ is
# the plugin's folder and is never written here, so a pin made in this
# repository goes into the overlay and replaces the one that came with
# that folder.
#
# pin      downloads one release's archives, checks them against its
#          SHA256SUMS, unpacks them into buster/plugin/alsa-lib/<arch>/ and
#          writes buster/plugin/alsa-lib/RELEASE. The version stays stated by
#          hand in buster/plugin/alsa-lib/SOURCE.md; verify checks it.
# fetch    downloads the archives the pin names into <dir> (dist/shim),
#          checks them against the pin, unpacks them into <dir>/<arch>/ and
#          verifies the result. scripts/package.sh --shim <dir> compares the
#          tree it zips with that.
# verify   checks the payload in <dir> against the pin, and that the
#          SOURCE.md a zip carries states the pinned version. Without <dir>
#          the payload is the one a zip would carry. scripts/check.sh runs it.
#
# SHIM_RELEASE_REPO names another owner/repo to read releases from;
# SHIM_RELEASE_BASE another download base, a mirror or file:///... for a
# local check.
set -euo pipefail
ROOT=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"

REPO=${SHIM_RELEASE_REPO:-foonerd/alsa_soloist_connect}
BASE=${SHIM_RELEASE_BASE:-https://github.com/$REPO/releases/download}
ARCHES=(amd64 arm64 armhf)
PAYLOAD=(libpulse.so.0 SOURCE_REVISION)
UPSTREAM=soloist_connect/alsa-lib
OVERLAY=buster/plugin/alsa-lib
SHIPPED=""
TMP=""
trap 'rm -rf ${SHIPPED:+"$SHIPPED"} ${TMP:+"$TMP"}' EXIT

die() { echo "shim-release: $*" >&2; exit 1; }

# The alsa-lib/ a zip carries, assembled in a temporary directory: the plugin's
# folder first, the overlay over it.
assemble() {
  local t
  SHIPPED=$(mktemp -d)
  for t in "$UPSTREAM" "$OVERLAY"; do
    [ ! -d "$t" ] || cp -R "$t/." "$SHIPPED/"
  done
}

# Where the pin a zip carries is kept in this repository.
pin_path() {
  if [ -f "$OVERLAY/RELEASE" ]; then
    printf '%s\n' "$OVERLAY/RELEASE"
  else
    printf '%s\n' "$UPSTREAM/RELEASE"
  fi
}

pin_tag() {
  [ -f "$SHIPPED/RELEASE" ] || die "no pin: neither $OVERLAY/RELEASE nor $UPSTREAM/RELEASE exists; pin <tag> writes the first"
  head -n 1 "$SHIPPED/RELEASE"
}

# The pin's digest lines whose file name starts with the given pattern.
pin_sums() {
  grep -E "^[0-9a-f]{64}  $1" "$SHIPPED/RELEASE" || true
}

# The archive names of one release, in architecture order.
archives() {
  local v=${1#shim-v} a
  for a in "${ARCHES[@]}"; do
    printf 'soloist-shim-%s-%s.tar.gz\n' "$v" "$a"
  done
}

# The payload paths under a payload directory, in architecture order.
payload_paths() {
  local a f
  for a in "${ARCHES[@]}"; do
    for f in "${PAYLOAD[@]}"; do
      printf '%s/%s\n' "$a" "$f"
    done
  done
}

# download <tag> <dir> <name>...: the named assets of a release into dir.
download() {
  local tag=$1 dir=$2 f
  shift 2
  mkdir -p "$dir"
  for f in "$@"; do
    curl -fsSL --retry 3 --retry-delay 2 -o "$dir/$f" "$BASE/$tag/$f" \
      || die "$f is not on release $tag ($BASE/$tag/$f)"
  done
}

# unpack <dir> <dest> <version>: each archive in dir into dest/<arch>/, the
# payload members only.
unpack() {
  local dir=$1 dest=$2 v=$3 a
  for a in "${ARCHES[@]}"; do
    rm -rf "${dest:?}/$a"
    mkdir -p "$dest/$a"
    tar -C "$dest/$a" -xzf "$dir/soloist-shim-$v-$a.tar.gz" "${PAYLOAD[@]}"
  done
}

pin() {
  local tag=$1 v files paths
  case "$tag" in
    shim-v[0-9]*) ;;
    *) die "a shim release tag is shim-v<version>, not '$tag'" ;;
  esac
  v=${tag#shim-v}
  mapfile -t files < <(archives "$tag")
  mapfile -t paths < <(payload_paths)
  TMP=$(mktemp -d)
  download "$tag" "$TMP" SHA256SUMS "${files[@]}"
  (cd "$TMP" && sha256sum -c --quiet --ignore-missing SHA256SUMS) \
    || die "the archives of $tag do not match its SHA256SUMS"
  unpack "$TMP" "$OVERLAY" "$v"
  {
    printf '%s\n' "$tag"
    (cd "$TMP" && sha256sum "${files[@]}")
    (cd "$OVERLAY" && sha256sum "${paths[@]}")
  } > "$OVERLAY/RELEASE"
  echo "shim-release: $tag pinned in $OVERLAY/RELEASE; $OVERLAY/<arch>/ is that release's payload"
  echo "shim-release: the version is stated by hand: 'Library version is **$v**' in $OVERLAY/SOURCE.md; the shim version is also named in buster/plugin/package.json (details) and buster/plugin/README.md"
}

fetch() {
  local dir=$1 tag v files
  case "$dir" in
    ""|.|/|"$UPSTREAM"|"$OVERLAY") die "fetch needs its own directory, not '$dir'" ;;
  esac
  assemble
  tag=$(pin_tag)
  v=${tag#shim-v}
  mapfile -t files < <(archives "$tag")
  rm -rf "$dir"
  download "$tag" "$dir" "${files[@]}"
  pin_sums soloist-shim- | (cd "$dir" && sha256sum -c --quiet) \
    || die "the archives of $tag differ from the pin $(pin_path)"
  unpack "$dir" "$dir" "$v"
  check "$dir" "$dir"
}

# check <dir> <label>: the payload in dir against the pin, and the version
# the shipped SOURCE.md states. assemble has run.
check() {
  local dir=$1 label=$2 tag v want
  tag=$(pin_tag)
  v=${tag#shim-v}
  [ -d "$dir" ] || die "$dir is not a directory"
  want=$(( ${#ARCHES[@]} * ${#PAYLOAD[@]} ))
  [ "$(pin_sums '(amd64|arm64|armhf)/' | wc -l)" -eq "$want" ] || die "$(pin_path) does not list the $want payload files"
  pin_sums '(amd64|arm64|armhf)/' | (cd "$dir" && sha256sum -c --quiet) \
    || die "the payload in $label is not release $tag as pinned in $(pin_path)"
  grep -q "Library version is \*\*$v\*\*" "$SHIPPED/SOURCE.md" 2>/dev/null \
    || die "the alsa-lib/SOURCE.md a zip carries does not state 'Library version is **$v**'; it is $OVERLAY/SOURCE.md"
  echo "shim-release: $label carries $tag, pinned in $(pin_path); SOURCE.md states $v"
}

verify() {
  assemble
  if [ -n "$1" ]; then
    check "$1" "$1"
  else
    check "$SHIPPED" "the zip's alsa-lib/"
  fi
}

usage() {
  echo "usage: scripts/shim-release.sh pin <tag> | fetch [dir] | verify [dir]" >&2
  exit 2
}

case "${1:-}" in
  pin) [ $# -eq 2 ] || usage; pin "$2" ;;
  fetch) [ $# -le 2 ] || usage; fetch "${2:-dist/shim}" ;;
  verify) [ $# -le 2 ] || usage; verify "${2:-}" ;;
  *) usage ;;
esac

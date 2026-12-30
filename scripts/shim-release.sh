#!/bin/bash
# The Soloist ALSA shim this repository carries, taken from the shim's release line:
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
# pin      downloads one release's archives, checks them against its
#          SHA256SUMS, unpacks them into soloist_connect/alsa-lib/<arch>/ and
#          writes the pin, soloist_connect/alsa-lib/RELEASE: the tag on the
#          first line, then the digest of each archive and of each unpacked
#          file. The version stays stated by hand where the docs name it;
#          verify checks the two SOURCE.md files.
# fetch    downloads the archives the pin names into <dir> (dist/shim),
#          checks them against the pin, unpacks them into <dir>/<arch>/ and
#          verifies the result. scripts/package.sh --shim <dir> compares the
#          tree it zips with that.
# verify   checks the payload in <dir> (soloist_connect/alsa-lib) against the
#          pin, and that both alsa-lib/SOURCE.md files state the pinned
#          version. scripts/check.sh runs it.
#
# Releases are read from github.com/foonerd/alsa_soloist_connect.
# SHIM_RELEASE_REPO names another owner/repo; SHIM_RELEASE_BASE another
# download base, a mirror or file:///... for a local check.
set -euo pipefail
ROOT=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"

REPO=${SHIM_RELEASE_REPO:-foonerd/alsa_soloist_connect}
BASE=${SHIM_RELEASE_BASE:-https://github.com/$REPO/releases/download}
ARCHES=(amd64 arm64 armhf)
PAYLOAD=(libpulse.so.0 SOURCE_REVISION)
TREE=soloist_connect/alsa-lib
PIN=$TREE/RELEASE
TMP=""
trap '[ -z "$TMP" ] || rm -rf "$TMP"' EXIT

die() { echo "shim-release: $*" >&2; exit 1; }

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

pin_tag() {
  [ -f "$PIN" ] || die "no pin at $PIN; pin <tag> writes it"
  head -n 1 "$PIN"
}

# The pin's digest lines whose file name starts with the given pattern.
pin_sums() {
  grep -E "^[0-9a-f]{64}  $1" "$PIN" || true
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
  unpack "$TMP" "$TREE" "$v"
  {
    printf '%s\n' "$tag"
    (cd "$TMP" && sha256sum "${files[@]}")
    (cd "$TREE" && sha256sum "${paths[@]}")
  } > "$PIN"
  echo "shim-release: $tag pinned in $PIN; $TREE/<arch>/ is that release's payload"
  echo "shim-release: the version is stated by hand: 'Library version is **$v**' in $TREE/SOURCE.md and buster/plugin/alsa-lib/SOURCE.md; the shim version is also named in soloist_connect/package.json (details) and README.md"
}

fetch() {
  local dir=$1 tag v files
  case "$dir" in
    ""|.|/|"$TREE") die "fetch needs its own directory, not '$dir'" ;;
  esac
  tag=$(pin_tag)
  v=${tag#shim-v}
  mapfile -t files < <(archives "$tag")
  rm -rf "$dir"
  download "$tag" "$dir" "${files[@]}"
  pin_sums soloist-shim- | (cd "$dir" && sha256sum -c --quiet) \
    || die "the archives of $tag differ from the pin $PIN"
  unpack "$dir" "$dir" "$v"
  verify "$dir"
}

verify() {
  local dir=$1 tag v f want
  tag=$(pin_tag)
  v=${tag#shim-v}
  [ -d "$dir" ] || die "$dir is not a directory"
  want=$(( ${#ARCHES[@]} * ${#PAYLOAD[@]} ))
  [ "$(pin_sums '(amd64|arm64|armhf)/' | wc -l)" -eq "$want" ] || die "$PIN does not list the $want payload files"
  pin_sums '(amd64|arm64|armhf)/' | (cd "$dir" && sha256sum -c --quiet) \
    || die "the payload in $dir is not release $tag as pinned"
  for f in "$TREE/SOURCE.md" buster/plugin/alsa-lib/SOURCE.md; do
    grep -q "Library version is \*\*$v\*\*" "$f" || die "$f does not state 'Library version is **$v**'"
  done
  echo "shim-release: $dir carries $tag; both SOURCE.md state $v"
}

usage() {
  echo "usage: scripts/shim-release.sh pin <tag> | fetch [dir] | verify [dir]" >&2
  exit 2
}

case "${1:-}" in
  pin) [ $# -eq 2 ] || usage; pin "$2" ;;
  fetch) [ $# -le 2 ] || usage; fetch "${2:-dist/shim}" ;;
  verify) [ $# -le 2 ] || usage; verify "${2:-$TREE}" ;;
  *) usage ;;
esac

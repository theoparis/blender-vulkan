#!/bin/bash
# Fetch Git LFS pointer files in a Blender source tree from projects.blender.org.
# Usage: lfs-fetch.sh <src_dir> [lfs_endpoint_base]
#
# GitHub's LFS endpoint does not serve the Blender mirror's objects, so the
# object API of projects.blender.org is used directly. Only pointer files under
# the directories Blender needs at runtime are fetched.
set -euo pipefail

src_dir="${1:?usage: lfs-fetch.sh <src_dir> [endpoint_base]}"
base="${2:-https://projects.blender.org/blender/blender.git/info/lfs/objects}"

cd "$src_dir"

mapfile -t pointers < <(
  grep -rl --include='*' -m1 '^version https://git-lfs.github.com/spec/v1$' \
    release scripts assets 2>/dev/null || true
)
echo "lfs-fetch: ${#pointers[@]} pointer files found"

fetch_one() {
  local f="$1" oid code
  oid="$(sed -n 's/^oid sha256:\(.*\)$/\1/p' "$f" | head -n1)"
  [ -n "$oid" ] || return 0
  code="$(curl -sL --retry 3 --max-time 300 -o "$f.tmp" -w '%{http_code}' \
    "${base}/${oid}")"
  if [ "$code" = "200" ]; then
    mv "$f.tmp" "$f"
  else
    rm -f "$f.tmp"
    echo "lfs-fetch: FAILED $f (HTTP $code)" >&2
    return 1
  fi
}

failed=0
export -f fetch_one
export base
printf '%s\0' "${pointers[@]}" |
  xargs -0 -P "${LFS_PARALLEL:-8}" -I{} bash -c 'fetch_one "$@"' _ {} || failed=1

if [ "$failed" -ne 0 ]; then
  echo "lfs-fetch: one or more objects failed to download" >&2
  exit 1
fi
echo "lfs-fetch: done"

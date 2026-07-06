#!/bin/sh

set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source=scripts/lib.sh
. "$ROOT/scripts/lib.sh"
load_config "$ROOT"
require_command git

DEST=${UPSTREAM_DIR:-"$ROOT/.cache/upstream"}
mkdir -p "$(dirname -- "$DEST")"

tag_refs=$(git ls-remote \
  "$UPSTREAM_REPOSITORY" \
  "refs/tags/$UPSTREAM_VERSION" \
  "refs/tags/$UPSTREAM_VERSION^{}")

tag_commit=$(printf '%s\n' "$tag_refs" | awk '/\^\{\}$/ {print $1; found=1} END {if (!found) exit 1}') || \
  tag_commit=$(printf '%s\n' "$tag_refs" | awk 'NR == 1 {print $1}')

if [ -z "$tag_commit" ]; then
  printf 'Upstream tag does not exist: %s\n' "$UPSTREAM_VERSION" >&2
  exit 1
fi

if [ "$tag_commit" != "$UPSTREAM_COMMIT" ]; then
  printf 'Upstream tag verification failed\n' >&2
  printf 'Expected: %s -> %s\n' "$UPSTREAM_VERSION" "$UPSTREAM_COMMIT" >&2
  printf 'Actual:   %s -> %s\n' "$UPSTREAM_VERSION" "$tag_commit" >&2
  exit 1
fi

if [ ! -d "$DEST/.git" ]; then
  mkdir -p "$DEST"
  git -C "$DEST" init --quiet
  git -C "$DEST" remote add origin "$UPSTREAM_REPOSITORY"
else
  git -C "$DEST" remote set-url origin "$UPSTREAM_REPOSITORY"
fi

git -C "$DEST" fetch --quiet --depth 1 origin "$UPSTREAM_COMMIT"
git -C "$DEST" checkout --quiet --detach --force FETCH_HEAD

actual_commit=$(git -C "$DEST" rev-parse HEAD)
if [ "$actual_commit" != "$UPSTREAM_COMMIT" ]; then
  printf 'Checked out an unexpected commit: %s\n' "$actual_commit" >&2
  exit 1
fi

if [ -n "$(git -C "$DEST" status --short)" ]; then
  printf 'Upstream working tree is not clean: %s\n' "$DEST" >&2
  exit 1
fi

printf 'Verified upstream %s at %s\n' "$UPSTREAM_VERSION" "$UPSTREAM_COMMIT"


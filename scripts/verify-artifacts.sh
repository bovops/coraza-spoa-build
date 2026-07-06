#!/bin/sh

set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source=scripts/lib.sh
. "$ROOT/scripts/lib.sh"
load_config "$ROOT"
require_command docker
require_command file

DIST_DIR=${DIST_DIR:-"$ROOT/dist"}
VERSION=$(version_without_v)
EXPECTED_VERSION=$(embedded_version)

for arch in amd64 arm64; do
  binary="$DIST_DIR/coraza-spoa_${VERSION}_linux_${arch}"

  if [ ! -x "$binary" ]; then
    printf 'Missing executable artifact: %s\n' "$binary" >&2
    exit 1
  fi

  description=$(file "$binary")
  printf '%s\n' "$description"

  printf '%s\n' "$description" | grep -q 'ELF 64-bit'
  printf '%s\n' "$description" | grep -q 'statically linked'

  case "$arch:$description" in
    amd64:*x86-64*)
      runtime_image=$GO_IMAGE_AMD64
      ;;
    arm64:*ARM\ aarch64*)
      runtime_image=$GO_IMAGE_ARM64
      ;;
    *)
      printf 'Artifact architecture mismatch: %s\n' "$description" >&2
      exit 1
      ;;
  esac

  version_output=$(docker run --rm \
    --platform "linux/$arch" \
    --volume "$binary:/coraza-spoa:ro" \
    "$runtime_image" \
    /coraza-spoa -version)

  printf '%s\n' "$version_output" | sed -n '1p'
  printf '%s\n' "$version_output" | grep -Fq "version	$EXPECTED_VERSION"
  printf '%s\n' "$version_output" | grep -Fq 'CGO_ENABLED=0'
done

printf 'All artifacts passed validation\n'

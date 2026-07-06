#!/bin/sh

set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source=scripts/lib.sh
. "$ROOT/scripts/lib.sh"
load_config "$ROOT"
require_command docker

UPSTREAM_DIR=${UPSTREAM_DIR:-"$ROOT/.cache/upstream"}
DIST_DIR=${DIST_DIR:-"$ROOT/dist"}
ARCHITECTURES=${ARCHITECTURES:-"amd64 arm64"}
VERSION=$(version_without_v)
EMBEDDED_VERSION=$(embedded_version)

if [ ! -d "$UPSTREAM_DIR/.git" ]; then
  printf 'Upstream source is missing; run make fetch first\n' >&2
  exit 1
fi

mkdir -p "$DIST_DIR"

for arch in $ARCHITECTURES; do
  case "$arch" in
    amd64 | arm64) ;;
    *)
      printf 'Unsupported architecture: %s\n' "$arch" >&2
      exit 1
      ;;
  esac

  output_name="coraza-spoa_${VERSION}_linux_${arch}"
  temp_dir=$(mktemp -d)

  cleanup_temp() {
    rm -rf "$temp_dir"
  }
  trap cleanup_temp EXIT HUP INT TERM

  printf 'Building %s with version %s\n' "$output_name" "$EMBEDDED_VERSION"

  docker buildx build \
    --platform "linux/$arch" \
    --build-arg "GO_IMAGE=$GO_IMAGE" \
    --build-arg "VERSION=$EMBEDDED_VERSION" \
    --output "type=local,dest=$temp_dir" \
    --file "$ROOT/Dockerfile" \
    "$UPSTREAM_DIR"

  install -m 0755 "$temp_dir/coraza-spoa" "$DIST_DIR/$output_name"
  cleanup_temp
  trap - EXIT HUP INT TERM
done


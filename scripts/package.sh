#!/bin/sh

set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
# shellcheck source=scripts/lib.sh
. "$ROOT/scripts/lib.sh"
load_config "$ROOT"
require_command docker

UPSTREAM_DIR=${UPSTREAM_DIR:-"$ROOT/.cache/upstream"}
DIST_DIR=${DIST_DIR:-"$ROOT/dist"}
VERSION=$(version_without_v)
EMBEDDED_VERSION=$(embedded_version)
REQUIRE_SBOM=${REQUIRE_SBOM:-0}
SYFT_BIN=${SYFT_BIN:-}

mkdir -p "$DIST_DIR"

if [ -z "$SYFT_BIN" ] && command -v syft >/dev/null 2>&1; then
  SYFT_BIN=$(command -v syft)
fi

if [ "$REQUIRE_SBOM" = "1" ] && [ -z "$SYFT_BIN" ]; then
  printf 'Syft is required but SYFT_BIN is not set\n' >&2
  exit 1
fi

cp "$UPSTREAM_DIR/LICENSE" "$DIST_DIR/LICENSE-coraza-spoa.txt"

commit_time=$(git -C "$UPSTREAM_DIR" show -s --format=%cI "$UPSTREAM_COMMIT")

{
  printf '{\n'
  printf '  "upstream_repository": "%s",\n' "$UPSTREAM_REPOSITORY"
  printf '  "upstream_version": "%s",\n' "$UPSTREAM_VERSION"
  printf '  "upstream_commit": "%s",\n' "$UPSTREAM_COMMIT"
  printf '  "upstream_commit_time": "%s",\n' "$commit_time"
  printf '  "embedded_version": "%s",\n' "$EMBEDDED_VERSION"
  printf '  "builder_image": "%s"\n' "$GO_IMAGE"
  printf '}\n'
} > "$DIST_DIR/build-metadata.json"

: > "$DIST_DIR/go-build-info.txt"

for arch in amd64 arm64; do
  binary_name="coraza-spoa_${VERSION}_linux_${arch}"
  binary="$DIST_DIR/$binary_name"

  if [ ! -x "$binary" ]; then
    printf 'Missing executable artifact: %s\n' "$binary" >&2
    exit 1
  fi

  {
    printf '===== %s =====\n' "$binary_name"
    docker run --rm \
      --platform linux/amd64 \
      --volume "$DIST_DIR:/dist:ro" \
      "$GO_IMAGE_AMD64" \
      go version -m "/dist/$binary_name"
    printf '\n'
  } >> "$DIST_DIR/go-build-info.txt"

  if [ -n "$SYFT_BIN" ]; then
    "$SYFT_BIN" "file:$binary" \
      -o "spdx-json=$DIST_DIR/${binary_name}.spdx.json"
  fi
done

{
  printf '# Coraza SPOA %s internal build\n\n' "$UPSTREAM_VERSION"
  printf -- '- Upstream: `%s`\n' "$UPSTREAM_REPOSITORY"
  printf -- '- Upstream tag: `%s`\n' "$UPSTREAM_VERSION"
  printf -- '- Upstream commit: `%s`\n' "$UPSTREAM_COMMIT"
  printf -- '- Embedded version: `%s`\n' "$EMBEDDED_VERSION"
  printf -- '- Architectures: `linux/amd64`, `linux/arm64`\n'
  printf -- '- Build mode: static, `CGO_ENABLED=0`\n\n'
  printf 'Verify downloads using `checksums.txt` and GitHub artifact attestations when enabled.\n'
} > "$DIST_DIR/RELEASE_NOTES.md"

temp_checksums="$DIST_DIR/.checksums.tmp"
: > "$temp_checksums"

find "$DIST_DIR" -maxdepth 1 -type f \
  ! -name 'checksums.txt' \
  ! -name '.checksums.tmp' \
  -print | sort | while IFS= read -r file_path; do
    sha256_file "$file_path" | sed "s#  $DIST_DIR/#  #"
  done > "$temp_checksums"

mv "$temp_checksums" "$DIST_DIR/checksums.txt"
printf 'Release assets are ready in %s\n' "$DIST_DIR"

#!/bin/sh

set -eu

project_root() {
  CDPATH= cd -- "$(dirname -- "$0")/.." && pwd
}

load_config() {
  root=$1

  if [ ! -f "$root/upstream.env" ]; then
    printf 'Missing configuration: %s\n' "$root/upstream.env" >&2
    exit 1
  fi

  set -a
  # shellcheck disable=SC1091
  . "$root/upstream.env"
  set +a

  : "${UPSTREAM_REPOSITORY:?UPSTREAM_REPOSITORY is required}"
  : "${UPSTREAM_VERSION:?UPSTREAM_VERSION is required}"
  : "${UPSTREAM_COMMIT:?UPSTREAM_COMMIT is required}"
  : "${GO_IMAGE:?GO_IMAGE is required}"
  : "${GO_IMAGE_AMD64:?GO_IMAGE_AMD64 is required}"
  : "${GO_IMAGE_ARM64:?GO_IMAGE_ARM64 is required}"

  case "$UPSTREAM_VERSION" in
    v[0-9]*.[0-9]*.[0-9]*) ;;
    *)
      printf 'Unsafe UPSTREAM_VERSION: %s\n' "$UPSTREAM_VERSION" >&2
      exit 1
      ;;
  esac

  case "$UPSTREAM_COMMIT" in
    *[!0-9a-f]* | "")
      printf 'UPSTREAM_COMMIT must be a lowercase hexadecimal Git commit\n' >&2
      exit 1
      ;;
  esac

  if [ "${#UPSTREAM_COMMIT}" -ne 40 ]; then
    printf 'UPSTREAM_COMMIT must contain exactly 40 characters\n' >&2
    exit 1
  fi
}

require_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'Required command is not installed: %s\n' "$1" >&2
    exit 1
  fi
}

version_without_v() {
  printf '%s\n' "${UPSTREAM_VERSION#v}"
}

embedded_version() {
  revision=${BUILD_REVISION:-1}

  case "$revision" in
    *[!0-9A-Za-z.-]* | "")
      printf 'BUILD_REVISION contains unsupported characters: %s\n' "$revision" >&2
      exit 1
      ;;
  esac

  printf '%s+build.%s\n' "$UPSTREAM_VERSION" "$revision"
}

sha256_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1"
  else
    shasum -a 256 "$1"
  fi
}

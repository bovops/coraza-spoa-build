#!/bin/sh

set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

rm -rf "$ROOT/.cache/upstream" "$ROOT/dist"


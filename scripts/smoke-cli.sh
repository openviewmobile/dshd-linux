#!/usr/bin/env bash
# Exercise the packaged launcher itself, even if a working dsh is on PATH.
set -euo pipefail
app="${1:?usage: smoke-cli.sh <unpacked application directory>}"
launcher="$app/resources/runtime/cli/bin/dsh"

version=$(timeout 30s "$launcher" --version)
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.+-]+)?$ ]]; then
  printf 'Unexpected dsh --version output: %q\n' "$version" >&2
  exit 1
fi
printf 'Bundled dsh version: %s\n' "$version"

#!/usr/bin/env bash
# GitHub Actions arm64 smoke: install/launch the released AppImage and confirm
# the desktop shell starts its local dsh web endpoint. No user credentials are
# used, so this checks packaging/startup only, not a model turn.
set -euo pipefail
version="${1:-0.2.2-rc.1.9}"
url="https://github.com/openviewmobile/dshd-linux/releases/download/v${version}/deepseek-harness-${version}-linux-arm64-unsigned.AppImage"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fL --retry 3 -o "$tmp/app.AppImage" "$url"
chmod +x "$tmp/app.AppImage"
set +e
timeout 30s xvfb-run -a "$tmp/app.AppImage" --appimage-extract-and-run \
  --no-sandbox --disable-gpu >"$tmp/app.log" 2>&1
code=$?
set -e
if ! grep -q 'dsh web:' "$tmp/app.log"; then
  echo "arm64 AppImage did not reach dsh web (exit $code)" >&2
  tail -80 "$tmp/app.log" >&2
  exit 1
fi
echo "arm64 AppImage reached dsh web"
grep 'dsh web:' "$tmp/app.log" | tail -1

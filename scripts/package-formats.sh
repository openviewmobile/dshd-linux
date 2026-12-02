#!/usr/bin/env bash
# Build AppImage + deb + rpm + Flatpak for the current Linux architecture.
# Run inside the image built from this project's Dockerfile (flatpak/flatpak-builder included).
set -euo pipefail
SRC="${SRC:-/src}"
REPO_URL="${REPO_URL:-https://github.com/deepseek-ai/deepseek-harness.git}"
UPSTREAM_REF="${UPSTREAM_REF:-}"
PATCH_DIR="${PATCH_DIR:-/work/patches}"
ARCH="$(uname -m)"
case "$ARCH" in
  aarch64|arm64) SUFFIX="arm64" ;;
  x86_64|amd64) SUFFIX="x64" ;;
  *) echo "unsupported arch: $ARCH" >&2; exit 1 ;;
esac

if [ ! -d "$SRC/.git" ]; then
  git clone --depth 1 "$REPO_URL" "$SRC"
fi
cd "$SRC"
if [ -n "$UPSTREAM_REF" ]; then
  git fetch --depth 1 origin "$UPSTREAM_REF"
  git checkout --detach FETCH_HEAD
fi
git reset --hard HEAD >/dev/null
git clean -fd >/dev/null
apply_patch() {
  if git apply --check "$1" 2>/dev/null; then
    git apply "$1"
  elif git apply --reverse --check "$1" 2>/dev/null; then
    echo "already applied: $1"
  else
    echo "patch does not apply: $1" >&2
    exit 1
  fi
}
apply_patch "$PATCH_DIR/0001-linux-desktop-target.patch"
apply_patch "$PATCH_DIR/0002-linux-deb-rpm-flatpak.patch"
apply_patch "$PATCH_DIR/0003-primary-runtime-mirrors.patch"
apply_patch "$PATCH_DIR/0004-flatpak-launch.patch"
apply_patch "$PATCH_DIR/0005-linux-office-fallback.patch"
apply_patch "$PATCH_DIR/0006-linux-skip-office-smoke.patch"
apply_patch "$PATCH_DIR/0007-linux-appimage-update.patch"
apply_patch "$PATCH_DIR/0008-linux-window-icon.patch"
apply_patch "$PATCH_DIR/0009-linux-unsigned-update.patch"
apply_patch "$PATCH_DIR/0010-linux-disable-differential-update.patch"

if [ "${SKIP_INSTALL:-0}" != "1" ]; then
  pnpm install --frozen-lockfile --reporter=append-only
fi

# The Linux native LibreOfficeKit packages are not published; pnpm leaves
# incomplete directories behind. Remove them so the runtime uses the bundled
# WASM engine instead of failing in the packaged smoke test.
if [ "$(uname -s)" = "Linux" ]; then
  find "$SRC" -path '*/node_modules/@deepseek-ai/libreoffice-kit-linux-*-glibc' \
    -prune -exec rm -rf {} +
  find "$SRC" -path '*/node_modules/.pnpm/@deepseek-ai+libreoffice-kit-linux-*-glibc*' \
    -prune -exec rm -rf {} +
  # Some pnpm/electron-builder layouts recreate an empty native package
  # directory. Force the library to skip the native target on Linux so it
  # selects the bundled WASM engine even if that directory reappears.
  while IFS= read -r -d '' kit; do
    target="$(readlink -f "$kit")"
    sed -i 's/if (target !== void 0) {/if (false \&\& target !== void 0) {/' "$target"
    grep -q 'if (false && target !== void 0)' "$target" || {
      echo "failed to force WASM engine: $target" >&2
      exit 1
    }
  done < <(find "$SRC" -path '*/node_modules/@deepseek-ai/libreoffice-kit/lib/index.js' -print0)
fi

# electron-builder reads Linux icons from the project build directory.  Keep
# the icon set in packaging/ so the AppImage, deb, rpm and Flatpak targets all
# get 16px..512px entries instead of a single 1024px image.
if [ -d "$PATCH_DIR/../packaging/linux/icons" ]; then
  mkdir -p "$SRC/apps/desktop/build/icons"
  cp -a "$PATCH_DIR/../packaging/linux/icons/." "$SRC/apps/desktop/build/icons/"
fi

if [ -n "${DSH_DESKTOP_BUILD_VERSION:-}" ]; then
  pnpm --filter @deepseek-ai/dsh-desktop "package:linux:${SUFFIX}" -- --build-version "$DSH_DESKTOP_BUILD_VERSION"
else
  pnpm --filter @deepseek-ai/dsh-desktop "package:linux:${SUFFIX}"
fi
echo "artifacts: $SRC/apps/desktop/.desktop-build/targets/linux-${SUFFIX}/unsigned-artifacts"
find "$SRC/apps/desktop/.desktop-build/targets/linux-${SUFFIX}/unsigned-artifacts" -maxdepth 1 -type f -printf '%f\\n' | sort

#!/usr/bin/env bash
# Build the wiliwili Gizlet package on a native ARM64 Linux runner.
#
# It fetches upstream wiliwili at the pinned commit, applies
# patches/gizlet-port.patch, builds its dependencies from source into a
# private prefix, builds wiliwili with SDL2 + GLES2 + EGL, stages the app with
# only the libraries Gizlet Runtime 1 does not provide, and packs dist/*.gzl.
#
# Requirements: Linux aarch64, build tools and headers listed in
# .github/workflows/build-gizlet.yml, meson + glad2 on PATH. See BUILDING.md.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export WORK="${WORK:-$ROOT/.ci-work}"
export DEPS="${DEPS:-$WORK/deps}"
export JOBS="${JOBS:-$(nproc)}"

mkdir -p "$WORK" "$DEPS"

echo "=== wiliwili Gizlet CI build ==="
echo "root: $ROOT"
echo "work: $WORK"
echo "deps: $DEPS"
echo "arch: $(uname -m), jobs: $JOBS"
test "$(uname -m)" = "aarch64" || {
  echo "error: build on aarch64 (ubuntu-24.04-arm); this build produces a Gizlet aarch64 package" >&2
  exit 1
}

bash "$ROOT/ci/build-deps.sh"
bash "$ROOT/ci/build-wiliwili.sh"

STAGE="$WORK/stage"
rm -rf "$STAGE"
mkdir -p "$STAGE/bin"

# The Gizlet launcher entry: a dynamic AArch64 PIE (entry = bin/launch).
gcc -O2 -s -Wall -Wextra -o "$STAGE/bin/launch" "$ROOT/launch/launch.c"

python3 "$ROOT/ci/stage.py" \
  --binary "$WORK/build/wiliwili/wiliwili" \
  --deps-lib "$DEPS/lib" \
  --resources "$WORK/src/wiliwili/resources" \
  --icon "$ROOT/icon.png" \
  --stage "$STAGE"

rm -rf "$ROOT/dist"
mkdir -p "$ROOT/dist"
python3 "$ROOT/tools/pack_gzl.py" "$STAGE" "$ROOT/dist"

echo "=== package ==="
ls -lh "$ROOT/dist"/*.gzl
sha256sum "$ROOT/dist"/*.gzl


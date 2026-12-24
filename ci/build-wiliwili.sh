#!/usr/bin/env bash
# Fetch wiliwili at the pinned upstream commit, apply the Gizlet port, build it.
# Called by ci/build.sh.
set -euo pipefail

: "${WORK:?WORK is not set}"
: "${DEPS:?DEPS is not set}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
JOBS="${JOBS:-$(nproc)}"
SRC="$WORK/src"
UPSTREAM="$SRC/wiliwili"
UPSTREAM_REPO="https://github.com/xfangfang/wiliwili.git"
UPSTREAM_COMMIT="88e5876bea9502d06f46a8656e3530684d3aaf7d"   # yoga, v1.6.0

mkdir -p "$SRC"
if [ ! -d "$UPSTREAM/.git" ]; then
  echo "=== cloning wiliwili ==="
  git clone --no-checkout --branch yoga --single-branch "$UPSTREAM_REPO" "$UPSTREAM"
fi
git -C "$UPSTREAM" checkout -f "$UPSTREAM_COMMIT"
git -C "$UPSTREAM" reset --hard "$UPSTREAM_COMMIT"
git -C "$UPSTREAM" clean -fd -e resources/font/keymap_switch.ttf

# wiliwili submodules. Borealis' SDL/GLFW submodules are not needed: this port
# uses the system libSDL2 from the runner.
git -C "$UPSTREAM" submodule update --init --depth 1

echo "=== applying Gizlet port patch ==="
git -C "$UPSTREAM" apply "$ROOT/patches/gizlet-port.patch"

install -m 0644 "$ROOT/assets/keymap_switch.ttf" "$UPSTREAM/resources/font/keymap_switch.ttf"
cp -a "$ROOT/overlay/resources/i18n/." "$UPSTREAM/resources/i18n/"

export PKG_CONFIG_PATH="$DEPS/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
export LD_LIBRARY_PATH="$DEPS/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

echo "=== cmake wiliwili ==="
rm -rf "$WORK/build/wiliwili"
cmake -S "$UPSTREAM" -B "$WORK/build/wiliwili" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DPLATFORM_DESKTOP=ON -DUSE_SDL2=ON -DUSE_SYSTEM_SDL2=ON -DUSE_GLES2=ON -DUSE_EGL=ON \
  -DUSE_SYSTEM_CURL=ON -DINSTALL=OFF \
  -DBRLS_UNITY_BUILD=ON -DCMAKE_UNITY_BUILD_BATCH_SIZE=16 \
  -DCMAKE_PREFIX_PATH="$DEPS" -DCMAKE_BUILD_RPATH="$DEPS/lib" \
  -DCMAKE_CXX_FLAGS="-DGIZLET_PORT"
echo "=== ninja wiliwili ==="
ninja -C "$WORK/build/wiliwili" -j "$JOBS" wiliwili
ls -lh "$WORK/build/wiliwili/wiliwili"


#!/usr/bin/env bash
# Developer entry points for the Gizlet wiliwili port.
#
# This repository is a port overlay: the full wiliwili source and the ARM64
# build environment live on the build machine (see BUILDING.md). run/build
# explain how to reach it; test validates the local package; package builds a
# .gzl from a staged app tree.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

cmd="${1:-}"
case "$cmd" in
  run)
    if [ -x build/wiliwili/wiliwili ]; then
      exec build/wiliwili/wiliwili "${@:2}"
    fi
    echo "run: this port runs on Gizlet OS (aarch64, SDL2 KMSDRM)."
    echo "Build on the ARM64 host (BUILDING.md) and install dist/*.gzl on the device."
    ;;
  build)
    echo "build: wiliwili is compiled on the ARM64 build machine at 127.0.0.1:2222;"
    echo "see BUILDING.md (cmake flags, GIZLET_PORT, meson deps)."
    if [ "${GIZLET_BUILD_REMOTE:-0}" = "1" ]; then
      ssh -p 2222 root@127.0.0.1 /root/wiliwili-build/scripts/run_ninja.sh
    fi
    ;;
  test)
    python - <<'PY'
import hashlib, json, zipfile
from pathlib import Path
root = Path(__file__).resolve().parent.parent
pkgs = sorted((root / "dist").glob("*.gzl"))
if not pkgs:
    raise SystemExit("test: no .gzl in dist/")
for p in pkgs:
    z = zipfile.ZipFile(p)
    assert z.testzip() is None
    m = json.loads(z.read("manifest.json"))
    for line in z.read("CHECKSUMS").decode().splitlines():
        h, name = line.split("  ", 1)
        assert hashlib.sha256(z.read(name)).hexdigest() == h, name
    assert m["entry"] in z.namelist()
    print("ok", p.name, m["version"], len(z.namelist()), "entries")
PY
    ;;
  package)
    : "${STAGE:?set STAGE to the staged app directory (bin/ lib/ resources/ icon.png)}"
    python tools/pack_gzl.py "$STAGE" dist
    ;;
  *)
    echo "usage: $0 {run|build|test|package}" >&2
    exit 2
    ;;
esac

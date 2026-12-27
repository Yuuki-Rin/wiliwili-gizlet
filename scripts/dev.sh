#!/usr/bin/env bash
# Developer entry points for the Gizlet wiliwili port.
#
# This repository is a port overlay: upstream wiliwili source is fetched at a
# pinned commit by ci/build.sh. run uses a local desktop build for preview;
# build runs the same pipeline GitHub Actions uses (Linux aarch64); test
# validates the local package; package builds a .gzl from a staged app tree.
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
    echo "build: runs ci/build.sh (Linux aarch64; needs the packages and Python tools listed in BUILDING.md)."
    exec bash "$ROOT/ci/build.sh"
    ;;
  test)
    python - <<'PY'
import hashlib, json, zipfile
from pathlib import Path
# dev.sh has already cd'd to the repository root. In a heredoc __file__ is
# <stdin>, whose parent is not the repo, so use the current directory.
root = Path.cwd()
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

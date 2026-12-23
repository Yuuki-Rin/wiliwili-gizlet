#!/usr/bin/env python3
"""Build a Gizlet .gzl from a staged app tree.

    python tools/pack_gzl.py STAGE DIST

STAGE is the app root as it will be installed (bin/, lib/, resources/, icon.png).
The manifest (schema 3, kind = app) is generated from ../gizlet.toml; CHECKSUMS
covers manifest.json and every other regular file. Requires Python 3.11+.
"""
import hashlib
import json
import os
import sys
import tomllib
import zipfile
from pathlib import Path


MANIFEST_FIELDS = (
    "id", "name", "names", "version", "description", "descriptions",
    "color", "category", "runtime", "icon",
)


def main(root: Path, stage: Path, dist: Path) -> Path:
    spec = tomllib.loads((root / "gizlet.toml").read_text(encoding="utf-8"))
    package = spec["packages"][0]
    manifest = {"schema": 3, "kind": spec.get("kind", "app")}
    for key in MANIFEST_FIELDS:
        if key in spec:
            manifest[key] = spec[key]
    manifest["runtime"] = spec.get("runtime", 1)
    manifest["target"] = package["target"]
    manifest["tier"] = package["tier"]
    manifest["entry"] = package["entry"]
    if "platform" in spec:
        manifest["platform"] = spec["platform"]

    if not (stage / package["entry"]).is_file():
        sys.exit(f"pack_gzl.py: {package['entry']} is not in {stage}")

    files = {
        path.relative_to(stage).as_posix(): path
        for path in sorted(stage.rglob("*"))
        if path.is_file()
    }
    if "manifest.json" in files or "CHECKSUMS" in files:
        sys.exit("pack_gzl.py: stage must not contain manifest.json or CHECKSUMS")
    data = {name: path.read_bytes() for name, path in files.items()}
    data["manifest.json"] = (json.dumps(manifest, ensure_ascii=False, indent=2) + "\n").encode()
    checksums = "".join(
        f"{hashlib.sha256(body).hexdigest()}  {name}\n"
        for name, body in sorted(data.items())
    )
    data["CHECKSUMS"] = checksums.encode()

    dist.mkdir(parents=True, exist_ok=True)
    out = dist / (
        f"{spec['id']}-{spec['version']}-{package['target']}-{package['tier']}.gzl"
    )
    with zipfile.ZipFile(out, "w") as archive:
        for name in ["manifest.json", "CHECKSUMS", *sorted(files)]:
            info = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            # On Windows os.access(X_OK) is not meaningful; the launchers are
            # the only executables in this package and live under bin/.
            executable = name in files and name.startswith("bin/")
            info.external_attr = (0o100755 if executable else 0o100644) << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            archive.writestr(info, data[name])
    return out


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: pack_gzl.py STAGE DIST")
    print(main(Path(__file__).resolve().parent.parent, Path(sys.argv[1]), Path(sys.argv[2])))

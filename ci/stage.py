#!/usr/bin/env python3
"""Stage the Gizlet app tree from a built wiliwili binary.

Copies bin/wiliwili (stripped), resources/, icon.png and .so libraries, then
walks the ELF DT_NEEDED closure and bundles only the SONAMEs that Gizlet
Runtime 1 does not provide. Every unresolved reference is an error.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

# SONAMEs provided by Gizlet Runtime 1 (runtime/packages.lock.json). Never
# bundle these: the device has newer, ABI-compatible copies.
PROVIDED = set("""
libc.so.6 libm.so.6 libgcc_s.so.1 libstdc++.so.6 ld-linux-aarch64.so.1
libcrypto.so.3 libssl.so.3
libSDL2-2.0.so.0
libwebp.so.7
libz.so.1
libasound.so.2
libdrm.so.2 libgbm.so.1
libEGL.so.1 libGLdispatch.so.0
libfreetype.so.6 libpng16.so.16 libjpeg.so.8 libexpat.so.1 libffi.so.8
libglib-2.0.so.0
libgnutls.so.30 libhogweed.so.6 libnettle.so.8 libgmp.so.10
libp11-kit.so.0 libtasn1.so.6 libidn2.so.0 libpsl.so.5 libnghttp2.so.14
libbrotlicommon.so.1 libbrotlidec.so.1 libzstd.so.1
libgssapi_krb5.so.2 libkrb5.so.3 libk5crypto.so.3 libkrb5support.so.0
libcom_err.so.2 libkeyutils.so.1
libvorbis.so.0 libvorbisenc.so.2 libogg.so.0 libopus.so.0
libcap.so.2 libsystemd.so.0 libbsd.so.0 libmd.so.0
libX11.so.6 libX11-xcb.so.1 libXau.so.6 libXdmcp.so.6
libXext.so.6 libXfixes.so.3 libXxf86vm.so.1 libxcb.so.1 libxcb-randr.so.0
libwayland-client.so.0 libwayland-server.so.0
libresolv.so.2 libpthread.so.0 libdl.so.2 librt.so.1
""".split())

# A conservative guard against bundling the big system libraries.
FORBIDDEN = {"libc.so.6", "libm.so.6", "libgcc_s.so.1", "libstdc++.so.6",
             "libSDL2-2.0.so.0", "libEGL.so.1", "libGLESv2.so.2", "libdrm.so.2",
             "libgbm.so.1", "libasound.so.2", "libwebp.so.7", "libssl.so.3",
             "libcrypto.so.3", "ld-linux-aarch64.so.1"}


def needed(path: str) -> list[str]:
    out = subprocess.check_output(["readelf", "-d", path], text=True)
    return re.findall(r"\(NEEDED\).*?\[(.*?)\]", out)


def strip(path: str) -> None:
    subprocess.check_call(["strip", "--strip-unneeded", path])


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--binary", required=True)
    ap.add_argument("--deps-lib", required=True)
    ap.add_argument("--resources", required=True)
    ap.add_argument("--icon", required=True)
    ap.add_argument("--stage", required=True)
    a = ap.parse_args()

    binary = Path(a.binary).resolve()
    deps_lib = str(Path(a.deps_lib).resolve())
    stage = Path(a.stage).resolve()
    stage_bin = stage / "bin"
    stage_lib = stage / "lib"
    stage.mkdir(parents=True, exist_ok=True)
    stage_bin.mkdir(exist_ok=True)
    if stage_lib.exists():
        shutil.rmtree(stage_lib)
    stage_lib.mkdir(parents=True)
    if (stage / "resources").exists():
        shutil.rmtree(stage / "resources")

    env = dict(os.environ, LD_LIBRARY_PATH=deps_lib)
    ldd = subprocess.check_output(["ldd", str(binary)], env=env, text=True)
    paths: dict[str, str] = {}
    for line in ldd.splitlines():
        parts = line.split()
        if len(parts) >= 3 and parts[1] == "=>":
            if parts[2] == "not found":
                sys.exit(f"stage.py: {parts[0]} is not found")
            paths[parts[0]] = parts[2]

    queue = [s for s in needed(str(binary)) if s not in PROVIDED]
    closure: set[str] = set()
    while queue:
        soname = queue.pop()
        if soname in closure or soname in PROVIDED:
            continue
        path = paths.get(soname)
        if not path or not os.path.exists(path):
            sys.exit(f"stage.py: cannot resolve {soname}")
        closure.add(soname)
        for dep in needed(path):
            if dep not in closure and dep not in PROVIDED:
                queue.append(dep)

    bad = closure & FORBIDDEN
    if bad:
        sys.exit(f"stage.py: refusing to bundle Runtime 1 libraries: {sorted(bad)}")
    if not closure:
        sys.exit("stage.py: empty closure; did the build link Runtime 1 libraries only?")

    # Executable, resources and icon.
    shutil.copy2(binary, stage_bin / "wiliwili")
    os.chmod(stage_bin / "wiliwili", 0o755)
    strip(str(stage_bin / "wiliwili"))
    shutil.copytree(a.resources, stage / "resources")
    shutil.copy2(a.icon, stage / "icon.png")
    if not (stage / "resources/font/keymap_xbox_swap_ab.ttf").is_file():
        sys.exit("stage.py: A/B-swapped Xbox keymap font missing from resources")

    # Bundled libraries, one real file per SONAME.
    total = 0
    for soname in sorted(closure):
        src = paths[soname]
        dst = stage_lib / soname
        shutil.copyfile(src, dst)
        os.chmod(dst, 0o644)
        strip(str(dst))
        total += dst.stat().st_size

    # Check every NEEDED entry of the staged files is covered.
    unresolved: set[tuple[str, str]] = set()
    for soname, path in [("wiliwili", stage_bin / "wiliwili")] + [
        (name, stage_lib / name) for name in sorted(closure)
    ]:
        for dep in needed(str(path)):
            if dep not in closure and dep not in PROVIDED and dep != "ld-linux-aarch64.so.1":
                unresolved.add((soname, dep))
    if unresolved:
        sys.exit(f"stage.py: unresolved NEEDED entries: {sorted(unresolved)}")

    print(f"stage: bundled {len(closure)} libraries ({total / 1048576:.1f} MiB) "
          f"+ bin/wiliwili, resources/, icon.png")
    print("closure: " + " ".join(sorted(closure)))
    print(f"stage files: {sum(len(files) for _, _, files in os.walk(stage))}")


if __name__ == "__main__":
    main()

"""Create a Universal ZIP from a signed app without local filesystem metadata."""

import hashlib
import plistlib
import re
import stat
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path


def package(app):
    files = {
        "Contents/Info.plist": 0o644,
        "Contents/MacOS/KeyWipe": 0o755,
        "Contents/Resources/AppIcon.icns": 0o644,
        "Contents/_CodeSignature/CodeResources": 0o644,
    }
    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    version = info["CFBundleShortVersionString"]
    if not re.fullmatch(r"[0-9]+\.[0-9]+(?:\.[0-9]+)?", version):
        raise ValueError("Unexpected release version")
    if info["CFBundleIdentifier"] != "io.github.teng-fly.KeyWipe":
        raise ValueError("Unexpected application identifier")
    output = Path("dist") / f"Keyboard-Lock-{version}-macOS-Universal.zip"
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        archive = Path(tmp) / output.name
        with zipfile.ZipFile(archive, "w") as z:
            for name, mode in files.items():
                data = (app / name).read_bytes()
                if b"/Users/" in data or b"/private/var/folders/" in data:
                    raise ValueError(f"Local path in {name}")
                # Fixed DOS timestamp, Unix mode only. Never include UID, GID or xattrs.
                entry = zipfile.ZipInfo(f"{app.name}/{name}", (1980, 1, 1, 0, 0, 0))
                entry.create_system = 3
                entry.external_attr = (stat.S_IFREG | mode) << 16
                z.writestr(entry, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=9)

        unpacked = Path(tmp) / "verify"
        subprocess.run(["ditto", "-x", "-k", archive, unpacked], check=True)
        subprocess.run(["codesign", "--verify", "--all-architectures", "--strict",
                        unpacked / app.name], check=True)
        archive.replace(output)
    print(hashlib.sha256(output.read_bytes()).hexdigest(), output)


if __name__ == "__main__":
    package(Path(sys.argv[1]))

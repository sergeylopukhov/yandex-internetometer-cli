"""Build one portable launcher for the current OS/architecture."""
import base64
import hashlib
import io
from pathlib import Path
import platform
import subprocess
import tarfile
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
REV = "4386e49db6d34ba2e0603377d9ef3cd8c1812a2e"
UPSTREAM = "https://raw.githubusercontent.com/sergeylopukhov/luci-app-yandex-internetometer"
FILES = {
    "src/transfer.c": "f2b301f8f0bff083082e25a23513f27fb8a39ebb4e5791083f61490aa979f0ba",
    "root/usr/bin/yandex-internetometer": "08582a56c162ba4296bd658a63891e8b8ef368143af2b2c5305c8eb5c93c9aac",
    "root/usr/libexec/yandex-internetometer/transfer": "a5e0e87ea39ba05e1f944b7e8cc8764f97e4b29c71b31b9250bc21f7d14273ec",
}
build = ROOT / "build"
build.mkdir(exist_ok=True)
for path, expected in FILES.items():
    target = build / Path(path).name
    if not target.exists() or hashlib.sha256(target.read_bytes()).hexdigest() != expected:
        with urllib.request.urlopen(f"{UPSTREAM}/{REV}/{path}", timeout=30) as response:
            data = response.read()
        if hashlib.sha256(data).hexdigest() != expected:
            raise SystemExit(f"Unexpected upstream content: {path}")
        target.write_bytes(data)
subprocess.run(["cc", "-std=c99", "-Wall", "-Wextra", "-Werror", "-O2",
                str(build / "transfer.c"), "-o", str(build / "transfer-native")], check=True)
(build / "transfer").chmod(0o755)
buf = io.BytesIO()
with tarfile.open(fileobj=buf, mode="w:gz") as tar:
    for name in ("transfer", "transfer-native", "yandex-internetometer"):
        tar.add(build / name, arcname=name)
out = ROOT / "dist/yandex-internetometer"
out.parent.mkdir(exist_ok=True)
source = (ROOT / "scripts/launcher.sh").read_text()
out.write_text(source.replace("@ENGINE_DATA@", base64.encodebytes(buf.getvalue()).decode().rstrip()))
out.chmod(0o755)
print(f"{out} ({platform.system()} {platform.machine()})")

"""Check the local 10.1 sources against the build 50000 content keys and TOCs."""
import csv
import hashlib
from pathlib import Path
import re
import struct

ROOT = Path(__file__).resolve().parents[4]
REF = ROOT / "_references/dragonflight_ui"
BUILD = "10.1.0.50000"
MODULES = ("blizzard_worldmap", "blizzard_mapcanvas", "blizzard_sharedmapdataproviders")


def verify():
    with (REF / f"_audit/worldmap-{BUILD}.csv").open(encoding="utf8") as src:
        files = {row["path"]: row for row in csv.DictReader(src)}
    raw = (ROOT / f"_tools/wow.tools.local/manifests/{BUILD}.wtlm").read_bytes()
    magic, version, count = struct.unpack_from("<4sII", raw)
    if (magic, version, len(raw)) != (b"WTLM", 1, 24 + count*20):
        raise ValueError("Unexpected WTLM format")
    wanted = {int(row["fileID"]) for row in files.values()}
    keys = {i: key.hex() for i, key in struct.iter_unpack("<I16s", memoryview(raw)[24:]) if i in wanted}
    pending = [f"interface/addons/{m}/{m}.toc" for m in MODULES]
    checked = set()
    while pending:
        path = pending.pop()
        if path in checked:
            continue
        row = files[path]
        content = (REF / "_wtl_extract" / path).read_bytes()
        key = keys[int(row["fileID"])]
        if hashlib.md5(content).hexdigest() != key or row["build50000_cKey"] != key:
            raise ValueError("Unexpected content for " + path)
        checked.add(path)
        if path.endswith(".lua"):
            continue
        text = content.decode("utf-8-sig")
        if path.endswith(".toc"):
            deps = [line.strip() for line in text.splitlines() if line.strip() and not line.startswith("#")]
        else:
            deps = re.findall(r'<(?:Include|Script)\s+file="([^"]+)"', text)
        pending.extend(path.rpartition("/")[0]+"/"+name.lower() for name in deps)
    if checked != files.keys() or len(checked) != 87 or len(wanted) != 87:
        raise ValueError(f"Incomplete map dependencies {len(checked)}: {files.keys()-checked}")
    print("PASS: 87 build 50000 content keys and TOC/XML dependencies")


if __name__ == "__main__":
    verify()

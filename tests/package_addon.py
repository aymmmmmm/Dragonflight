"""Build and verify a DFUI install zip from a working copy, including loose media."""
import argparse
import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo

from item_art import check_item_art
from texture_sizes import check_texture_sizes


# Keep the offline guide and its linked pages in the verified archive.
PLAYER_DOCS = ("docs/changes-2.2.md", "docs/settings-guide.md", "docs/p1-presets.md", "docs/upgrade.md",
               "docs/motion.md", "docs/skill-alerts.md", "docs/skill-alerts-limitations.md",
               "docs/skill-alerts-source-audit.md")


def runtime_media(root):
    # The original, pre-conversion artwork is not loaded by the addon.
    return {p.relative_to(root).as_posix() for p in (root/"media").rglob("*")
            if p.is_file() and (p.suffix.lower() in {".ttf", ".tga", ".blp", ".png"}
                                or (p.suffix.lower()==".mp3" and (root/"media/sound/skill") in p.parents))
            and not {"_origtga", "_orig512"}.intersection(p.parts)}


def contents(root):
    media = runtime_media(root)
    required = set((root/"tests/release_media.txt").read_text("utf-8-sig").splitlines())
    if not required or required != media:
        raise ValueError(f"Missing media: {sorted(required-media)}. Review new media: {sorted(media-required)}")
    toc = (root/"Dragonflight.toc").read_text("utf-8-sig")
    scripts = [line.strip().replace("\\", "/") for line in toc.splitlines()
               if line.strip() and not line.lstrip().startswith("#")]
    if not scripts or any(not x.lower().endswith((".lua", ".xml")) for x in scripts):
        raise ValueError("Check Dragonflight.toc")
    files = scripts + sorted(media) + ["Bindings.xml", "Dragonflight.toc", "Dragonflight-Fix.toc", "core/fix.lua", "README.md",
        "licenses/PlateLabels.txt", "licenses/ShaguPlates.txt", "licenses/ShaguTweaks.txt", "licenses/ShaguTweaks-extras.txt"]
    files.extend(PLAYER_DOCS)
    if len(files) != len({x.casefold() for x in files}):
        raise ValueError("Duplicate addon paths")
    for name in files:
        path = root/name
        if ":" in name or any(x in ("", ".", "..") for x in name.split("/")):
            raise ValueError(name)
        path.resolve().relative_to(root.resolve())
        if not path.is_file() or not path.stat().st_size:
            raise ValueError(f"Missing or empty addon file: {name}")
    return sorted(files)


def package(root, destination):
    if destination.suffix.lower() != ".zip":
        raise ValueError("Choose a .zip output path")
    names = contents(root)
    destination.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=destination.parent) as work:
        temp = Path(work)/"Dragonflight.zip"
        hashes = {}
        with ZipFile(temp, "w") as archive:
            for name in names:
                data = (root/name).read_bytes()
                hashes[name] = hashlib.sha256(data).hexdigest()
                entry = ZipInfo("Dragonflight/"+name)
                entry.create_system = 3
                entry.external_attr = 0o100644 << 16
                archive.writestr(entry, data, compress_type=ZIP_DEFLATED, compresslevel=5)
        with ZipFile(temp) as archive:
            if archive.namelist() != ["Dragonflight/"+name for name in names]:
                raise ValueError("Unexpected archive contents")
            archive.extractall(work)
        copy = Path(work)/"Dragonflight"
        for name, expected in hashes.items():
            if hashlib.sha256((copy/name).read_bytes()).hexdigest() != expected:
                raise ValueError(f"Archive mismatch: {name}")
        check_item_art(copy)
        check_texture_sizes(copy)
        temp.replace(destination)
    destination.with_suffix(".sha256").write_text(
        "".join(f"{value}  Dragonflight/{name}\n" for name, value in hashes.items()),
        encoding="utf-8")
    print(f"Verified {len(hashes)} files in {destination}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip", type=Path)
    args = parser.parse_args()
    package(Path(__file__).resolve().parents[1], args.zip.resolve())

"""Build and verify a DFUI install zip from a working copy, including loose media."""
import argparse
import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo

from item_art import check_item_art
from texture_sizes import check_texture_sizes


# Keep the offline guide and its linked pages in the verified archive.
PLAYER_DOCS = ("README.en.md", "docs/changes-2.3.md", "docs/changes-2.2.md",
               "docs/settings-guide.md", "docs/p1-presets.md", "docs/upgrade.md",
               "docs/motion.md", "docs/skill-alerts.md", "docs/dispel.md", "docs/adventure-guide.md")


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
    files.extend("licenses/Atlas-CFM/" + name for name in ("README.txt", "LICENSE-Atlas-CFM", "maps.txt"))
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


def write_package(root, destination, names, overrides, *, voices_only=False):
    destination.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=destination.parent) as work:
        temp = Path(work)/"Dragonflight.zip"
        hashes = {}
        with ZipFile(temp, "w") as archive:
            for name in names:
                data = overrides[name] if name in overrides else (root/name).read_bytes()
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
        if not voices_only:
            check_item_art(copy)
            check_texture_sizes(copy)
        temp.replace(destination)
    destination.with_suffix(".sha256").write_text(
        "".join(f"{value}  Dragonflight/{name}\n" for name, value in hashes.items()),
        encoding="utf-8")
    print(f"Verified {len(hashes)} files in {destination}")


def package(root, destination, *, split_voices=False):
    if destination.suffix.lower() != ".zip":
        raise ValueError("Choose a .zip output path")
    names = contents(root)
    if not split_voices:
        return write_package(root, destination, names, {})

    # Only the optional small build uses availability markers. Vanilla can't
    # report a missing MP3 reliably. Each overlay replaces its own marker.
    core = set(names)
    overrides = {}
    markers = []
    for lang in ("zhCN", "zhTW", "enUS", "deDE", "frFR", "esES", "ruRU", "koKR"):
        folder = "media/sound/skill/" + lang + "/"
        voices = [name for name in names if name.startswith(folder) and name.endswith(".mp3")]
        if not voices:
            raise ValueError("Missing voice files for " + lang)
        core.difference_update(voices)
        marker = folder + "voice.lua"
        markers.append(marker.replace("/", "\\").encode("ascii"))
        overrides[marker] = ('if GetLocale()=="%s" then DFUI.SkillAlerts.voiceMissing=true end\n' % lang).encode("ascii")
        zip_path = destination.with_name(destination.stem + "-voice-" + lang + ".zip")
        write_package(root, zip_path, voices + [marker], {marker: b"-- Voice files installed.\n"}, voices_only=True)
    for toc in ("Dragonflight.toc", "Dragonflight-Fix.toc"):
        data = (root/toc).read_bytes()
        anchor = b"data\\skill_locale.lua"
        if data.count(anchor) != 1:
            raise ValueError("Missing skill locale entry in " + toc)
        newline = b"\r\n" if b"\r\n" in data else b"\n"
        overrides[toc] = data.replace(anchor, newline.join(markers + [anchor]))
    write_package(root, destination, sorted(core | overrides.keys()), overrides)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip", type=Path)
    parser.add_argument("--split-voices", action="store_true", help="Write a base zip and eight optional language overlays")
    args = parser.parse_args()
    package(Path(__file__).resolve().parents[1], args.zip.resolve(), split_voices=args.split_voices)

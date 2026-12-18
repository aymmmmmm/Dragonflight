"""Offline inspection of the two local Blizzard XML sets. No client or network needed."""
from pathlib import Path, PureWindowsPath
import xml.etree.ElementTree as ET

refs = Path(__file__).resolve().parents[4] / "_references"
df = refs / "dragonflight_ui/_wtl_extract/interface"
forever = refs / "forever_ui/Interface/AddOns/Blizzard_Fonts_Shared"


def read_files(root, files):
    # FrameXML includes SharedXML first. For Forever use the game branch of
    # Blizzard_Fonts_Shared.toc with the available Mainline family.
    fonts = {}
    for filename in files:
        for obj in ET.parse(root / filename).getroot():
            if obj.tag.split("}")[-1] in ("FontFamily", "Font"):
                fonts[obj.attrib["name"]] = obj
    return fonts


def color(element):
    return element.get("color") or ",".join(element.get(k, "1") for k in "rgba")


def resolve(fonts, name, alphabet):
    obj = fonts[name]
    if obj.tag.endswith("FontFamily"):
        obj = obj.find(f"{{*}}Member[@alphabet='{alphabet}']/{{*}}Font")
        if obj is None:
            raise ValueError(f"Missing {alphabet} member of {name}")
    spec = resolve(fonts, obj.get("inherits"), alphabet) if obj.get("inherits") else {}
    spec.update(obj.attrib)
    ink = obj.find("{*}Color")
    if ink is not None:
        spec["color"] = color(ink)
    shadow = obj.find("{*}Shadow")
    if shadow is not None:
        offset = shadow if "x" in shadow.attrib else shadow.find("{*}Offset/{*}AbsDimension")
        spec["shadow"] = (offset.get("x"), offset.get("y"), color(shadow.find("{*}Color")))
    return spec


roles = """
GameFontNormalSmall GameFontNormal GameFontHighlight GameFontDisable GameFontNormalMed2
ChatFontNormal GameFontDisableSmall
GameFontNormalLarge GameFontHighlightLarge GameFontNormalOutline GameFontHighlightOutline GameFontNormalMed2Outline
GameFontNormal_NoShadow GameFontBlackSmall QuestFont QuestTitleFont SpellFont_Small
NumberFontNormal NumberFontNormalSmallGray Number14FontGreen Number14FontRed TextStatusBarText
GameNormalNumberFont WhiteLargeNumberFont TextStatusBarTextLarge
GameTooltipText GameTooltipHeaderText UserScaledFontHeader UserScaledFontBody
""".split()


def report(title, fonts):
    families = sum(node.tag.endswith("FontFamily") for node in fonts.values())
    scaled = sum(node.get("canBeUserScaled") == "true" for node in fonts.values())
    print(f"{title}: {families} families, {len(fonts)-families} fonts, {scaled} marked scalable")
    print("Role | Roman | zhCN | zhTW | zhCN color | outline | monochrome | shadow x,y,RGBA")
    for name in roles:
        if name not in fonts:
            print(name, "absent")
            continue
        roman, cn, tw = [resolve(fonts, name, a) for a in
                         ("roman", "simplifiedchinese", "traditionalchinese")]
        faces = [f"{PureWindowsPath(s['font']).name} {s['height']}" for s in (roman, cn, tw)]
        print(name, *faces, cn.get("color", "-"), cn.get("outline", "-"),
              cn.get("monochrome", "-"), cn.get("shadow", "-"), sep=" | ")
        for language, spec in (("Roman", roman), ("zhTW", tw)):
            changed = {key: spec.get(key, "-") for key in ("color", "outline", "monochrome", "shadow")
                       if spec.get(key) != cn.get(key)}
            if changed:
                print("  ", language, changed)


if __name__ == "__main__":
    report("Dragonflight", read_files(df, [
        "sharedxml/sharedfonts.xml", "framexml/fonts.xml",
        "sharedxml/sharedfontstyles.xml", "framexml/fontstyles.xml",
    ]))
    report("Forever", read_files(forever, [
        "Mainline/Fonts.xml", "Shared/Fonts.xml", "Shared/GameFonts.xml", "Mainline/GameFonts.xml",
        "Shared/FontStyles.xml", "Mainline/FontStyles.xml", "Mainline/GameFontStyles.xml",
        "Shared/GameFontStyles.xml",
    ]))

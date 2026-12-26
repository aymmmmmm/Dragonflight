"""Pack the four 10.1 refresh states without scaling. No client assets are modified."""
import hashlib
import sys
from PIL import Image
from large_art import compat_tga, df, load_image, project, root, rows


def check():
    source = project / '_references/dragonflight_ui/_wtl_extract/interface/buttons/128redbutton.blp'
    raw = source.read_bytes()
    assert hashlib.md5(raw).hexdigest() == '6bdd0a233f2e928a0956c7386f763b3a'
    atlas = next(row for row in rows(df/'UiTextureAtlas.csv') if row['FileDataID'] == '1536801')
    members = {r['CommittedName']: r for r in rows(df/'UiTextureAtlasMember.csv')
               if r['UiTextureAtlasID'] == atlas['ID']}
    src = load_image(raw).convert('RGBA')
    page = Image.new('RGBA', (256, 256))
    for i, suffix in enumerate(('', '-pressed', '-highlight', '-disabled')):
        member = members['128-redbutton-refresh' + suffix]
        tile = src.crop(tuple(int(member['Committed' + key]) for key in ('Left','Top','Right','Bottom')))
        assert tile.size == (128, 128)
        page.paste(tile, (128 * (i % 2), 128 * (i // 2)))
    data = compat_tga(page)
    target = root / 'media/tex/large/refresh.tga'
    if '--write' in sys.argv:
        target.write_bytes(data)
    assert target.read_bytes() == data
    print('PASS 4 refresh states, Dragonflight 10.1 FileDataID 1536801')


if __name__ == '__main__':
    check()

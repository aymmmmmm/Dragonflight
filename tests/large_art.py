"""Verify V1 art against both archives. --write rebuilds lossless 1.12 texture pages."""
import csv, hashlib, io, struct, sys
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[1]
project = root.parents[2]
design = project/'设计稿/DFUI-大窗口全案-V1'
df = project/'_references/dragonflight_ui/db2_csv'
fu = project/'_references/forever_ui/client_71346'
sys.dont_write_bytecode = True
sys.path.insert(0, str(fu.parent))
from export_textures import load_image

names = """mtl mtlp mtr mbl mbr mt mb ml mr itl itr ibl ibr it ib il ir
dark btn pushed over auction category sell mirror fStable fFooter fSlot fCurrent fLine
fBank fBag dungeon lfg barber store merchant arena queue stone fRule fList
tab1 tab2 tab3 tab4 tab5 tab6 fRoleT fRoleH fRoleD fShop pvpsel""".split()

def rows(path):
    with path.open(encoding='utf-8-sig') as f:
        yield from csv.DictReader(f)

def sources():
    index = {r['标识']:r for r in rows(design/'纹理来源.csv')}
    ids = {int(index[k]['文件 ID']) for k in names}
    manifest = (project/'_tools/wow.tools.local/manifests/10.1.0.50000.wtlm').read_bytes()
    keys = {i:h.hex() for i,h in struct.iter_unpack('<I16s',memoryview(manifest)[24:]) if i in ids}
    atlas = {r['ID']:int(r['FileDataID']) for r in rows(df/'UiTextureAtlas.csv')}
    members = {r['CommittedName'].lower().lstrip('_!'):r for r in rows(df/'UiTextureAtlasMember.csv')}
    files = {int(r['FileDataID']):r for r in rows(fu/'files.csv') if int(r['FileDataID']) in ids}
    c60 = {r['SpritePNG']:r for r in rows(fu/'C60.csv')}
    decoded = {}
    for k in names:
        r = index[k]
        i, name = int(r['文件 ID']), r['图集成员或文件']
        rect = tuple(int(r[s]) for s in '左上右下')
        if r['CKey']:
            version, path, md5 = 50000, project/r['来源'], keys[i]
            assert md5 == r['CKey']
            m = members.get(name)
            if m:
                assert atlas[m['UiTextureAtlasID']] == i
            else:
                assert path.as_posix().lower().endswith('/'+name+'.blp')
        else:
            version, path, md5 = 71346, fu/'raw'/files[i]['Path'], files[i]['MD5']
            m = c60[r['来源']]
            assert int(m['FileDataID']) == i and path == fu/m['Raw']
        if m:
            assert rect == tuple(int(m['Committed'+s]) for s in ('Left','Top','Right','Bottom')), k
        if i not in decoded:
            data = path.read_bytes()
            assert hashlib.md5(data).hexdigest() == md5
            decoded[i] = load_image(data).convert('RGBA')
        im = decoded[i].crop(rect)
        assert im.tobytes() == Image.open(design/'原件切片'/(k+'.png')).convert('RGBA').tobytes(), k
        yield k, im, [k,version,i,name,md5,*rect]

def compat_tga(page):
    """Match the profession panels' uncompressed bottom-up BGRA layout."""
    w,h = page.size
    assert all(0 < n <= 512 and n & (n-1) == 0 for n in (w,h))
    header = struct.pack('<BBB9xHHBB', 0,0,2,w,h,32,8)
    data = header + page.tobytes('raw','BGRA',0,-1)
    assert len(data) == 18+w*h*4
    assert Image.open(io.BytesIO(data)).tobytes() == page.tobytes()
    return data


def tiles(images, splits):
    # Use neighboring source pixels in the gutters at internal seams. Only the
    # outermost edges repeat. Blending never samples an unrelated sprite.
    for key,(im,proof) in images.items():
        w,h = im.size
        xs = [0,w] if w<=510 else [0,w//2,w]
        ys = [0,h] if h<=510 else [0,h//2,h]
        expanded = Image.new('RGBA',(w+2,h+2))
        expanded.paste(im,(1,1))
        for x,dx in ((0,0),(w-1,w+1)):
            expanded.paste(im.crop((x,0,x+1,h)),(dx,1))
        for y,dy in ((1,0),(h,h+1)):
            expanded.paste(expanded.crop((0,y,w+2,y+1)),(0,dy))
        for t,b in zip(ys,ys[1:]):
            for l,r in zip(xs,xs[1:]):
                part = key
                if w>510 or h>510:
                    pieces = splits.setdefault(key,[])
                    part = key+str(len(pieces)+1)
                    pieces.append('{"%s",%d/%d,%d/%d,%d/%d,%d/%d}' % (part,l,w,r,w,t,h,b,h))
                rect = [proof[5]+l,proof[6]+t,proof[5]+r,proof[6]+b]
                yield part,expanded.crop((l,t,r+2,b+2)),proof[:5]+rect,key,l,t


def build():
    rock_source = 'media/tex/interface/UI-Background-Rock.blp'
    rock = (root/rock_source).read_bytes()
    assert rock[:4] == b'BLP2' and struct.unpack_from('<II',rock,12) == (512,512)
    info = ['rock','','',rock_source,'',0,0,512,512]
    images = {k:(im,proof) for k,im,proof in sources()}
    restored = {k:Image.new('RGBA',im.size) for k,(im,_) in images.items()}
    splits,pages = {},[]
    # Keep the shared frame pieces and all finder art on two pages.
    finder = set(("lfg dungeon fLine mtl mtlp mtr mt ml mr mb mbr mbl "
                  "itl itr ibl ibr il ir it ib dark fRoleT fRoleH fRoleD").split())
    for tile in sorted(tiles(images,splits),key=lambda p:(p[3] not in finder,-p[1].height)):
        w,h = tile[1].size
        assert max(w,h)<=512
        for page in pages+[[]]:
            x,y = 0,0
            if page:
                last,a,y = page[-1]
                x = a+last[1].width
                if x+w>512:
                    x,y = 0,max(b+item[1].height for item,a,b in page)
            if y+h<=512:
                if not page:
                    pages.append(page)
                page.append((tile,x,y))
                break
    lines = ['-- Generated by tests/large_art.py','DFUI.LargeWindowArt = {']
    records = ['key,build,FileDataID,source,CKey,left,top,right,bottom,page,x,y,SHA256']
    targets = {root/'media/tex/large/rock.blp':rock}
    lines.append('    rock = {"rock", 0, 1, 0, 1},')
    records.append(','.join(map(str,[*info,'rock',0,0,hashlib.sha256(rock).hexdigest()])))
    for n,page in enumerate(pages,1):
        w,h = [1<<(max(item[j+1]+item[0][1].size[j] for item in page)-1).bit_length() for j in (0,1)]
        out = Image.new('RGBA',(w,h))
        for tile,x,y in page:
            out.paste(tile[1],(x,y))
        data = compat_tga(out)
        check = Image.open(io.BytesIO(data))
        targets[root/('media/tex/large/%d.tga'%n)] = data
        digest = hashlib.sha256(data).hexdigest()
        for (k,im,proof,key,l,t),x,y in page:
            if key in finder:
                assert n<=2,key
            a,b = x+1,y+1
            c,d = x+im.width-1,y+im.height-1
            assert check.crop((x,y,c+1,d+1)).tobytes()==im.tobytes(),k
            restored[key].paste(check.crop((a,b,c,d)),(l,t))
            lines.append('    %s = {"%d", %d/%d, %d/%d, %d/%d, %d/%d},'%(k,n,a,w,c,w,b,h,d,h))
            records.append(','.join(map(str,[*proof,n,a,b,digest])))
    for key,(im,_) in images.items():
        assert restored[key].tobytes()==im.tobytes(),key
    lines.extend(['}', 'DFUI.LargeWindowTiles = {'])
    for key,parts in splits.items():
        lines.append('    %s = {%s},'%(key,','.join(parts)))
    targets[root/'modules/panels/largeart.lua'] = ('\n'.join(lines+['}',''])).encode()
    targets[root/'docs/large-art.csv'] = ('\n'.join(records+[''])).encode()
    for path,data in targets.items():
        if '--write' in sys.argv:
            path.parent.mkdir(exist_ok=True)
            path.write_bytes(data)
        else:
            assert path.read_bytes()==data,path
    print('PASS',len(names),'verified crops on',len(pages),'pages plus DFUI 512x512 rock BLP')

if __name__=='__main__':
    build()

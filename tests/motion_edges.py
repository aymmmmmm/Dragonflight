"""Build or verify the 1.12 edge atlas from the project's 10.1 reference and packed art."""
import hashlib
import math
import struct
import sys
from pathlib import Path

from PIL import Image, ImageChops

repo = Path(__file__).resolve().parents[1]
media = repo / "media/tex"
out = media / "edges"
write = "--write" in sys.argv
if write:
    out.mkdir(exist_ok=True)
pages = set()
base = repo.parents[2]
manifest = (base / "_tools/wow.tools.local/manifests/10.1.0.50000.wtlm").read_bytes()
keys = {i:k for i,k in struct.iter_unpack("<I16s", memoryview(manifest)[24:])
        if i in (4505182, 4549775, 4550035, 4550359, 4549874, 4550462,
                 898248, 4700716, 4567914)}


def original(number, name):
    for tree in ("dragonflight_ui/_wtl_extract", "forever_ui/client_71346/raw"):
        path = base / "_references" / tree / "interface" / (name+".blp")
        if path.is_file():
            break
    raw = path.read_bytes()
    assert hashlib.md5(raw).digest() == keys[number], path
    if raw[8] == 3:
        w,h,start = struct.unpack_from("<III",raw,12)
        return Image.frombytes("RGBA",(w,h),raw[start:start+w*h*4],"raw","BGRA")
    if number in (898248,4567914):
        assert raw[8:11]==bytes((2,8,7))
        w,h,start = struct.unpack_from("<III",raw,12)
        return Image.frombytes("RGBA",(w,h),raw[start:],"bcn",(3,))
    return Image.open(path).convert("RGBA")


def emit(key,image):
    path = out / (key+".tga")
    assert max(image.size)<=512 and all(n & (n-1)==0 for n in image.size)
    if write or ("--write-stock" in sys.argv and key in ("tip", "loot-card")):
        image.save(path)
    with Image.open(path) as check:
        assert check.mode=="RGBA" and check.size==image.size and check.tobytes()==image.tobytes(), key
    pages.add(path)


def art(i,w,h,part=0):
    return Image.open(media/f"motion/{i}-{part}-0.tga").convert("RGBA").crop((0,0,w,h))


def smooth(v):
    v = max(0,min(1,v))
    return v*v*(3-2*v)


def coverage(size,fn):
    w,h=size
    m=Image.new("L",size)
    m.putdata([round(255*fn(x,y)) for y in range(h) for x in range(w)])
    return m


def masked(img,mask):
    result=img.copy()
    result.putalpha(ImageChops.multiply(img.getchannel("A"),mask))
    return result


def sheet(key,frames,cols,rows):
    w,h=frames[0].size
    dest=Image.new("RGBA",(w*cols,h*rows))
    for n,frame in enumerate(frames):
        assert frame.size==(w,h) and n<rows*cols
        dest.paste(frame,(n%cols*w,n//cols*h))
    emit(key,dest)


# The FX use a 208 x 11 opening. Standalone mask BLPs include centered padding.
cast="castingbar/uicastingbar"
fx=original(4549775,cast+"fx")
casting=original(4505182,cast)
pip=casting.crop((1,151,7,181))
emit("pip",pip.resize((8,32),Image.Resampling.BILINEAR))
# 14234, 14233, 14232. Preserve each original colour and both fixed ends.
# Only the two fixed ends are shaped. The moving edge sits under the pip.
fills=Image.new("RGBA",(256,64))
for row,(left,top) in enumerate(((268,124),(57,124),(268,111))):
    src=casting.crop((left,top,left+209,top+11))
    fills.paste(src,(1,2+16*row))
# Keep the neutral success/failure base for the existing green/red indicators.
neutral=Image.open(media/"castbar/CastingBarStandard3.tga").convert("RGBA")
fills.paste(neutral.resize((209,15),Image.Resampling.LANCZOS),(1,48))
emit("cast-fill",fills)
border=original(4550035,cast+"fullmask").getchannel("A").crop((46,4,466,28))
energy=original(4550359,cast+"standardenergymask").getchannel("A").crop((46,8,466,32))
craft=original(4549874,cast+"craftmask").getchannel("A").crop((46,8,466,32))
wisp=original(4550462,cast+"channelmask").getchannel("A").crop((20,26,128,102))
opening=ImageChops.multiply(border,coverage(border.size,lambda x,y:
    smooth(min(y,23-y)/3)*smooth((min(x,419-x)-5*(abs(y-11.5)/11.5)**3)/5)))
for key,source in (("cast",art(14365,74,24)),("craft",fx.crop((919,142,993,166))),
                   ("channel",fx.crop((1001,1,1023,23)))):
    w,h=source.size
    # The leading edge meets the pip. Fade the other three edges into the slot.
    def tail(x,y):
        v=abs(2*y/(h-1)-1)
        gain=1 if key=="channel" else .78
        return gain*(1-.5*v*v)*smooth((1-v)*2.6)*smooth(x/4)*smooth((w-1-x-2*v*v)/6)
    emit("tail-"+key,masked(source,coverage(source.size,tail)).resize((128,32),Image.Resampling.BILINEAR))

# Composite the translated layers through the stationary masks at 64 Hz.
# Each cell has transparent guard pixels, including at page and frame boundaries.
line=art(14364,483,244)
shine=Image.new("RGBA",(552,239))
for part in (0,1):
    shine.paste(art(14352,276,239,part),(276*part,0))
flakes=[art(14359,219,46),art(14360,256,74),art(14361,205,35)]
baseGlow=art(14366,42,22)
mist=art(14350,104,32)
stars=[art(14348,48,15),art(14349,65,17)]


def composite(dst,src,y=0,x=0,mask=None,alpha=1):
    tile=Image.new("RGBA",opening.size)
    tile.paste(src,(round(210+x-src.width/2),round(12-y-src.height/2)))
    if mask is not None:
        tile=masked(tile,mask)
    light=Image.new("RGB",tile.size)
    light.paste(tile,(0,0),tile.getchannel("A").point(lambda a:round(a*alpha)))
    return ImageChops.add(dst,light)


for kind in ("standard","channel","craft"):
    frames=[]
    for n in range(32):
        p=n/32
        img=Image.new("RGB",opening.size)
        if kind=="standard":
            img=composite(img,line,2*(220*p-100),mask=energy)
            for src,y in zip(flakes,(100*p*p-25,90*p*(2-p)-45,25*max(0,p-.5)**2-25)):
                img=composite(img,src,2*y)
        elif kind=="craft":
            img=composite(img,shine,2*(180*p-110),mask=craft)
        else:
            # Left anchored base, translated wisp mask and two counter-rotating sparks.
            bw=round(42*(1+3*p))
            img=composite(img,baseGlow.resize((bw,22)),x=bw/2-208,alpha=.5*min(1,p/.6))
            window=Image.new("L",opening.size)
            window.paste(wisp,(round(-54+100*p),-22))
            img=composite(img,mist,x=-106,mask=window)
            for k,src in enumerate(stars):
                f=max(0,p-k*.2)
                pos=(40*smooth(f) if k else 80*f*f)+src.width/2-208
                img=composite(img,src.rotate((1-2*k)*45*f,Image.Resampling.BICUBIC,expand=True),x=pos)
        img.putalpha(opening.point(lambda a:round(a*smooth((1-p)*5))))
        cell=img.resize((256,16),Image.Resampling.LANCZOS)
        frames.append(masked(cell,coverage(cell.size,lambda x,y: int(0<x<255 and 0<y<15))))
    assert max(max(f.getchannel("G").getextrema()) for f in frames)>20
    sheet("finish-"+kind,frames,2,16)

# Rotate within a disk. A rotated rectangular sampling window can no longer cut
# through the bright perimeter of the highlight.
highlight=art(22235,130,130)
pad=Image.new("RGBA",(256,256))
pad.paste(masked(highlight,coverage(highlight.size,lambda x,y:
    smooth((42.5-math.hypot(x-64.5,y-64.5))/4))),(0,0))
emit("target",pad)

# Sample the three supplied aura textures along a continuous rounded perimeter.
# Never join four independently clipped rectangles at the corners.
ring=[]
# Use exactly the 61px rim drawn by P.expiry, aligned to its half-texel UVs.
rimAlpha=art(35433,61,61).getchannel("A").resize((64,64),Image.Resampling.BILINEAR,
    box=(.5-30/63,.5-30/63,60.5+30/63,60.5+30/63))
sources=[art(35435+i,128,128) for i in range(3)]
for it,src in enumerate(sources):
    for n in range(20):
        mix=smooth((n-14)/6)
        cell=Image.new("RGBA",(64,64))
        for y in range(64):
            for x in range(64):
                dx,dy=x-31.5,y-31.5
                opacity=rimAlpha.getpixel((x,y))
                if not opacity:
                    continue
                u=math.atan2(dy,dx)-(n+20*it)*math.tau/60
                pos=round(63.5+38*math.cos(u)),round(63.5+38*math.sin(u))
                rgba=src.getpixel(pos)
                if mix:
                    other=sources[(it+1)%3].getpixel(pos)
                    rgba=tuple(round(p+(q-p)*mix) for p,q in zip(rgba,other))
                r,g,b,a=rgba
                cell.putpixel((x,y),(r,g,b,round(a*opacity/255)))
        ring.append(cell)
sheet("aura",ring,8,8)

# UnitFrame.xml HealAbsorbBarRightShadowTemplate mirrors the 8x32 strip.
# The shared region is h/2 wide. Pad on the left to retain native aspect
# and keep the rightmost sample exactly at the measured fill boundary.
shadow=original(898248,"raidframe/absorb-edge")
assert shadow.size==(8,32)
tip=Image.new("RGBA",(16,32))
tip.paste(shadow.transpose(Image.Transpose.FLIP_LEFT_RIGHT),(8,0))
emit("tip",tip)

# Preserve both XP colours. Sample the two real fills at the same horizontal
# location; the join crosses 50% at the exact current XP coordinate.
xp=Image.open(media/"xprep/xp-hud.tga").convert("RGBA")
joins=[]
for i in range(32):
    x=round(6+i*552/31)
    cell=Image.new("RGBA",(32,32))
    for y in range(32):
        yy=8*y/31
        def stripe(top):
            a=xp.getpixel((x,top+int(yy)))
            b=xp.getpixel((x,top+int(yy)+1))
            return [c+(d-c)*(yy-int(yy)) for c,d in zip(a,b)]
        a,b=stripe(12),stripe(23)
        for j in range(32):
            f=smooth((j-15.5)/9+.5)
            c=[round(s+(e-s)*f) for s,e in zip(a,b)]
            c[3]=round(c[3]*smooth(min(j,31-j)/7))
            cell.putpixel((j,y),tuple(c))
    joins.append(cell)
sheet("xp",joins,8,4)
# Small row corners and skill bar flare caps stay soft at subpixel UI scales.
# LootFrame.xml: keep the original gutters on all sides when packing.
# 16755 looting_itemcard_bg, 16758 stroke_normal, 16757 stroke_clickstate.
loot=original(4700716,"lootframe/lootframe")
assert loot.size==(512,1024)
card=Image.new("RGBA",(512,256))
for index,top in enumerate((457,691,613)):
    card.paste(loot.crop((0,top-1,300,top+77)),(0,index*78))
emit("loot-card",card)

# The addon already ships both MinimalSliderWithSteppersTemplate glyphs.
# Compare the visible pixels after 1.12 power-of-two packing, not hidden RGB.
slider=original(4567914,"buttons/minimalsliderbar")
for key,rect in (("less",(1,41,12,60)),("more",(1,81,10,99))):
    with Image.open(media/"gui/settings"/(key+".tga")) as icon:
        assert icon.size==(16,32)
        expected=slider.crop(rect).resize(icon.size,Image.Resampling.BOX)
        delta=ImageChops.difference(icon.convert("RGBa"),expected.convert("RGBa"))
        # The original converter rounds RGB565 differently. Alpha must match exactly.
        assert delta.getextrema()[3]==(0,0) and max(hi for lo,hi in delta.getextrema())<=2, key
rank=[]
for kit in ("alchemy","blacksmithing","cooking","enchanting","engineering","fishing",
            "herbalism","inscription","jewelcrafting","leatherworking","mining","skinning","tailoring"):
    path=media/f"panels/df/professions/recipe/rank-{kit}.tga"
    src=Image.open(path).convert("RGBA").crop((0,484,64,508))
    img=masked(src,coverage(src.size,lambda x,y:
        smooth(min(y,23-y)/4)*smooth((63-x-1.5*abs(y/11.5-1)**3)/3)))
    rank.append(img.resize((64,32),Image.Resampling.BILINEAR))
sheet("rank",rank,4,4)

# Retain the original success flash outside the rails but fade its rectangular bounds.
src=Image.open(media/"castbar/CastingBarFrameFlash.tga").convert("RGBA")
w,h=src.size
emit("CastingBarFrameFlash",masked(src,coverage(src.size,lambda x,y:
    smooth(min(y,h-1-y)*5/h)*smooth((min(x,w-1-x)-12*abs(2*y/(h-1)-1)**2)/7))))
assert set(out.glob("*.tga"))==pages
print("PASS",len(pages),"edge atlases",sum(f.stat().st_size for f in pages),"bytes")

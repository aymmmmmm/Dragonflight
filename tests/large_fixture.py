"""From an isolated directory with flat xml/ (FrameXML) and ah/ (Blizzard_AuctionUI)."""
import json, re
import xml.etree.ElementTree as ET
from pathlib import Path

roots = set("""AuctionFrame AuctionDressUpFrame GuildBankFrame PetStableFrame LFTFrame
TransmogFrame BarbershopFrame ShopFrame ShopDressUpFrame CustomMerchantFrame ArenaQueueFrame
ArenaRegistrarFrame OptionsFrame""".split())
wanted = roots | {'AuctionFrameBrowse','AuctionFrameBid','AuctionFrameAuctions','GuildBankFrameSlots'}
lines = ['return function(frame,region)']
found = set()
quote = json.dumps

def scan(e,parent):
    name = e.get('name','').replace('$parent',parent)
    if name in wanted:
        assert name not in found,name
        found.add(name)
        size = e.find('Size')
        w,h = next(size.iter('AbsDimension'),size).attrib.values()
        lines.append('frame(%s,%s,%s,%s)'%(quote(name),w,h,'true' if name in roots else 'false'))
        for layer in e.findall('Layers/Layer'):
            for t in layer.findall('Texture'):
                lines.append('region(%s,%s,%s,%s)'%(quote(name),quote(t.get('name','').replace('$parent',name)),
                    quote(t.get('file','')),quote(layer.get('level'))))
    for child in e.findall('Frames/*'):
        scan(child,name)

for path in sorted([*Path('xml').glob('*.xml'),*Path('ah').glob('*.xml')]):
    if path.name=='AuctionFrame.xml':
        continue
    xml = ET.fromstring(re.sub(r' xmlns="[^"]*"','',path.read_text('utf-8-sig',errors='replace')))
    for e in xml:
        if not e.get('virtual'):
            scan(e,'')
assert found==wanted,wanted-found
Path('fixture.lua').write_text('\n'.join(lines+['end','']),encoding='utf8')
print('Matched',len(roots),'windows and',len(found-roots),'subframes')

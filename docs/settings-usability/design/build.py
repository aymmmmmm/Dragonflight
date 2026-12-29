import re,sys
main=open('project/Main.dc.html',encoding='utf-8').read()
head,rest=main.split('<div style="width: 1000px; height: 800px;',1)
tail=rest[rest.index('</x-dc>'):]
extra='''.tab{height:28px;padding:0 14px;border:1px solid transparent;border-bottom:0;background:none;color:#ffd100;font:14px "PingFang SC","Microsoft YaHei",sans-serif;border-radius:4px 4px 0 0}
.tab.on{color:#fff;background:#2c2c2c;border-color:#5a5a5a}
.hl{position:absolute;background:rgba(60,150,220,.28);border:1px solid #7cc4f5;border-radius:3px;color:#d8efff;font-size:12px;display:flex;align-items:center;justify-content:center}
.card{flex:1;display:flex;flex-direction:column;gap:10px;padding:14px;background:#1a1a1a;border:1px solid #4a4a4a;border-radius:5px;text-align:left;color:#fff;font:14px/1.4 "PingFang SC","Microsoft YaHei",sans-serif}
.card.on{border-color:#ffd100;box-shadow:0 0 14px rgba(255,209,0,.35)}
.card li{margin:0 0 4px}
.col{flex:1;min-width:0;display:flex;flex-direction:column;gap:8px;padding:10px 12px;background:#1b1b1b;border:1px solid #555;border-top-width:3px;border-radius:4px}
.ch{display:flex;align-items:baseline;gap:8px;color:#fff;font-size:16px}.ch b{flex:1;font-weight:400}.ch span{font-size:12px;color:#a8a8a8}
.it{font-size:12px;line-height:1.45;color:#a8a8a8;padding:6px 8px;background:#141414;border-radius:3px}.it b{display:block;font-weight:400;font-size:13px;color:#ffd100}
</style>'''
for n in sys.argv[1:]:
    b=open(f'src/{n}.body.html',encoding='utf-8').read()
    t=re.match(r'<!--title:(.*?)-->\n',b); title=t.group(1); b=b[t.end():]
    w,h=re.search(r'width: (\d+)px; height: (\d+)px',b).groups()
    out=head.replace('<title>DFUI 设置首页</title>',f'<title>{title}</title>').replace('</style>',extra)+b+tail.replace('"width":1000,"height":800',f'"width":{w},"height":{h}')
    open(f'project/{n}.dc.html','w',encoding='utf-8').write(out); print(n,len(out))

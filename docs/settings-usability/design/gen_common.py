BG='background: radial-gradient(ellipse at 30% 20%, #2b3a33 0%, #131a1c 55%, #0a0d10 100%)'
X='<img src="/_blob/5198ef9d649698077e87748b80ca3cea" alt="" style="position: absolute; right: 3px; top: 1px; width: 22px; height: 22px">'
def top(): return f'''<div class="tb">DFUI 设置{X}</div>
<div style="display: flex; align-items: center; gap: 12px; height: 40px; padding: 0 16px">
<img src="/_blob/62a097d130527a0b280637247230cfa0" alt="DFUI" style="width: 30px; height: 30px">
<button class="btn">编辑模式</button>
<button class="btn">快捷键</button>
<span style="flex: 1"></span>
<input aria-label="搜索设置" placeholder="搜索，例如：怪物读条" style="width: 300px; height: 22px; box-sizing: border-box; background: #0c0c0c; border: 1px solid #555; border-radius: 3px; color: #fff; padding: 0 8px; font-size: 13px">
</div>'''
def nav(on):
    items=[('b','常用'),('首页','Main.dc.html'),('方案与布局','#'),('b','界面'),('头像与团队','Page.dc.html'),('姓名板与施法','Plates.dc.html'),('动作条','#'),('背包与拾取','#'),('地图与聊天','#'),('文字与缩放','Text.dc.html'),('b','功能'),('自动操作','#'),('模块与扩展','#'),('b','其他'),('备份与恢复','#'),('诊断','#')]
    o='<nav class="nav" style="width: 186px; border-right: 1px solid #4a4a4a; padding-top: 2px; flex: none">\n'
    for a,b in items:
        cls=' class="on"' if a==on else ''
        o+= f'<b>{b}</b>\n' if a=='b' else f'<a{cls} href="{b}">{a}</a>\n'
    return o+'</nav>'
PANEL='display: flex; height: 618px; margin: 0 16px; background: #212121; border: 1px solid #555; border-radius: 3px; box-shadow: inset 0 26px 40px -24px #000, inset 0 -50px 60px -30px #000'
def fold(t,s,link=None):
    r=f'<a class="btn" href="{link[1]}" style="text-decoration: none; flex: none">{link[0]}</a>' if link else ''
    return f'''<div style="display: flex; align-items: center; gap: 8px; height: 34px; padding: 0 10px; background: #1a1a1a; border: 1px solid #444; border-radius: 3px; font-size: 14px">
<svg width="10" height="10" viewBox="0 0 10 10" aria-hidden="true" style="flex: none"><path d="M3 1l4 4-4 4" fill="none" stroke="#ffd100" stroke-width="1.6"/></svg>
<span style="color: #fff; white-space: nowrap">{t}</span><span class="sub" style="flex: 1; min-width: 0; overflow: hidden; white-space: nowrap; text-overflow: ellipsis">{s}</span>{r}
</div>'''
def foot(t): return f'''<div style="display: flex; align-items: center; gap: 12px; height: 38px; padding: 0 16px">
{t}
<button class="btn" style="width: 96px; padding: 0">关闭</button>
</div>'''
def row(name,on=True,ctl='',w=170):
    c=ctl if ctl else f'<i style="width: {w}px"></i>'
    cls=' on' if on else ''; st='已开' if on else '已关'
    return f'<div class="row"><span>{name}</span><button class="box{cls}" aria-label="{name}，{st}"></button>{c}</div>'
def dd(t,w=170): return f'<button class="dd" style="width: {w}px">{t}</button>'
def sl(p,v,w=150): return f'<div class="trk" style="width: {w}px"><i style="left: {p}px"></i></div><em style="font-style: normal; width: 38px; text-align: right">{v}</em>'

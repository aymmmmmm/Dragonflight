from gen_common import *
F="font: 14px/1.4 'PingFang SC','Microsoft YaHei',sans-serif"
HI='background: url(/_blob/40224678e7bd031722433f9e4ec2332f) center/100% 100% no-repeat'
def pop(items,w=230,foot=''):
    o=f'<div style="width: {w}px; margin-left: auto; background: #0f0f0f; border: 1px solid #6b6b6b; border-radius: 4px; box-shadow: 0 8px 20px rgba(0,0,0,.7); padding: 4px 0">'
    for kind,t,on in items:
        mark=(f'<button class="box{" on" if on else ""}" style="width: 18px; height: 18px" aria-label="{t}"></button>' if kind=='c'
              else f'<i style="width: 8px; height: 8px; border-radius: 50%; flex: none; margin: 0 5px; background: {"#ffd100" if on else "transparent"}; box-shadow: 0 0 0 1px #6b6b6b"></i>')
        o+=f'<div style="display: flex; align-items: center; gap: 8px; height: 28px; padding: 0 10px; font-size: 13px; color: #fff; {HI if (kind=="r" and on) else ""}">{mark}<span>{t}</span></div>'
    return o+foot+'</div>'
def spec(n,title,desc,rowhtml,pophtml,rules):
    r=''.join(f'<li>{x}</li>' for x in rules)
    return f'''<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 8px; padding: 14px 16px; background: #171717; border: 1px solid #6b6b6b; border-radius: 5px; box-shadow: 0 0 0 1px #000">
<div style="display: flex; align-items: baseline; gap: 8px"><span style="color: #ffd100; font-size: 17px">{n} {title}</span><span class="sub">{desc}</span></div>
{rowhtml}
{pophtml}
<ul style="margin: 2px 0 0; padding-left: 18px; font-size: 12px; line-height: 1.6; color: #c8c8c8">{r}</ul>
</div>'''
def col(color,title,cnt,items):
    its=''.join(f'<div class="it"><b>{a}</b>{b}</div>' for a,b in items)
    return f'<div class="col" style="border-top-color: {color}"><div class="ch"><b>{title}</b><span>{cnt}</span></div>{its}</div>'
ft=lambda t:f'<div style="display: flex; gap: 14px; padding: 6px 12px 4px; border-top: 1px solid #333; margin-top: 4px; font-size: 12px">{t}</div>'
combo=f'''<!--title:DFUI 组合控件规格-->
<div style="width: 1280px; height: 800px; box-sizing: border-box; padding: 24px 28px; display: flex; flex-direction: column; gap: 14px; color: #fff; {F}; {BG}">
<div style="display: flex; align-items: baseline; gap: 14px">
<h1 style="margin: 0; font-size: 24px; font-weight: 400; color: #ffd100">组合控件：53 组合并行各用哪一种</h1>
<span class="sub" style="font-size: 13px">配置键和已存的值都不变，组合控件只是同时读写原来的几个键</span>
</div>
<div style="display: flex; gap: 14px">
{spec('A','多选下拉','几个互不影响的开关',
 row('增益与减益',True,dd('增益、减益、增益计时',190)),
 pop([('c','增益',1),('c','减益',1),('c','增益计时',1),('c','减益计时',0),('c','减益旋转动画',0)],230,ft('<a href="#">全选</a><a href="#">全不选</a>')),
 ['下拉上列出已勾的名称，超过 3 个写「已选 4 项」','行首开关关掉时全部隐藏，再打开恢复上次的勾选','菜单点选后不关闭，点菜单外才关'])}
{spec('B','格式下拉','几个开关合起来只有几种结果',
 row('生命值与资源值',True,dd('当前值 / 最大值',190)),
 pop([('r','当前值',0),('r','当前值 + 百分比',0),('r','当前值 / 最大值',1),('r','当前值 / 最大值 + 百分比',0)],230),
 ['每个选项对应原来几个开关的一种固定组合','行首开关就是原来的「显示生命值和资源值」','选项文字要进游戏对照实际显示后定稿'])}
{spec('C','档位','带滑块、阈值的一整组',
 row('战斗与休息特效',True,dd('柔和',190)),
 pop([('r','柔和',1),('r','明显',0),('r','自定义…',0)],230,ft('<span class="sub">自定义会展开原来的 6 项：两个开关、两个速度、两个不透明度</span>')),
 ['每档是一组固定数值，取现有默认值和预设值','玩家手调过、对不上任何一档时显示「自定义」','切换档位前的数值记在「最近修改」，可撤销'])}
</div>
<div style="display: flex; gap: 12px; flex: 1; min-height: 0">
{col('#4caf50','开关 + 下拉','7 组 · 已做 4',[
 ('已做','团队治疗预读、团队职业增益、球体数值、聊天时间戳'),
 ('待接入','姓名板生命值文字、目标箭头、敌方与友方显示方式（两个下拉并排）')])}
{col('#7cc4f5','A 多选下拉','20 组 · 未做',[
 ('头像与团队 · 8','增益与减益（玩家、目标、宠物、小队）、增益栏显示内容、治疗预读显示在哪些头像、仇恨与战斗提示、目标强调'),
 ('姓名板与动作条 · 6','血条用职业色、仇恨变色、施法条显示内容、按钮文字、显示哪些动作条、宏图标与材料数量'),
 ('其余 · 6','物品提示显示内容、单位提示显示内容、角色面板装等与品质、战斗提示、自动接受与交还任务、隐藏错误提示')])}
{col('#ffd100','B 格式下拉','22 组 · 未做',[
 ('头像与团队 · 11','生命值与资源值（玩家、目标、宠物、小队、目标的目标）、血条着色（目标、小型框体）、团队资源条、团队框架样式、小队使用团队框架、减益与八向光环'),
 ('姓名板与动作条 · 7','减益图标、头顶施法条、施法条范围与重要法术、两侧装饰、经验条与文字、声望条与文字、背包按钮栏'),
 ('其余 · 4','装备对比、未探索区域、小地图时钟、聊天按钮')])}
{col('#c77dff','C 档位','4 组 · 未做',[
 ('战斗与休息特效 · 6 项','关 / 柔和 / 明显'),
 ('危险警报 · 6 项','关 / 只在低血量 / 全部'),
 ('护盾吸收显示 · 4 项','关 / 只在血条上 / 血条加数字'),
 ('自动投骰 · 5 项','关 / 优秀及以下 / 精良及以下')])}
</div>
<div class="sub" style="font-size: 13px">兜底规则：任何一组的当前值对不上组合控件的选项时，这一行退回现在的「+ 相关设置 · 已开 / N」展开方式，不改写玩家的值。「显示全部设置」视图始终是原来的逐项控件。</div>
</div>
'''
open('src/Combo.body.html','w',encoding='utf-8').write(combo)

def srow(name,p,v,more=False):
    ch='<svg width="9" height="9" viewBox="0 0 10 10" aria-label="展开逐项调整" style="flex: none"><path d="M3 1l4 4-4 4" fill="none" stroke="#ffd100" stroke-width="1.6"/></svg>' if more else '<i style="width: 9px; flex: none"></i>'
    return f'<div class="row" style="height: 32px; gap: 8px">{ch}<span style="flex: none; width: 104px">{name}</span><div class="trk" style="flex: 1"><i style="left: {p}px"></i></div><em style="font-style: normal; width: 40px; text-align: right; font-size: 13px">{v}</em></div>'
def drow(name,t,more=False):
    ch='<svg width="9" height="9" viewBox="0 0 10 10" aria-label="展开逐项调整" style="flex: none"><path d="M3 1l4 4-4 4" fill="none" stroke="#ffd100" stroke-width="1.6"/></svg>' if more else '<i style="width: 9px; flex: none"></i>'
    return f'<div class="row" style="height: 32px; gap: 8px">{ch}<span style="flex: none; width: 104px">{name}</span><button class="dd" style="flex: 1">{t}</button></div>'
def panel(title,rows,n,src):
    return f'''<div class="win" style="width: 296px; height: auto; flex: none">
<div class="tb">{title}{X}</div>
<div style="padding: 10px 14px 12px; display: flex; flex-direction: column; gap: 2px">
<div class="row" style="height: 30px; gap: 8px"><i style="width: 9px; flex: none"></i><span style="flex: none; width: 104px">位置</span><span style="flex: 1; font-size: 13px; color: #fff; white-space: nowrap">X 16 · Y −132</span><button class="box" aria-label="锁定位置，已关" style="width: 18px; height: 18px"></button><span class="sub">锁定</span></div>
{''.join(rows)}
<div class="sub" style="margin: 4px 0 6px">{n} 行 · 对应原先 {src} 项</div>
<div style="display: flex; gap: 8px"><a class="btn" href="Page.dc.html" style="flex: 1; padding: 0; text-decoration: none">打开设置页</a><button class="btn" style="flex: 1; padding: 0">恢复此框体</button></div>
</div>
</div>'''
frames=[('玩家',6),('目标',6),('小队',5),('宠物',5),('团队',5),('增益栏',3),('焦点',2),('目标的目标',1),('姓名板',6),('施法条',2),('主动作条',7),('左下',4),('右下',4),('左侧',4),('右侧',4),('姿态条',3),('宠物条',3),('血球与蓝球',2),('经验条',1),('声望条',1),('微型菜单',1),('连击点',1),('小地图',2),('小地图信息栏',1),('聊天框',1),('背包窗口',1),('背包按钮栏',1),('拾取窗口',1),('鼠标提示',1)]
chips=''.join(f'<span style="padding: 3px 9px; background: #141414; border: 1px solid #3a3a3a; border-radius: 3px; font-size: 12px; color: #ffd100; white-space: nowrap">{a} <span style="color: #a8a8a8">{b}</span></span>' for a,b in frames)
assert sum(b for a,b in frames)==84 and len(frames)==29,(sum(b for a,b in frames),len(frames))
fr=f'''<!--title:DFUI 编辑模式 · 各框体面板-->
<div style="width: 1280px; height: 680px; box-sizing: border-box; padding: 24px 28px; display: flex; flex-direction: column; gap: 14px; color: #fff; {F}; background: linear-gradient(rgba(124,196,245,.07) 1px, transparent 1px) 0 0/100% 80px, linear-gradient(90deg, rgba(124,196,245,.07) 1px, transparent 1px) 0 0/80px 100%, radial-gradient(ellipse at 50% 30%, #33473b 0%, #17211f 55%, #0a0d10 100%)">
<div style="display: flex; align-items: baseline; gap: 14px">
<h1 style="margin: 0; font-size: 24px; font-weight: 400; color: #ffd100">编辑模式：点哪个框体，就调哪个框体</h1>
<span class="sub" style="font-size: 13px">162 项大小与位置设置，挂到 29 个框体，共 84 行</span>
</div>
<div style="display: flex; gap: 16px; align-items: flex-start">
<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 10px; padding: 14px 16px; background: rgba(16,24,32,.92); border: 1px solid #2d5f86; border-radius: 5px; font-size: 13px; line-height: 1.55; color: #d6d6d6">
<span style="color: #9fd4ff; font-size: 16px">面板规则</span>
<div><span style="color: #ffd100">只列这个框体的行。</span>最少 1 行，最多 7 行（主动作条），不滚动。</div>
<div><span style="color: #ffd100">一行管几个原设置时，先给一个总控。</span>带箭头的行可以展开，逐项调原来的每一个值。</div>
<div><span style="color: #ffd100">全部是草稿。</span>拖动和调数值都即时显示在屏幕上，「保存」一起生效，「取消」一起还原，和现在拖位置的规则相同。</div>
<div><span style="color: #ffd100">「打开设置页」</span>回到这个框体的开关页，草稿保留；从设置页的「大小与位置」行进来时，返回原来那一页。</div>
<div><span style="color: #ffd100">没加载的框体不出现。</span>对应设置仍可在设置页的折叠区里调。</div>
<div style="padding: 8px 10px; background: #0b1116; border-radius: 3px; color: #a8a8a8; font-size: 12px">现状：位置、整体大小、按钮大小与间隔、每行数量、施法条宽高已经能在编辑模式调。文字大小、光环图标与偏移、文字位置等还只能在设置页调。</div>
</div>
{panel('团队框体',[srow('整体大小',44,'100%'),srow('成员宽高',52,'64×32',True),drow('排列与间距','每列 5 人 · 间距 2',True),srow('文字与色块',40,'11',True),drow('资源条','底部 · 厚 4',True)],5,10)}
{panel('主动作条',[srow('大小',44,'100%'),srow('不透明度',68,'100%'),srow('按钮间距',36,'6'),drow('排布','1 行 × 12'),srow('按钮文字',52,'标准',True),drow('翻页按钮','右侧 · 标准',True),drow('两侧装饰','标准 · 90%',True)],7,17)}
{panel('姓名板（样例）',[srow('宽度与高度',60,'120×8',True),srow('文字大小',48,'标准',True),srow('纵向位置',64,'0',True),drow('减益图标','下方 · 18',True),drow('团队标记','居中 · 16',True),srow('目标放大',56,'115%',True)],6,18)}
</div>
<div style="display: flex; flex-direction: column; gap: 8px; padding: 12px 16px; background: rgba(23,23,23,.94); border: 1px solid #555; border-radius: 5px">
<div style="display: flex; align-items: baseline; gap: 10px"><span style="font-size: 16px">每个框体的行数</span><span class="sub">数字是面板里的行数，不含位置行</span></div>
<div style="display: flex; flex-wrap: wrap; gap: 6px">{chips}</div>
</div>
</div>
'''
open('src/Frames.body.html','w',encoding='utf-8').write(fr)

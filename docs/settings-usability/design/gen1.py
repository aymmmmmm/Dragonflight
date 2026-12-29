from gen_common import *
plates=f'''<!--title:DFUI 设置 · 姓名板-->
<div style="width: 1000px; height: 800px; box-sizing: border-box; display: flex; align-items: center; justify-content: center; {BG}">
<div class="win">
{top()}
<div style="{PANEL}">
{nav('姓名板与施法')}
<div style="flex: 1; padding: 14px 22px 0; display: flex; flex-direction: column; gap: 10px; min-width: 0">
<div style="display: flex; align-items: baseline; gap: 12px">
<h1 style="margin: 0; font-size: 22px; font-weight: 400">姓名板与施法</h1>
<span class="sub" style="flex: 1">本页 10 行 · 原先 116 项分在 9 个分页</span>
<button class="btn">本页恢复默认</button>
</div>
<div style="display: flex; gap: 4px; border-bottom: 1px solid #4a4a4a">
<button class="tab on">姓名板</button><button class="tab">玩家施法条</button><button class="tab">目标施法条</button>
<span style="flex: 1"></span><span class="sub" style="align-self: center">样式</span><button class="dd" style="width: 120px; height: 24px; margin-bottom: 3px">完整姓名板</button>
</div>
<div style="display: flex; gap: 18px; min-height: 0">
<div style="flex: 1; display: flex; flex-direction: column; gap: 3px; min-width: 0">
<div class="row"><span>敌方 / 友方显示方式</span>{dd('血条',82)}{dd('只显示姓名',82)}</div>
<div class="row"><span>姓名板布局</span>{dd('巨龙样式')}</div>
{row('生命值文字',True,dd('百分比'))}
{row('血条用职业色',True,dd('敌方、友方玩家'))}
{row('目标强调',True,dd('发光、放大'))}
{row('仇恨变色',True,dd('血条、边框'))}
{row('减益图标',True,dd('只看关键减益'))}
{row('头顶施法条',True,dd('显示法术名'))}
{row('只高亮重要法术',True,dd('全部敌人的施法'))}
{row('满血友方只显示姓名',False)}
<div style="display: flex; flex-direction: column; gap: 6px; margin-top: 8px">
{fold('大小与位置 · 6 行','宽高、文字大小、减益图标、团队标记',('编辑模式','Frames.dc.html'))}
{fold('更多选项 · 15 行','战斗状态颜色、边框与轮廓、隐藏哪些单位、减益名单…')}
{fold('单独配色与字体 · 8 项','现在跟随「文字与缩放」',('去设置','Text.dc.html'))}
</div>
</div>
<div style="width: 226px; flex: none; display: flex; flex-direction: column; gap: 8px">
<div style="background: #151515; border: 1px solid #444; border-radius: 4px; padding: 10px 12px; display: flex; flex-direction: column; gap: 8px">
<div style="display: flex; align-items: center"><span style="flex: 1; color: #fff">预览</span><button class="dd" style="width: 104px; height: 24px">敌人在读条</button></div>
<div style="height: 196px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 16px; background: repeating-linear-gradient(0deg, #1b1b1b 0 19px, #222 19px 20px), #1b1b1b; border-radius: 3px">
<div style="width: 132px">
<div style="font-size: 12px; color: #fff; text-align: center; text-shadow: 0 1px 1px #000">黑石兽人术士</div>
<div style="height: 10px; margin-top: 2px; background: linear-gradient(90deg, #c8322b 72%, #1a1a1a 72%); border: 1px solid #000; box-shadow: 0 0 6px 1px rgba(255,255,255,.75); font-size: 9px; line-height: 10px; text-align: center; color: #fff">72%</div>
<div style="height: 8px; background: linear-gradient(90deg, #ffb400 55%, #1a1a1a 55%); border: 1px solid #000; border-top: 0; box-shadow: 0 0 5px 1px rgba(255,120,0,.8)"></div>
<div style="font-size: 10px; color: #ffd100; text-align: center">暗影箭</div>
<div style="display: flex; gap: 2px; justify-content: center; margin-top: 2px"><i style="width: 14px; height: 14px; background: #6b4fb0; border: 1px solid #000"></i><i style="width: 14px; height: 14px; background: #7a2a2a; border: 1px solid #000"></i></div>
</div>
<div style="width: 110px; opacity: .7">
<div style="font-size: 11px; color: #fff; text-align: center">黑石兽人步兵</div>
<div style="height: 8px; margin-top: 2px; background: #c8322b; border: 1px solid #000"></div>
</div>
</div>
<div class="sub">改到哪一行，预览就切到对应的场景。</div>
</div>
<div style="padding: 9px 12px; background: #17130a; border: 1px solid #7a6420; border-radius: 4px; font-size: 12px; color: #d6d6d6; line-height: 1.5">
<span style="color: #ffd100">不再单独走“草稿”</span><br>姓名板的改动和其他页一样立即生效。只有切换「样式」需要重载，会单独提示。
</div>
</div>
</div>
</div>
</div>
{foot('<span class="sub" style="flex: 1">改动立即生效 · 可在首页的「最近修改」里逐条撤销</span>')}
</div>
</div>
'''
open('src/Plates.body.html','w',encoding='utf-8').write(plates)

def grow(name,ctl,a,b):
    extra=f' · <a href="#">{b} 处单独设置</a>' if b else ''
    return f'<div class="row" style="height: 38px"><span style="flex: none; width: 150px">{name}</span>{ctl}<span class="sub" style="flex: 1; text-align: right">{a} 处跟随{extra}</span></div>'
sw=lambda c:f'<i style="width: 44px; height: 20px; background: {c}; border: 1px solid #000; box-shadow: 0 0 0 1px #6b6b6b; border-radius: 2px; flex: none"></i>'
cls=''.join(f'<i style="width: 14px; height: 14px; background: {c}; border: 1px solid #000"></i>' for c in ['#C79C6E','#F58CBA','#ABD473','#FFF569','#FFFFFF','#0070DE','#69CCF0','#9482C9','#FF7D0A'])
text=f'''<!--title:DFUI 设置 · 文字与缩放-->
<div style="width: 1000px; height: 800px; box-sizing: border-box; display: flex; align-items: center; justify-content: center; {BG}">
<div class="win">
{top()}
<div style="{PANEL}">
{nav('文字与缩放')}
<div style="flex: 1; padding: 14px 22px 0; display: flex; flex-direction: column; gap: 8px; min-width: 0">
<div style="display: flex; align-items: baseline; gap: 12px">
<h1 style="margin: 0; font-size: 22px; font-weight: 400">文字与缩放</h1>
<span class="sub" style="flex: 1">本页 8 行 · 原先 75 项分在 14 个分类里</span>
<button class="btn">本页恢复默认</button>
</div>
<div class="hd">全局外观</div>
<div class="sub" style="margin-top: -4px">改这里，所有框体一起变。单独改过的框体不受影响，点右侧数字可以查看或恢复跟随。</div>
<div>
{grow('界面深色强度',sl(88,'60%'),11,3)}
{grow('框体染色',sw('linear-gradient(#5a5a5a,#2a2a2a)')+dd('默认灰',110),10,0)}
{grow('强调色',sw('#ffd100')+dd('巨龙金',110),12,1)}
{grow('界面字体',dd('思源黑体',170),15,0)}
</div>
<div class="hd">文字与窗口</div>
<div>
<div class="row"><span style="flex: none; width: 150px">设置文字大小</span>{sl(60,'100%')}<span class="sub" style="flex: 1; text-align: right">需要重载</span></div>
<div class="row"><span style="flex: none; width: 150px">设置窗口大小</span>{dd('标准',170)}<span class="sub" style="flex: 1; text-align: right">标准 / 紧凑 85%</span></div>
</div>
<div class="hd">配色</div>
<div>
<div class="row"><span style="flex: none; width: 150px">职业颜色</span>{dd('原版',170)}<span style="flex: 1; display: flex; gap: 3px; justify-content: flex-end">{cls}</span></div>
<div class="row"><span style="flex: none; width: 150px">状态文字配色</span>{dd('白色',170)}<span class="sub" style="flex: 1; text-align: right">生命值、法力值上的数字</span></div>
</div>
<div style="display: flex; flex-direction: column; gap: 6px; margin-top: 4px">
{fold('更多选项 · 2 行','逐个调整 9 个职业和 4 种能量的颜色、预览区背景')}
</div>
<div style="margin-top: 4px; padding: 9px 12px; background: #101820; border: 1px solid #2d5f86; border-radius: 4px; font-size: 12px; color: #d6d6d6; line-height: 1.5">
<span style="color: #9fd4ff">点「3 处单独设置」会看到</span>：玩家框体 80%、小地图 40%、聊天按钮 0%，每条后面有「恢复跟随」。各对象页的「单独配色与字体」折叠区是同一批设置的另一个入口。
</div>
</div>
</div>
{foot('<span class="sub" style="flex: 1">改动立即生效 · 当前有 1 项需要重载界面 <a href="#">查看</a></span>')}
</div>
</div>
'''
open('src/Text.body.html','w',encoding='utf-8').write(text)
print(len(plates),len(text))

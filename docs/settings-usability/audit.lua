-- DFUI configuration usability probe. Run with the repository fixtures
-- only in a disposable clone. Lua 5.0.3, arguments: zhCN 1.0 orbs.
-- ITEM = registered field, FIND = ranked search IDs, ACTION = exact
-- localized command caption, PAGE = materialized rows, SEARCH = preview.
local say=print
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local k=DFUI.Presets
local function clean(s)
 return (string.gsub(tostring(s or ""),"[\r\n\t]+"," "))
end
local function click(b)
 assert(b and b:IsShown() and b:GetScript("OnClick"))
 fire(b,"OnClick")
end
local function dump(mode,id)
 local rows={}
 for _,row in ipairs(W.visible) do
  if row.id and row:IsShown() then table.insert(rows,row.id) end
 end
 say("PAGE",mode,id,W.current.name,clean(W.current.breadcrumb),W.basicPage and "simple" or "-",table.getn(rows),table.concat(rows,","),A.shown and A.kind or "-")
end
local ids={}
for id,r in pairs(S.entries) do table.insert(ids,id) end
table.sort(ids)
for _,id in ipairs(ids) do
 local r=S.entries[id]
 S:Describe(r)
 local g=W.routes[id]
 say("ITEM",id,clean(S:Title(r)),clean(r.kind or r.pendingKind),clean(r.path),g and g.object.name or "",g and clean(g.object.breadcrumb) or "",g and clean(g.name) or "",k.common[id] and "1" or "0",clean(S:Prerequisite(r)),clean(S:Reason(r)))
end
local function queries(words)
 for _,q in ipairs(words) do
  local hits=S:Find(q)
  local items={}
  for _,r in ipairs(hits) do table.insert(items,r.id or r.action or "?") end
  say("FIND",q,table.getn(hits),table.concat(items,","))
 end
end
if GetLocale()=="zhCN" then
 queries({
  "血条","头顶血条","怪物血条","血条高度","名字太小",
  "敌人读条","怪物读条","目标读条","姓名板施法条","看不到怪物读条",
  "仇恨颜色","仇恨","敌方职业色","减益图标","驱散",
  "只看能驱散的","可驱散","治疗预读","团队框架","团队框架大小",
  "团队血条","团队掉血","团队框体宽度","点击施法","鼠标指向施法",
  "技能栏","技能栏大小","动作条间距","动作条缩放","显示快捷键",
  "快捷绑定","挪头像","移动头像","头像大小","界面缩放",
  "字体大小","聊天字体","背包合并","背包搜索","自动卖灰",
  "卖垃圾","自动修理","自动拾取","关掉自动拾取","自动攻击",
  "自动操作","打开背包","战斗统计","伤害统计","切换预设",
  "我的预设","恢复配置","撤销","安装向导","恢复默认",
  "导入配置","插件冲突","兼容检查","重载","地图大小",
  "小地图大小","更换职责","快捷键","预设","施法条",
  "姓名板","动作条","改键","UI缩放"
 })
end
for _,name in ipairs({"安装向导","切换预设","我的预设","导入配置","导出配置","兼容检查","恢复配置","快捷绑定"}) do
 local label=k.L(name)
 local found=S:Find(label)
 local first=found[1]
 say("ACTION",name,label,table.getn(found),first and (first.id or first.action or "-") or "-")
end
local order=arg[5]=="regular-first" and {"full","simple"} or {"simple","full"}
for _,mode in ipairs(order) do
 W:Open("概览")
 if (mode=="simple")~=(DFUI_CUR_PROFILE.__simple and true or false) then click(W.lines[2].other) end
 assert((mode=="simple")== (DFUI_CUR_PROFILE.__simple and true or false))
 for i,b in ipairs(W.dashboard.links) do
  W:Open("概览")
  click(b)
  dump(mode,"home-"..i)
 end
 for _,group in ipairs(DFUI.gui.SettingsCategories) do
  for i=2,table.getn(group) do
   local name=group[i][1]
   W:Open(name)
   dump(mode,name)
   if mode=="simple" and (name=="小地图" or name=="玩家" or name=="动作条") then
    for _,grp in ipairs(W.current.groups) do for _,key in ipairs(grp.ids) do local e=S.entries[key]
     if e then say("KIND",key,clean(e.kind),clean(e.pendingKind),e.widget and "widget" or "-") end
    end end
   end
  end
 end
 W:Open("姓名板")
 dump(mode,"姓名板")
 W:Open("施法条")
 dump(mode,"施法条")
end
W:Open("玩家")
local before=A.shown and A.kind or "-"
W:Search(S:Title(S.entries["Player.frameScale"]))
local during=A.shown and A.kind or "-"
W:ExitSearch()
say("SEARCH",before,during,A.shown and A.kind or "-")
say("PASS AUDIT",table.getn(ids))
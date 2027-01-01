-- Synthetic profiles only. Exercise actual controls, guarded activation and
-- partial delivery failures without depending on a player's saved variables.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local K,db=DFUI.Presets,DFUI.tempDB
local function click(b)
    assert(b and b:IsShown() and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
local function tick(id)
    local r=assert(S.entries[id])
    W:Locate(r)
    local b=W.rows[id].input
    assert(b:IsShown() and not b.isDisabled and not b.dfParentOff and not b.dfExternal,id)
    b:SetChecked(not S:Values(r))
    click(b)
    fire(W.body,"OnUpdate")
end
local function contains(text,key)
    return string.find(text,DFUI.L(key),1,true)
end
for _,key in ipairs({"应用失败，请重载重试","紧凑布局已隐藏装饰","重载后将恢复以下操作",
    "单人自动确认拾取绑定","组队自动确认拾取绑定"}) do
    assert(GetLocale()=="zhCN" or DFUI.L(key)~=key,key)
end
for _,id in ipairs({"Ui.turtleAdjustments","WorldMap.windowed"}) do
    local r=S.entries[id]
    local note=r.note
    r.note="test"
    tick(id) W:Recount() assert(W.pending[id],id)
    tick(id) W:Recount() assert(not W.pending[id],id)
    r.note=note
end
local id="Player.textShow"
local r=S.entries[id]
local original,notify,report=DFUI.callbacks.Player_textShow_changed,W.Feedback,DFUI.ReportError
local messages,errors,heard={},0,0
W.Feedback=function(self,msg,status)
    if status then table.insert(messages,status) end
    notify(self,msg,status)
end
DFUI.ReportError=function(self,key) assert(key=="Player_textShow_changed") errors=errors+1 end
DFUI.callbacks.Player_textShow_changed={
    function() error("synthetic listener failure") end,
    function(value) assert(db.Player.textShow==value) heard=heard+1 end}
local before=db.Player.textShow
tick(id)
assert(db.Player.textShow~=before and errors==1 and heard==1)
assert(W.failed[id] and W.pending[id] and messages[table.getn(messages)]=="error")
assert(contains(W.rows[id].hint:GetText(),"应用失败，请重载重试"))
W:Recount()
S.pendingOnly=true W:Search("")
assert(S.results[1]==r)
W:ExitSearch()
local other="Target.textShow"
local targetBefore=db.Target.textShow
W:ApplyCombo({title="test",ids={id,other}},{[id]=before,[other]=not db.Target.textShow})
-- The failing listener is invoked again for the compensating write. The
-- second member must never run and the failed restore must stay visible.
assert(db.Player.textShow~=before and db.Target.textShow==targetBefore)
assert(W.failed[id] and W.pending[id] and messages[table.getn(messages)]=="error" and errors==3 and heard==3)
DFUI.callbacks.Player_textShow_changed={function() heard=heard+1 end}
tick(id)
assert(db.Player.textShow==before and not W.pending[id] and not W.failed[id] and heard==4)
DFUI.callbacks.Player_textShow_changed=original
DFUI.ReportError,W.Feedback=report,notify
assert(db.Player.textShow==before and not W.pending[id])

-- An old share code can contain Loot.enabled even though new visual exports omit it.
local old=assert(DFUI:SerializeProfile(nil,{Loot={enabled=true,scale=1.1}}))
local function off()
    db.Loot.enabled=false
    db.Loot.autopickup_bop=true
    db.Loot.autoloot=false
    db.SuperWoW.autoloot=false db.SuperWoW.shiftloot=false
    db.Assist.autoBoP=false
    W:Baseline()
end
off()
local imported=assert(K:Import(old))
assert(imported.profile.Loot.scale and imported.profile.Loot.enabled==nil)
local exported=assert(K:Import(K:Export()))
assert(exported.profile.Loot.enabled==nil)
local gate="Loot.enabled"
tick(gate)
assert(W.modal:IsShown() and contains(W.modal.text:GetText(),"单人自动确认拾取绑定"))
assert(not db.Loot.enabled)
W:Escape()
assert(not db.Loot.enabled and db.Loot.autopickup_bop)
W:Reset(S.entries[gate])
assert(W.modal:IsShown() and not db.Loot.enabled)
db.Loot.autoloot=true
click(W.modal.yes)
assert(not db.Loot.enabled)
tick(gate)
assert(contains(W.modal.text:GetText(),"自动拾取") and contains(W.modal.text:GetText(),"单人自动确认拾取绑定"))
click(W.modal.yes)
assert(db.Loot.enabled and db.Loot.autoloot and db.Loot.autopickup_bop and W.pending[gate])
off()
db.Loot.autopickup_bop=false
tick(gate)
assert(db.Loot.enabled and not W.modal:IsShown())
off()
local from=K:LootActions(db,false)
db.Loot.enabled=true
assert(table.getn(K:LootWarnings(from,K:LootActions(db,false)))==1)
db.Assist.autoBoP=true db.Assist.enabled=true db.Assist.masterOn=true
local group=K:LootActions(db,false)
assert(group.group and not group.solo and K:LootWarnings(from,group)[1]==DFUI.L("组队自动确认拾取绑定"))
db.SuperWoW.autoloot=true
assert(K:LootActions(db,true).auto and not K:LootActions(db,false).auto)
off()
-- Restoring a whole snapshot can legitimately change module activation.
-- Verify the first page discloses the effective policy before the user commits.
local profile=K:Environment().profile
local saved=DFUI_CUR_PROFILE.__presets
local snap=assert(K:Preview(K:Options(false))).before
snap.profile.Loot.enabled=true
DFUI_CUR_PROFILE.__presets={[profile]={last=snap}}
K:Open("restore") K.options.restore="last" K.options.fork=false K:Go("review")
assert(K.plan.after.profile.Loot.enabled)
click(K.frame.go)
assert(K.step=="confirm" and contains(K.frame.rows[5].tip,"单人自动确认拾取绑定"))
assert(contains(K.frame.rows[5].tip,"即将启用"))
click(K.frame.cancel)
assert(not db.Loot.enabled)
DFUI_CUR_PROFILE.__presets=saved
db.Loot.autoloot=true
local scale=db.Loot.scale==1.1 and 1.2 or 1.1
local code=assert(DFUI:PackPreset({Loot={enabled=true,scale=scale}},{}))
K:Open("welcome")
local f=K.frame
click(f.welcome.import) f.box:SetText(code) click(f.go)
assert(K.step=="scope" and K.options.scopes.other)
click(f.go)
local plan=assert(K.plan)
local loot=plan.after.profile.Loot
assert(not loot.enabled and loot.autoloot and loot.autopickup_bop and loot.scale==scale)
local count=0
ReloadUI=function() count=count+1 end
click(f.go) click(f.go)
assert(count==1 and DFUI:LoadProfile(plan.destination,true))
loot=DFUI.tempDB.Loot
assert(not loot.enabled and loot.autoloot and loot.autopickup_bop and loot.scale==scale)
print("PASS delivery guards",GetLocale(),arg[2],arg[4])

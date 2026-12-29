-- Isolated settings + HUD fixture. Explicit data loads also allow testing
-- the package before the integrator appends its two TOC entries.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
if not DFUI.gui.EditPanels then dofile("data/edit_panels.lua") end
if not DFUI.gui.EditPanelText then dofile("data/edit_panel_locale.lua") end
local panels=DFUI.gui.EditPanels
local I=DFUI.Interaction
local E=I.editor
local function click(b)
    assert(b:IsShown() and not b.disabled,"unavailable button")
    fire(b,"OnClick")
end
function DFUI:ReportError(context,why) error(context.." "..tostring(why)) end
local width,height,scale=1366,768,1
function GetCVar(k)
    if k=="gxResolution" then return width.."x"..height end
    if k=="uiScale" then return tostring(scale) end
    return "1"
end
function UIParent:GetEffectiveScale() return height*scale/768 end
function UnitAffectingCombat() return false end
function UnitExists(unit) return unit=="pet" end
function GetNumShapeshiftForms() return 3 end
function GetCursorPosition() return 0,0 end
IsShiftKeyDown=noop IsControlKeyDown=noop IsAltKeyDown=noop
DFUI_FRAMEPOS={}
function DEFAULT_CHAT_FRAME:AddMessage(text) self.last=text end
DFUI_CUR_PROFILE.__simple=true
local function frame(id,w,h)
    local f=CreateFrame("Frame",id,UIParent)
    f:SetWidth(w or 150) f:SetHeight(h or 48)
    f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",256,-265)
    function f:GetPoint() return self.anchor,self.relative,self.point,self.x,self.y end
    function f:GetEffectiveScale() return self:GetScale()*UIParent:GetEffectiveScale() end
    function f:GetTop() return 768/scale/self:GetScale()+self.y end
    function f:GetBottom() return self:GetTop()-self:GetHeight() end
    function f:GetRight() return self:GetLeft()+self:GetWidth() end
    function f:IsVisible() return self:IsShown() end
    return f
end
local samples={DFUI_ComboPoints=true,InventorySample=true,TooltipSample=true,PlateSample=true}
local bars={DFUI_MainBar="mainBar",MultiBarBottomLeft="multiBarOne",MultiBarBottomRight="multiBarTwo",
    MultiBarLeft="multiBarThree",MultiBarRight="multiBarFour",DFUI_PetBar="petbar",DFUI_ShapeshiftBar="shapeshift"}
DFUI.PreviewBarLayout={}
for id in pairs(panels) do
    if not samples[id] then
        local f=frame(id)
        if id=="Minimap" or id=="MainMenuBarBackpackButton" or id=="DFUIMicroMenuContainer" then
            f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",990,-200)
        end
        if id=="MainMenuBarBackpackButton" then
            f:SetWidth(36) f:SetHeight(36) f:SetScale(DFUI.tempDB.Bags.bagScale)
            f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",630,-180)
        end
        local key=bars[id]
        if key then
            local position={mainBar=680,multiBarOne=540,multiBarTwo=416,petbar=90,shapeshift=155}
            if position[key] then f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",250,-position[key]) end
            local function layout(s,g,grid,cols)
                local n=grid and DFUI.BarLayouts[grid].cols or cols or 10
                local count=grid and 12 or 10
                f:SetWidth(n*(36+g)-g) f:SetHeight(math.ceil(count/n)*(36+g)-g) f:SetScale(s)
            end
            DFUI.PreviewBarLayout[f]=layout
            local db=DFUI.tempDB.Bars
            layout(db[key.."Scale"],db[key.."Spacing"],db[key.."Grid"])
        end
    end
end
DFUI.mainBar,DFUI.newPetBar,DFUI.newShapeshiftBar=DFUI_MainBar,DFUI_PetBar,DFUI_ShapeshiftBar
DFUI.xpBar,DFUI.repBar,DFUI.castbar=DFUI_XPBar,DFUI_RepBar,DFUICastbar
DFUI.microMenuContainer,DFUI.topPanel,DFUI.lootFrame=DFUIMicroMenuContainer,MinimapTopPanel,DFUILootFrame
DFUICastbar:SetWidth(DFUI.tempDB.Cast.barWidth) DFUICastbar:SetHeight(DFUI.tempDB.Cast.barHeight)
DFUI.ShowRaidPreview=noop
DFUI.Raid.raidRoot=DFUIRaidFrame
DFUI.ChatDock.HUDMetrics=function() return {scale=1,left=2,top=3,bottom=6,extraW=5,extraH=9} end
local start=table.getn(frames)
run("Frames")
event="PLAYER_ENTERING_WORLD" fire(frames[start+1],"OnEvent") event=nil
local function open(id)
    I:Open("editor")
    local a=E.byId[id]
    if samples[id] then
        E:Panel("list")
        E.search:SetText("")
        local found
        for _,v in ipairs(E.panelSamples) do if v.id==id then found=v end end
        assert(found,id)
        E.search:SetText(found.name) E:Filter()
        for _,row in ipairs(E.rows) do if row:IsShown() and row.item==found then click(row) end end
        a=found
    else
        assert(a,id)
        E:Select(a)
        assert(E.selected==a,id)
        click(E.inspectButton)
    end
    local p=E.inspector
    assert(E.panelOwner==a and p:IsShown() and E.quick:IsShown(),id)
    assert(table.getn(p.rows)==table.getn(panels[id].rows),id)
    assert(p.scene.nt>0,id)
    return a,p
end
local ids={}
for id in pairs(panels) do table.insert(ids,id) end
table.sort(ids)
local seen,specs,delivered={},{},{}
local objects,rows,keys,groups,individuals,commits,heard=0,0,0,0,0,0,0
local function stored(id)
    local r=S.entries[id]
    if r.field then return P.active.config[r.field.def.key] end
    return DFUI:GetTempDB(r.m,r.k)
end
local function find(p,key,child)
    for page=1,3 do
        for _,line in ipairs(p.controls) do
            if line:IsShown() and line.keys[1]==key and (not line.data)==child then return line end
        end
        if not p.next:IsShown() then break end
        click(p.next)
    end
    error("missing control "..key)
end
local function checkGeometry(a,p)
    local q=E.quick
    local x,y=q.x*q:GetScale(),-q.y*q:GetScale()
    assert(x>=0 and y>=0 and x+q.w*q:GetScale()<=E.sw+.001 and y+q.h*q:GetScale()<=E.sh+.001,a.id)
    assert(x>=a.x+a.w or x+q.w*q:GetScale()<=a.x or y>=a.y+a.h or y+q.h*q:GetScale()<=a.y,a.id.." covered")
    local bottom=170
    for _,b in ipairs(p.controls) do
        if b:IsShown() then
            assert(-b.y>=bottom and b.x+b.w<=q.w)
            bottom=-b.y+b.h
        end
    end
    assert(-p.back.y>=bottom and -p.back.y+p.back.h<=q.h)
    for _,s in ipairs(E.sliders) do assert(not s:IsShown()) end
end
local function change(line)
    local b=line.more.disabled and line.less or line.more
    click(b)
end
local function observe(id)
    local r=S.entries[id]
    local name=r.m.."_"..r.k.."_changed"
    local old=DFUI.callbacks[name]
    local state={calls=0}
    DFUI.callbacks[name]={function(v)
        state.calls=state.calls+1 state.value=v
        if id=="Micro.microSpacing" then
            local n=0
            for i=1,11 do if DFUI.MicroButtonAvailable(i) then n=n+1 end end
            DFUIMicroMenuContainer:SetWidth(n*(20+v))
        end
    end}
    state.restore=function() DFUI.callbacks[name]=old end
    return state
end
local function exercise(id,row)
    local a,p=open(id)
    checkGeometry(a,p)
    local restore={}
    for _,item in ipairs(E.items) do
        local f=item.f
        table.insert(restore,{f,f.x,f.y,f.w,f.h,f:GetScale()})
    end
    local old,expected,listeners={},{},{}
    for _,k in ipairs(row.keys) do
        old[k]=stored(k)
        assert(old[k]~=nil and E:PanelValue(a,k)==old[k],k)
        if not S.entries[k].field then listeners[k]=observe(k) end
    end
    local lead=row.keys[1]
    if row.keys[2] then
        groups=groups+1
        click(find(p,lead,false).label)
        checkGeometry(a,p)
        for _,k in ipairs(row.keys) do
            local line=find(p,k,true)
            change(line)
            assert(E:PanelValue(a,k)~=old[k],"child "..k)
            for _,other in ipairs(row.keys) do
                if other~=k then assert(E:PanelValue(a,other)==old[other],other) end
            end
            individuals=individuals+1
            E:Undo()
            assert(E.panelOwner==a,k)
            if p.open~=row then click(find(p,lead,false).label) end
            assert(E:PanelValue(a,k)==old[k],k)
        end
        if p.prev:IsShown() then click(p.prev) end
        click(find(p,lead,false).label)
        assert(not p.open)
    end
    local line=find(p,lead,false)
    local dir=line.more.disabled and -1 or 1
    change(line)
    local changed=0
    for _,k in ipairs(row.keys) do
        local v=E:PanelValue(a,k)
        local r=S.entries[k]
        local values
        if r.field then values=r.field.def.spec else values=DFUI.defaults[r.m][r.k][3] end
        if type(v)=="number" then
            local step=values[3] or 1
            local want=math.max(values[1],math.min(values[2],old[k]+dir*step))
            assert(math.abs(v-want)<.000001,k)
        elseif type(v)=="boolean" then assert(v==(dir>0),k)
        else
            local count=table.getn(values)
            for i,value in ipairs(values) do
                if old[k]==value then assert(v==values[1+math.mod(i-1+dir+count,count)],k) end
            end
        end
        if v~=old[k] then changed=changed+1 end
        assert(stored(k)==old[k],k.." leaked")
        if listeners[k] then assert(listeners[k].calls==0,k) end
        expected[k]=v
    end
    assert(changed>0 and table.getn(E.history)==1,lead.." "..changed.." "..table.getn(E.history).." "..tostring(DEFAULT_CHAT_FRAME.last))
    I:Close()
    for _,k in ipairs(row.keys) do assert(stored(k)==old[k],k) end
    assert(not W.draft)
    a,p=open(id)
    change(find(p,lead,false))
    click(E.saveButton)
    assert(not I.mode,lead.." failed commit "..tostring(DEFAULT_CHAT_FRAME.last))
    for _,k in ipairs(row.keys) do
        local r=S.entries[k]
        if r.field then
            assert(W.draft and W.review=="draft" and W.draft.config[r.field.def.key]==expected[k],k)
            assert(stored(k)==old[k],k)
        else
            assert(stored(k)==expected[k],k)
            local callback=listeners[k]
            if expected[k]~=old[k] then
                assert(callback.calls==1 and callback.value==expected[k],k)
                heard=heard+1 delivered[k]=true
            else assert(callback.calls==0,k) end
            callback.restore()
            DFUI.tempDB[r.m][r.k]=old[k]
        end
    end
    if W.draft then W:LeaveReview() W.draft=nil W:Open("概览") end
    for _,v in ipairs(restore) do
        v[1]:SetPoint("TOPLEFT",UIParent,"TOPLEFT",v[2],v[3])
        v[1]:SetWidth(v[4]) v[1]:SetHeight(v[5]) v[1]:SetScale(v[6])
    end
    DFUI_FRAMEPOS={} DFUI_CUR_PROFILE.__layouts=nil
    commits=commits+1
end
for _,id in ipairs(ids) do
    local spec=panels[id]
    if not specs[spec] then
        objects=objects+1 specs[spec]=true
        assert(W.routes[spec.page])
        for _,row in ipairs(spec.rows) do
            rows=rows+1
            if GetLocale()~="zhTW" and GetLocale()~="zhCN" then
                assert(not string.find(DFUI.gui.EditPanelText(row.name),"[\228-\233]"),row.name)
            end
            for _,k in ipairs(row.keys) do
                assert(not seen[k] and DFUI.gui.SettingTiers[k]=="edit" and S.entries[k],k)
                seen[k]={id=id,row=row} keys=keys+1
            end
            exercise(id,row)
        end
    else exercise(id,spec.rows[1]) end
end
for id,t in pairs(DFUI.gui.SettingTiers) do if t=="edit" then assert(seen[id],id) end end
assert(objects==29 and rows==84 and keys==162)
-- A group can contain members already at the upper bound. Exercise their
-- opposite step separately and verify exactly one callback for each key.
for k,location in pairs(seen) do
    local r=S.entries[k]
    if not delivered[k] and not r.field then
        local a,p=open(location.id)
        click(find(p,location.row.keys[1],false).label)
        local old,cb=stored(k),observe(k)
        change(find(p,k,true))
        local v=E:PanelValue(a,k)
        assert(old~=v and stored(k)==old,k)
        click(E.saveButton)
        assert(not I.mode and cb.calls==1 and cb.value==v and stored(k)==v,k)
        DFUI.tempDB[r.m][r.k]=old cb.restore()
        delivered[k]=true
    end
end
local count=0
for k in pairs(delivered) do count=count+1 end
assert(count==144,count)
print("PASS delivered all ordinary keys",count)
print("PASS panels",GetLocale(),table.getn(ids),objects,rows,keys,"groups",groups,"children",individuals,"commits",commits,"callbacks",heard)

-- Check one edit shared with the old slider and one independent group.
local player="PlayerFrame"
local size="Player.frameScale"
local hp="Player.healthSize"
local beforeScale,initial=stored(size),stored(hp)
do
    local a,p=open(player)
    change(find(p,hp,false))
    local new=E:PanelValue(a,hp)
    click(p.back)
    assert(E.position:IsShown() and E.sliders[1]:IsShown())
    click(E.sliders[1].more)
    local zoom=a.value
    assert(zoom~=beforeScale)
    click(E.inspectButton)
    assert(E:PanelValue(a,size)==zoom)
    click(p.settings)
    assert(not I.mode and E.paused and E.paused.settings)
    assert(W.current==W.routes[size].object and W.rows[size]:IsShown())
    assert(stored(hp)==initial and stored(size)==beforeScale)
    a=I:OpenAt(PlayerFrame)
    assert(not E.paused and a.value==zoom and E:PanelValue(a,hp)==new)
    click(E.resetOne)
    assert(a.value==beforeScale and E:PanelValue(a,hp)==initial)
    E:Undo()
    assert(a.value==zoom and E:PanelValue(a,hp)==new)
    event="PLAYER_REGEN_DISABLED" fire(I.root,"OnEvent") event=nil
    assert(E.paused and not I.mode and stored(hp)==initial)
    I:Open("editor")
    click(E.resumeMoves)
    assert(not E.paused)
    a=E.byId[player]
    assert(E:PanelValue(a,hp)==new and E:PanelValue(a,size)==zoom)
    I:Close()
end
print("PASS settings link, resume, sliders, reset, undo and combat pause")
do
    local a,p=open(player)
    change(find(p,hp,false))
    local old=stored("Player.levelSize")
    DFUI.tempDB.Player.levelSize=old-1
    E:Commit()
    assert(I.mode==E and stored(hp)==initial and stored("Player.levelSize")==old-1)
    I:Close()
    DFUI.tempDB.Player.levelSize=old
    a,p=open(player)
    change(find(p,hp,false))
    change(find(p,size,false))
    local apply=DFUI.ApplyFramePos
    DFUI.ApplyFramePos=function() return false end
    E:Commit()
    DFUI.ApplyFramePos=apply
    assert(not I.mode and stored(size)==beforeScale and stored(hp)==initial and not DFUI_FRAMEPOS[player])
end
print("PASS conflict guard and rollback after failed position validation")
do
    local id="full.nameplates.width"
    local field=S.entries[id].field
    local before=stored(id)
    assert(W:Stage(field,tostring(before+7)))
    local draft=W.draft
    local a=I:OpenAt(panels.PlateSample)
    assert(a and E:PanelValue(a,id)==before+7)
    change(find(E.inspector,"full.nameplates.heightcast",false))
    assert(W.draft==draft and stored(id)==before)
    I:Close()
    assert(W.draft==draft and stored(id)==before)
    W.draft=nil
    DFUI_PlatesCharacter.pendingStyle={}
    I:Open("editor")
    for _,v in ipairs(E.panelSamples) do assert(v.id~="PlateSample") end
    I:Close()
    DFUI_PlatesCharacter.pendingStyle=nil
end
print("PASS plate draft preservation and pending guard")
local count=0
for _,resolution in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    width,height=resolution[1],resolution[2]
    for _,ui in ipairs({1,.8}) do
        scale=ui
        local a,p=open("DFUI_MainBar")
        checkGeometry(a,p)
        click(find(p,"Bars.hotkeyScale",false).label)
        checkGeometry(a,p)
        click(p.next)
        checkGeometry(a,p)
        I:Close()
        count=count+1
    end
end
print("PASS dock and scrolling",GetLocale(),arg[2],count)

-- Exercise every destination through the same button, including aliases.
for _,id in ipairs(ids) do
    local a,p=open(id)
    click(p.settings)
    local key=panels[id].page
    assert(not I.mode and not E.paused,id)
    assert(W.current==W.routes[key].object and W.rows[key] and W.rows[key]:IsShown(),id.." "..key)
end
print("PASS all settings destinations",table.getn(ids))

-- Stage every plate member, including booleans and negative offsets. Only
-- confirmation in the existing differences view may apply the result.
do
    local a,p=open("PlateSample")
    local original,expected={},{}
    local n=0
    for _,row in ipairs(panels.PlateSample.rows) do
        local lead=row.keys[1]
        click(find(p,lead,false).label)
        for _,id in ipairs(row.keys) do
            original[id]=stored(id)
            change(find(p,id,true))
            expected[id]=E:PanelValue(a,id)
            assert(expected[id]~=original[id] and stored(id)==original[id],id)
            n=n+1
        end
        if p.prev:IsShown() then click(p.prev) end
        click(find(p,lead,false).label)
    end
    assert(n==18 and not W.draft)
    click(E.saveButton)
    assert(W.draft and W.candidate==W.draft and W.review=="draft")
    click(W.bar[2])
    assert(W.modal:IsShown())
    for id,v in pairs(original) do assert(stored(id)==v,id) end
    click(W.modal.yes)
    assert(not W.draft and not W.review and DFUI_PlatesCharacter.previous)
    for id,v in pairs(expected) do assert(stored(id)==v,id) end
    print("PASS plate draft, review, confirm and apply",n)
end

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
-- Use the real tooltip proxy. Model its stock bottom-right and editor top-left anchors.
CONTAINER_OFFSET_X,CONTAINER_OFFSET_Y=44,68
function GameTooltip_SetDefaultAnchor(t,parent)
    t:SetOwner(parent,"ANCHOR_NONE")
    t:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-CONTAINER_OFFSET_X-13,CONTAINER_OFFSET_Y)
    t.default=1
end
run("Tooltip")
local tip=assert(DFUITooltipAnchor)
function tip:GetPoint() return self.anchor,self.relative,self.point,self.x,self.y end
function tip:GetEffectiveScale() return self:GetScale()*UIParent:GetEffectiveScale() end
function tip:GetLeft()
    if self.anchor=="BOTTOMRIGHT" then return 768*width/height/scale/self:GetScale()+self.x-self.w end
    return self.x
end
function tip:GetRight() return self:GetLeft()+self.w end
function tip:GetTop()
    if self.anchor=="BOTTOMRIGHT" then return self.y+self.h end
    return 768/scale/self:GetScale()+self.y
end
function tip:GetBottom() return self:GetTop()-self.h end
function tip:IsVisible() return self:IsShown() end
-- Cursor offsets only exist in follow mode. The fixed mode has its own gesture tests.
DFUI:SetTempDB("Tooltip","toolTipMouse",true)
local samples={DFUI_GryphonContainer=true,DFUI_ComboPoints=true,InventorySample=true,PlateSample=true}
local bars={DFUI_MainBar="mainBar",MultiBarBottomLeft="multiBarOne",MultiBarBottomRight="multiBarTwo",
    MultiBarLeft="multiBarThree",MultiBarRight="multiBarFour",DFUI_PetBar="petbar",DFUI_ShapeshiftBar="shapeshift"}
DFUI.PreviewBarLayout={}
for id in pairs(panels) do
    if not samples[id] and id~="DFUITooltipAnchor" then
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
-- An already running game may not index the new BLP before a full restart.
do
    local bind=DFUI.TrySetTexture
    DFUI.TrySetTexture=function() return false end
    local left,right=DFUI.gui.SettingsSkin.Steppers(frame(nil),frame(nil),true)
    assert(string.find(left.normal.path,"less$") and string.find(right.normal.path,"more$"))
    assert(left.normal.h==19 and right.normal.h==18)
    DFUI.TrySetTexture=function() error("settings must keep the standard slider glyphs") end
    left,right=DFUI.gui.SettingsSkin.Steppers(frame(nil),frame(nil))
    DFUI.TrySetTexture=bind
    assert(string.find(left.normal.path,"less$") and string.find(right.normal.path,"more$"))
    assert(left.normal.w==11 and right.normal.w==9 and right.normal.h==19)
end
local function checkArrow(step,u,id)
    local t=step.normal
    assert(string.find(t.path,"\\settings\\hud-step-arrows.blp",1,true),id)
    assert(t.w==20 and t.h==20 and t.uv[1]==u and t.uv[2]==u+.5,id)
    assert(t.uv[3]==0 and t.uv[4]==1,id)
end
local function checkColumns(row,id)
    local left,right,label=row.less,row.more,row.label
    assert(label.x+label.w==left.x and left.x==110 and right.x==280,id)
    assert(left.w==24 and right.w==24 and right.x+right.w==row.w,id)
    local start=left.x+left.w
    if row.slider:IsShown() then
        assert(row.slider.x==start and row.slider.w==92,id)
        start=start+row.slider.w
    end
    assert(row.value.x==start and row.value.x+row.value.w==right.x,id)
    assert(row.readout.x==row.value.x and row.readout.w==row.value.w,id)
    assert(row.value.justification==(row.slider:IsShown() and "RIGHT" or "CENTER"),id)
    checkArrow(left,0,id)
    checkArrow(right,.5,id)
end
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
    end
    local p=E.inspector
    assert(E.panelOwner==a and p:IsShown() and E.quick:IsShown(),id)
    for i,row in ipairs(panels[id].rows) do assert(p.rows[i]==row,id) end
    assert(p.scene.nt>0,id)
    if a.party then
        local title=E.quick.dfHeading
        assert(string.find(title.dfFullCaption or title:GetText()," · "..a.party,1,true),id)
    end
    for _,line in ipairs(p.controls) do
        if line:IsShown() then
            checkColumns(line,id)
            for _,step in ipairs({line.less,line.more}) do
                assert(step.normal and step:GetAlpha()==(step.disabled and .32 or 1),id)
            end
            if line.keys[2] then
                local text=line.value.dfFullCaption or line.value:GetText()
                assert(not string.find(text," …",1,true),line.keys[1])
            end
        end
    end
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
    for _,row in ipairs(p.rows) do
        for _,id in ipairs(row.keys) do
            if id==key then E:SetEditTab(E:EditTab(row)) end
        end
    end
    for i,l in ipairs(p.lines) do
        if l.keys[1]==key and (not l.data)==child then
            while p.offset>=i do click(p.up) end
            while i>p.offset+p.capacity do click(p.down) end
            local line=p.controls[i-p.offset]
            assert(line:IsShown() and line.keys[1]==key,key)
            return line
        end
    end
    error("missing control "..key)
end
if DFUI_TEST_PARTS then
    return E,I,open,find,run,fire,click,frame,frames,function(w,h,s) width,height,scale=w,h,s end,checkColumns
end
local function checkGeometry(a,p)
    local q=E.quick
    local x,y=q.x*q:GetScale(),-q.y*q:GetScale()
    assert(x>=0 and y>=0 and x+q.w*q:GetScale()<=E.sw+.001 and y+q.h*q:GetScale()<=E.sh+.001,a.id)
    assert(x>=a.x+a.w or x+q.w*q:GetScale()<=a.x or y>=a.y+a.h or y+q.h*q:GetScale()<=a.y,a.id.." covered")
    local bottom=170
    for _,b in ipairs(p.controls) do
        if b:IsShown() then
            checkColumns(b,a.id)
            assert(-b.y>=bottom and b.x+b.w<=q.w)
            bottom=-b.y+b.h
        end
    end
    assert(-p.back.y>=bottom and -p.back.y+p.back.h<=q.h)
    for _,s in ipairs(E.sliders) do assert(not s:IsShown() or s.def[1]=="partyGap" or s.def[1]=="cols" or a.chat or a.localScale and s.def[1]=="zoom") end
end
local function change(line)
    local b=line.more.disabled and line.less or line.more
    click(b)
end
-- Compare what was drawn, independently of the value label. Alignment is
-- a real rendering property even when the cast text's rectangle is unchanged.
local previews={}
local function drawing(scene)
    local out={}
    local function add(v)
        if type(v)=="table" then
            for _,part in ipairs(v) do add(part) end
        else table.insert(out,tostring(v)) end
    end
    local function collect(v)
        add(v.previewX) add(v.previewY) add(v.previewW) add(v.previewH)
        add(v.text) add(v.fontSize) add(v.justification) add(v.opacity)
        add(v.path) add(v.rgb) add(v.uv) add(v.hidden)
    end
    add(scene.canvas.opacity)
    for i=1,scene.nt do collect(scene.textures[i]) end
    for i=1,scene.nf do collect(scene.texts[i]) end
    local xp=scene.xpSample
    if xp and xp.bar:IsShown() then
        assert(xp.bar.relative==scene.textures[xp.slot] and not xp.driver)
        assert(math.abs(xp.bar:GetScale()*xp.edge.w-scene.textures[xp.slot].w)<.001)
        collect(xp.bar) collect(xp.bg) collect(xp.edge) collect(xp.caption.progress)
    end
    return table.concat(out,"|")
end
local function previewStep(p,line,key)
    local before=drawing(p.scene)
    change(line)
    assert(before~=drawing(p.scene),"preview unchanged "..key)
    previews[key]=true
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
            for i=1,DFUI.MicroButtonCount do if DFUI.MicroButtonAvailable(i) then n=n+1 end end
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
            previewStep(p,line,k)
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
        if p.up:IsShown() then click(p.up) end
        click(find(p,lead,false).label)
        assert(not p.open)
    end
    local line=find(p,lead,false)
    local dir=line.more.disabled and -1 or 1
    if row.keys[2] then change(line) else previewStep(p,line,lead) end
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
            -- The HUD caps text at 80% of bar height. Exercise an actual
            -- font-size change below that cap, then restore the fixture.
            local oldSize=DFUI.tempDB.Xprep.xpBarTextSize
            if id=="DFUI_XPBar" then DFUI.tempDB.Xprep.xpBarTextSize=12 end
            exercise(id,row)
            if id=="DFUI_XPBar" then DFUI.tempDB.Xprep.xpBarTextSize=oldSize end
        end
    else exercise(id,spec.rows[1]) end
end
for id,t in pairs(DFUI.gui.SettingTiers) do if t=="edit" then assert(seen[id] and previews[id],id) end end
assert(objects==29 and rows==85 and keys==152)
print("PASS individual inspector previews",keys)
assert(not panels.DFUI_HealthOrb and not panels.DFUI_ManaOrb)
assert(seen["Bars.gryphoonX"].id=="DFUI_GryphonContainer")
do
    local cursor=GetCursorPosition
    local d=DFUI.tempDB.Bars
    local x,y,z,show=d.gryphoonX,d.gryphoonY,d.gryphoonScale,d.showGryphoon
    local state=DFUI.Presets:State()
    local plain=state.plainBar
    state.plainBar=nil
    d.showGryphoon=true
    DFUI.actionBarFrame=frame("DFUI_ActionBar")
    DFUI_GryphonContainer=frame("DFUI_GryphonContainer")
    DFUI_LeftGryphon,DFUI_RightGryphon=frame("DFUI_LeftGryphon"),frame("DFUI_RightGryphon")
    DFUI:LayoutGryphons(z,x,y,d.gryphoonAlpha)
    local a,p=open("DFUI_GryphonContainer")
    local l,r=E.wingBoxes[1],E.wingBoxes[2]
    assert(l:IsShown() and r:IsShown() and E.decor:IsShown() and a.category==3)
    click(E.decor)
    assert(not l:IsShown() and not DFUI_LeftGryphon:IsShown() and d.showGryphoon)
    E:Undo()
    assert(l:IsShown() and r:IsShown() and DFUI_RightGryphon:IsShown())
    E:ClearSelection()
    local mx,my=100,100
    GetCursorPosition=function() return mx,my end
    arg1="LeftButton"
    fire(l,"OnMouseDown")
    assert(E.panelOwner==a and E.drag.wing==-1)
    mx,my=90,108 E:Drag()
    assert(DFUI_LeftGryphon.x==-x-10 and DFUI_RightGryphon.x==x+10 and DFUI_RightGryphon.y==y+8)
    assert(d.gryphoonX==x and d.gryphoonY==y)
    E:Key("ESCAPE")
    assert(DFUI_LeftGryphon.x==-x and DFUI_RightGryphon.y==y)
    fire(r,"OnMouseDown")
    mx,my=103,95 fire(r,"OnMouseUp")
    assert(DFUI_RightGryphon.x==x+13 and DFUI_LeftGryphon.y==y-13)
    E:Undo()
    assert(DFUI_RightGryphon.x==x and DFUI_LeftGryphon.y==y)
    arg1=1 fire(l,"OnMouseWheel")
    assert(math.abs(DFUI_LeftGryphon:GetWidth()-180*(z+.1))<.001 and d.gryphoonScale==z)
    E:Preview(true) assert(not l:IsShown()) E:Preview(false)
    I:Close()
    assert(not r:IsShown() and DFUI_LeftGryphon:GetWidth()==180*z)
    assert(I:OpenAt(DFUI_GryphonContainer)==E.gryphons)
    arg1=-1 fire(r,"OnMouseWheel")
    click(E.saveButton)
    assert(not I.mode and math.abs(d.gryphoonScale-z+.1)<.001 and not DFUI_FRAMEPOS.DFUI_GryphonContainer)
    GetCursorPosition=cursor
    DFUI.actionBarFrame,DFUI_GryphonContainer,DFUI_LeftGryphon,DFUI_RightGryphon=nil,nil,nil,nil
    d.gryphoonScale,d.showGryphoon,state.plainBar=z,show,plain
end
print("PASS paired gryphon handles, mirror drag, undo, wheel, preview, cancel and save")
do
    local layout,text
    local function hold(s,v)
        arg1="LeftButton"
        fire(s,"OnMouseDown")
        s:SetValue(v)
    end
    DFUI.PreviewAuraLayout=function(_,v) layout=v end
    DFUI.PreviewUnitText={Player={healthSize=function(v) text=v end}}
    for _,pair in ipairs({{"PlayerFrame","player"},{"TargetFrame","target"},{"PetFrame","pet"},{"PartyMemberFrame1","party"}}) do
        local a,p=open(pair[1])
        local key=pair[2].."AuraSize"
        local id="Auras."..key
        local s=find(p,id,false).slider
        local old,before=stored(id),drawing(p.scene)
        hold(s,old+1)
        assert(layout[key]==old+1 and drawing(p.scene)~=before and stored(id)==old)
        s:SetValue(old+2)
        assert(layout[key]==old+2 and table.getn(E.history)==0)
        fire(s,"OnMouseUp")
        assert(layout[key]==old+2 and table.getn(E.history)==1 and stored(id)==old)
        E:Undo()
        assert(not layout and stored(id)==old)
        hold(s,old+3)
        E:Key("ESCAPE")
        assert(not layout and not E.rangePreview and table.getn(E.history)==0)
        hold(s,old+1)
        I:Close()
        assert(not layout and not E.rangePreview and stored(id)==old)
    end
    local a,p=open("PlayerFrame")
    local size=stored("Player.frameScale")
    local s=find(p,"Player.frameScale",false).slider
    hold(s,size-.1)
    assert(PlayerFrame:GetScale()==size-.1 and stored("Player.frameScale")==size)
    E:Key("ESCAPE")
    assert(PlayerFrame:GetScale()==size)
    local hp="Player.healthSize"
    click(find(p,hp,false).label)
    hold(find(p,hp,true).slider,stored(hp)+1)
    assert(text==stored(hp)+1)
    I:Close()
    assert(text==stored(hp) and not E.rangePreview)
    DFUI.PreviewAuraLayout,DFUI.PreviewUnitText=nil,{}
end
print("PASS slider repaints live layout and sample before mouse-up, cancel and single undo")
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
assert(count==134,count)
print("PASS delivered all ordinary keys",count)
print("PASS panels",GetLocale(),table.getn(ids),objects,rows,keys,"groups",groups,"children",individuals,"commits",commits,"callbacks",heard)

-- Narrow grids keep a full view and a second, legible two-row detail.
do
    for _,id in ipairs({"MultiBarLeft","MultiBarRight"}) do
        local a,p=open(id)
        local s=p.scene
        local small,big=0,0
        for i=1,s.nt do
            local v=s.textures[i]
            if v:IsShown() and v.path and string.find(v.path,"Interface\\Icons\\",1,true) then
                if v.previewX<0 and v.previewW<12 then small=small+1 end
                if v.previewX>0 and v.previewW>=24 then big=big+1 end
            end
        end
        assert(small==12 and big==2,id.." "..small.." "..big)
        local w,h=s.draw.bounds(0,0)
        assert(w<=296 and h<=104)
        I:Close()
    end
end
-- A jump across several ticks is one undo record, including on child rows.
-- Refreshing the thumb and late releases after a page change are inert.
do
    local oldArg=arg1
    local id="Player.healthSize"
    local a,p=open("PlayerFrame")
    local group=find(p,id,false)
    assert(p.tab=="文字" and not group.slider:IsShown())
    click(group.label)
    local row=find(p,id,true)
    local slider=row.slider
    local old=E:PanelValue(a,id)
    assert(slider:IsShown() and slider.mouseEnabled and slider:GetValue()==old)
    assert(slider.x>=row.less.x+row.less.w and slider.x+slider.w<=row.more.x)
    local min,max=slider:GetMinMaxValues()
    local next=old==min and max or min
    slider:SetValue(next)
    assert(E:PanelValue(a,id)==old)
    arg1="LeftButton"
    fire(slider,"OnMouseDown")
    slider:SetValue(old) slider:SetValue(next)
    assert(table.getn(E.history)==0 and stored(id)==old)
    fire(slider,"OnMouseUp")
    assert(E:PanelValue(a,id)==next and stored(id)==old and table.getn(E.history)==1)
    E:Undo()
    assert(E:PanelValue(a,id)==old)
    fire(slider,"OnMouseDown")
    slider:SetValue(next)
    click(p.tabs[1])
    fire(slider,"OnMouseUp")
    assert(table.getn(E.history)==0 and stored(id)==old)
    I:Close()
    a,p=open("InventorySample")
    row=find(p,"Bags.inventoryScale",false)
    slider=row.slider
    local base=slider:GetValue()
    fire(slider,"OnMouseDown")
    slider:SetValue(base+.2)
    local external=DFUI.Inventory.External
    function DFUI.Inventory:External() return true end
    fire(slider,"OnMouseUp")
    assert(row.readOnly and not slider.mouseEnabled and slider:GetValue()==base)
    assert(table.getn(E.history)==0 and stored("Bags.inventoryScale")==base)
    DFUI.Inventory.External=external
    arg1=oldArg
    I:Close()
end
print("PASS magnified bar details, inspector slider single undo, late release and ownership guards")

-- Compact stills should keep links outside the message column and names
-- readable without a frozen combat event covering a raid member.
do
    local _,p=open("ChatFrame1")
    local s=p.scene
    local links=0
    for i=2,s.nf do
        local r,left=s.texts[i],s.texts[i-1]
        if r:GetText()=="example.org" or r:GetText()==s:SampleText("[紫晶戒指]") then
            assert(left.previewY==r.previewY and left.previewX+left.previewW<r.previewX)
            links=links+1
        end
    end
    assert(links==2,links)
    I:Close()
    _,p=open("DFUIRaidFrame")
    for i=1,p.scene.nf do assert(p.scene.texts[i]:GetText()~="+86") end
    I:Close()
end

-- Check one edit shared with the old slider and one independent group.
local player="PlayerFrame"
local size="Player.frameScale"
local hp="Player.healthSize"
local beforeScale,initial=stored(size),stored(hp)
do
    local a,p=open(player)
    change(find(p,hp,false))
    local new=E:PanelValue(a,hp)
    click(p.tabs[1])
    assert(E.position:IsShown() and not E.sliders[1]:IsShown())
    click(find(p,size,false).more)
    local zoom=a.value
    assert(zoom~=beforeScale)
    assert(E:PanelValue(a,size)==zoom)
    click(p.settings)
    assert(not I.mode and E.paused and E.paused.settings)
    assert(W.current==W.routes[size].object and W.hudLinks:IsShown() and W:HUDTarget(size)==player)
    assert(not W.rows[size] or not W.rows[size]:IsShown())
    assert(stored(hp)==initial and stored(size)==beforeScale)
    a=I:OpenAt(PlayerFrame)
    assert(not E.paused and a.value==zoom and E:PanelValue(a,hp)==new)
    assert(E.panelOwner==a and p:IsShown())
    click(p.reset)
    assert(a.value==beforeScale and E:PanelValue(a,hp)==initial)
    E:Undo()
    assert(a.value==zoom and E:PanelValue(a,hp)==new)
    E:Inspect(a)
    local thumb=find(p,size,false).slider
    arg1="LeftButton"
    fire(thumb,"OnMouseDown")
    thumb:SetValue(.8)
    assert(E.rangePreview==thumb and a.value==.8 and stored(size)==beforeScale)
    event="PLAYER_REGEN_DISABLED" fire(I.root,"OnEvent") event=nil
    assert(not E.rangePreview and PlayerFrame:GetScale()==beforeScale)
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
    base:OpenConfig()
    W:Search("Player.healthSize")
    local a=I:OpenAt(PlayerFrame)
    assert(E.panelOwner==a and I.settingsOrigin.frameID==player)
    click(E.inspector.settings)
    assert(not I.mode and W.searching and S.edit:GetText()=="Player.healthSize" and W.hudRows[hp]:IsShown())
    W:Open("概览")
end
print("PASS direct frame link opens the inspector and returns to the originating search")
do
    local id="Auras.playerBuffs"
    assert(not stored(id) and not stored("Auras.playerDebuffs"))
    local a,p=open(player)
    change(find(p,"Auras.playerAuraSize",false))
    assert(p.guide:IsShown() and p.guide.page==id and p.scene.profile.Auras.playerBuffs)
    assert(not stored(id) and not stored("Auras.playerDebuffs"))
    local v=E:PanelValue(a,"Auras.playerAuraSize")
    click(p.guide)
    assert(not I.mode and E.paused.settings and W.rows[id]:IsShown() and not stored(id))
    a=I:OpenAt(PlayerFrame)
    assert(not E.paused and E:PanelValue(a,"Auras.playerAuraSize")==v)
    I:Close()
    assert(not stored(id) and not stored("Auras.playerDebuffs"))
end
print("PASS inactive aura sample, prerequisite link and draft recovery without live changes")
do
    local a,p=open(player)
    assert(E.position:IsShown() and p.lock:IsShown() and p.reset.disabled and not p.location)
    local group=find(p,hp,false)
    click(group.readout)
    group=find(p,hp,false)
    assert(p.open and group.label.dfSelected)
    local line=find(p,hp,true)
    assert(line.label.w<group.label.w)
    change(line)
    assert(line.dirty and group.dirty and not p.reset.disabled and stored(hp)==initial)
    local old,lines=GameTooltip.AddLine,{}
    function GameTooltip:AddLine(s) table.insert(lines,s) end
    fire(line.readout,"OnEnter")
    assert(GameTooltip:IsOwned(line.readout) and string.find(lines[1]," → ",1,true))
    fire(line.readout,"OnLeave")
    assert(not GameTooltip:IsShown())
    GameTooltip.AddLine=old
    click(p.reset)
    assert(p.reset.disabled and E:PanelValue(a,hp)==initial)
    E:Undo()
    assert(E:PanelValue(a,hp)~=initial)
    click(p.lock)
    assert(E.meta.locks[player] and not p:IsShown())
    click(E.freeze)
    assert(p:IsShown() and E.position:IsShown())
    I:Close()
    a,p=open("PlateSample")
    local sample=E.platePreview
    assert(a==E.plateSample and sample.panel:IsShown() and sample.nt>0 and sample.nf>0)
    assert(a.w>0 and a.h>0 and sample~=p.scene and sample.profile~=DFUI.tempDB)
    if GetLocale()=="zhCN" then
        for i,label in pairs({[1]="减益图标",[2]="团队标记",[5]="放大与淡化"}) do
            assert(find(p,p.rows[i].keys[1],false).label.text:GetText()=="> "..label,label)
        end
    end
    local alpha="full.nameplates.notargalpha"
    click(find(p,alpha,false).label)
    click(find(p,alpha,true).label)
    assert(sample.mode==3 and sample.canvas:GetAlpha()==E:PanelValue(a,alpha))
    click(find(p,"full.nameplates.targetzoomval",true).label)
    assert(sample.mode==4)
    click(find(p,alpha,false).label)
    local width="full.nameplates.width"
    local old,initial=E:PanelValue(a,width),drawing(sample)
    click(find(p,"full.nameplates.heightcast",false).label)
    local slider=find(p,width,true).slider
    arg1="LeftButton" fire(slider,"OnMouseDown")
    slider:SetValue(old+3)
    assert(sample.styleOverride.width~=old and sample.styleOverride.width==E:PanelValue(a,width))
    assert(stored(width)==old and drawing(sample)~=initial)
    E:Key("ESCAPE")
    assert(sample.styleOverride.width==old and not E.rangePreview)
    click(find(p,"full.nameplates.heightcast",false).label)
    E:Preview(true) assert(not sample.panel:IsShown())
    E:Preview(false) assert(sample.panel:IsShown())
    local cursor,y=GetCursorPosition,0
    GetCursorPosition=function() return 0,y end
    local y0=sample.panel.y
    arg1="LeftButton" fire(sample.box,"OnMouseDown")
    y=12*sample.panel:GetScale()/E.cursor
    E:Drag()
    assert(sample.panel.y==y0+12 and stored("full.nameplates.vertical_offset")==y0)
    E:Key("ESCAPE")
    assert(sample.panel.y==y0 and not E.drag)
    arg1="LeftButton" fire(sample.box,"OnMouseDown")
    y=0
    arg1="LeftButton" fire(sample.box,"OnMouseUp")
    assert(sample.panel.y==y0-12 and not W.draft)
    E:Undo()
    assert(sample.panel.y==y0)
    arg1=1 fire(sample.box,"OnMouseWheel")
    assert(sample.styleOverride.width>old and stored(width)==old)
    E:Undo()
    GetCursorPosition=cursor
    assert(not E.position:IsShown() and not p.lock:IsShown())
    local id="full.nameplates.heightcast"
    local value=E:PanelValue(a,id)
    change(find(p,id,false))
    click(p.reset)
    assert(E:PanelValue(a,id)==value and not W.draft and p.reset.disabled)
    E:Select(E.byId.PlayerFrame)
    assert(not sample.panel:IsShown())
    I:Close()
    assert(not sample.profile and not sample.styleOverride and not E.plateSample)
end
print("PASS inspector positions, locks, grouped values, hover, single-frame revert and undo")
do
    local external=DFUI.Inventory.External
    function DFUI.Inventory:External() return true end
    local a,p=open("InventorySample")
    local row=find(p,"Bags.inventoryScale",false)
    assert(row.readOnly and row.less.disabled and row.more.disabled)
    assert(p.note:IsShown() and (p.note.dfFullCaption or p.note:GetText())==DFUI.L("外部插件控制 · 只读"))
    local old=E:PanelValue(a,"Bags.inventoryScale")
    fire(row.more,"OnClick")
    assert(E:PanelValue(a,"Bags.inventoryScale")==old and p.reset.disabled)
    I:Close()
    DFUI.Inventory.External=external
end
print("PASS externally managed frame is visibly read-only")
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
-- The live error reporter logs instead of throwing. An exception must still
-- roll back the whole save, including geometry and pending plate edits.
do
    local eventName="Player_healthSize_changed"
    local report,handlers=DFUI.ReportError,DFUI.callbacks[eventName]
    local messages,delivered,failRestore={},{}
    function DFUI:ReportError(context,why)
        assert(context==eventName,context)
        table.insert(messages,why)
    end
    DFUI.callbacks[eventName]={
        function(v) if v~=initial or failRestore then error("refuse update") end end,
        function(v) table.insert(delivered,v) end,
    }
    local layout=DFUI_CUR_PROFILE.__layouts
    local migration=DFUI.Tweaks.state
    DFUI.Tweaks.state={pending=true,edits={[size]=true}}
    for i=1,2 do
        failRestore=i==2
        local a,p=open(player)
        change(find(p,size,false))
        change(find(p,hp,false))
        local value=E:PanelValue(a,hp)
        for _,sample in ipairs(E.panelSamples) do
            if sample.id=="PlateSample" then E:Select(sample) end
        end
        change(find(p,"full.nameplates.heightcast",false))
        click(E.saveButton)
        assert(not I.mode and not W.draft and not DFUI_FRAMEPOS[player])
        assert(stored(hp)==initial and stored(size)==beforeScale and DFUI_CUR_PROFILE.__layouts==layout)
        assert(DFUI.Tweaks.state.edits[size] and not DFUI.Tweaks.state.edits[hp])
        assert(delivered[2*i-1]==value and delivered[2*i]==initial)
        assert(table.getn(messages)==(failRestore and 3 or 1))
        local expected=failRestore and "保存失败，配置已还原，界面未完全恢复，请重载。" or "保存失败，已撤销本次调整。"
        assert(string.find(DEFAULT_CHAT_FRAME.last,DFUI.gui.EditPanelText(expected),1,true))
        assert(string.find(DEFAULT_CHAT_FRAME.last,hp,1,true))
    end
    DFUI.ReportError,DFUI.callbacks[eventName]=report,handlers
    DFUI.Tweaks.state=migration
end
print("PASS listener exceptions revert settings, position and plate drafts even with a non-throwing reporter")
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
        local a,p=open("PlateSample")
        checkGeometry(a,p)
        assert(E.platePreview.panel:IsShown() and a.w>0 and a.h>0)
        checkArrow(E.gridLess,0,"grid less")
        checkArrow(E.gridMore,.5,"grid more")
        local tool=E.toolRect
        assert(tool.x>=a.x+a.w or tool.x+tool.w<=a.x or tool.y>=a.y+a.h or tool.y+tool.h<=a.y,"tools cover plate")
        I:Close()
        a,p=open("DFUI_MainBar")
        checkGeometry(a,p)
        click(find(p,"Bars.hotkeyScale",false).label)
        checkGeometry(a,p)
        click(p.down)
        checkGeometry(a,p)
        I:Close()
        a,p=open("DFUI_GryphonContainer")
        checkGeometry(a,p)
        assert(E.decor:IsShown() and -E.decor.y+E.decor:GetHeight()<=-p.controls[1].y)
        I:Close()
        a,p=open("PlayerFrame")
        checkGeometry(a,p)
        local row=find(p,"Auras.playerAuraSpacing",false)
        local old,before=stored(row.keys[1]),drawing(p.scene)
        arg1="LeftButton"
        fire(row.slider,"OnMouseDown")
        row.slider:SetValue(old==0 and 1 or 0)
        assert(drawing(p.scene)~=before and stored(row.keys[1])==old and E.rangePreview==row.slider)
        E:Key("ESCAPE")
        assert(not E.rangePreview and E:PanelValue(a,row.keys[1])==old)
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
    local name=W.routes[key].object.name
    assert(W.current.name==(W.hudParent[name] or name),id.." "..key)
    if W:HUDTarget(key) then
        assert(W.hudLinks:IsShown() and W.hudPages[W.current.name][W:HUDTarget(key)],key)
        assert(not W.rows[key] or not W.rows[key]:IsShown(),key)
    else assert(W.rows[key] and W.rows[key]:IsShown(),key) end
end
print("PASS all settings destinations",table.getn(ids))
do
    W:Open("完整姓名板")
    A:Select("Plate",1)
    local offset=S.entries["full.nameplates.vertical_offset"].field
    local current=P.active.config.verticalOffset
    local before=drawing(A)
    assert(W:Stage(offset,tostring(current+17)))
    assert(P.active.config.verticalOffset==current and W.draft.config.verticalOffset==current+17)
    assert(drawing(A)~=before and string.find(A.caption:GetText(),"Y "..(current+17),1,true))
    assert(W:Stage(offset,tostring(current)) and not W.draft)
    local inactive=S.entries["full.nameplates.notargalpha"].field
    local mark=S.entries["full.nameplates.raidiconoffx"].field
    local timer=S.entries["full.appearance.cd.dynamicsize"].field
    local db=P.active.config
    assert(W:Stage(inactive,"0.45") and A.mode==3 and A.canvas:GetAlpha()==.45)
    assert(W:Stage(inactive,tostring(db.inactiveAlpha)) and not W.draft)
    A:Select("Plate",4)
    assert(W:Stage(mark,tostring(db.raidX+1)) and A.mode==4)
    local found
    for i=1,A.nt do
        if A.textures[i].path==DFUI.PlateSettings.media.."raidicons" then found=true end
    end
    assert(found and W:Stage(mark,tostring(db.raidX)) and not W.draft)
    assert(W:Stage(timer,db.dynamicTimer and "0" or "1"))
    local initial=drawing(A)
    assert(W:Stage(timer,db.dynamicTimer and "1" or "0") and not W.draft)
    assert(initial~=drawing(A))
end
print("PASS plate draft previews use a fixed anchor, non-target, raid marker and enlarged timer")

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
            local sample=E.platePreview
            local key=S.entries[id].field.def.key
            assert(sample.panel:IsShown() and sample.styleOverride[key]==expected[id],id)
            if key=="verticalOffset" then assert(sample.panel.y==expected[id]) end
            if key=="inactiveAlpha" then assert(sample.mode==3 and sample.canvas:GetAlpha()==expected[id]) end
            assert(expected[id]~=original[id] and stored(id)==original[id],id)
            n=n+1
        end
        if p.up:IsShown() then click(p.up) end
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

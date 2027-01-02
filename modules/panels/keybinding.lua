setfenv(1, DFUI:GetEnv())

-- 快捷绑定，与原生按键面板皮肤的开关独立。
if type(DFUI.Interaction)=="table" then
local I=DFUI.Interaction
local B=I.binding
local groups={
    {"ActionButton",DFUI.L("主动作条"),12},{"BonusActionButton",DFUI.L("主动作条"),12},
    {"MultiBarBottomLeftButton",DFUI.L("左下动作条"),12},{"MultiBarBottomRightButton",DFUI.L("右下动作条"),12},
    {"MultiBarRightButton",DFUI.L("右侧动作条"),12},{"MultiBarLeftButton",DFUI.L("右侧动作条 2"),12},
    {"PetActionButton",DFUI.L("宠物动作条"),10},{"ShapeshiftButton",DFUI.L("姿态条"),10}
}
function I:Actions()
    local list={}
    for _,g in ipairs(groups) do
        local command=DFUI.ActionBindingCommands[g[1]]
        for i=1,g[3] do
            local b=_G[g[1]..i]
            if b and command then
                local id
                if g[1]~="PetActionButton" and g[1]~="ShapeshiftButton" then
                    id=ActionButton_GetPagedID and ActionButton_GetPagedID(b)
                end
                table.insert(list,{button=b,slot=id,index=i,prefix=g[1],command=command..i,
                    label=string.format(DFUI.L("%s · 第 %d 格"),g[2],i)})
            end
        end
    end
    return list
end
-- Keep non-action controls out of the spellbook's slot lookup. Use the
-- client's binding registry so that missing extensions never get a glow.
local controls={
    {"MainMenuBarBackpackButton","TOGGLEBACKPACK","backpack"},
    {"CharacterBag0Slot","TOGGLEBAG4","bag"},{"CharacterBag1Slot","TOGGLEBAG3","bag"},
    {"CharacterBag2Slot","TOGGLEBAG2","bag"},{"CharacterBag3Slot","TOGGLEBAG1","bag"},
    {"KeyRingButton","TOGGLEKEYRING","bag"},
    {"CharacterMicroButton","TOGGLECHARACTER0"},{"SpellbookMicroButton","TOGGLESPELLBOOK"},
    {"TalentMicroButton","TOGGLETALENTS"},{"QuestLogMicroButton","TOGGLEQUESTLOG"},
    {"SocialsMicroButton","TOGGLESOCIAL"},{"WorldMapMicroButton","TOGGLEWORLDMAP"},
    {"MainMenuMicroButton","TOGGLEGAMEMENU"},{"HelpMicroButton","DFUI_MICRO_HELP"},
    {"DFUIPvPMicroButton","DFUI_MICRO_PVP",nil,6},{"DFUILFTMicroButton","DFUI_MICRO_LFT",nil,7},
    {"DFUIEBCMicroButton","DFUI_MICRO_RADIO",nil,8},
    {"ActionBarUpButton","NEXTACTIONPAGE"},{"ActionBarDownButton","PREVIOUSACTIONPAGE"},
}
local function bindingTargets()
    local list=I:Actions()
    if not GetNumBindings or not GetBinding then return list end
    local available={}
    for i=1,GetNumBindings() do
        local cmd=GetBinding(i)
        if cmd then available[cmd]=true end
    end
    for _,entry in ipairs(controls) do
        local button,cmd=_G[entry[1]],entry[2]
        if button and available[cmd] and (cmd~="DFUI_MICRO_HELP" or ToggleHelpFrame)
            and (not entry[4] or (DFUI.MicroButtonAvailable and DFUI.MicroButtonAvailable(entry[4]))) then
            local name=_G["BINDING_NAME_"..cmd] or cmd
            table.insert(list,{button=button,command=cmd,label=name,name=name,control=true,art=entry[3]})
        end
    end
    return list
end
function I:ActionName(a)
    if a.prefix=="PetActionButton" and GetPetActionInfo then
        local name,rank,icon,token=GetPetActionInfo(a.index)
        return token and _G[name] or name,icon
    elseif a.prefix=="ShapeshiftButton" and GetShapeshiftFormInfo then
        local icon,name=GetShapeshiftFormInfo(a.index)
        return name,icon
    elseif a.slot and a.slot>0 and HasAction(a.slot) then
        local title=GetActionText(a.slot)
        if not title then
            local scan=DFUI_Libs.libtipscan:GetScanner("DFUIBindingScan")
            scan:SetAction(a.slot)
            title=scan:GetLine(1)
        end
        return title or DFUI.L("已放置动作"),GetActionTexture(a.slot)
    end
end
local function keyText(k)
    if not k or k=="" then return DFUI.L("未设置") end
    return GetBindingText and GetBindingText(k,"KEY_") or k
end
local function pair(cmd)
    local a,b=GetBindingKey(cmd)
    return {a or "",b or ""}
end
local function same(a,b) return a[1]==b[1] and a[2]==b[2] end
function B:Ready()
    if GetBindingKey and GetBindingAction and SetBinding and SaveBindings and GetCurrentBindingSet then return true end
    I:Say(DFUI.L("此客户端不支持快捷绑定，请打开按键设置。"))
end
function B:Track(cmd)
    if not self.before[cmd] then
        local keys=pair(cmd)
        self.before[cmd],self.pending[cmd]=keys,keys
    end
    return self.pending[cmd]
end
-- A slot can be replaced or paged while the binding panel is still open.
local function refreshAction(a)
    if not a or not a.button or a.control then return end
    if a.slot and ActionButton_GetPagedID then a.slot=ActionButton_GetPagedID(a.button) end
    local name,icon=I:ActionName(a)
    name=name or DFUI.L("空按钮")
    local changed=name~=a.name or icon~=a.icon
    a.name,a.icon=name,icon
    return changed
end
function B:Describe(cmd)
    local a=self.byCommand[cmd]
    if a and a.control then return a.label end
    if a then refreshAction(a) return a.label.."  "..a.name end
    return _G["BINDING_NAME_"..cmd] or cmd
end
local critical={MOVEFORWARD=true,MOVEBACKWARD=true,STRAFELEFT=true,STRAFERIGHT=true,
    TURNLEFT=true,TURNRIGHT=true,JUMP=true,TOGGLEGAMEMENU=true,OPENCHAT=true}
-- Keep keys in client order. Any surviving secondary key becomes primary.
local function without(keys,col)
    if col==1 then return {keys[2],""} end
    return {keys[1],""}
end
local function usable(a)
    if not a or not a.button:IsVisible() or a.button:GetAlpha()==0 then return false end
    if a.button.GetEffectiveAlpha and a.button:GetEffectiveAlpha()==0 then return false end
    if a.control and a.button.IsEnabled then
        local enabled=a.button:IsEnabled()
        if not enabled or enabled==0 then return false end
    end
    if (a.prefix=="ActionButton" or a.prefix=="BonusActionButton") and GetBonusBarOffset then
        return (a.prefix=="BonusActionButton")==((GetBonusBarOffset() or 0)>0)
    end
    return true
end
local function blocked()
    return I.editing or I:Busy() or (ChatFrameEditBox and ChatFrameEditBox:IsVisible())
end
local T=DFUI.Typography
function B:Message(text,color)
    if not text or text=="" then
        self.output:Hide()
        self.divider:Show()
        return
    end
    self.divider:Hide()
    local size=T.Fit(text,396,T.face,T.body,"",T.secondary)
    T.Apply(self.output,"body",nil,nil,size)
    self.output:SetTextColor(unpack(color))
    self.output:SetText(DFUI.TruncateToWidth(text,396,self.output))
    self.output:Show()
end
local function targetName(a)
    return a.name==DFUI.L("空按钮") and a.label or a.name
end
-- Update the guide on transitions only. Keep the last change visible while
-- crossing empty space to the Okay button, without keeping a binding target.
function B:Guide(step,text)
    if self.prompt then return end
    if step~=self.step then
        self.step=step
        for i,label in ipairs(self.steps) do
            self.numbers[i]:SetTextColor(unpack(i==step and T.gold or T.hint))
            label:SetTextColor(unpack(i==step and T.selected or T.white))
        end
    end
    self:Message(text,step==3 and T.green or T.pale)
end
function B:GuideState()
    local a=self.current
    if a then
        local key=keyText(self.pending[a.command][1])
        self:Guide(2,targetName(a).."   ·   "..DFUI.L("当前按键").."  "..key)
    elseif self.choices then
        self:Guide(1,DFUI.L("请选择技能所在的按钮"))
    elseif self.lastChange then
        self:Guide(3,self.lastChange)
    else
        self:Guide(1)
    end
end
local function currentScope()
    if B.scope==GetCurrentBindingSet() then return true end
    I:Say(DFUI.L("按键方案已切换，请取消后重新打开。"))
end
local function matches(cmd,keys)
    if not same(pair(cmd),keys) then return false end
    for j=1,2 do
        if keys[j]~="" and GetBindingAction(keys[j])~=cmd then return false end
    end
    return true
end
local function changes()
    local changed={}
    for cmd,keys in pairs(B.pending) do
        if not same(B.before[cmd],keys) then table.insert(changed,cmd) end
    end
    return changed
end
-- Rebuild only the affected commands. Test ownership before clearing anything:
-- a different addon may have rebound a key while our prompt was open.
local function apply(commands,dest)
    local affected={}
    for _,cmd in ipairs(commands) do affected[cmd]=true end
    for _,cmd in ipairs(commands) do
        for j=1,2 do
            local key=dest[cmd][j]
            local owner=key~="" and GetBindingAction(key)
            if owner and owner~="" and not affected[owner] then error("key in use") end
        end
    end
    for _,cmd in ipairs(commands) do
        local keys=pair(cmd)
        for j=1,2 do
            local key=keys[j]
            if key~="" and GetBindingAction(key)==cmd then SetBinding(key) end
        end
    end
    for _,cmd in ipairs(commands) do
        local keys=dest[cmd]
        for j=1,2 do if keys[j]~="" then SetBinding(keys[j],cmd) end end
        if not matches(cmd,keys) then error("binding mismatch: "..cmd) end
    end
end
local function validate(commands)
    if not currentScope() then return end
    for _,cmd in ipairs(commands) do
        if not matches(cmd,B.pending[cmd]) then
            I:Say(DFUI.L("按键已被其他设置修改，请取消后重试。"))
            return
        end
    end
    return true
end
local function cancelChanges()
    -- A foreign edit to one command must not keep unrelated quick binds
    -- active after Cancel. Exclude its dependent swaps as well.
    local changed=changes()
    if not changed[1] then return end
    local safe={}
    for _,cmd in ipairs(changed) do safe[cmd]=matches(cmd,B.pending[cmd]) end
    local removed
    repeat
        removed=false
        for _,cmd in ipairs(changed) do
            if safe[cmd] then
                for j=1,2 do
                    local key=B.before[cmd][j]
                    local owner=key~="" and GetBindingAction(key)
                    if owner and owner~="" and not safe[owner] then
                        safe[cmd]=false
                        removed=true
                        break
                    end
                end
            end
        end
    until not removed
    local restore={}
    for _,cmd in ipairs(changed) do if safe[cmd] then table.insert(restore,cmd) end end
    if not pcall(apply,restore,B.before) or table.getn(restore)~=table.getn(changed) then
        I:Say(DFUI.L("无法完整还原，请在按键设置中检查。"))
    end
end
local function refreshLabel(a)
    if a and not a.control then DFUI.SetActionHotkeyText(a.button,GetBindingKey(a.command)) end
end
function B:Rebind(a,key,old,col)
    local cmd=a.command
    local commands={cmd}
    if old and old~=cmd then table.insert(commands,old) end
    if not validate(commands) then return end
    if key~="" and (GetBindingAction(key) or "")~=(old or "") then
        I:Say(DFUI.L("按键已被其他操作占用，请取消后重试。")) return
    end
    local keys=self.pending[cmd]
    local previous=keyText(keys[1])
    local nextKeys={}
    if old and old~=cmd then nextKeys[old]=without(self.pending[old],col) end
    if key=="" then nextKeys[cmd]=without(keys,1)
    else nextKeys[cmd]={key,old==cmd and "" or keys[2]} end
    -- Like KeybindListener, change the live map immediately. Save only on
    -- Okay or a confirmed settings operation, never on an individual key.
    local ok=pcall(apply,commands,nextKeys)
    if ok then
        for _,name in ipairs(commands) do self.pending[name]=nextKeys[name] end
    elseif pcall(apply,commands,self.pending) then
        I:Say(DFUI.L("保存失败，已还原按键。"))
    else
        I:Say(DFUI.L("无法完整还原，请在按键设置中检查。"))
    end
    for _,name in ipairs(commands) do refreshLabel(self.byCommand[name]) end
    if not ok then return end
    local status=targetName(a).."    "..previous.." → "..keyText(self.pending[cmd][1])
    if old and old~=cmd then status=keyText(key).."   "..self:Describe(old).." → "..targetName(a) end
    self.lastChange=nil
    if changes()[1] then self.lastChange=DFUI.L("更改待保存").."   ·   "..status end
    if self.lastChange then self:Guide(3,self.lastChange) else self:GuideState() end
    if self.hover==a then self:Tooltip(a) end
end
function B:Capture(key)
    local a=self.current
    if not a or self.prompt or blocked() or not usable(a) or not currentScope() then return end
    refreshAction(a)
    local cmd=a.command
    local primary=self.pending[cmd][1]
    if primary==key then self:GuideState() return end
    local old=key~="" and GetBindingAction(key)
    if old=="" then old=nil end
    local col
    if old then
        local prev=self:Track(old)
        col=prev[1]==key and 1 or prev[2]==key and 2
        if not col then I:Say(DFUI.L("无法核实原按键，请使用按键设置。")) return end
    end
    -- Also protect the menu key when its own micro button is the target.
    if critical[old] or (critical[cmd] and primary~="") then
        local from=old and self:Describe(old) or keyText(key)
        local to=self:Describe(cmd)
        local detail=from.." → "..to
        if critical[cmd] and primary~="" then
            detail=to.."   "..keyText(primary).." → "..keyText(key)
            if old and old~=cmd then detail=detail.." ("..from..")" end
        end
        self:Ask(string.format(DFUI.L("要更改「%s」的用途吗？"),keyText(critical[old] and key or primary)),
            detail,DFUI.L("这是常用操作，建议换一个键。"),function()
                if not usable(a) or (old and from~=B:Describe(old)) or to~=B:Describe(cmd) then
                    I:Say(DFUI.L("动作条上的技能已变化，请重新确认按键。"))
                    return
                end
                B:Rebind(a,key,old,col)
            end)
        return
    end
    self:Rebind(a,key,old,col)
end
local function bindingCall(fn,which)
    local ok,result=pcall(fn,which)
    return ok and result~=false and result~=0
end
function B:Commit()
    if self.prompt or blocked() then return end
    local changed=changes()
    if not validate(changed) then return end
    if changed[1] and not bindingCall(SaveBindings,self.scope) then
        I:Say(DFUI.L("按键保存失败，请重试或取消。"))
        return
    end
    I:Close(true)
end
local function prefix()
    return (IsAltKeyDown() and "ALT-" or "")..(IsControlKeyDown() and "CTRL-" or "")..(IsShiftKeyDown() and "SHIFT-" or "")
end
local ignored={SHIFT=true,ALT=true,CTRL=true,LSHIFT=true,RSHIFT=true,LALT=true,RALT=true,LCTRL=true,RCTRL=true,
    META=true,LMETA=true,RMETA=true,UNKNOWN=true,BUTTON1=true,BUTTON2=true,LeftButton=true,RightButton=true}
local mouse={MiddleButton="BUTTON3"}
for i=3,31 do mouse["Button"..i]="BUTTON"..i end
function B:Key(key)
    if self.prompt then
        if key=="ESCAPE" then self:Confirm(false) end
        return
    end
    if not key or ignored[key] or blocked() then return end
    -- Do not depend on a previous OnEnter. The frame may have appeared
    -- beneath a stationary cursor, or the mouse may have just crossed slots.
    self:SyncHover(true)
    local chord=prefix()..(mouse[key] or key)
    local owner=GetBindingAction(chord)
    if key=="ESCAPE" then
        if self.hover then self:Capture("") else I:Close() end
    elseif not self.current and owner=="TOGGLEGAMEMENU" then
        I:Close()
    elseif owner=="SCREENSHOT" then
        if RunBinding then RunBinding("SCREENSHOT") elseif TakeScreenshot then TakeScreenshot() end
    elseif self.current then
        self:Capture(chord)
    else
        self:Guide(1,DFUI.L("请先指向一个可绑定的按钮，等它亮起。"))
    end
end

local tex=DFUI:GetInfoOrCons("tex")
local function line(p,y,h,w,x)
    local label=p:CreateFontString(nil,"ARTWORK")
    DFUI.Typography.Apply(label,"body")
    label:SetTextColor(1,1,1)
    label:SetWidth(w or 400) label:SetHeight(h)
    label:SetPoint("CENTER",p,"TOP",x or 0,-y)
    label:SetJustifyH("CENTER") label:SetJustifyV("MIDDLE")
    return label
end
local footerY,buttonGap,statusY=-81,12,-112
local function action(p,w,text,fn)
    local b=DFUI.CreateActionButton(p,w,text,fn,24,nil,tex.."panels\\df\\action_buttons_original.tga")
    b:SetLabel(text,T.body)
    return b
end
-- Center both the three-button toolbar and the confirmation pair. Keep
-- the same baseline and leave room for the metal frame inside the panel.
local function layoutDialog(confirm)
    local middle=confirm and 0 or B.defaults:GetWidth()+buttonGap
    local offset=(B.save:GetWidth()+middle+buttonGap)/2
    B.save:ClearAllPoints()
    B.cancel:ClearAllPoints()
    B.save:SetPoint("CENTER",B.panel,"CENTER",-offset,footerY)
    B.cancel:SetPoint("CENTER",B.panel,"CENTER",offset,footerY)
    B.output:ClearAllPoints()
    B.output:SetPoint("CENTER",B.panel,"TOP",0,confirm and -154 or statusY)
end
local function instructions()
    B.instruction:Hide() B.cancelHint:Hide()
    B.guide:Show()
    B.character:Show() B.defaults:Show()
    layoutDialog(false)
    B:GuideState()
end
-- Keep confirmations in this dialog. No second window can capture keys
-- while the player is deciding whether to replace an important binding.
function B:Ask(title,detail,note,accept)
    self:Select(nil)
    self.prompt=accept
    self.guide:Hide()
    layoutDialog(true)
    self.instruction:Show() self.cancelHint:Show()
    self.instruction:SetText(title)
    self.cancelHint:SetText(detail)
    self:Message(note,T.gold)
    self.character:Hide() self.defaults:Hide()
end
function B:Confirm(yes)
    local accept=self.prompt
    if not accept then return end
    self.prompt=nil
    instructions()
    if yes and not blocked() then accept() end
end
-- Reset and scope switches are immediate in 10.1. Establish a new Cancel
-- baseline after each operation, including any successful account save.
local function trackSet()
    B.scope=GetCurrentBindingSet()
    B.character:SetChecked(B.scope==2)
    B.before,B.pending,B.lastChange={},{},nil
    for _,a in ipairs(B.actions) do
        B:Track(a.command)
        refreshLabel(a)
    end
    B:GuideState()
end
local function loadAndSave(source,target)
    if not validate(changes()) then return end
    local previous=B.scope
    -- Never save a character map into the account slot. Switching the other
    -- way first saves the account map so a new character set can inherit it.
    if source==2 and not bindingCall(SaveBindings,1) then
        I:Say(DFUI.L("按键保存失败，请重试或取消。"))
        return
    end
    local loaded=bindingCall(LoadBindings,source)
    if loaded and bindingCall(SaveBindings,target) and GetCurrentBindingSet()==target then
        trackSet()
        return
    end
    if bindingCall(LoadBindings,previous) and GetCurrentBindingSet()==previous then
        trackSet()
        I:Say(DFUI.L("保存失败，已还原按键。"))
    else
        I:Say(DFUI.L("无法完整还原，请在按键设置中检查。"))
        I:Close(true)
    end
end
function B:ChangeScope()
    local target=self.character:GetChecked() and 2 or 1
    self.character:SetChecked(self.scope==2)
    if self.prompt or blocked() or not LoadBindings or target==self.scope or not currentScope() then return end
    if GameTooltip:IsOwned(self.character) then GameTooltip:Hide() end
    if target==1 then
        self:Ask(DFUI.L("改用账号通用快捷键？"),DFUI.L("这会移除当前角色的专用快捷键。"),"",function() loadAndSave(1,1) end)
    elseif changes()[1] then
        self:Ask(DFUI.L("启用角色专用快捷键？"),DFUI.L("将先保存当前账号按键，再切换到角色专用按键。"),"",function() loadAndSave(2,2) end)
    else
        loadAndSave(2,2)
    end
end
function B:ResetDefaults()
    if self.prompt or blocked() or not LoadBindings then return end
    self:Ask(DFUI.L("恢复所有默认按键？"),DFUI.L("确定后立即保存默认按键，取消快捷绑定也无法撤销。"),"",function()
        loadAndSave(0,B.scope)
    end)
end

function B:Build()
    -- QuickKeybindFrameTemplate, DialogBorderTemplate and DialogHeaderTemplate
    -- from 10.1. Anchor relative to the screen, independent of the settings scale.
    local v=self.view
    local p=CreateFrame("Frame",nil,v)
    self.panel=p
    p:SetWidth(450) p:SetHeight(250)
    p:SetFrameStrata("DIALOG") p:SetFrameLevel(150)
    p:EnableMouse(true) p:SetMovable(true) p:SetClampedToScreen(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart",function() p:StartMoving() end)
    p:SetScript("OnDragStop",function() p:StopMovingOrSizing() end)
    -- The original tile is only 60% opaque. Zone text must not read
    -- through the instructions or the binding conflict prompt.
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",insets={left=12,right=12,top=12,bottom=12}})
    p:SetBackdropColor(.055,.043,.035,1)
    DFUI.ApplyDiamondMetalBorder(p,{cornerSize=64,overhang=0,levelOffset=0})
    local h=DFUI.CreateDiamondMetalHeader(p,{height=39,capWidth=32,text=DFUI.L("快捷绑定模式")})
    self.header=h
    h:ClearAllPoints() h:SetPoint("TOP",p,"TOP",0,11)
    T.Apply(h.text,"groupTitle")
    h:SetWidth(2*math.ceil(h.text:GetStringWidth()/2)+64)
    h:EnableMouse(true)
    h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart",p:GetScript("OnDragStart"))
    h:SetScript("OnDragStop",p:GetScript("OnDragStop"))
    h:SetScript("OnEnter",function()
        GameTooltip:SetOwner(h,"ANCHOR_RIGHT")
        GameTooltip:AddLine(DFUI.L("拖动标题栏可移动窗口。"),unpack(T.soft))
        GameTooltip:Show()
    end)
    h:SetScript("OnLeave",function() if GameTooltip:IsOwned(h) then GameTooltip:Hide() end end)
    -- A separate right-aligned number column keeps proportional digits from
    -- shifting the start of each line. Center the whole block in each locale.
    local guide=CreateFrame("Frame",nil,p)
    guide:SetAllPoints(p)
    self.guide,self.steps,self.numbers=guide,{},{}
    local labels={DFUI.L("指向技能、背包、微型菜单或翻页按钮。"),
        DFUI.L("保持指向，按下快捷键（如 Shift+F）。"),
        DFUI.L("可连续改键，最后点「确定」保存。")}
    local numberWidth,gap=16,8
    local room=400-numberWidth-gap
    local width,size=0,T.body
    for _,text in ipairs(labels) do
        size=T.Fit(text,room-4,T.face,size,"",T.secondary)
    end
    for i,text in ipairs(labels) do
        width=math.max(width,DFUI.MeasureWidth(text,T.face,size,""))
    end
    width=math.min(room,2*math.ceil(width/2)+4)
    for i,text in ipairs(labels) do
        local y=22+22*i
        local number=line(guide,y,20,numberWidth,-(width+gap)/2)
        T.Apply(number,"body",nil,nil,size)
        number:SetJustifyH("RIGHT")
        number:SetText(i..".")
        self.numbers[i]=number
        local label=line(guide,y,20,width,(numberWidth+gap)/2)
        T.Apply(label,"body",nil,nil,size)
        label:SetJustifyH("LEFT")
        label:SetText(text)
        self.steps[i]=label
    end
    -- The divider gives way to the current key or the last change without
    -- moving the steps, Esc instructions or controls.
    local divider=guide:CreateTexture(nil,"ARTWORK")
    divider:SetTexture(tex.."panels\\df\\professions\\divider.tga")
    divider:SetTexCoord(0,272/512,0,12/16)
    divider:SetWidth(300) divider:SetHeight(8)
    divider:SetPoint("CENTER",guide,"TOP",0,statusY)
    divider:SetAlpha(.65)
    self.divider=divider
    self.output=line(p,-statusY,20)
    self.escape=line(guide,138,32)
    T.Apply(self.escape,"note")
    self.escape:SetTextColor(unpack(T.soft))
    self.escape:SetText(DFUI.L("指向图标按 Esc 清除主键，移开后按 Esc 取消更改。"))
    self.instruction=line(p,74,34)
    T.Apply(self.instruction,"groupTitle")
    self.cancelHint=line(p,116,48)
    local c=CreateFrame("CheckButton",nil,p)
    local check=tex.."panels\\df\\professions\\recipe\\checkbox-"
    c:SetNormalTexture(check.."up.tga")
    c:SetPushedTexture(check.."down.tga")
    c:SetHighlightTexture(check.."highlight.tga","ADD")
    c:SetCheckedTexture(check.."check.tga")
    c:SetDisabledCheckedTexture(check.."check-disabled.tga")
    self.character=c
    c:SetWidth(32) c:SetHeight(32)
    c.label=c:CreateFontString(nil,"ARTWORK")
    c.label:SetPoint("LEFT",c,"RIGHT",1,0)
    DFUI.Typography.Apply(c.label,"note")
    c.label:SetText(DFUI.L("角色专用快捷键"))
    c.label:SetTextColor(1,1,1)
    -- Center the whole click target, including the gap and caption.
    local extension=math.ceil(c.label:GetStringWidth())+1
    c:SetPoint("CENTER",p,"CENTER",-math.floor(extension/2+.5),-48)
    c:SetHitRectInsets(0,-extension,0,0)
    c:SetScript("OnClick",function() B:ChangeScope() end)
    if not LoadBindings then c:Disable() end
    c:SetScript("OnEnter",function()
        GameTooltip:SetOwner(c,"ANCHOR_RIGHT")
        GameTooltip:AddLine(DFUI.L("角色专用快捷键"),1,.82,0)
        GameTooltip:AddLine(DFUI.L("勾选后只修改本角色的按键。取消勾选则使用账号共用按键。"),1,1,1,1)
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave",function() if GameTooltip:IsOwned(c) then GameTooltip:Hide() end end)
    self.save=action(p,108,OKAY or DFUI.L("确认"),function()
        if B.prompt then B:Confirm(true) else B:Commit() end
    end)
    self.defaults=action(p,136,RESET_TO_DEFAULT or DFUI.L("恢复默认"),function() B:ResetDefaults() end)
    self.defaults:SetPoint("CENTER",p,"CENTER",0,footerY)
    self.defaults:SetEnabledDF(type(LoadBindings)=="function")
    self.cancel=action(p,108,CANCEL or DFUI.L("取消"),function()
        if B.prompt then B:Confirm(false) else I:Close() end
    end)
    self.boxes={}
    v:SetScript("OnUpdate",function()
        if B.actions and not B.prompt then B:SyncHover() end
    end)
end

function B:Tooltip(a)
    local side=a.prefix=="MultiBarRightButton" or a.prefix=="MultiBarLeftButton"
    if a.control then
        local x=a.button:GetCenter()
        if x then side=x>DFUI:GetScreenSizeFor(a.button)/2 end
    end
    GameTooltip:SetOwner(a.box,side and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    if not a.control then GameTooltip:AddLine(a.name,1,.82,0) end
    GameTooltip:AddLine(_G["BINDING_NAME_"..a.command] or a.label,1,1,1)
    local key=self.pending[a.command][1]
    if key~="" then
        GameTooltip:AddLine(keyText(key),1,.82,0)
        GameTooltip:AddLine(DFUI.L("按 Esc 清除主按键。"),1,1,1)
    else
        GameTooltip:AddLine(DFUI.L("未设置"),1,.25,.25)
        GameTooltip:AddLine(DFUI.L("按下要绑定的键。"),1,1,1)
    end
    GameTooltip:Show()
end
local function highlight(a,on)
    a.box.glow:SetAlpha(on and 1 or .5)
end
function B:Select(a)
    if a==self.hover then return end
    if self.hover then
        highlight(self.hover,false)
        GameTooltip:Hide()
    end
    self.hover,self.current=a,a
    if a then
        if self.choices then
            for _,other in ipairs(self.choices) do highlight(other,false) end
            self.choices=nil
        end
        refreshAction(a)
        highlight(a,true)
        self:Tooltip(a)
    end
    self:GuideState()
end
function B:SyncHover(pressed)
    if not self.actions or self.prompt then return end
    local focus=GetMouseFocus()
    local a=self.hit[focus]
    if not a and focus and focus.GetParent then a=self.hit[focus:GetParent()] end
    -- Some legacy clients report the full-screen interaction frame instead
    -- of its child. Do not reach through unrelated UI (including our dialog).
    if not a and (focus==I.root or focus==self.view or focus==UIParent) and MouseIsOver then
        local x,y=GetCursorPosition()
        if not pressed and x==self.lastX and y==self.lastY and not self.hover then return end
        self.lastX,self.lastY=x,y
        for _,item in ipairs(self.actions) do
            if usable(item) and MouseIsOver(item.button) then
                if a then a=nil break end
                a=item
            end
        end
    else
        self.lastX,self.lastY=nil,nil
    end
    if a and not usable(a) then a=nil end
    self:Select(a)
end

-- UI-HUD-ActionBar-IconFrame-Mouseover, atlas member 15812 (2x).
local glowPath=tex.."motion\\15812-0-0.tga"
-- MainMenuBarBagButtons.xml overrides the base template for these two
-- circular frames. FileDataID 4700728, atlas 2123, members 17067/17068.
local bagGlow={
    bag={193.5/256,248.5/256,1.5/128,56.5/128},
    backpack={1.5/256,96.5/256,1.5/128,96.5/128},
}
function B:Overlay(a)
    local b=self.boxes[a.button]
    if not b then
        b=CreateFrame("Frame",nil,self.view)
        self.boxes[a.button]=b
        b:SetFrameStrata("DIALOG") b:SetFrameLevel(80)
        b:SetAllPoints(a.button)
        b:EnableMouse(true) b:EnableMouseWheel(true)
        local glow=b:CreateTexture(nil,"OVERLAY")
        if bagGlow[a.art] then
            glow:SetTexture(tex.."motion\\quickkeybindui2x.blp")
            glow:SetTexCoord(unpack(bagGlow[a.art]))
        else
            glow:SetTexture(glowPath)
            glow:SetTexCoord(.5/128,91.5/128,.5/128,89.5/128)
        end
        glow:SetAllPoints(b) glow:SetBlendMode("ADD")
        b.glow=glow
        b:SetScript("OnEnter",function()
            if B.actions and not B.prompt and usable(b.action) then B:Select(b.action) end
        end)
        b:SetScript("OnLeave",function()
            if B.hover==b.action then B:Select(nil) end
        end)
        b:SetScript("OnMouseDown",function()
            if mouse[arg1] then B:Key(mouse[arg1]) end
        end)
        b:SetScript("OnMouseWheel",function()
            B:Key(arg1>0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
        end)
    end
    a.box=b b.action=a
    self.hit[b],self.hit[a.button]=a,a
    -- QuickKeybindButtonTemplate starts at .4, then uses .5 after OnLeave.
    b.glow:SetAlpha(.4) b:Show()
end

function B:Start(button,choices)
    self.actions,self.hit,self.byCommand={},{},{}
    self.before,self.pending={},{}
    self.grids={}
    self.scope=GetCurrentBindingSet()
    self.character:SetChecked(self.scope==2)
    self.panel:ClearAllPoints()
    self.panel:SetPoint("CENTER",self.view,"CENTER",0,150)
    local target
    if DFUI.SetBagBindingMode then DFUI.SetBagBindingMode(true) end
    for _,a in ipairs(bindingTargets()) do
        local b=a.button
        -- Native showgrid is reference counted. Reveal empty slots as well,
        -- without forcing a hidden bar, pet or stance to become visible.
        if a.slot and b.showgrid and ActionButton_ShowGrid and ActionButton_HideGrid
            and not b:IsShown() and b:GetParent():IsVisible() then
            ActionButton_ShowGrid(b)
            table.insert(self.grids,b)
        end
        if usable(a) and not self.byCommand[a.command] then
            self.byCommand[a.command]=a
            self:Track(a.command)
            self:Overlay(a)
            table.insert(self.actions,a)
            if b==button then target=a end
        end
    end
    if not self.actions[1] or (button and not target) then
        I:Close() I:Say(DFUI.L("请先显示可绑定的按钮，再设置快捷键。")) return
    end
    -- Spellbook shortcuts may nominate a single slot. Entering any HUD
    -- button hands control back to hover until the dialog closes.
    if target then
        self.current=target
        refreshAction(target)
    elseif choices then
        self.choices={}
        for _,item in ipairs(choices) do
            local a=self.hit[item.button]
            if a then table.insert(self.choices,a) highlight(a,true) end
        end
    end
    instructions()
end
function B:Finish(saved)
    if self.hover or GameTooltip:IsOwned(self.character) or GameTooltip:IsOwned(self.header) then GameTooltip:Hide() end
    for _,b in pairs(self.boxes) do b:Hide() b.action=nil end
    for _,button in ipairs(self.grids or {}) do ActionButton_HideGrid(button) end
    if DFUI.SetBagBindingMode then DFUI.SetBagBindingMode(false) end
    if not saved and self.pending and GetCurrentBindingSet()==self.scope then
        -- Preserve unrelated, unsaved bindings from other addons instead of
        -- reloading the entire account file on Cancel or combat interruption.
        cancelChanges()
    end
    for _,a in ipairs(self.actions or {}) do refreshLabel(a) end
    self.actions,self.current,self.hover,self.choices,self.prompt=nil,nil,nil,nil,nil
    self.pending,self.before,self.byCommand,self.hit,self.grids=nil,nil,nil,nil,nil
    self.lastX,self.lastY=nil,nil
    self.lastChange,self.step=nil,nil
end
end

DFUI:NewDefaults("KeyBinding", {
    enabled = {true},
})

DFUI:NewMod("KeyBinding", 5, function()
    local skinned = false

    local HideBlizzardTextures=DFUI.tools.HideBlizzardTextures

    local function SkinKeyBindingFrame()
        if skinned or not KeyBindingFrame then return end
        skinned = true

        HideBlizzardTextures(KeyBindingFrame)

        if KeyBindingFrameCloseButton then KeyBindingFrameCloseButton:Hide() end

        local customBg = DFUI.CreatePaperDollFrame("DFUI_KeyBindingBg", KeyBindingFrame, 384, 512, 2, -1)
        customBg:SetPoint("TOPLEFT", KeyBindingFrame, "TOPLEFT", 0, -8)
        customBg:SetPoint("BOTTOMRIGHT", KeyBindingFrame, "BOTTOMRIGHT", -32, 10)
        customBg.Bg:SetDrawLayer("BACKGROUND", -5)

        -- 与原生「取消」一致，关闭前先撤销未保存的按键改动。
        local closeButton = DFUI.CreateRedButton(customBg, "close", function()
            if KeyBindingFrameCancelButton then KeyBindingFrameCancelButton:Click()
            else HideUIPanel(KeyBindingFrame) end
        end)
        closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
        closeButton:SetWidth(20)
        closeButton:SetHeight(20)
        closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

        DFUI.StylePanelTitle(customBg, KeyBindingFrameHeaderText)

        -- 重定位角色专用按键设置 checkbox，紧跟标题右侧
        if KeyBindingFrameCharacterButton and KeyBindingFrameHeaderText then
            KeyBindingFrameCharacterButton:ClearAllPoints()
            KeyBindingFrameCharacterButton:SetPoint("LEFT", KeyBindingFrameHeaderText, "RIGHT", 15, 0)
        end

        DFUI.SkinActionButtons(
            KeyBindingFrameDefaultButton, KeyBindingFrameUnbindButton,
            KeyBindingFrameOkayButton, KeyBindingFrameCancelButton
        )
        for i = 1, KEY_BINDINGS_DISPLAYED or 0 do
            local prefix = "KeyBindingFrameBinding"..i
            DFUI.SkinActionButtons(getglobal(prefix.."Key1Button"), getglobal(prefix.."Key2Button"))
        end
        CenterFrame(KeyBindingFrame)
        -- Do not implicitly accept or discard an edit in Blizzard's own window.
        local function fingerprint()
            if not GetNumBindings or not GetCurrentBindingSet then return end
            local values={tostring(GetCurrentBindingSet())}
            for i=1,GetNumBindings() do
                local cmd=GetBinding(i)
                if cmd then
                    local a,b=GetBindingKey(cmd)
                    table.insert(values,cmd.."="..(a or "").."/"..(b or ""))
                end
            end
            return table.concat(values,"|")
        end
        local original=fingerprint()
        local quick=DFUI.tools.CreateButton(KeyBindingFrame,DFUI.L("快捷绑定"),112,28)
        quick:SetPoint("TOPLEFT",customBg,"TOPRIGHT",5,-8)
        quick:SetScript("OnClick",function()
            if not original or original~=fingerprint() then
                DFUI.Interaction:Say(DFUI.L("请先在按键设置中保存或取消当前更改。"))
                return
            end
            HideUIPanel(KeyBindingFrame)
            DFUI.Interaction:Open("binding")
        end)
        HookScript(KeyBindingFrame, "OnShow", function()
            original=fingerprint()
            customBg:Show()
        end)
    end

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("ADDON_LOADED")
    frame:SetScript("OnEvent", function()
        if arg1 == "Blizzard_BindingUI" then
            SkinKeyBindingFrame()
        end
    end)

    if KeyBindingFrame then
        SkinKeyBindingFrame()
    end

    local callbacks = {}
    DFUI:NewCallbacks("KeyBinding", callbacks)
end)

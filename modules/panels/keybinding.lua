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
                table.insert(list,{button=b,slot=id,index=i,prefix=g[1],command=command..i,label=g[2].." · 第 "..i.." 格"})
            end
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
        local ks=pair(cmd)
        self.before[cmd]=ks
        self.pending[cmd]={ks[1],ks[2]}
        for j=1,2 do if ks[j]~="" then self.owner[ks[j]]=cmd end end
    end
    return self.pending[cmd]
end
function B:Owner(key)
    if self.owner[key]~=nil then return self.owner[key] end
    local cmd=GetBindingAction(key)
    if cmd and cmd~="" then self:Track(cmd) return cmd end
end
function B:Assign(cmd,col,key)
    local ks=self:Track(cmd)
    if ks[col]~="" then self.owner[ks[col]]=false end
    ks[col]=key
    if key~="" then self.owner[key]=cmd end
end
-- A slot can be replaced or paged while the binding panel is still open.
local function refreshAction(a)
    if not a or not a.button then return end
    if a.slot and ActionButton_GetPagedID then a.slot=ActionButton_GetPagedID(a.button) end
    local name,icon=I:ActionName(a)
    name=name or DFUI.L("空按钮")
    local changed=name~=a.name or icon~=a.icon
    a.name,a.icon=name,icon
    return changed
end
function B:Describe(cmd)
    local a=self.byCommand[cmd]
    if a then refreshAction(a) return a.label.."  "..a.name end
    return _G["BINDING_NAME_"..cmd] or cmd
end
local critical={MOVEFORWARD=true,MOVEBACKWARD=true,STRAFELEFT=true,STRAFERIGHT=true,
    TURNLEFT=true,TURNRIGHT=true,JUMP=true,TOGGLEGAMEMENU=true,OPENCHAT=true}
function B:Capture(key)
    if not self.current or self.conflict or I.editing or I:Busy() or (ChatFrameEditBox and ChatFrameEditBox:IsVisible()) then return end
    if self.preview and self.preview~=self.current then return end
    if self.current.button and not self.current.button:IsVisible() then
        self.info:SetText(DFUI.L("按钮已隐藏，请重新选择。"))
        return
    end
    if refreshAction(self.current) then self:Refresh() end
    local cmd=self.current.command
    local original=self.pending[cmd][self.col]
    if original==key then return end
    local old=key~="" and self:Owner(key)
    if old then
        local prev=self.pending[old]
        local col=prev[1]==key and 1 or prev[2]==key and 2
        if not col then I:Say(DFUI.L("无法核实原按键，请使用按键设置。")) return end
        local from,to=self:Describe(old),self:Describe(cmd)
        self.conflict={old=old,index=col,cmd=cmd,col=self.col,key=key,from=from,to=to}
        self.warning:SetText(string.format(DFUI.L("要更改「%s」的用途吗？"),keyText(key)))
        self.detail:SetText(DFUI.L("当前    ")..from.."\n\n"..DFUI.L("改为").."    "..to..
            (original~="" and "\n\n"..string.format(DFUI.L("原快捷键「%s」也会被移除。"),keyText(original)) or ""))
        self.caution:SetText(critical[old] and DFUI.L("这是常用操作，建议换一个键。") or DFUI.L("点击保存后生效。"))
        DFUI.tools.CloseHelp(self.help)
        self.modal:Show()
        return
    end
    self:Assign(cmd,self.col,key)
    self:Refresh()
end
function B:Confirm(yes)
    local c=self.conflict
    if not c then return end
    self.conflict=nil self.modal:Hide()
    if yes then
        if c.from~=self:Describe(c.old) or c.to~=self:Describe(c.cmd) then
            self:Refresh()
            I:Say(DFUI.L("动作条上的技能已变化，请重新确认按键。"))
            return
        end
        self:Assign(c.old,c.index,"")
        self:Assign(c.cmd,c.col,c.key)
        self:Refresh()
    end
end
-- Rebuild only changed commands, clearing their old keys first to allow swaps.
-- Vanilla stores a single remaining binding in the first slot.
local function apply(commands,source,dest)
    for _,cmd in ipairs(commands) do
        for j=1,2 do
            local key=source[cmd][j]
            if key~="" and GetBindingAction(key)==cmd then SetBinding(key) end
        end
    end
    for _,cmd in ipairs(commands) do
        local keys=dest[cmd]
        for j=1,2 do if keys[j]~="" then SetBinding(keys[j],cmd) end end
        local expected=keys[1]=="" and {keys[2],""} or keys
        if not same(pair(cmd),expected) then error("binding mismatch: "..cmd) end
    end
end
function B:Commit()
    if self.conflict or not self.current or I:Busy() then return end
    if self.scope~=GetCurrentBindingSet() then I:Say(DFUI.L("按键方案已切换，请取消后重新打开。")) return end
    local changed={}
    for cmd,ks in pairs(self.pending) do
        if not same(self.before[cmd],ks) then
            if not same(pair(cmd),self.before[cmd]) then I:Say(DFUI.L("按键已被其他设置修改，请取消后重试。")) return end
            for j=1,2 do
                local owner=ks[j]~="" and GetBindingAction(ks[j])
                if owner and owner~="" and (not self.before[owner] or same(self.before[owner],self.pending[owner])) then
                    I:Say(DFUI.L("按键已被其他操作占用，请取消后重试。")) return
                end
            end
            table.insert(changed,cmd)
        end
    end
    if changed[1] then
        local ok=pcall(function()
            apply(changed,self.before,self.pending)
            if SaveBindings(self.scope)==false then error("save failed") end
        end)
        if not ok then
            if pcall(apply,changed,self.pending,self.before) then I:Say(DFUI.L("保存失败，已还原按键。"))
            else I:Say(DFUI.L("无法完整还原，请在按键设置中检查。")) end
            return
        end
    end
    I:Close(true)
end
local function prefix()
    return (IsAltKeyDown() and "ALT-" or "")..(IsControlKeyDown() and "CTRL-" or "")..(IsShiftKeyDown() and "SHIFT-" or "")
end
local modifier={SHIFT=true,ALT=true,CTRL=true,LSHIFT=true,RSHIFT=true,LALT=true,RALT=true,LCTRL=true,RCTRL=true}
function B:Key(key)
    if key=="ESCAPE" then
        if self.conflict then self:Confirm(false)
        elseif DFUI.tools.CloseHelp(self.help) then return
        elseif self.hover and self.hover==self.current then
            self.col=1
            self:Capture("")
            self:Refresh()
        else I:Close() end
    elseif key and not modifier[key] and key~="UNKNOWN" and key~="ENTER" and not self.conflict then
        if not self.hoverOnly or self.hover==self.current then self:Capture(prefix()..key) end
    end
end
function B:Build()
    local v=self.view
    local p=I:Panel(v,DFUI.L("快捷绑定"),412,258,"TOP",-166,-55)
    self.title=I:Text(p,"",66,41,330,"groupTitle")
    self.label=I:Text(p,"",66,65,331,"note")
    self.icon=p:CreateTexture(nil,"ARTWORK")
    self.icon:SetPoint("TOPLEFT",p,"TOPLEFT",16,-38)
    self.icon:SetWidth(42) self.icon:SetHeight(42)
    self.columns={}
    for j=1,2 do
        local b=I:Button(p,"",16+(j-1)*193,94,186,function()
            I:Blur() B.hoverOnly=nil B.col=this.column B:Refresh()
        end)
        b.column=j self.columns[j]=b
        DFUI.tools.ButtonRole(b,"value")
        DFUI.env.HookScript(b,"OnEnter",function()
            DFUI.tools.ShowPanelTip(b,"ANCHOR_RIGHT",b.column==1 and DFUI.L("第一键") or DFUI.L("第二键"),
                DFUI.L("选中此列后按键。只保留一个按键时，保存后移到第一键。"))
        end)
        DFUI.env.HookScript(b,"OnLeave",DFUI.tools.LeavePanelTip)
        DFUI.env.HookScript(b,"OnHide",DFUI.tools.LeavePanelTip)
    end
    self.info=I:Text(p,"",17,130,348,"body")
    self.help=DFUI.tools.HelpButton(p)
    self.help:SetPoint("TOPRIGHT",p,"TOPRIGHT",-14,-126)
    self.scopeText=I:Text(p,"",17,182,380,"note")
    self.clear=I:Button(p,DFUI.L("清除按键"),15,212,96,function() I:Blur() B:Capture("") end)
    self.full=I:Button(p,DFUI.L("按键设置"),116,212,92,function()
        if B.changes>0 then B.info:SetText(DFUI.L("切换方案或恢复默认前，请先保存或取消改动。")) return end
        if I:Busy() then return end
        KeyBindingFrame_LoadUI()
        if KeyBindingFrame then I:Close() ShowUIPanel(KeyBindingFrame) end
    end)
    I:Button(p,DFUI.L("取消"),214,212,85,function() I:Close() end)
    self.save=I:Button(p,DFUI.L("保存"),306,212,90,function() B:Commit() end,true)
    local s=I:Panel(v,DFUI.L("查找按键"),316,300,"TOP",207,-55)
    I:Text(s,DFUI.L("技能或按键"),15,44,84,"body")
    self.search=I:Input(s,105,38,189)
    self.search:SetScript("OnTextChanged",function() B.offset=0 B:Filter() end)
    self.rows={}
    for i=1,7 do
        local r=I:Button(s,"",12,69+(i-1)*27,292,function()
            I:Blur() B.hoverOnly=nil B:Choose(this.action)
        end)
        r:SetScript("OnEnter",function() B:Preview(r.action) end)
        local function leave() if B.preview==r.action then B:Preview(nil) end end
        r:SetScript("OnLeave",leave)
        r:SetScript("OnHide",leave)
        DFUI.tools.ButtonRole(r,"rowMain")
        self.rows[i]=r
    end
    local function page(n)
        if B.offset+n>=0 and B.offset+n<B.total then B.offset=B.offset+n B:Filter() end
    end
    s:EnableMouseWheel(true)
    s:SetScript("OnMouseWheel",function() page(arg1>0 and -7 or 7) end)
    I:Button(s,DFUI.L("上一页"),13,262,72,function() page(-7) end)
    I:Button(s,DFUI.L("下一页"),229,262,72,function() page(7) end)
    self.count=I:Text(s,"",85,268,144,"note",nil,"CENTER")
    self.modal=I:Box(v)
    self.modal:SetAllPoints(v) self.modal:SetFrameLevel(220)
    self.modal:SetBackdropColor(0,0,0,.62)
    self.modal:Hide()
    local confirm=I:Panel(self.modal,DFUI.L("按键已被占用"),458,244,"CENTER",0,0)
    confirm:SetFrameLevel(230)
    self.warning=I:Text(confirm,"",20,43,418,"groupTitle")
    self.detail=I:Text(confirm,"",20,79,417,"body")
    self.caution=I:Text(confirm,"",20,174,420,"note")
    I:Button(confirm,DFUI.L("保留原绑定"),188,201,128,function() B:Confirm(false) end)
    I:Button(confirm,DFUI.L("改用此键"),321,201,116,function() B:Confirm(true) end,true)
    self.boxes={}
    self.marker=DFUI.tools.StyleText(v:CreateFontString(nil,"OVERLAY"),"alert")
end
-- Hovering a search result locates the button without silently retargeting keystrokes.
function B:Preview(a)
    local previous=self.preview
    self.preview=a
    if previous and previous.box and previous~=self.current then
        I:Tint(previous.box,previous.choice and I.gold or I.blue,previous.choice and .27 or .07)
    end
    if a and a.box and a~=self.current then I:Tint(a.box,I.blue,.35) end
    if self.current then
        if a and a~=self.current then self.info:SetText(DFUI.L("点击搜索结果后再按键。"))
        else self.info:SetText(self.hint or "") end
    end
end
function B:Choose(a)
    if self.conflict or not a then return end
    if not self.current then
        for _,item in ipairs(self.actions) do
            item.choice=nil
            if item.box then I:Tint(item.box,I.blue,.07) end
        end
    elseif self.current.box then I:Tint(self.current.box,I.blue,.07) end
    if refreshAction(a) then self:Filter() end
    if self.current~=a then DFUI.tools.CloseHelp(self.help) end
    self.current=a
    self:Preview(nil)
    self.marker:Hide()
    self.title:SetText(a.name)
    self.label:SetText(a.label or DFUI.L("系统按键"))
    if a.icon then
        self.icon:SetTexture(a.icon)
        DFUI.ItemArt.Icon(self.icon)
        self.icon:Show()
    else
        self.icon:Hide()
    end
    if a.box then
        I:Tint(a.box,I.gold,.28)
        self.marker:ClearAllPoints()
        self.marker:SetPoint("BOTTOM",a.box,"TOP",0,3)
        self.marker:SetText(a.label)
        self.marker:Show()
    end
    for j,b in ipairs(self.columns) do
        b:Enable()
        local active=j==self.col
        I:Tint(b,active and I.gold or I.blue,active and .22 or .10)
        local text=(j==1 and DFUI.L("第一键  ") or DFUI.L("第二键  "))..keyText(self.pending[a.command][j])
        b.text:SetText((active and "|cffffd13d" or "|cffffffff")..DFUI.TruncateToWidth(text,170,b.text).."|r")
    end
    local keys=self.pending[a.command]
    if keys[self.col]=="" then self.clear:Disable() else self.clear:Enable() end
    if keys[1]=="" and keys[2]~="" then self.hint=DFUI.L("只保留一个按键时，保存后会移到第一键。")
    elseif string.find(a.command,"^ACTIONBUTTON") then self.hint=DFUI.L("分页与姿态共用此键")
    elseif not a.button then self.hint=DFUI.L("正在修改系统按键。")
    else self.hint="" end
    if a.button or string.find(a.command,"^ACTIONBUTTON") then
        self.help:SetHelp(DFUI.L("按键范围"),string.find(a.command,"^ACTIONBUTTON") and
            DFUI.L("主动作条的其他分页和姿态也会使用这个按键。更换技能后，按键仍留在这一格。") or DFUI.L("更换技能后，按键仍留在这一格。"))
    else self.help:SetHelp() end
    self.info:SetText(self.hover and DFUI.L("悬停按 Esc 清除第一键，移开后按 Esc 取消。") or self.hint)
    self:Status()
end
function B:Filter()
    if not self.actions then return end
    local q=string.lower(self.search:GetText() or "")
    local n=0
    for _,b in ipairs(self.rows) do b:Hide() end
    for _,a in ipairs(self.actions) do
        local ks=self.pending[a.command]
        local key=ks[1]~="" and keyText(ks[1]) or ""
        if ks[2]~="" then key=key..(key~="" and " / " or "")..keyText(ks[2]) end
        if string.find(string.lower(a.name.." "..(a.label or "").." "..key.." "..ks[1].." "..ks[2]),q,1,true) then
            n=n+1
            local r=self.rows[n-self.offset]
            if r then
                r.action=a
                local desc=a.name..(a.label and " · "..a.label or "")
                local suffix="   "..(key~="" and key or DFUI.L("未设置"))
                local room=math.max(72,272-DFUI.MeasureWidth(suffix,r.text))
                r.text:SetText(DFUI.TruncateToWidth(desc,room,r.text)..DFUI.TruncateToWidth(suffix,272-room,r.text))
                r:Show()
            end
        end
    end
    self.total=n
    self.count:SetText(n==0 and DFUI.L("没有匹配的按键") or (1+self.offset/7).." / "..math.ceil(n/7))
end
function B:Status()
    local status=self.changes>0 and self.changes..DFUI.L(" 项更改待保存") or (self.current and (not self.hoverOnly or self.hover) and DFUI.L("等待按键") or DFUI.L("等待选择"))
    self.scopeText:SetText((self.scope==2 and DFUI.L("当前角色") or DFUI.L("账号通用")).."  ·  "..status)
end
function B:Refresh()
    local n=0
    for cmd,ks in pairs(self.pending) do if not same(ks,self.before[cmd]) then n=n+1 end end
    self.save:SetEnabledDF(n>0)
    self.changes=n
    self.offset=0 self:Filter()
    if self.current then self:Choose(self.current) else self:Status() end
end
local mouse={MiddleButton="BUTTON3",Button4="BUTTON4",Button5="BUTTON5"}
function B:Overlay(a)
    local b=self.boxes[a.button]
    if not b then
        b=I:Box(self.view)
        self.boxes[a.button]=b
        b:SetAllPoints(a.button)
        b:EnableMouseWheel(true)
        local function point()
            if I.editing or B.conflict or not B.actions then return end
            B.hover,B.hoverOnly=b.action,true
            B:Choose(b.action)
        end
        b:SetScript("OnEnter",point)
        b:SetScript("OnLeave",function()
            if B.hover~=b.action then return end
            B.hover=nil
            B.info:SetText(DFUI.L("指向按钮后按键，或点选按键列。Esc 取消。"))
            B:Status()
        end)
        b:SetScript("OnMouseDown",function()
            I:Blur() point()
            if mouse[arg1] then B:Key(mouse[arg1]) end
        end)
        b:SetScript("OnMouseWheel",function()
            point() B:Key(arg1>0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
        end)
    end
    a.box=b b.action=a
    I:Tint(b,I.blue,.07) b:Show()
end
function B:Start(button,choices)
    self.actions,self.byCommand,self.before,self.pending,self.owner={},{},{},{},{}
    self.hover,self.hoverOnly=nil,nil
    self.changes=0
    self.scope=GetCurrentBindingSet()
    self.col,self.offset=1,0
    self.search:SetText("")
    local target
    for _,a in ipairs(I:Actions()) do
        if a.button:IsVisible() and not self.byCommand[a.command] then
            refreshAction(a)
            self.byCommand[a.command]=a
            self:Track(a.command)
            self:Overlay(a)
            table.insert(self.actions,a)
            if a.button==button then target=a end
        end
    end
    if not self.actions[1] or (button and not target) then
        I:Close() I:Say(DFUI.L("请先显示对应的动作按钮，再设置快捷键。")) return
    end
    if GetNumBindings and GetBinding then
        for i=1,GetNumBindings() do
            local cmd=GetBinding(i)
            if cmd and cmd~="" and not self.byCommand[cmd] and not string.find(cmd,"^HEADER") then
                local ks=self:Track(cmd)
                if ks[1]~="" or ks[2]~="" or string.find(cmd,"^DFUI_") then
                    table.insert(self.actions,{command=cmd,name=self:Describe(cmd)})
                end
            end
        end
    end
    self.current=not choices and target or nil
    if choices and choices[1] and self.byCommand[choices[1].command] then
        self.search:SetText(self.byCommand[choices[1].command].name)
    end
    self:Refresh()
    if not self.current then
        self.help:SetHelp()
        self.title:SetText(choices and DFUI.L("请选择技能所在的按钮") or DFUI.L("指向动作按钮后按键"))
        self.label:SetText(DFUI.L("也可以在右侧搜索并点击结果。"))
        self.info:SetText(DFUI.L("按 Esc 取消，保存后生效。"))
        self.clear:Disable()
        self.marker:Hide()
        self.icon:Hide()
        for _,a in ipairs(self.actions) do if a.box then I:Tint(a.box,I.blue,.07) end end
        for _,a in ipairs(choices or {}) do
            local item=self.byCommand[a.command]
            if item then item.choice=true I:Tint(item.box,I.gold,.27) end
        end
        for j,b in ipairs(self.columns) do
            b.text:SetText(j==1 and DFUI.L("第一键") or DFUI.L("第二键"))
            b:Disable()
            I:Tint(b,I.blue,.04)
        end
    end
end
function B:Finish()
    self.hover,self.hoverOnly=nil,nil
    self.modal:Hide()
    for _,b in pairs(self.boxes) do b:Hide() end
    self.actions,self.current,self.conflict,self.preview,self.hint=nil,nil,nil,nil,nil
    self.pending,self.before,self.owner,self.byCommand=nil,nil,nil,nil
end
end

DFUI:NewDefaults("KeyBinding", {
    enabled = {true},
})

DFUI:NewMod("KeyBinding", 5, function()
    local skinned = false

    local function HideBlizzardTextures(frame)
        if not frame then return end
        local regions = {frame:GetRegions()}
        for i = 1, table.getn(regions) do
            local region = regions[i]
            if region:GetObjectType() == "Texture" then
                local name = region:GetName()
                local texture = region:GetTexture()
                local skip = false
                if name then
                    if string.find(name, "Icon") or string.find(name, "Portrait") or string.find(name, "Check") or string.find(name, "Highlight") then
                        skip = true
                    end
                end
                if texture and (string.find(texture, "Icon") or string.find(texture, "Portrait") or string.find(texture, "StatusBar")) then
                    skip = true
                end
                if not skip then
                    region:Hide()
                end
            end
        end
    end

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

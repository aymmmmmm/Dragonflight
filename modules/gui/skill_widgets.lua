-- Shared chrome for the three Cooldown Settings tabs, menus and edit mode.
local A,T=DFUI.SkillAlerts,DFUI.tools
local W={root=DFUI:GetInfoOrCons("tex").."skill\\"}
A.widgets=W
local L=A.L
local n=table.getn
local function place(obj,p,x,y,w,h)
    obj:ClearAllPoints()
    obj:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    if w then obj:SetWidth(w) end
    if h then obj:SetHeight(h) end
    return obj
end
W.at=place
function W.show(obj,on)
    if on then obj:Show() else obj:Hide() end
end
function W.frame(p,x,y,w,h,kind)
    return place(CreateFrame(kind or "Frame",nil,p),p,x,y,w,h)
end
function W.text(p,x,y,w,h,value,gold,size)
    local fs=place(T.CreateText(p,"body",""),p,x,y,w,h)
    fs:SetJustifyH("LEFT")
    if gold then fs:SetTextColor(DFUI.Typography.Color("groupTitle")) end
    fs.base=size or 13
    W.set(fs,value or "")
    return fs
end
function W.set(fs,v)
    fs:SetText(v)
    T.FitCaption(fs,fs:GetWidth(),T.GUIFont(),math.min(fs:GetHeight()-1,T.ScaledSize(fs.base)),"")
end
function W.fill(p,r,g,b,a,layer)
    local t=p:CreateTexture(nil,layer or "BACKGROUND")
    t:SetAllPoints(p)
    t:SetTexture(r,g,b,a)
    return t
end
local uv={eye={40/64,40/64},tab={110/128,120/128},selected={110/128,120/128},gear={54/64,54/64},arrow={54/64,54/64},
    plus={28/32,26/32},minus={28/32,26/32},left={12/16,26/32},mid={1/8,26/32},sound={34/64,34/64},
    bar={248/256,19/32}}
-- The settings panel can load after /reload while the entire skill folder
-- is absent from the client's file index. Keep each control identifiable.
local fallback={
    gear="Icons\\INV_Misc_Gear_01",arrow="ChatFrame\\UI-ChatIcon-ScrollDown-Up",
    add="Buttons\\UI-PlusButton-Up",plus="Buttons\\UI-PlusButton-Up",
    minus="Buttons\\UI-MinusButton-Up",empty="Buttons\\UI-EmptySlot-Disabled",
    sound="Icons\\INV_Misc_Bell_01",eye="Icons\\Spell_Holy_MagicalSentry",
    spells="Icons\\Spell_Frost_FrostBolt02",auras="Icons\\Spell_Holy_WordFortitude",
    team="Icons\\Spell_Holy_FlashHeal",bar="TargetingFrame\\UI-StatusBar",
}
-- One already indexed 1.12 texture for the settings icon, the floating
-- watch and two shaped hover states. Coordinates are source pixels.
local atlas={spells={0,128,64,192},watch={0,0,117,128},tabHover={128,0,238,120},arrowHover={64,128,118,182}}
fallback.watch="Icons\\INV_Misc_PocketWatch_01"
function W.art(p,key,x,y,w,h,layer)
    local t=place(p:CreateTexture(nil,layer or "ARTWORK"),p,x,y,w,h)
    if key then
        local cell=atlas[key]
        if DFUI.TrySetTexture(t,W.root..(cell and "spells" or key)..".tga") then
            if cell then t:SetTexCoord(cell[1]/256,cell[3]/256,cell[2]/256,cell[4]/256)
            elseif key=="mid" then t:SetTexCoord(.5/8,.5/8,0,26/32)
            -- Keep only the two gold edges and the track between them.
            elseif key=="barbg" then t:SetTexCoord(0,264/512,3/64,26/64)
            elseif uv[key] then t:SetTexCoord(0,uv[key][1],0,uv[key][2]) end
        elseif fallback[key] then
            t:SetTexture("Interface\\"..fallback[key])
            t:SetTexCoord(0,1,0,1)
        elseif layer=="HIGHLIGHT" then t:Hide()
        elseif key=="selected" then t:SetTexture(.72,.48,.12,.85)
        elseif key=="barbg" then t:SetTexture(.03,.05,.07,.85)
        else t:SetTexture(.17,.14,.1,.94) end
    end
    return t
end
function W.button(p,x,y,w,h,fn,tip,customHighlight)
    local b=W.frame(p,x,y,w,h,"Button")
    b:RegisterForClicks("LeftButtonUp")
    if fn then b:SetScript("OnClick",fn) end
    if not customHighlight then
        local hi=W.fill(b,1,.8,.4,.18,"HIGHLIGHT")
        hi:SetBlendMode("ADD")
    end
    if tip then
        b.tip=tip
        b:SetScript("OnEnter",function() T.ShowPanelTip(b,"ANCHOR_RIGHT",b.tip) end)
        b:SetScript("OnLeave",T.LeavePanelTip)
    end
    return b
end
function W.red(p,x,y,w,label,fn)
    local b=place(DFUI.CreateActionButton(p,w,label,fn,22),p,x,y)
    b:SetLabel(label,math.min(16,T.ScaledSize(13)))
    return b
end
local backdrop={bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
    tile=true,tileSize=8,edgeSize=12,insets={left=2,right=2,top=2,bottom=2}}
function W.skin(p)
    p:SetBackdrop(backdrop)
    p:SetBackdropColor(.055,.051,.047,.98)
    p:SetBackdropBorderColor(.65,.56,.44,1)
end
function W.dropdown(p,x,y,w,label,fn)
    local b=W.button(p,x,y,w,25,fn,nil,true)
    W.skin(b)
    b.label=W.text(b,9,2,w-36,21,label)
    -- The bottom 14 source pixels are shadow, outside the actual button.
    b.arrow=W.art(b,"arrow",w-25,2.5,22,20)
    b.arrow:SetTexCoord(5/64,49/64,0,40/64)
    b.hover=W.art(b,"arrowHover",w-25,2.5,22,20,"HIGHLIGHT")
    b.hover:SetTexCoord(69/256,113/256,128/256,168/256)
    return b
end
function W.box(p,x,y,w,h)
    local b=W.frame(p,x,y,w,h)
    b:SetFrameLevel(p:GetFrameLevel()+12)
    b:EnableMouse(true)
    b:SetClampedToScreen(true)
    W.skin(b)
    b:Hide()
    return b
end
function W.close(p,fn)
    local b=DFUI.CreateRedButton(p,"close",fn,p)
    b:SetWidth(24) b:SetHeight(25)
    return b
end
function W.isVisual(rule)
    return rule.effect=="flash" or rule.effect=="ants" or rule.effect=="center"
end
function W.effectLabel(r)
    if r.effect=="center" then return L.center end
    if W.isVisual(r) then return L[r.effect].." ("..(L.colors[r.color] or L.colors[1])..")" end
    return L[r.effect]
end
function W.badge(p,visual,x,y,w)
    local t=W.art(p,visual and "eye" or "sound",x,y,w,w,"OVERLAY")
    return t
end
-- Reuse a bounded set of menu rows. The backdrop eats the outside click.
function W.menu(f,anchor,width,point,relative)
    local m=f.menu
    if not m then
        local cover=CreateFrame("Button",nil,f)
        cover:SetAllPoints(UIParent)
        cover:SetFrameLevel(f:GetFrameLevel()+42)
        cover:RegisterForClicks("LeftButtonUp","RightButtonUp")
        m=W.box(cover,0,0,width,1)
        m.cover,m.rows=cover,{}
        cover:SetScript("OnClick",function() cover:Hide() end)
        f.menu=m
    end
    m.cover:Hide()
    for _,b in ipairs(m.rows) do b:Hide() b.action=nil if b.preview then b.preview:Hide() end end
    m:ClearAllPoints()
    m:SetPoint(point or "TOPLEFT",anchor,relative or "BOTTOMLEFT",0,0)
    m:SetWidth(width)
    m.y,m.count=6,0
    m.cover:Show()
    m:Show()
    return m
end
function W.option(m,title,fn,detail,rule,edit,remove)
    local i=m.count+1
    local b=m.rows[i]
    if not b then
        b=W.button(m,6,0,10,23)
        m.rows[i]=b
        b.label=W.text(b,6,1,12,21,"")
        b.sub=W.text(b,34,20,12,16,"",false,11)
        b.add=W.art(b,"add",5,4,16,16)
        b.eye=W.badge(b,true,4,7,24)
        b.sound=W.badge(b,false,4,7,24)
        b.gear=W.button(b,0,0,22,22,function() m.cover:Hide() b.edit() end,L.editAlert)
        W.art(b.gear,"gear",0,0,22,22)
        b.remove=W.button(b,0,0,20,22,function() m.cover:Hide() b.removeFn() end,L.remove)
        W.text(b.remove,4,0,16,22,"X",true)
        b:SetScript("OnClick",function()
            local action=b.action
            if action then
                if not b.edit then m.cover:Hide() end
                action()
            end
        end)
        b:SetScript("OnEnter",function()
            if b.edit then b.gear:Show() b.remove:Show() end
            if b.label.dfFullCaption then T.ShowPanelTip(b,"ANCHOR_RIGHT",b.label.dfFullCaption) end
        end)
        b:SetScript("OnLeave",function()
            T.LeavePanelTip()
            if not MouseIsOver(b) then b.gear:Hide() b.remove:Hide() end
        end)
    end
    local w,h=m:GetWidth()-12,detail and 39 or 23
    b.action,b.edit,b.removeFn=fn,edit,remove
    b.gear:Hide() b.remove:Hide() b.add:Hide()
    place(b,m,6,m.y,w,h)
    place(b.gear,b,w-23,9)
    place(b.remove,b,w-46,9)
    place(b.label,b,detail and 34 or 6,1,w-(detail and 82 or 12),21)
    b.label:SetTextColor(DFUI.Typography.Color(detail and "groupTitle" or "body"))
    W.set(b.label,title)
    W.show(b.eye,rule and W.isVisual(rule))
    W.show(b.sound,rule and not W.isVisual(rule))
    W.show(b.sub,detail)
    if detail then b.sub:SetWidth(w-82) W.set(b.sub,detail) end
    b:SetAlpha(fn and 1 or .44)
    b:Show()
    m.count,m.y=i,m.y+h
    m:SetHeight(m.y+6)
    return b
end
function W.divider(m)
    m.y=m.y+5
end
function W.dismiss(f)
    if f.menu then f.menu.cover:Hide() end
    if f.editor then f.editor:Hide() end
    if f.prompt then f.prompt:Hide() end
    T.LeavePanelTip()
end
function W.prompt(f,title,fields,submit,initial)
    W.dismiss(f)
    local p=f.prompt
    if not p then
        local cover=CreateFrame("Button",nil,f)
        cover:SetFrameLevel(f:GetFrameLevel()+30)
        cover:SetAllPoints(UIParent)
        cover:RegisterForClicks("LeftButtonUp","RightButtonUp")
        p=W.box(cover,32,188,336,150)
        p.cover=cover
        place(p,f,32,188)
        p:SetFrameLevel(f:GetFrameLevel()+34)
        p.title=W.text(p,16,12,304,24,"",true,16)
        p.fields={}
        for i=1,2 do
            local e=W.frame(p,18,43+34*(i-1),300,28,"EditBox")
            e:SetAutoFocus(false)
            e:SetFont(T.GUIFont(),13,"")
            e:SetTextInsets(6,6,0,0)
            W.skin(e)
            e:SetScript("OnEscapePressed",function() p:Hide() end)
            p.fields[i]=e
        end
        p.ok=W.red(p,18,0,144,L.ok,function()
            if p.submit and not p.submit(p.fields[1]:GetText(),p.fields[2]:GetText()) then
                W.set(p.title,L.invalid)
            else p:Hide() end
        end)
        p.cancel=W.red(p,174,0,144,L.cancel,function() p:Hide() end)
        p:SetScript("OnHide",function()
            for _,e in ipairs(p.fields) do e:ClearFocus() end
            p.cover:Hide()
        end)
        f.prompt=p
    end
    p.submit=submit
    W.set(p.title,title)
    for i,e in ipairs(p.fields) do
        W.show(e,i<=fields)
        e:SetMaxLetters((i==2 or initial) and 30000 or 100)
        e:SetText(i==1 and initial or "")
    end
    local y=48+fields*34
    place(p.ok,p,18,y) place(p.cancel,p,174,y)
    p:SetHeight(y+36)
    p.cover:Show()
    p:Show()
    if fields>0 then p.fields[1]:SetFocus() p.fields[1]:HighlightText() end
end

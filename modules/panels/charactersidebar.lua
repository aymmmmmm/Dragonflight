setfenv(1,DFUI:GetEnv())
local E=DFUI.Equipment
local T=DFUI.Typography
local LEFT,WIDTH,HEIGHT=338,202,424
local slotLabels={"头部","颈部","肩部","衬衫","胸部","腰部","腿部","脚部","手腕","手套",
    "戒指 1","戒指 2","饰品 1","饰品 2","披风","主手","副手","远程 / 圣物","战袍"}
E.slotLabels=slotLabels

local function label(parent,role,size)
    return T.Apply(parent:CreateFontString(nil,"OVERLAY"),role,nil,nil,size)
end
-- 行控件在标题、属性、套装和称号之间复用，每次重设角色。
-- 属性行高 18，名称用次文字，数值用数值角色。
local function rowRoles(row,stats,heading,chosen)
    T.Apply(row.nameText,heading and "groupTitle" or stats and "note" or "rowMain",chosen and "selected" or nil)
    T.Apply(row.valueText,stats and "value" or "rowSub")
end
local function hint(frame,title,body,action)
    DFUI.tools.ShowPanelTip(frame,"ANCHOR_RIGHT",title,body,action)
end
local leave=DFUI.tools.LeavePanelTip

local TEX=DFUI:GetInfoOrCons("tex")
local DOLL=TEX.."character\\doll-"
local function sprite(parent,layer,name,w,h,point,relative,x,y)
    local t=parent:CreateTexture(nil,layer)
    t:SetTexture(DOLL..name..".tga")
    t:SetWidth(w)
    t:SetHeight(h)
    t:SetPoint(point,parent,relative,x,y)
    return t
end

local function classBackground(unit)
    local _,class=UnitClass(unit)
    if DFUI_CLASS_ICON_COORDS[class] then
        return TEX.."character\\classbg-"..string.lower(class)..".tga"
    end
end

function DFUI.StyleCharacterInset(inset)
    local backdrop=classBackground("player")
    if backdrop then
        inset.bg:SetTexture(backdrop)
        inset.bg:SetTexCoord(0,197/256,0,355/512)
    end
    local shade=inset:CreateTexture(nil,"OVERLAY")
    shade:SetTexture(DOLL.."shadow.tga")
    shade:SetAllPoints(inset)
end

local function raceScene(art,rim,unit)
    local _,token=UnitRace(unit)
    local race=string.gsub(string.lower(token or "human"),"[%s_]","")
    if race=="highelf" then race="bloodelf" end
    if race=="undead" then race="scourge" end
    local shade={human=.7,dwarf=.7,gnome=.7,nightelf=.6,orc=.6,scourge=.3,
        tauren=.7,troll=.6,goblin=.6,bloodelf=.8}
    if not shade[race] then race="human" end
    art:SetTexture(DOLL.."scene-"..race..".tga")
    art:SetTexCoord(0,231/256,0,320/512)
    if art.SetDesaturated then art:SetDesaturated(true) end
    -- 10.1 InspectPaperDollFrame also desaturates the race scene. Reuse the
    -- shade across target swaps; only the background is below the 3D model.
    if not rim.sceneShade then
        rim.sceneShade=art:GetParent():CreateTexture(nil,"BORDER")
        rim.sceneShade:SetAllPoints(art)
    end
    rim.sceneShade:SetTexture(0,0,0,shade[race])
    local file=classBackground(unit)
    for _,edge in ipairs(rim.trim) do edge:SetTexture(file) end
end

-- PaperDollInnerBorder uses 7-unit corners and a 1-unit outward edge offset.
-- Textures on the model follow its visibility without intercepting drags.
local function modelBorder(model)
    local function corner(name,point,x,y)
        return sprite(model,"OVERLAY","inner-"..name,7,7,point,point,x,y)
    end
    local tl=corner("tl","TOPLEFT",-2,2)
    local tr=corner("tr","TOPRIGHT",2,2)
    local bl=corner("bl","BOTTOMLEFT",-2,-2)
    local br=corner("br","BOTTOMRIGHT",2,-2)
    local function edge(name,a,b,p,q,x,y)
        local t=model:CreateTexture(nil,"OVERLAY")
        t:SetTexture(DOLL.."inner-"..name..".tga")
        t:SetPoint(p,a,q,x,y)
        t:SetPoint(q,b,p,x,y)
        if x==0 then t:SetHeight(5) else t:SetWidth(5) end
    end
    edge("top",tl,tr,"TOPLEFT","TOPRIGHT",0,1)
    edge("bottom",bl,br,"BOTTOMLEFT","BOTTOMRIGHT",0,-1)
    edge("left",tl,bl,"TOPLEFT","BOTTOMLEFT",-1,0)
    edge("right",tr,br,"TOPRIGHT","BOTTOMRIGHT",1,0)

    -- The scrollwork is baked into the 197x355 class background. Fade only
    -- its outer strips over the scene. Their corners share the same UV scale.
    local rim=CreateFrame("Frame",nil,model)
    rim:SetFrameLevel(model:GetFrameLevel()+1)
    rim:SetPoint("TOPLEFT",model,"TOPLEFT",1,-1)
    rim:SetPoint("BOTTOMRIGHT",model,"BOTTOMRIGHT",-1,1)
    local w,h=model:GetWidth()-2,model:GetHeight()-2
    local u,v=197/256,355/512
    local dx,dy=19/w,18/h
    local function strip(point,l,r,t,b,axis,low,high)
        local tex=rim:CreateTexture(nil,"OVERLAY")
        tex:SetPoint(point,rim,point,0,0)
        tex:SetWidth(w*(r-l))
        tex:SetHeight(h*(b-t))
        tex:SetTexCoord(l*u,r*u,t*v,b*v)
        tex:SetBlendMode("ADD")
        tex:SetGradientAlpha(axis,1,1,1,low,1,1,1,high)
        return tex
    end
    rim.trim={
        strip("TOP",0,1,0,dy,"VERTICAL",0,1),
        strip("BOTTOM",0,1,1-dy,1,"VERTICAL",1,0),
        strip("LEFT",0,dx,0,1,"HORIZONTAL",1,0),
        strip("RIGHT",1-dx,1,0,1,"HORIZONTAL",0,1),
    }
    return rim
end

-- CommonButtons includes a transparent shadow outside the 22-unit face.
local function metalButton(b,glyph,size)
    b:SetWidth(22)
    b:SetHeight(22)
    local up=sprite(b,"BACKGROUND","up",32,32,"CENTER","CENTER",0,0)
    local down=sprite(b,"BACKGROUND","down",32,32,"CENTER","CENTER",0,0)
    b:SetNormalTexture(up)
    b:SetPushedTexture(down)
    -- Bind first, then force both button faces behind the glyph on 1.12.
    up:SetDrawLayer("BACKGROUND")
    down:SetDrawLayer("BACKGROUND")
    b.icon=sprite(b,"OVERLAY",glyph,size,size,"CENTER","CENTER",0,0)
    b.icon:SetAlpha(.78)
    local shine=sprite(b,"HIGHLIGHT","up",32,32,"CENTER","CENTER",0,0)
    shine:SetBlendMode("ADD")
    shine:SetAlpha(.45)
    b:SetHighlightTexture(shine)
end

-- Use a separate update script only while dragging. Model_OnUpdate still
-- owns the two native rotation buttons. A full stage width is one turn.
local function bindModelDrag(model,rim)
    local origin,yaw,rate
    local function stop()
        if not origin then return end
        origin=nil
        rim:SetScript("OnUpdate",nil)
    end
    local function turn()
        local x=GetCursorPosition()
        local angle=yaw+(x-origin)*rate
        if type(model.rotation)=="number" then model.rotation=angle end
        model:SetFacing(angle)
    end
    model:EnableMouse(true)
    model:RegisterForDrag("LeftButton")
    local function start()
        if origin then return end
        origin=GetCursorPosition()
        yaw=model:GetFacing() or tonumber(model.rotation) or 0
        rate=2*math.pi/(model:GetWidth()*model:GetEffectiveScale())
        rim:SetScript("OnUpdate",turn)
    end
    HookScript(model,"OnMouseDown",function() if arg1=="LeftButton" then start() end end)
    HookScript(model,"OnDragStart",start)
    HookScript(model,"OnMouseUp",function() if arg1=="LeftButton" then stop() end end)
    HookScript(model,"OnDragStop",stop)
    HookScript(model,"OnHide",stop)
    return stop
end

function DFUI.BindModelControls(model,rim,home)
    local controlsLevel=rim:GetFrameLevel()+1
    local stopDrag=bindModelDrag(model,rim)
    local zoom=home
    local function adjust(direction)
        zoom=math.max(-3,math.min(6,zoom+direction))
        model:SetPosition(zoom*.22,0,-zoom*.035)
    end
    HookScript(model,"OnShow",function() adjust(0) end)
    if model:IsVisible() then adjust(0) end
    model:EnableMouseWheel(true)
    model:SetScript("OnMouseWheel",function() adjust(arg1) end)
    -- Keep both original button parents and click handlers for Model_OnUpdate.
    local buttons={CreateFrame("Button",nil,model),CreateFrame("Button",nil,model),
        getglobal(model:GetName().."RotateLeftButton"),getglobal(model:GetName().."RotateRightButton"),
        CreateFrame("Button",nil,model)}
    local function control(b,index,name,glyph)
        b.tabName=name
        b:ClearAllPoints()
        b:SetPoint("CENTER",model,"TOP",(index-3)*24,-22)
        b:SetFrameLevel(controlsLevel)
        metalButton(b,glyph,14)
        local function move(x,y)
            b.icon:ClearAllPoints()
            b.icon:SetPoint("CENTER",b,"CENTER",x,y)
        end
        b:SetScript("OnMouseDown",function() move(1,-1) end)
        local function idle() move(0,0) end
        b:SetScript("OnMouseUp",idle)
        b:SetScript("OnEnter",function() hint(b,name) end)
        b:SetScript("OnLeave",function() idle() leave() end)
        b:SetScript("OnHide",function() idle() leave() end)
    end
    control(buttons[1],1,"放大","zoomin")
    control(buttons[2],2,"缩小","zoomout")
    control(buttons[3],3,"向左旋转","rotateleft")
    control(buttons[4],4,"向右旋转","rotateright")
    control(buttons[5],5,"复位","undo")
    buttons[1]:SetScript("OnClick",function() adjust(1) end)
    buttons[2]:SetScript("OnClick",function() adjust(-1) end)
    local function reset()
        stopDrag()
        if type(model.rotation)=="number" then model.rotation=0 end
        zoom=home
        adjust(0)
        model:SetFacing(0)
    end
    buttons[5]:SetScript("OnClick",reset)
    -- Moving from the model onto a child button also fires OnLeave.
    if MouseIsOver then
        local function tools(show)
            for _,button in ipairs(buttons) do
                if show then button:Show() else button:Hide() end
            end
        end
        local function out()
            if not MouseIsOver(model) then tools(false) end
        end
        HookScript(model,"OnEnter",function() tools(true) end)
        HookScript(model,"OnLeave",out)
        HookScript(model,"OnHide",function() tools(false) end)
        for _,button in ipairs(buttons) do HookScript(button,"OnLeave",out) end
        tools(false)
    end
    return reset,controlsLevel
end

local function setupModel(left,art,inspect)
    local model=inspect and InspectModelFrame or CharacterModelFrame
    local level=inspect and InspectLevelText or CharacterLevelText
    model:ClearAllPoints()
    model:SetWidth(231)
    model:SetHeight(320)
    model:SetPoint("TOP",left,"TOP",0,-66)
    model:SetFrameLevel(left:GetFrameLevel()+1)
    art:SetAllPoints(model)
    local rim=modelBorder(model)
    level:ClearAllPoints()
    level:SetPoint("CENTER",left,"TOP",0,inspect and -32 or -37)
    local reset,controlsLevel=DFUI.BindModelControls(model,rim,inspect and 0 or .5)
    if inspect then
        local function showTarget()
            raceScene(art,rim,InspectFrame.unit or "target")
            reset()
        end
        HookScript(InspectPaperDollFrame,"OnShow",showTarget)
        if InspectPaperDollFrame:IsVisible() then showTarget() end
    else
        raceScene(art,rim,"player")
    end
    return controlsLevel
end

-- The two 10.1 columns use 4 units between slots. Keep Turtle's third weapon and ammo.
local function layoutSlots(left,prefix)
    local function place(id,side,anchor,x,y)
        local slot=_G[prefix..E.slots[id].."Slot"]
        if not slot then return end
        slot.dfDollSide=side
        slot:ClearAllPoints()
        slot:SetWidth(37)
        slot:SetHeight(37)
        slot:SetPoint(anchor,left,anchor,x,y)
    end
    for row,id in ipairs({1,2,3,15,5,4,19,9}) do
        place(id,"left","TOPLEFT",8,-66-(row-1)*41)
    end
    for row,id in ipairs({10,6,7,8,11,12,13,14}) do
        place(id,"right","TOPRIGHT",-8,-66-(row-1)*41)
    end
    for id=16,18 do place(id,"bottom","BOTTOM",(id-17)*42,16) end
end

local function dressSlots(prefix,inspect,level)
    local slots = E.slots

    for i=1,table.getn(slots)+(inspect and 0 or 1) do
        local slot=slots[i] or "Ammo"
        local button = getglobal(prefix .. slot .. "Slot")
        if button then
            -- Ammo keeps its native anchor, connector and relic visibility.
            -- Its XML cooldown, like the other slots', has its own frame level.
            button:SetFrameLevel(level)
            local cooldown=getglobal(button:GetName().."Cooldown")
            if cooldown then cooldown:SetFrameLevel(level+1) end
            local icon = getglobal(prefix .. slot .. "SlotIconTexture")
            if icon then
                button.dfDollIcon=icon
                if i <= table.getn(slots) then
                    local side = button.dfDollSide
                    local rim = button:CreateTexture(nil, "BACKGROUND")
                    rim:SetTexture(TEX .. "character\\doll-" .. side .. ".tga")
                    if side == "bottom" then
                        rim:SetWidth(42)
                        rim:SetHeight(53)
                        rim:SetPoint("TOPLEFT", button, "TOPLEFT", -4, 8)
                    elseif side == "left" then
                        rim:SetWidth(49)
                        rim:SetHeight(44)
                        rim:SetPoint("TOPLEFT", button, "TOPLEFT", -4, 0)
                    else
                        rim:SetWidth(50)
                        rim:SetHeight(44)
                        rim:SetPoint("TOPRIGHT", button, "TOPRIGHT", 4, 0)
                    end
                    icon:SetDrawLayer("BORDER")
                    icon:ClearAllPoints()
                    icon:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
                    icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
                    local normal = button:GetNormalTexture()
                    if normal then
                        normal:SetTexture(TEX .. "character\\doll-trim.tga")
                        normal:SetTexCoord(0, 1, 0, 1)
                        normal:SetDrawLayer("ARTWORK")
                        normal:ClearAllPoints()
                        normal:SetAllPoints(button)
                    end
                else
                    local backing=button:CreateTexture(nil,"BACKGROUND")
                    backing:SetTexture(.07,.06,.05,1)
                    backing:SetAllPoints(button)
                end
                button.qualityBorder = CreateFrame("Frame", nil, button)
                button.qualityBorder:SetAllPoints(icon)
                button.qualityBorderTex = button.qualityBorder:CreateTexture(nil, "OVERLAY")
                button.qualityBorderTex:SetTexture(TEX .. "character\\doll-quality.tga")
                button.qualityBorderTex:SetBlendMode("ADD")
                button.qualityBorderTex:SetPoint("TOPLEFT", button.qualityBorder, "TOPLEFT", -1, 1)
                button.qualityBorderTex:SetPoint("BOTTOMRIGHT", button.qualityBorder, "BOTTOMRIGHT", 1, -1)
                button.qualityBorder:Hide()
            end
        end
    end
end

-- Both pages retain their native item buttons, tooltips and model callbacks.
function DFUI.SetupPaperDoll(left,art,inspect)
    local prefix=inspect and "Inspect" or "Character"
    local level=setupModel(left,art,inspect)
    layoutSlots(left,prefix)
    dressSlots(prefix,inspect,level)
    DFUI.ItemInfo:Bind(inspect and InspectPaperDollFrame or PaperDollFrame,inspect)
end

local armorIcon="Interface\\Icons\\INV_Chest_Plate01"
local function setOutfitIcon(icon,index)
    local path=index and index>=1 and index<=GetNumMacroIcons() and GetMacroIconInfo(index)
    icon:SetTexture(path and path~="" and path or armorIcon)
    DFUI.ItemArt.Icon(icon)
end

local function setRows()
    local result={}
    if E.invalidSets then return result end
    local counts=E:Availability()
    for _,s in ipairs(E.db.sets) do
        local matched,total,lost=E:Status(s,counts)
        local status=matched.."/"..total.." "..DFUI.L("已穿戴")
        if lost>0 then status=string.format(DFUI.L("缺少 %d 件"),lost) elseif matched==total then status=DFUI.L("已穿戴") end
        table.insert(result,{label=s.name,set=s,active=matched==total,lost=lost,value=status})
    end
    return result
end

local function showDetail(button)
    local d=button.data
    if not d or not d.value then return end
    if d.set then
        hint(button,d.label,"单击选中，双击穿戴，右键编辑。","拖到动作条可创建或复用角色宏。")
        for id,name in ipairs(slotLabels) do
            local key=d.set.items[id]
            if key~=nil then
                local item=key and (GetItemInfo(key) or key) or "留空"
                GameTooltip:AddDoubleLine(name,item,.8,.7,.5,1,1,1)
            end
        end
        GameTooltip:Show()
    else
        hint(button,d.label.."  "..d.value,d.detail)
    end
end

local function iconButton(parent,size)
    local b=CreateFrame("Button",nil,parent)
    b:SetWidth(size)
    b:SetHeight(size)
    b.icon=b:CreateTexture(nil,"ARTWORK")
    b.icon:SetPoint("TOPLEFT",b,"TOPLEFT",2,-2)
    b.icon:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-2,2)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    b:SetBackdropColor(.06,.05,.04,1)
    function b:SetSelected(active)
        if active then self:SetBackdropBorderColor(1,.8,.15,1)
        else self:SetBackdropBorderColor(.4,.34,.26,1) end
    end
    b:SetSelected(false)
    return b
end

local function createEditor(parent,mask,updateSlots,done)
    local editor=CreateFrame("Frame",nil,parent)
    editor:SetPoint("TOPLEFT",parent,"TOPLEFT",0,-20)
    editor:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",0,0)
    editor:Hide()
    local input=CreateFrame("EditBox",nil,editor)
    input:SetPoint("TOPLEFT",editor,"TOPLEFT",46,-9)
    input:SetPoint("TOPRIGHT",editor,"TOPRIGHT",-10,-9)
    input:SetHeight(28)
    input:SetAutoFocus(false)
    input:SetMaxLetters(24)
    T.Apply(input,"input")
    input:SetTextInsets(7,7,0,0)
    input:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=10})
    input:SetBackdropColor(.04,.03,.02,.9)
    input:SetScript("OnEscapePressed",function() done() end)
    editor:SetScript("OnHide",function() input:ClearFocus() end)
    local preview=editor:CreateTexture(nil,"ARTWORK")
    preview:SetPoint("TOPLEFT",editor,"TOPLEFT",11,-9)
    preview:SetWidth(28)
    preview:SetHeight(28)
    local action=DFUI.CreateActionButton
    local icons,page,index={},1,nil
    local number=label(editor,"note")
    number:SetPoint("TOP",editor,"TOP",0,-211)
    local function showPage(n)
        local count=GetNumMacroIcons()
        local pages=math.max(1,math.ceil(count/30))
        page=math.max(1,math.min(n,pages))
        number:SetText(page.." / "..pages)
        setOutfitIcon(preview,index)
        for i=table.getn(icons)+1,math.min(30,count) do
            local b=iconButton(editor,28)
            b:SetPoint("TOPLEFT",editor,"TOPLEFT",10+math.mod(i-1,6)*30,-44-math.floor((i-1)/6)*32)
            b:SetScript("OnClick",function() index=this.iconIndex showPage(page) end)
            DFUI.GuardPanelPress(b,function(button) return button.iconIndex end)
            icons[i]=b
        end
        for i,b in ipairs(icons) do
            b.iconIndex=(page-1)*30+i
            if b.iconIndex<=count then
                setOutfitIcon(b.icon,b.iconIndex)
                b:SetSelected(index==b.iconIndex)
                b:Show()
            else b:Hide() end
        end
    end
    action(editor,50,"上页",function() showPage(page-1) end,21):SetPoint("TOPLEFT",editor,"TOPLEFT",15,-207)
    action(editor,50,"下页",function() showPage(page+1) end,21):SetPoint("TOPRIGHT",editor,"TOPRIGHT",-15,-207)
    editor:EnableMouseWheel(true)
    editor:SetScript("OnMouseWheel",function() showPage(page-arg1) end)
    local note=label(editor,"note")
    note:SetPoint("TOP",editor,"TOP",0,-235)
    local function markAll(include)
        for id=1,19 do mask[id]=include end
        updateSlots()
    end
    local all=action(editor,83,"全选",function() markAll(true) end,21)
    local none=action(editor,83,"全不选",function() markAll(false) end,21)
    all:SetPoint("BOTTOM",editor,"BOTTOM",-47,48)
    none:SetPoint("BOTTOM",editor,"BOTTOM",47,48)
    local function save()
        local saved,err
        if editor.current then saved,err=E:Modify(editor.current,input:GetText(),index)
        else saved,err=E:Save(input:GetText(),mask,nil,index) end
        if saved then done(saved) else note:SetText(err) end
    end
    input:SetScript("OnEnterPressed",save)
    local pending
    StaticPopupDialogs.DFUI_DELETE_OUTFIT={text="删除套装「%s」？",button1="删除",button2="取消",
        timeout=0,hideOnEscape=1,whileDead=1,OnAccept=function()
            if not pending or pending~=editor.current or not editor:IsVisible() or E.job then return end
            E:Delete(pending)
            pending=nil
            done(nil,true)
        end}
    local del=action(editor,52,"删除",function()
        pending=editor.current
        StaticPopup_Show("DFUI_DELETE_OUTFIT",pending.name)
    end,23)
    DFUI.SetButtonRole(del,"danger")
    del:SetPoint("BOTTOMLEFT",editor,"BOTTOMLEFT",12,12)
    action(editor,54,"取消",function() done() end,23):SetPoint("BOTTOMRIGHT",editor,"BOTTOMRIGHT",-12,12)
    action(editor,54,"确定",save,23):SetPoint("BOTTOM",editor,"BOTTOM",0,12)
    function editor:Open(set)
        pending=nil
        self.current=set
        index=set and set.icon or nil
        showPage(index and math.ceil(index/30) or 1)
        del:SetEnabledDF(set~=nil)
        if set then all:Hide() none:Hide() else all:Show() none:Show() end
        input:SetText(set and set.name or "")
        note:SetText(set and DFUI.L("仅修改名称和图标") or
            DFUI.L("展开装备槽可忽略或恢复部位").."\n"..DFUI.L("勾选的空位会在穿戴时清空"))
        self:Show()
        input:SetFocus()
        input:HighlightText()
    end
    return editor
end

-- PaperDollSidebarTabTemplate. Only the unselected tabs have the lower mask.
local function sidebarTab(parent,name,index,icon)
    local b=CreateFrame("Button",nil,parent)
    b:SetWidth(33)
    b:SetHeight(35)
    b:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",-30-(3-index)*37,0)
    b.tabName=name
    b.bg=sprite(b,"BACKGROUND","tab",50,43,"BOTTOMLEFT","BOTTOMLEFT",-9,-2)
    if icon then
        b.icon=sprite(b,"ARTWORK",icon,33,35,"BOTTOM","BOTTOM",1,-2)
    else
        -- The player model may not be ready when the module loads. Keep the
        -- class art behind the portrait until the client supplies its texture.
        b.icon=b:CreateTexture(nil,"ARTWORK")
        -- PaperDollSidebarTab1 overrides the template so the portrait ends at the mask.
        b.icon:SetWidth(29)
        b.icon:SetHeight(31)
        b.icon:SetPoint("BOTTOM",b,"BOTTOM",1,0)
        local _,class=UnitClass("player")
        local coords=DFUI_CLASS_ICON_COORDS[class]
        if coords then
            b.classIcon=b:CreateTexture(nil,"BORDER")
            b.classIcon:SetAllPoints(b.icon)
            b.classIcon:SetTexture(TEX.."ui\\UI-Classes-Circles.tga")
            b.classIcon:SetTexCoord(unpack(coords))
        end
        local function portrait()
            b.icon:SetTexture(nil)
            SetPortraitTexture(b.icon,"player")
            b.icon:SetTexCoord(.109375,.890625,.09375,.90625)
            if b.classIcon then
                local texture=b.icon:GetTexture()
                if texture and texture~="" then b.classIcon:Hide() else b.classIcon:Show() end
            end
        end
        b:SetScript("OnShow",portrait)
        b:RegisterEvent("PLAYER_ENTERING_WORLD")
        b:RegisterEvent("UNIT_PORTRAIT_UPDATE")
        b:SetScript("OnEvent",function()
            if event=="PLAYER_ENTERING_WORLD" or arg1=="player" then portrait() end
        end)
        if b:IsVisible() then portrait() end
    end
    b.mask=sprite(b,"OVERLAY","tabmask",34,19,"BOTTOM","BOTTOM",0,0)
    b.hover=sprite(b,"HIGHLIGHT","tabhover",31,31,"TOPLEFT","TOPLEFT",2,-3)
    function b:SetSelected(active)
        self.bg:SetTexture(DOLL..(active and "tabactive" or "tab")..".tga")
        if active then self.mask:Hide() self.hover:Hide()
        else self.mask:Show() self.hover:Show() end
    end
    b:SetScript("OnEnter",function() hint(b,name,index==3 and "新建、保存和穿戴装备套装" or nil) end)
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",leave)
    return b
end

-- Turtle's TitlesDropDown_Initialize reads this same server list into a private local.
-- Keep the stock dropdown as a fallback if the addon loaded after the initial reply.
local function titleRows(message)
    local result={}
    if not message or not string.find(message,"^TW_AVAILABLE_TITLES:") then return end
    for id,status in string.gfind(message,"(%d+):(%d+)") do
        local name=id=="0" and (GENERIC_NONE or "无称号") or _G["PVP_MEDAL"..id]
        if name then
            table.insert(result,{label=name,titleID=id,active=status=="1",value=status=="1" and "当前" or ""})
        end
    end
    return result
end

local function listShadows(list)
    -- Above the rows, below tooltips. No mouse input on this overlay.
    local veil=CreateFrame("Frame",nil,list)
    veil:SetPoint("TOPLEFT",list,"TOPLEFT",0,0)
    veil:SetPoint("TOPRIGHT",list,"TOPRIGHT",0,0)
    veil:SetFrameLevel(list:GetFrameLevel()+3)
    local function edge(point,low,high)
        local t=veil:CreateTexture(nil,"OVERLAY")
        t:SetTexture("Interface\\Buttons\\WHITE8X8")
        t:SetPoint(point.."LEFT",veil,point.."LEFT",0,0)
        t:SetPoint(point.."RIGHT",veil,point.."RIGHT",0,0)
        t:SetHeight(4)
        t:SetGradientAlpha("VERTICAL",.035,.019,.009,low,.035,.019,.009,high)
        return t
    end
    list.topShadow=edge("TOP",0,.45)
    list.bottomShadow=edge("BOTTOM",.45,0)
    return veil
end

local STATS,TITLES,GEAR=1,2,3
local STAT_HEIGHT=HEIGHT-64-4-12
-- The tab art and the inset border extend 3 units into the pane.
local TITLE_TOP,TITLE_HEIGHT=5,32
local TITLE_LIST_TOP=TITLE_TOP+TITLE_HEIGHT+1

local statTitles={itemLevel="物品等级",primary="属性",combat="强化属性"}

local comparisonColors={up=T.green,down=T.red,gold=T.gold,hint=T.hint}
-- The compact design has a 334px card at 16px body text. Use UI units
-- and allow longer localized values to widen the card.
local comparisonWidth=251
local function layoutComparison(tip,lines)
    local colors=comparisonColors
    local width=math.max(comparisonWidth,tip.title:GetStringWidth()+26)
    if lines.tag then
        tip.tag:SetText(lines.tag)
        tip.tag:Show()
        width=math.max(width,tip.title:GetStringWidth()+tip.tag:GetStringWidth()+38)
    else tip.tag:Hide() end
    local leftWidth,midWidth,rightWidth=0,0,0
    local stride=table.getn(lines)>12 and 18 or lines.note and 20 or 19
    local y=lines.note and 37 or 38
    for i,line in ipairs(lines) do
        local cell=tip.lines[i]
        if not cell then
            -- 卡片行距 18，数值降到 12
            cell={left=label(tip,"note"),right=label(tip,"value",T.dense),rule=tip:CreateTexture(nil,"BORDER")}
            cell.rule:SetTexture(.51,.45,.35,.45)
            cell.rule:SetHeight(1)
            tip.lines[i]=cell
        end
        if line.divider then
            cell.rule:ClearAllPoints()
            cell.rule:SetPoint("TOPLEFT",tip,"TOPLEFT",13,-y-2)
            cell.rule:Show()
            y=y+(lines.note and 11 or 10)
        else cell.rule:Hide() end
        cell.left:ClearAllPoints()
        cell.right:ClearAllPoints()
        cell.left:SetPoint("TOPLEFT",tip,"TOPLEFT",13,-y)
        cell.right:SetPoint("TOPRIGHT",tip,"TOPRIGHT",-13,-y)
        cell.left:SetText(DFUI.TruncateToWidth(line.label,164,cell.left))
        cell.right:SetText(line.value)
        cell.left:SetTextColor(unpack(colors[line.leftTone] or line.tone=="gold" and T.gold or T.hint))
        cell.right:SetTextColor(unpack(colors[line.tone] or T.white))
        if line.middle then
            if not cell.middle then cell.middle=label(tip,"value",T.dense) end
            cell.middle:SetText(line.middle)
            cell.middle:SetTextColor(unpack(colors[line.midTone] or T.white))
            cell.middle:Show()
            leftWidth=math.max(leftWidth,cell.left:GetStringWidth())
            midWidth=math.max(midWidth,cell.middle:GetStringWidth())
            rightWidth=math.max(rightWidth,cell.right:GetStringWidth())
        else
            if cell.middle then cell.middle:Hide() end
            width=math.max(width,cell.left:GetStringWidth()+cell.right:GetStringWidth()+40)
        end
        cell.left:Show()
        cell.right:Show()
        y=y+(line.middle and (i==1 and 18 or 20) or stride)
    end
    for i=table.getn(lines)+1,table.getn(tip.lines) do
        local cell=tip.lines[i]
        cell.left:Hide()
        cell.right:Hide()
        if cell.middle then cell.middle:Hide() end
        cell.rule:Hide()
    end
    -- Design grid 1.3 : 1 : 1, with 4.5 UI units between columns.
    local columnStep=math.floor((width-26-9)/3.3+5)
    local middleOffset=math.max(columnStep+13,rightWidth+26)
    if midWidth>0 then width=math.max(width,leftWidth+midWidth+middleOffset+26) end
    tip:SetWidth(width)
    for i,line in ipairs(lines) do
        local cell=tip.lines[i]
        cell.rule:SetWidth(width-26)
        if line.middle then
            cell.middle:ClearAllPoints()
            cell.middle:SetPoint("TOPRIGHT",cell.right,"TOPRIGHT",13-middleOffset,0)
        end
    end
    local note=tip.note
    if not lines.note then
        note:Hide()
        tip:SetHeight(y+(midWidth>0 and 7 or 8))
        return
    end
    note:Show()
    note:SetWidth(width-26)
    note:ClearAllPoints()
    note:SetPoint("TOPLEFT",tip,"TOPLEFT",13,-y-3)
    note:SetText(lines.note)
    tip:SetHeight(y+16+math.max(16,note.GetStringHeight and note:GetStringHeight() or 0,note:GetHeight() or 0))
end

local function statHeight(d)
    return d.value==nil and 30 or 18
end

function DFUI.CreateCharacterSidebar(bg,sizeBackground)
    E:Init()
    -- Match Inspect: keep the race scene above the shell's rock texture and
    -- below the model. The paper doll owns its visibility, even when collapsed.
    local left=CreateFrame("Frame",nil,PaperDollFrame)
    left:SetWidth(LEFT)
    left:SetPoint("TOPLEFT",bg,"TOPLEFT",0,0)
    left:SetPoint("BOTTOMLEFT",bg,"BOTTOMLEFT",0,0)
    left:SetFrameLevel(bg:GetFrameLevel()+1)
    CharacterAttributesFrame:Hide()
    CharacterResistanceFrame:Hide()
    local scene=left:CreateTexture(nil,"BACKGROUND")
    DFUI.SetupPaperDoll(left,scene,false)
    local pane=CreateFrame("Frame","DFUI_CharacterSidebar",PaperDollFrame)
    pane:SetWidth(WIDTH)
    pane:SetPoint("TOPLEFT",left,"TOPRIGHT",0,-21)
    pane:SetPoint("BOTTOMLEFT",left,"BOTTOMRIGHT",0,4)
    pane:SetFrameLevel(bg:GetFrameLevel()+3)
    pane:EnableMouse(true)
    local inset=DFUI.CreateRetailInset(pane,{anchors={0,-43,-4,0}})
    DFUI.StyleCharacterInset(inset)
    inset:Show()
    local strip=CreateFrame("Frame",nil,pane)
    strip:SetWidth(168)
    strip:SetHeight(35)
    strip:SetPoint("BOTTOMRIGHT",inset,"TOPRIGHT",-6,-1)
    strip:SetFrameLevel(inset:GetFrameLevel()+1)
    sprite(strip,"ARTWORK","decorleft",28,11,"BOTTOMLEFT","BOTTOMLEFT",0,0)
    sprite(strip,"ARTWORK","decorright",28,13,"BOTTOMRIGHT","BOTTOMRIGHT",0,0)
    local tabs={sidebarTab(strip,"属性",STATS),sidebarTab(strip,"称号",TITLES,"titles"),
        sidebarTab(strip,"装备管理器",GEAR,"gear")}
    local mode,offsets,rows,data=STATS,{0,0,0},{},{}
    local markers={}
    local selected,mask,pending=nil,{},nil
    local title=label(inset,"groupTitle")
    pane.dfHeading=title
    local titleArt=sprite(inset,"BORDER","title",169,TITLE_HEIGHT,"TOP","TOP",0,-TITLE_TOP)
    local titles={}
    local fallback=CreateFrame("Frame",nil,inset)
    fallback:SetAllPoints(inset)
    fallback:Hide()
    local fallbackText=label(fallback,"note")
    fallbackText:SetPoint("TOP",fallback,"TOP",0,-TITLE_LIST_TOP-4)
    fallbackText:SetText(DFUI.L("暂无可选称号"))
    local dropdown=PaperDollFrameTitlesDropdown
    if dropdown then
        dropdown:SetParent(fallback)
        dropdown:ClearAllPoints()
        dropdown:SetPoint("TOP",fallback,"TOP",0,-TITLE_LIST_TOP)
        HookScript(dropdown,"OnShow",function() fallbackText:Hide() end)
        HookScript(dropdown,"OnHide",function() fallbackText:Show() end)
    end
    local list=CreateFrame("Frame",nil,inset)
    -- Pooled rows have no anchors until draw has laid out the first page.
    list:Hide()
    -- 198 wide inset: 7 left + 169 content + 18 scrollbar (including gap) + 4 right.
    local width=169
    list:SetWidth(width)
    -- 空提示随列表和编辑器切换，不占用一行，也不接管鼠标。
    local emptyGear=CreateFrame("Frame",nil,list)
    emptyGear:SetAllPoints(list)
    emptyGear:Hide()
    sprite(emptyGear,"ARTWORK","gear",32,32,"CENTER","CENTER",0,23)
    emptyGear.heading=label(emptyGear,"groupTitle")
    emptyGear.heading:SetPoint("CENTER",emptyGear,"CENTER",0,-7)
    emptyGear.detail=label(emptyGear,"note")
    emptyGear.detail:SetPoint("CENTER",emptyGear,"CENTER",0,-28)
    local veil=listShadows(list)
    local scroll,editor,draw,refresh
    local note=label(inset,"note")
    note.warning=DFUI.tools.HelpButton(inset,nil,nil,"warning")
    note.warning:SetPoint("RIGHT",note,"LEFT",0,0)
    note.help=DFUI.tools.HelpButton(pane)
    -- The open sidebar toggle occupies the gap just left of the ornament.
    note.help:SetPoint("CENTER",CharacterHandsSlot,"TOP",0,29)
    -- Category headings are taller than values. Fit the last page from the bottom.
    local function maxOffset()
        local n=table.getn(data)
        if mode==TITLES then return math.max(0,n-14) end
        if mode==GEAR then return math.max(0,n-6) end
        local height=0
        for i=n,1,-1 do
            height=height+statHeight(data[i])
            if height>STAT_HEIGHT then return i end
        end
        return 0
    end
    local function scrollTo(value)
        local limit=maxOffset()
        offsets[mode]=math.min(limit,math.max(0,value))
        draw(limit)
    end
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel",function() scrollTo(offsets[mode]-arg1*2) end)
    scroll=DFUI.CreateMinimalScrollbar(inset,list,{
        slim=true,xOffset=18,scale=.65,topInset=4,botInset=4,arrowTopPad=0,arrowBotPad=0,
        onScrollDelta=function(n) scrollTo(offsets[mode]+n) end,
        onScrollAbs=function(ratio)
            scrollTo(math.floor(ratio*maxOffset()+.5))
        end})
    -- Narrow only the sidebar art. Keep its 16-unit drag target and arrow centers.
    scroll.track:SetWidth(6)
    scroll.thumb:SetWidth(6)
    scroll.thumb:SetHitRectInsets(-5,-5,0,0)
    scroll:Hide()
    local function choose(set)
        pending=nil
        selected=set
        for i=1,19 do
            if set then mask[i]=set.items[i]~=nil
            else mask[i]=i~=4 and i~=19 end
        end
    end
    local function changed()
        if not selected then return false end
        for i=1,19 do
            if mask[i]~=(selected.items[i]~=nil) then return true end
        end
        return false
    end
    local popouts
    local function updateSlots()
        local editing=editor:IsShown()
        local available=mode==GEAR and not (editing and editor.current)
        if available then popouts:Show() else popouts:Hide() end
        for _,mark in ipairs(markers) do
            if available and (selected or editing) and not mask[mark.ignoreID] then mark:Show()
            else mark:Hide() end
        end
        popouts:RefreshDraft()
    end
    local action=DFUI.CreateActionButton
    local equip=action(inset,88,"穿戴",function()
        if selected then E:Wear(selected) end
    end)
    equip:SetPoint("BOTTOM",inset,"BOTTOM",-47,12)
    local save=action(inset,88,"保存",function()
        if selected and not E.job then
            pending=selected
            StaticPopup_Show("DFUI_SAVE_EQUIPMENT_SET",selected.name)
        end
    end)
    save:SetPoint("BOTTOM",inset,"BOTTOM",47,12)
    local function explainDisabled(b,title)
        HookScript(b,"OnEnter",function()
            if not b.dfDisabled then return end
            local reason=E.job and "正在换装，请稍候。" or not selected and "请先选中一个套装。" or b.reason
            if reason then hint(b,title,reason) end
        end)
        HookScript(b,"OnLeave",leave)
        HookScript(b,"OnHide",leave)
    end
    explainDisabled(equip,"无法穿戴")
    explainDisabled(save,"无法保存")
    equip:Hide()
    save:Hide()
    StaticPopupDialogs.DFUI_SAVE_EQUIPMENT_SET={text="用当前装备覆盖「%s」？\n已勾选的空位会在穿戴时清空。",button1="保存",button2="取消",
        timeout=0,hideOnEscape=1,OnAccept=function()
            if not pending or pending~=selected or mode~=GEAR or not pane:IsVisible() or editor:IsShown() then return end
            pending=nil
            local set,err=E:Save(selected.name,mask,selected)
            if not set then DFUI.Inventory:Message(err) return end
            choose(set)
            refresh(set)
        end}
    local newButton
    local function edit(set)
        if E.job then return end
        choose(set)
        list:Hide()
        newButton:Hide()
        note.warning:SetHelp()
        note.help:SetHelp()
        note:Hide()
        equip:Hide()
        save:Hide()
        scroll:Hide()
        title:SetText(set and DFUI.L("编辑套装") or DFUI.L("新建套装"))
        title:Show()
        editor:Open(set)
        updateSlots()
    end
    editor=createEditor(inset,mask,updateSlots,function(saved,deleted)
        editor:Hide()
        if deleted then choose(nil) else choose(saved or selected) end
        refresh(saved)
    end)
    newButton=action(inset,180,"+ 新建套装",function() edit() end,25)
    popouts=DFUI.CreateEquipmentFlyout(pane,editor,function(id,toggle)
        if not popouts:IsVisible() or not (selected or editor:IsShown()) then return end
        if toggle then
            pending=nil
            mask[id]=not mask[id]
            updateSlots()
            if not editor:IsShown() then refresh() end
        end
        return mask[id],editor:IsShown() and editor or selected
    end)
    note:SetPoint("BOTTOM",newButton,"TOP",0,4)
    newButton:Hide()
    -- Keep the stock item buttons intact. Ignored slots have passive markers.
    for id,name in ipairs(E.slots) do
        local slot=_G["Character"..name.."Slot"]
        if slot then
            local mark=CreateFrame("Frame",nil,pane)
            mark:SetFrameLevel(slot:GetFrameLevel()+2)
            mark:SetPoint("TOPLEFT",slot,"TOPLEFT",0,0)
            mark:SetWidth(17)
            mark:SetHeight(17)
            mark:EnableMouse(false)
            mark.ignoreID=id
            mark.icon=mark:CreateTexture(nil,"OVERLAY")
            mark.icon:SetAllPoints(mark)
            mark.icon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
            mark:Hide()
            table.insert(markers,mark)
        end
    end
    -- Only refresh the hovered stat while rows are recycled.
    local tip=CreateFrame("Frame",nil,pane)
    tip:EnableMouse(false)
    tip:SetFrameLevel(pane:GetFrameLevel()+8)
    tip:SetWidth(comparisonWidth)
    tip.lines={}
    pane.dfComparison=tip
    tip:SetPoint("RIGHT",pane,"LEFT",-6,0)
    tip:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
    tip:SetBackdropColor(.06,.07,.09,.98)
    tip:SetBackdropBorderColor(.53,.51,.47,1)
    local tipTitle,body=label(tip,"groupTitle"),label(tip,"note")
    tip.title=tipTitle
    tip.tag=label(tip,"note")
    tip.tag:SetPoint("TOPRIGHT",tip,"TOPRIGHT",-13,-15)
    tipTitle:SetPoint("TOPLEFT",tip,"TOPLEFT",12,-13)
    tip.note=body
    if body.SetSpacing then body:SetSpacing(4) end
    body:SetWidth(comparisonWidth-26)
    body:SetJustifyH("LEFT")
    local function dismiss()
        tip.hover,tip.entry=nil,nil
        tip:Hide()
    end
    -- 只有悬停在实时资源行时才需要接收全团触发的资源事件。
    local resourceEvents={"UNIT_HEALTH","UNIT_MANA","UNIT_RAGE","UNIT_ENERGY","UNIT_FOCUS"}
    local watchingResources=false
    local function watchResources(active)
        if watchingResources==active then return end
        for _,ev in ipairs(resourceEvents) do
            if active then tip:RegisterEvent(ev) else tip:UnregisterEvent(ev) end
        end
        watchingResources=active
    end
    tip:SetScript("OnHide",function() watchResources(false) end)
    local function compare(d,current)
        tip.entry=d
        tip.expanded=d.direct or IsShiftKeyDown() and true or false
        if d.analysis.read then E:UpdateResource(d,current) end
        local lines=tip.expanded and d.analysis or d.summary
        local title=d.direct and DFUI.L(d.label) or d.label
        if d.analysis.read and tip.expanded then title=title.."上限" end
        local value=lines.value or d.value
        tipTitle:SetText(title.."   "..value)
        T.Apply(tipTitle,"groupTitle")
        if tipTitle:GetStringWidth()>comparisonWidth-26 then T.Apply(tipTitle,"groupTitle",nil,nil,T.dense) end
        layoutComparison(tip,lines)
        watchResources(not not d.analysis.read)
        tip:Show()
    end
    -- 1.12 has no modifier event. Only the visible tooltip polls Shift.
    tip:SetScript("OnUpdate",function()
        if tip.entry and not tip.entry.direct and tip.expanded~=(IsShiftKeyDown() and true or false) then compare(tip.entry) end
    end)
    tip:SetScript("OnEvent",function()
        if arg1=="player" and tip:IsVisible() and tip.entry and tip.entry.analysis.read then
            local a=tip.entry.analysis
            local current=a.read("player")
            if current~=a[1].value then compare(tip.entry,current) end
        end
    end)
    tip:Hide()
    -- Separate hit regions let the client switch tips without polling the cursor.
    local function gearTip(cell)
        local d=cell.metric
        tip.hover=d.label
        compare(d)
        if d.gear then
            -- Anchor outside the whole row so the list cannot cover the score.
            GameTooltip:SetOwner(cell:GetParent(),"ANCHOR_RIGHT")
            GameTooltip:SetText(DFUI.L("已穿戴装备"),1,.82,0)
            DFUI.ItemInfo:List(d.gear)
        end
    end
    local function leaveMetric()
        if tip.entry==this.metric then dismiss() end
        if GameTooltip:IsOwned(this:GetParent()) then GameTooltip:Hide() end
    end
    local function metricButton(r,right)
        local cell=CreateFrame("Button",nil,r)
        local side=right and "RIGHT" or "LEFT"
        cell:SetPoint(side,r,side,0,0)
        cell:SetWidth(right and math.ceil(width/2) or math.floor(width/2))
        cell:SetHeight(18)
        cell.nameText=label(cell,"note")
        cell.nameText:SetPoint("LEFT",cell,"LEFT",right and 7 or 10,0)
        cell.nameText:SetText(DFUI.L(right and "评分" or "平均"))
        cell.valueText=label(cell,"value")
        cell.valueText:SetPoint("RIGHT",cell,"RIGHT",-8,0)
        local hover=cell:CreateTexture(nil,"HIGHLIGHT")
        hover:SetTexture(DOLL.."hover.tga")
        hover:SetAllPoints(cell)
        hover:SetBlendMode("ADD")
        hover:SetAlpha(.4)
        cell:SetScript("OnEnter",function() gearTip(this) end)
        cell:SetScript("OnLeave",leaveMetric)
        cell:SetScript("OnHide",leaveMetric)
        return cell
    end
    local function drawMetric(cell,d)
        cell.metric=d
        local partial=d.gear and d.gear.count>0 and d.gear.count<d.gear.total
        local state=d.value=="—" and "disabled" or nil
        T.Apply(cell.valueText,"value",state)
        cell.valueText:SetText(partial and d.value.."*" or d.value)
        T.Apply(cell.nameText,"note")
        -- Keep a gap for localized labels and a three-digit partial average.
        local room=cell:GetWidth()-21
        if cell.nameText:GetStringWidth()+cell.valueText:GetStringWidth()>room then
            T.Apply(cell.nameText,"note",nil,nil,T.secondary)
            T.Apply(cell.valueText,"value",state,nil,T.dense)
            if cell.nameText:GetStringWidth()+cell.valueText:GetStringWidth()>room then
                T.Apply(cell.nameText,"note",nil,nil,T.small)
                T.Apply(cell.valueText,"value",state,nil,T.secondary)
            end
        end
        cell:Show()
        if tip.hover==d.label and MouseIsOver and MouseIsOver(cell) then gearTip(cell) end
    end
    local function rowClick()
        local d=this.data
        if not d or E.job then return end
        if d.group and arg1=="LeftButton" then
            E.db.statGroups=E.db.statGroups or {}
            E.db.statGroups[d.group]=not d.closed or nil
            refresh()
        elseif d.titleID then
            if arg1=="LeftButton" and not d.active and TitlesDropDown_ChangeTitle then
                TitlesDropDown_ChangeTitle(d.titleID)
            end
        elseif d.set then
            if arg1=="RightButton" then edit(d.set)
            else choose(d.set) refresh() end
        end
    end
    local function doubleClick()
        local d=this.data
        if d and d.set and arg1=="LeftButton" and not E.job then
            choose(d.set)
            E:Wear(d.set)
        end
    end
    local function drag()
        local d=this.data
        if d and d.set then E:Pickup(d.set) end
    end
    for i=1,math.floor(STAT_HEIGHT/18) do
        local r=CreateFrame("Button",nil,list)
        r.nameText=label(r,"rowMain")
        r.valueText=label(r,"rowSub")
        r.fold=sprite(r,"ARTWORK","forward",14,14,"RIGHT","RIGHT",-17,0)
        r.accent=r:CreateTexture(nil,"ARTWORK")
        r.accent:SetTexture(1,.85,.5,.9)
        r.accent:SetWidth(2)
        r.accent:SetPoint("TOPLEFT",r,"TOPLEFT",0,-1)
        r.accent:SetPoint("BOTTOMLEFT",r,"BOTTOMLEFT",0,1)
        r.stripe=r:CreateTexture(nil,"BACKGROUND")
        r.stripe:SetPoint("CENTER",r,"CENTER",0,0)
        r.selection=r:CreateTexture(nil,"BORDER")
        r.selection:SetTexture(DOLL.."selected.tga")
        r.selection:SetAllPoints(r)
        r.selection:SetBlendMode("ADD")
        r.selection:SetAlpha(.4)
        r.icon=r:CreateTexture(nil,"ARTWORK")
        r.icon:SetWidth(36)
        r.icon:SetHeight(36)
        r.icon:SetPoint("LEFT",r,"LEFT",4,0)
        r.check=r:CreateTexture(nil,"OVERLAY")
        r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        r.check:SetVertexColor(.35,1,.5)
        r.check:SetWidth(20)
        r.check:SetHeight(20)
        if i<=6 then
            r.edit=iconButton(r,22)
            r.edit.icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
            DFUI.ItemArt.Icon(r.edit.icon)
            r.edit:SetPoint("RIGHT",r,"RIGHT",-4,0)
            r.edit.row=r
            r.edit:SetScript("OnEnter",function() hint(this,"编辑套装","修改名称、图标或删除套装") end)
            r.edit:SetScript("OnLeave",leave)
            r.edit:SetScript("OnHide",leave)
            r.edit:SetScript("OnClick",function()
                local d=this.row.data
                if d and d.set and not E.job then edit(d.set) end
            end)
            DFUI.GuardPanelPress(r.edit,function(b) return b.row.data and b.row.data.set end)
        end
        r.hover=r:CreateTexture(nil,"HIGHLIGHT")
        r.hover:SetAllPoints(r)
        r.hover:SetBlendMode("ADD")
        r:RegisterForClicks("LeftButtonUp","RightButtonUp")
        r:RegisterForDrag("LeftButton")
        r:SetScript("OnDragStart",drag)
        r:SetScript("OnClick",rowClick)
        r:SetScript("OnDoubleClick",doubleClick)
        r:SetScript("OnEnter",function()
            local d=this.data
            if d and d.titleID and not d.active then
                this.valueText:SetText(DFUI.L("可切换"))
                this.valueText:SetTextColor(.6, .85, 1)
            end
            if d and d.analysis then
                tip.hover=d.label
                compare(d)
            else showDetail(this) end
        end)
        r:SetScript("OnLeave",function()
            dismiss()
            if this.data and this.data.titleID and not this.data.active then this.valueText:SetText("") end
            leave()
        end)
        r:SetScript("OnHide",leave)
        DFUI.GuardPanelPress(r,function(b)
            local d=b.data
            if d then return mode,d.set,d.group,d.titleID,d.label end
        end)
        rows[i]=r
    end
    draw=function(limit)
        tip:Hide()
        local off=offsets[mode]
        local height=mode==STATS and STAT_HEIGHT or (mode==TITLES and 308 or 264)
        list:ClearAllPoints()
        list:SetPoint("TOPLEFT",inset,"TOPLEFT",7,mode==STATS and -5 or (mode==TITLES and -TITLE_LIST_TOP or -6))
        list:SetHeight(height)
        local used,full=0,false
        if mode==STATS and off>0 then list.topShadow:Show() else list.topShadow:Hide() end
        if mode==STATS and off<limit then list.bottomShadow:Show() else list.bottomShadow:Hide() end
        for i,r in ipairs(rows) do
            local d=data[off+i]
            local h=d and mode==STATS and statHeight(d) or (mode==TITLES and 22 or 44)
            if GameTooltip:IsOwned(r) then GameTooltip:Hide() end
            if r.averageCell and r.averageCell.metric and (full or not d or not d.gear or used+h>height) then
                r.averageCell:Hide()
                r.scoreCell:Hide()
                r.divider:Hide()
                r.averageCell.metric,r.scoreCell.metric=nil,nil
                r:EnableMouse(true)
            end
            if full or not d or used+h>height then
                full=true
                r.data=nil
                r:Hide()
            else
                r.data=d
                r:SetWidth(width)
                r:SetHeight(h)
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT",list,"TOPLEFT",0,-used)
                used=used+h
                r.nameText:ClearAllPoints()
                r.valueText:ClearAllPoints()
                -- Rows are reused for group headings, stats and equipment sets.
                local heading=d.value==nil
                if d.group then
                    if d.closed then r.fold:SetTexCoord(0,1,0,1)
                    else r.fold:SetTexCoord(0,1,1,1,0,0,1,0) end
                    r.fold:Show()
                else r.fold:Hide() end
                r.icon:Hide()
                r.check:Hide()
                if r.edit then r.edit:Hide() end
                local statLine=mode==STATS and not heading
                r.stripe:SetWidth(statLine and 157 or width)
                r.stripe:SetHeight(h)
                r.hover:SetTexture(DOLL.."hover.tga")
                local chosen=(d.set and selected==d.set) or (d.titleID and d.active)
                rowRoles(r,mode==STATS,heading,chosen)
                if d.analysis and not d.gear and tip.hover==d.label and MouseIsOver and MouseIsOver(r) then
                    compare(d)
                end
                r.hover:SetAlpha((heading or chosen) and 0 or .4)
                if chosen then
                    r.selection:Show()
                    r.accent:Show()
                else
                    r.selection:Hide()
                    r.accent:Hide()
                end
                if d.titleID and d.active then
                    r.valueText:SetTextColor(.4, 1, .4)
                    r.check:ClearAllPoints()
                    r.check:SetPoint("RIGHT",r.valueText,"LEFT",0,0)
                    r.check:Show()
                elseif statLine and d.value=="—" then r.valueText:SetTextColor(T.Color("value","disabled")) end
                if d.set then
                    setOutfitIcon(r.icon,d.set.icon)
                    r.icon:Show()
                    r.edit:Show()
                    r.stripe:SetTexture(DOLL.."card.tga")
                    r.stripe:SetAlpha(.75)
                    r.nameText:SetPoint("LEFT",r,"LEFT",46,8)
                    r.valueText:SetPoint("LEFT",r,"LEFT",46,-9)
                    r.nameText:SetText(DFUI.TruncateToWidth(d.label,width-74,r.nameText))
                    r.valueText:SetText(d.value)
                    if d.lost>0 then r.valueText:SetTextColor(1, .4, .4)
                    elseif d.active then
                        r.check:ClearAllPoints()
                        r.check:SetPoint("BOTTOMRIGHT",r.icon,"BOTTOMRIGHT",3,-3)
                        r.check:Show()
                        r.valueText:SetTextColor(.4, 1, .4)
                    end
                elseif heading then
                    r.stripe:SetTexture(DOLL.."title.tga")
                    r.stripe:SetAlpha(1)
                    r.nameText:SetText(statTitles[d.group] or d.label)
                    r.nameText:SetPoint("CENTER",r.stripe,"CENTER",0,1)
                    r.valueText:SetText("")
                elseif statLine and d.gear then
                    r.stripe:SetTexture(DOLL.."itemlevel.tga")
                    r.stripe:SetAlpha(.4)
                    r.nameText:SetText("")
                    r.valueText:SetText("")
                    r:EnableMouse(false)
                    if not r.averageCell then
                        r.averageCell=metricButton(r,false)
                        r.scoreCell=metricButton(r,true)
                        r.divider=r:CreateTexture(nil,"ARTWORK")
                        r.divider:SetTexture(.75,.64,.43,.5)
                        r.divider:SetWidth(1)
                        r.divider:SetHeight(12)
                        r.divider:SetPoint("CENTER",r,"CENTER",0,0)
                    end
                    r.divider:Show()
                    drawMetric(r.averageCell,d)
                    drawMetric(r.scoreCell,d.score)
                else
                    r.stripe:SetTexture(DOLL.."line.tga")
                    if mode==STATS then r.stripe:SetAlpha(d.striped and .3 or 0)
                    else r.stripe:SetAlpha(math.mod(off+i,2)==0 and .1 or 0) end
                    r.nameText:SetPoint("LEFT",r,"LEFT",11,0)
                    r.valueText:SetPoint("RIGHT",r,"RIGHT",-8,0)
                    r.valueText:SetText(d.value)
                    local available=statLine and width-23-r.valueText:GetStringWidth() or d.titleID and 104 or 117
                    r.nameText:SetText(DFUI.TruncateToWidth(d.label,available,r.nameText))
                end
                r:Show()
            end
        end
        -- Keep the bottom fade on the last visible row even when a heading wraps.
        if not tip:IsShown() then tip.hover,tip.entry=nil,nil end
        veil:SetHeight(math.max(1,used))
        list:Show()
        if limit>0 then
            scroll:Show()
            scroll.UpdateThumb(off,limit,table.getn(data)-limit,table.getn(data))
        else scroll:Hide() end
    end
    local scanning
    refresh=function(saved)
        if editor:IsShown() then return end
        updateSlots()
        emptyGear:Hide()
        title:Hide()
        titleArt:Hide()
        fallback:Hide()
        equip:Hide()
        save:Hide()
        note.warning:SetHelp()
        if mode==GEAR then
            note.help:SetHelp(DFUI.L("装备管理器"),DFUI.L("按住 Alt 悬停装备槽可临时展开，点击槽旁箭头可固定展开。单击选中套装，双击穿戴，右键编辑名称和图标。在展开列表中忽略或恢复部位，点击保存更新套装内容，拖到动作条可创建或复用角色宏。"))
        else note.help:SetHelp() end
        note:Hide()
        if mode==STATS then
            if scanning then
                title:Show()
                title:SetText(DFUI.L("正在读取装备…"))
                list:Hide()
                scroll:Hide()
                newButton:Hide()
                return
            end
            data=E:Stats()
            local n=0
            for _,d in ipairs(data) do
                if d.value==nil then n=0
                else n=n+1 d.striped=math.mod(n,2)==0 end
            end
            newButton:Hide()
        elseif mode==TITLES then
            title:SetText(DFUI.L("称号"))
            title:Show()
            titleArt:Show()
            data=titles
            if table.getn(titles)==0 then
                fallback:Show()
                if dropdown and dropdown:IsShown() then fallbackText:Hide() else fallbackText:Show() end
            end
            newButton:Hide()
        else
            data=setRows()
            newButton:ClearAllPoints()
            newButton:SetPoint("BOTTOM",inset,"BOTTOM",0,43)
            newButton:Show()
            newButton:SetEnabledDF(not E.job and not E.invalidSets)
            local current
            for i,d in ipairs(data) do
                if d.set==selected then current=d end
                if saved and d.set==saved then offsets[GEAR]=i-1 end
            end
            equip:Show()
            save:Show()
            equip.reason=current and current.lost>0 and "背包和身上缺少套装所需的装备。" or "已穿戴这套装备。"
            save.reason="装备和保存部位均未变化。"
            equip:SetEnabledDF(not E.job and current and not current.active and current.lost==0)
            save:SetEnabledDF(not E.job and current and (not current.active or changed()))
            if data[1] then
                if selected and changed() then note:SetText(DFUI.L("部位已修改，点击保存生效"))
                elseif current and current.lost>0 and not E.job then
                    note:SetText("|cffff6666"..string.format(DFUI.L("缺少 %d 件，无法穿戴"),current.lost).."|r")
                    note.warning:SetHelp(DFUI.L("无法穿戴"),DFUI.L("请先找回缺少的装备，或核对套装内容后重新保存。"))
                else note:SetText("") end
                note:Show()
            end
            if E.job then
                note:SetText(DFUI.L("正在换装…"))
                note:Show()
            elseif not data[1] then
                emptyGear.heading:SetText(E.invalidSets and DFUI.L("套装数据异常") or DFUI.L("尚未保存套装"))
                emptyGear.detail:SetText(E.invalidSets and DFUI.L("已暂停套装操作，原存档保留") or DFUI.L("用当前装备创建第一套"))
                emptyGear:Show()
            end
        end
        scrollTo(offsets[mode])
    end
    local function selectPage(page)
        mode=page
        title:ClearAllPoints()
        if mode==TITLES then title:SetPoint("CENTER",titleArt,"CENTER",0,0)
        else title:SetPoint("TOP",inset,"TOP",0,-7) end
        choose(nil)
        editor:Hide()
        for i,tab in ipairs(tabs) do tab:SetSelected(mode==i) end
        refresh()
    end
    for i,tab in ipairs(tabs) do
        local page=i
        tab:SetScript("OnClick",function() selectPage(page) end)
    end

    -- Reserve room through the 1.12 panel manager, without resizing the stock
    -- frame (its equipment, pet, skill and reputation anchors share that frame).
    local info=UIPanelWindows and UIPanelWindows.CharacterFrame
    local originalWidth=info and info.width
    local function reserve(active,open)
        local dual=ReputationFrame:IsVisible() or SkillFrame:IsVisible()
        local shell=dual and LEFT+WIDTH or active and (open and LEFT+WIDTH or LEFT) or nil
        sizeBackground(shell,HEIGHT)
        if not info then return end
        -- Preserve the native horizontal margins around the 338-unit paper doll.
        local width=originalWidth
        if dual or (active and open) then width=(originalWidth or CharacterFrame:GetWidth())+WIDTH end
        if info.width==width then return end
        info.width=width
        if CharacterFrame:IsVisible() and UpdateUIPanelPositions then UpdateUIPanelPositions() end
    end
    -- Keep the toggle over the right equipment column in both window widths.
    local toggle=CreateFrame("Button",nil,PaperDollFrame)
    metalButton(toggle,"back",13)
    toggle:SetFrameLevel(bg:GetFrameLevel()+4)
    toggle:SetScript("OnEnter",function() hint(toggle,toggle.tabName) end)
    toggle:SetScript("OnLeave",leave)
    toggle:SetScript("OnHide",leave)
    local function sync()
        local open=not E.db.collapsed and not (OutfitterFrame and OutfitterFrame:IsVisible())
        toggle.currentType=open and "minimize" or "maximize"
        toggle.tabName=open and "收起详情" or "展开属性、称号与换装"
        toggle.icon:SetTexture(DOLL..(open and "back" or "forward")..".tga")
        toggle:ClearAllPoints()
        if open then toggle:SetPoint("CENTER",left,"TOPRIGHT",12,-37)
        else toggle:SetPoint("CENTER",CharacterHandsSlot,"TOP",0,29) end
        reserve(PaperDollFrame:IsVisible(),open)
        if open then pane:Show() else pane:Hide() end
    end
    toggle:SetScript("OnClick",function()
        if OutfitterFrame and OutfitterFrame:IsVisible() then
            E.db.collapsed=false
            OutfitterFrame:Hide()
        else E.db.collapsed=not E.db.collapsed end
        sync()
    end)
    if OutfitterFrame then
        HookScript(OutfitterFrame,"OnShow",sync)
        HookScript(OutfitterFrame,"OnHide",sync)
    end
    for _,page in ipairs({ReputationFrame,SkillFrame}) do
        HookScript(page,"OnShow",sync)
        HookScript(page,"OnHide",sync)
    end
    HookScript(PaperDollFrame,"OnShow",sync)
    HookScript(PaperDollFrame,"OnHide",function()
        reserve(false,false)
    end)
    local retries,waited=0,0
    local auraRetries,auraWait=0,0
    local weaponCheck,mainTime,offTime=0,nil,nil
    local function enchantChanged()
        local main,mainMS,_,off,offMS=GetWeaponEnchantInfo()
        mainMS,offMS=main and mainMS or 0,off and offMS or 0
        -- Ignore normal timer countdown. Catch removal, application and
        -- refresh even when a client omits UNIT_INVENTORY_CHANGED.
        local changed=mainTime and ((mainTime>0 and mainMS==0) or (offTime>0 and offMS==0)
            or mainMS>mainTime or offMS>offTime)
        mainTime,offTime=mainMS,offMS
        return changed
    end
    local preparing,opened
    local function resetBonuses()
        preparing=nil
        E.bonuses=nil
        retries,waited=0,0
        if GetWeaponEnchantInfo then enchantChanged() end
    end
    local function scanSlot()
        if not preparing then
            preparing={seen={},id=1}
            if GetWeaponEnchantInfo then enchantChanged() end
        end
        E:PrepareBonuses(preparing,preparing.id)
        if preparing.id==19 then
            -- A pending result uses the existing bounded retry path on screen.
            if scanning then E.bonuses=preparing.result end
            preparing=nil
            return true
        end
        preparing.id=preparing.id+1
    end
    DFUI:PreparePanel(function()
        if opened or E.db.collapsed or E.job or pane:IsVisible() then return true end
        return scanSlot()
    end)
    local dirty,elapsed=false,0
    local function fillStats()
        if not scanning then return true end
        if scanSlot() then
            scanning=nil
            if mode==STATS then
                dirty,elapsed=false,0
                refresh()
            end
            return true
        end
    end
    pane:SetScript("OnShow",function()
        -- 每次打开都会重读当前光环。隐藏时不订阅每个单位的光环事件。
        pane:RegisterEvent("UNIT_AURA")
        local changed=GetWeaponEnchantInfo and enchantChanged()
        if changed or (not preparing and not E:GearMatches()) then resetBonuses() end
        scanning=mode==STATS and not E.bonuses and not E.job and not opened
            and DFUI:StagePanel(pane,fillStats)
        if not scanning then preparing=nil end
        opened=true
        E.statAuras,E.statTalents=nil,nil
        auraRetries,auraWait=0,0
        -- PaperDollFrame's equipment scan can already have queued this refresh.
        dirty,elapsed=false,0
        selectPage(mode)
    end)
    pane:SetScript("OnHide",function()
        pane:UnregisterEvent("UNIT_AURA")
        popouts:Hide()
        if scanning then opened,scanning=nil,nil end
        dismiss()
        list:Hide()
        scroll:Hide()
        editor:Hide()
        pending=nil
    end)
    E.onLevels=function()
        if pane:IsVisible() and mode==STATS then dirty=true end
    end
    E.onChanged=function()
        resetBonuses()
        if pane:IsVisible() then
            if E.job then
                equip:SetEnabledDF(false)
                save:SetEnabledDF(false)
                newButton:SetEnabledDF(false)
                if mode==GEAR and not editor:IsShown() then
                    emptyGear:Hide()
                    note.warning:SetHelp()
                    note:SetText(DFUI.L("正在换装…"))
                    note:Show()
                end
            else
                dirty=true
            end
        end
    end
    for _,ev in ipairs({"UNIT_INVENTORY_CHANGED","UNIT_STATS","UNIT_ATTACK","UNIT_ATTACK_POWER",
        "UNIT_ATTACK_SPEED","UNIT_RANGED_ATTACK_POWER","UNIT_DAMAGE","UNIT_RANGEDDAMAGE","UNIT_RESISTANCES",
        "UNIT_LEVEL","UNIT_MAXHEALTH","UNIT_MAXMANA","UNIT_MAXRAGE","UNIT_MAXENERGY","UNIT_DISPLAYPOWER","SKILL_LINES_CHANGED",
        "PLAYER_AURAS_CHANGED","PLAYER_DAMAGE_DONE_MODS","PLAYER_TARGET_CHANGED","UPDATE_SHAPESHIFT_FORM",
        "CHARACTER_POINTS_CHANGED","SPELLS_CHANGED","BAG_UPDATE"}) do
        pane:RegisterEvent(ev)
    end
    pane:RegisterEvent("CHAT_MSG_ADDON")
    pane:RegisterEvent("PLAYER_ENTERING_WORLD")
    pane:SetScript("OnEvent",function()
        if event=="CHAT_MSG_ADDON" then
            if arg1=="TWT_TITLES" then
                local nextTitles=titleRows(arg2)
                if nextTitles then
                    titles=nextTitles
                    if mode==TITLES and pane:IsVisible() then refresh() end
                end
            end
            return
        end
        if event=="PLAYER_ENTERING_WORLD" or (event=="UNIT_INVENTORY_CHANGED" and arg1=="player") then
            -- Hidden panels only invalidate. Do not scan during login or combat.
            preparing,E.bonuses=nil,nil
        end
        if not pane:IsVisible() then return end
        if string.sub(event,1,5)=="UNIT_" and arg1~="player" then return end
        -- Keep the other tabs' cached stats current without rescanning gear on every aura.
        if event=="PLAYER_TARGET_CHANGED" and not E.hasTargetBonus then return end
        if event=="PLAYER_AURAS_CHANGED" or event=="PLAYER_DAMAGE_DONE_MODS" or event=="UNIT_AURA" then
            E.statAuras=nil
            auraRetries,auraWait=0,0
        elseif event=="CHARACTER_POINTS_CHANGED" or event=="SPELLS_CHANGED" or event=="UNIT_LEVEL" then
            E.statTalents=nil
        end
        if event=="BAG_UPDATE" then
            if mode~=GEAR then return end
        elseif event=="UNIT_INVENTORY_CHANGED" then resetBonuses()
        elseif mode~=STATS then return end
        dirty=true
    end)
    pane:SetScript("OnUpdate",function()
        if E.job then return end
        if mode==STATS and GetWeaponEnchantInfo then
            weaponCheck=weaponCheck+arg1
            if weaponCheck>=.5 then
                weaponCheck=0
                if enchantChanged() then resetBonuses() dirty=true end
            end
        end
        if mode==STATS and E.statAuras and E.statAuras.pending and auraRetries<4 then
            auraWait=auraWait+arg1
            if auraWait>=.35*2^auraRetries then
                auraRetries,auraWait=auraRetries+1,0
                E.statAuras=nil
                dirty=true
            end
        end
        if mode==STATS and E.bonuses and E.bonuses.pending and retries<4 then
            waited=waited+arg1
            if waited>=.35*2^retries then
                retries,waited=retries+1,0
                E.bonuses=nil
                dirty=true
            end
        end
        if not dirty then return end
        elapsed=elapsed+arg1
        if elapsed>=.15 then
            dirty,elapsed=false,0
            refresh()
        end
    end)
    sync()
    if pane:IsVisible() then
        pane:RegisterEvent("UNIT_AURA")
        selectPage(mode)
    end
end

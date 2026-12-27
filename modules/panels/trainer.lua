setfenv(1, DFUI:GetEnv())

local TEX = DFUI:GetInfoOrCons("tex")

local T = DFUI.Typography
local LIST_HEIGHT, ROW_HEIGHT, HEADER_HEIGHT = 330, 47, 25
local GROUP_INDENT, MAX_ROW_GAP = 10, 3

-- 本机 Spell.dbc 12908、12758 都指向 SpellIcon 1 (Icons\Temp)。
-- 仅在缺图时使用对应成品的图标，其他配方退回所属专业图标。
local recipeIcons = {
    ["地精龙枪"]="Spell_Fire_FlameBolt", ["Goblin Dragon Gun"]="Spell_Fire_FlameBolt",
    ["地精火箭头盔"]="INV_Helmet_49", ["Goblin Rocket Helmet"]="INV_Helmet_49",
}
local function serviceIcon(id, name)
    local icon = GetTrainerServiceIcon(id)
    if type(icon)=="string" and icon~="" then
        local path = string.lower(string.gsub(icon, "/", "\\"))
        if path~="interface\\icons\\temp" and path~="interface\\icons\\temp.blp" and path~="temp" then
            return icon
        end
    end
    local replacement = recipeIcons[name]
    if not replacement and IsTradeskillTrainer() then
        local skill = GetTrainerServiceSkillReq(id)
        local key = type(DFUI.SkillLineNames)=="table" and DFUI.SkillLineNames[skill]
        if key and type(DFUI.SkillLineIcons)=="table" then replacement = DFUI.SkillLineIcons[key] end
        if not replacement and key=="Engineering" then replacement="Trade_Engineering" end
    end
    return "Interface\\Icons\\"..(replacement or "INV_Misc_QuestionMark")
end

DFUI:NewDefaults("Trainer", {
    enabled = {true},
})

local initialized
DFUI:NewMod("Trainer", 5, function()
    -- Both the lazy loader and the login command outlive this initializer.
    if initialized then return end
    -- 原生滑杆继续驱动 FauxScrollFrame，外观与交互交给巨龙滚动条。
    local function hideSlider(bar)
        bar._dfScrollSkinned=true
        bar:SetAlpha(0)
        bar:EnableMouse(false)
        for _,suffix in ipairs({"ScrollUpButton","ScrollDownButton"}) do
            local arrow=getglobal(bar:GetName()..suffix)
            arrow._dfScrollSkinned=true
            arrow:EnableMouse(false)
        end
    end

    local function place(region, point, parent, edge, x, y)
        region:ClearAllPoints()
        region:SetPoint(point, parent, edge, x, y)
    end

    -- 10.1 TrainerTextures，FileDataID 404984。以下边界为 512 图集内的像素。
    local function art(texture, width, top, bottom)
        texture:SetTexture(TEX.."panels\\df\\trainer.blp")
        texture:SetTexCoord(1/512, (width+1)/512, top/512, bottom/512)
    end

    local function hideTip()
        if this.dfTrainer then this.dfTrainer.hovered=nil end
        if GameTooltip:IsOwned(this) then GameTooltip:Hide() end
    end

    local function plainText(text)
        local plain=string.gsub(text,"|c%x%x%x%x%x%x%x%x","")
        return (string.gsub(plain,"|r",""))
    end

    local function tipContains(lines,text)
        local needle=plainText(text)
        for i=1,lines do
            local fs=getglobal("GameTooltipTextLeft"..i)
            if fs and string.find(plainText(fs:GetText() or ""),needle,1,true) then return true end
        end
    end

    local function showTip(btn)
        local row, id = btn.dfTrainer, btn:GetID()
        if not id or id<1 or id>GetNumTrainerServices() then return end
        local name, rank, kind = GetTrainerServiceInfo(id)
        if not name or name~=row.name or rank~=row.rank or kind~=row.kind then return end
        if kind=="header" and not row.cut then return end
        GameTooltip:SetOwner(btn,"ANCHOR_RIGHT",35,0)
        GameTooltip:ClearLines()
        -- 与原生详情图标相同的提示接口。传悬停服务号，绝不改变选择。
        if kind~="header" then GameTooltip:SetTrainerService(id) end
        local lines = GameTooltip:NumLines() or 0
        if lines==0 then
            GameTooltip:SetText(name..row.suffix,1,.82,0,1,true)
        end
        if kind~="header" then
            if lines>0 and row.cut and not tipContains(lines,name..row.suffix) then
                GameTooltip:AddLine(name..row.suffix,1,.82,0,true)
            end
            if row.note~="" and not tipContains(lines,row.note) then
                local r,g,b = row.state:GetTextColor()
                GameTooltip:AddLine(row.note,r,g,b,true)
            end
            if row.reason and row.reason~=row.note and not tipContains(lines,row.reason) then
                GameTooltip:AddLine(row.reason,1,.4,.4,true)
            end
            -- 部分服务的独立介绍不在法术提示内。
            local desc = GetTrainerServiceDescription(id)
            if desc and desc~="" and plainText(desc)~=row.note and not tipContains(lines,desc) then
                GameTooltip:AddLine(desc,1,1,1,true)
            end
        end
        GameTooltip:Show()
    end

    -- 与两版客户端 ClassTrainer_SetSelection 的人物点数和专业名额判断一致。
    local function hasPoints(cp1,cp2)
        if (cp2 or 0)>0 then
            local _,slots=UnitCharacterPoints("player")
            return (slots or 0)>=cp2
        end
        if (cp1 or 0)>0 then
            local points=UnitCharacterPoints("player")
            return (points or 0)>=cp1
        end
        return true
    end

    local function requirements(id,kind,blocked)
        if kind=="used" then return USED,false end
        local parts, missing = {}, false
        local function add(text,met)
            -- 原生格式串内嵌颜色。先去掉控制码，避免测宽截断时留下半个 |c 标记。
            if not met then missing=true end
            table.insert(parts,plainText(text))
        end
        local level = GetTrainerServiceLevelReq(id)
        if level and level>1 then
            local _,pet = IsTrainerServiceLearnSpell(id)
            add(format(pet and TRAINER_PET_LEVEL or TRAINER_REQ_LEVEL,level),
                (UnitLevel(pet and "pet" or "player") or 0)>=level)
        end
        local skill,need,met = GetTrainerServiceSkillReq(id)
        if skill and need then add(format(TRAINER_REQ_SKILL_RANK,skill,need),met) end
        for j=1,GetTrainerServiceNumAbilityReq(id) or 0 do
            local ability,known=GetTrainerServiceAbilityReq(id,j)
            if ability then add(format(TRAINER_REQ_ABILITY,ability),known) end
        end
        local step,known = GetTrainerServiceStepReq(id)
        if step then add(format(TRAINER_REQ_ABILITY,step),known) end
        if table.getn(parts)>0 then return REQUIRES_LABEL.." "..table.concat(parts,", "),missing or blocked or kind=="unavailable" end
        if blocked or kind=="unavailable" then return UNAVAILABLE,true end
        return AVAILABLE,false
    end

    -- 1.12 的 SmallMoneyFrame 默认是玩家钱包。仅允许已绑定的服务标价触发 OnShow。
    local function newPrice(btn,index)
        local money = CreateFrame("Frame","DFUI_TrainerPrice"..index,btn,"SmallMoneyFrameTemplate")
        money:Hide()
        money:UnregisterAllEvents()
        money:SetScript("OnShow",function() MoneyFrame_SetType("STATIC") end)
        money:SetPoint("TOPRIGHT",btn,"TOPRIGHT",5,-7)
        return money
    end

    local function setPrice(money, price, cash)
        if not price or price<=0 then
            money:Hide()
            money:SetWidth(1)
            money.staticMoney=0
            return 0
        end
        local key = money:GetName()
        money.staticMoney=price
        money:Show()
        MoneyFrame_Update(key,price)
        if cash<price then SetMoneyFrameColor(key,1,.2,.2) else SetMoneyFrameColor(key,1,1,1) end
        return money:GetWidth()
    end

    -- “全部”和分类共用专业配方的加减号，点击继续交给原生按钮。
    local function newToggle(btn,edge,x)
        local arrow=btn:CreateTexture(nil,"ARTWORK")
        arrow:SetWidth(22)
        arrow:SetHeight(16)
        arrow:SetPoint(edge,btn,edge,x,0)
        local glow=btn:CreateTexture(nil,"HIGHLIGHT")
        glow:SetAllPoints(arrow)
        glow:SetBlendMode("ADD")
        return {arrow=arrow,arrowGlow=glow}
    end

    local function setToggle(toggle,expanded)
        local state=expanded and "collapse" or "expand"
        if toggle.stateName==state then return end
        toggle.stateName=state
        local path=TEX.."panels\\df\\professions\\recipe\\"..state..".tga"
        toggle.arrow:SetTexture(path)
        toggle.arrowGlow:SetTexture(path)
        return true
    end

    local function newRow(btn,index)
        local row=newToggle(btn,"RIGHT",-10)
        row.header=DFUI.CreatePanelRowHeader(btn,HEADER_HEIGHT)
        row.money=newPrice(btn,index)
        btn.dfTrainer=row
        row.icon=btn:CreateTexture(nil,"ARTWORK")
        row.icon:SetPoint("LEFT",btn,"LEFT",6,0)
        row.icon:SetWidth(36)
        row.icon:SetHeight(36)
        row.state=T.Apply(btn:CreateFontString(nil,"OVERLAY"),"rowSub")
        row.state:SetPoint("LEFT",btn,"LEFT",48,-9)
        row.state:SetJustifyH("LEFT")
        row.bg=btn:CreateTexture(nil,"BACKGROUND")
        art(row.bg,293,337,384)
        row.bg:SetAllPoints(btn)
        row.hover=btn:CreateTexture(nil,"HIGHLIGHT")
        art(row.hover,293,386,433)
        row.hover:SetAllPoints(btn)
        row.hover:SetBlendMode("ADD")
        row.selected=btn:CreateTexture(nil,"OVERLAY")
        art(row.selected,293,435,482)
        row.selected:SetAllPoints(btn)
        row.selected:SetBlendMode("ADD")
        HookScript(btn,"OnEnter",function() row.hovered=true showTip(btn) end)
        HookScript(btn,"OnLeave",hideTip)
        HookScript(btn,"OnHide",hideTip)
        DFUI.GuardPanelPress(btn,function()
            local id=btn:GetID()
            return id,GetTrainerServiceInfo(id)
        end)
        return row
    end

    local function bindRow(btn,index,width,selected,cash,firstHeader,top)
        local row=btn.dfTrainer or newRow(btn,index)
        local key,id=btn:GetName(),btn:GetID()
        local name,rank,kind,expanded=GetTrainerServiceInfo(id)
        row.name,row.rank,row.kind=name,rank,kind
        name=name or UNKNOWN
        local header=kind=="header"
        -- 锚到列表而非上一行，跨分类复用时不累加缩进，标价和选中边缘仍对齐。
        local inset=not header and firstHeader and id>firstHeader and GROUP_INDENT or 0
        if row.inset~=inset or row.top~=top then
            place(btn,"TOPLEFT",ClassTrainerListScrollFrame,"TOPLEFT",inset,-top)
            row.inset,row.top=inset,top
        end
        width=width-inset
        row.reason=nil
        -- 原生按钮离开时按 r/g/b 还原等级颜色，不能残留上一个服务的颜色。
        btn.r,btn.g,btn.b=T.Color("rowSub")
        btn:SetWidth(width)
        btn:SetHeight(header and HEADER_HEIGHT or ROW_HEIGHT)
        -- 每次原生刷新都重新指定加减号、等级及文字颜色，复用行时同步覆盖。
        btn:SetNormalTexture("")
        getglobal(key.."Highlight"):SetTexture("")
        local price,blocked
        if header then
            for _,part in ipairs(row.header) do part:Show() end
            setToggle(row,expanded)
            row.arrow:Show()
            row.arrowGlow:Show()
            row.bg:Hide()
            row.icon:Hide()
            row.state:Hide()
            row.note=""
        else
            for _,part in ipairs(row.header) do part:Hide() end
            row.arrow:Hide()
            row.arrowGlow:Hide()
            row.bg:Show()
            row.icon:SetTexture(serviceIcon(id,name))
            if kind~="used" then
                local cp1,cp2
                price,cp1,cp2=GetTrainerServiceCost(id)
                blocked=not hasPoints(cp1,cp2)
                if blocked and (cp2 or 0)>0 and LEVEL_UP_SKILL_POINTS_P1 then
                    local _,slots=UnitCharacterPoints("player")
                    row.reason=format(LEVEL_UP_SKILL_POINTS_P1,slots or 0)
                elseif blocked then row.reason=UNAVAILABLE
                elseif price and price>cash then row.reason=ERR_NOT_ENOUGH_MONEY end
            end
            local disabled=kind=="unavailable" or blocked or false
            local tint=disabled and .55 or 1
            row.bg:SetVertexColor(tint,tint,tint)
            row.icon:SetDesaturated(disabled)
            row.icon:Show()
            local text,missing=requirements(id,kind,blocked)
            row.note=text
            row.state:SetText(DFUI.TruncateToWidth(text,width-56,row.state))
            if missing then row.state:SetTextColor(1,.4,.4)
            elseif kind=="used" then row.state:SetTextColor(unpack(T.light))
            else row.state:SetTextColor(T.Color("rowSub")) end
            row.state:Show()
        end
        if header then
            row.selected:Hide()
            row.hover:Hide()
        elseif selected==id then
            row.selected:Show()
            row.hover:Hide()
        else
            row.selected:Hide()
            row.hover:Show()
        end
        local costWidth=setPrice(row.money,price,cash)
        local label,sub=getglobal(key.."Text"),getglobal(key.."SubText")
        local role=header and "groupTitle" or "rowMain"
        local x,y=header and 10 or 48,header and 0 or 10
        local right=header and 38 or math.max(8,costWidth)
        local room=width-x-right
        local function align(fs)
            if not fs then return end
            T.Apply(fs,role)
            fs:SetHeight(18)
            fs:SetWidth(room)
            fs:SetJustifyH("LEFT")
            place(fs,"LEFT",btn,"LEFT",x,y)
        end
        align(label)
        align(getglobal(key.."HighlightText"))
        align(getglobal(key.."DisabledText"))
        if kind=="unavailable" or blocked then btn:SetTextColor(T.Color("rowMain","disabled"))
        else btn:SetTextColor(T.Color("groupTitle")) end
        local short=DFUI.TruncateToWidth(name,room,label)
        btn:SetText(short)
        row.suffix=""
        row.cut=short~=name
        if not header and rank and rank~="" then
            T.Apply(sub,"rowSub")
            if row.hovered then sub:SetTextColor(T.Color("rowMain")) end
            sub:SetDrawLayer("OVERLAY")
            local full=format(PARENS_TEMPLATE,rank)
            row.suffix=" "..full
            local offset=DFUI.MeasureWidth(short,label)+5
            local suffix=DFUI.TruncateToWidth(full,room-offset,sub)
            row.cut=row.cut or suffix~=full
            if suffix~="" then
                sub:SetText(suffix)
                place(sub,"LEFT",btn,"LEFT",x+offset,y)
                sub:Show()
            else sub:Hide() end
        else sub:Hide() end
        if row.hovered and (GameTooltip:IsOwned(btn) or GetMouseFocus()==btn) then
            if GameTooltip:IsOwned(btn) then GameTooltip:Hide() end
            showTip(btn)
        end
    end

    -- 1.12 没有 GetTrainerTradeskillRankValues。只匹配当前训练师实际教授的技能线；
    -- 玩家折叠了技能页、尚未学习或匹配不明确时不显示进度。
    local function skillRank(count)
        if not IsTradeskillTrainer() then return end
        local target
        local names=DFUI.SkillLineNames or {}
        for i=1,count do
            local name,_,kind=GetTrainerServiceInfo(i)
            local line
            if kind=="header" then
                if names[name] then line=name end
            else
                line=GetTrainerServiceSkillLine(i)
                if not line or line=="" then line=GetTrainerServiceSkillReq(i) end
            end
            if line and line~="" then
                local key=names[line] or line
                if target and target~=key then return end
                target=key
            end
        end
        if not target then return end
        for i=1,GetNumSkillLines() do
            local name,header,_,rank,_,bonus,cap=GetSkillLineInfo(i)
            if not header and (names[name] or name)==target and rank and rank>0 and cap and cap>1 then
                return rank,cap,bonus
            end
        end
    end

    local function toolbar(bg)
        local dropdown=ClassTrainerFrameFilterDropDown
        place(dropdown,"TOPRIGHT",bg,"TOPRIGHT",6,-30)
        local function resizeFilter()
            UIDropDownMenu_SetWidth(90,dropdown)
        end
        HookScript(dropdown,"OnShow",resizeFilter)
        resizeFilter()
        local expand,all=ClassTrainerExpandButtonFrame,ClassTrainerCollapseAllButton
        DFUI.HidePanelTextures(expand)
        all.r,all.g,all.b=T.Color("rowSub")
        place(expand,"LEFT",bg,"TOPLEFT",62,-45)
        place(all,"LEFT",expand,"LEFT",0,0)
        all:SetHeight(HEADER_HEIGHT)
        all:SetHighlightTexture("")
        all:SetDisabledTexture("")
        local toggle=newToggle(all,"LEFT",0)
        local label=T.Apply(all:GetFontString(),"groupTitle")
        label:SetHeight(18)
        place(label,"LEFT",all,"LEFT",25,0)
        local function allTip()
            GameTooltip:SetText(all.collapsed and DFUI.L("展开全部") or DFUI.L("折叠全部"),1,.82,0)
            GameTooltip:Show()
        end
        HookScript(all,"OnEnter",function()
            GameTooltip:SetOwner(all,"ANCHOR_RIGHT")
            allTip()
        end)
        HookScript(all,"OnLeave",hideTip)
        HookScript(all,"OnHide",hideTip)
        local rank=CreateFrame("StatusBar","DFUI_TrainerRank",ClassTrainerFrame)
        rank:SetHeight(18)
        rank:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
        rank:SetStatusBarColor(.25,.48,.96)
        local base=rank:CreateTexture(nil,"BACKGROUND")
        base:SetAllPoints(rank)
        base:SetTexture(.06,.1,.2,.95)
        AddSubBorder(rank,rank,2)
        local text=T.Apply(rank:CreateFontString(nil,"OVERLAY"),"barValue")
        text:SetPoint("CENTER",rank,"CENTER",0,0)
        rank:Hide()

        -- 问候语移到头像提示，保留旧客户端的 NPC 文本。
        ClassTrainerGreetingText:Hide()
        local portrait=CreateFrame("Frame",nil,ClassTrainerFrame)
        portrait:SetWidth(52)
        portrait:SetHeight(52)
        portrait:SetPoint("CENTER",ClassTrainerFramePortrait,"CENTER",0,0)
        portrait:EnableMouse(true)
        portrait:SetScript("OnEnter",function()
            local value=ClassTrainerGreetingText:GetText()
            if value and value~="" then
                GameTooltip:SetOwner(portrait,"ANCHOR_RIGHT")
                GameTooltip:SetText(value,1,.96,.86,1,true)
                GameTooltip:Show()
            end
        end)
        portrait:SetScript("OnLeave",hideTip)
        portrait:SetScript("OnHide",hideTip)
        local firstHeader
        local function layout(count)
            firstHeader=nil
            for i=1,count do
                local _,_,kind=GetTrainerServiceInfo(i)
                if kind=="header" then firstHeader=i break end
            end
            local value,cap,bonus=skillRank(count)
            if firstHeader then
                expand:Show()
                all:SetText(value and "" or ALL)
                all:SetWidth(value and 22 or 110)
            else expand:Hide() end
            if not value then rank:Hide() return end
            rank:SetWidth(firstHeader and 118 or 136)
            place(rank,"LEFT",bg,"TOPLEFT",firstHeader and 88 or 64,-45)
            rank:SetMinMaxValues(0,cap)
            rank:SetValue(value)
            text:SetText(value..(bonus and bonus>0 and (" +"..bonus) or "").." / "..cap)
            rank:Show()
        end
        return function(count,changed)
            if changed then layout(count) end
            if firstHeader then
                -- 两版原生 Update 都会重写普通贴图，即使条目数和折叠状态没变。
                all:SetNormalTexture("")
                if setToggle(toggle,not all.collapsed) and GameTooltip:IsOwned(all) then allTip() end
            end
            return firstHeader
        end
    end

    -- 原生按钮按服务号连续排列。分类只占 25，每屏尽量填满完整行，
    -- 末页按列表尾部倒推，避免折叠或学习后留下失效的 offset。
    local function capacity(count,start,step)
        local rows,space=0,LIST_HEIGHT
        while rows<11 and start>=1 and start<=count do
            local _,_,kind=GetTrainerServiceInfo(start)
            local height=kind=="header" and HEADER_HEIGHT or ROW_HEIGHT
            if height>space then break end
            rows,space=rows+1,space-height
            start=start+step
        end
        return rows,space
    end

    -- 只复用本面板滚动条原有的三段贴图，保留圆角以及底层悬停、拖动换图。
    local function reinforce(part,blend,alpha)
        for _,slice in ipairs({part:GetRegions()}) do
            if slice:GetObjectType()=="Texture" then
                local layer=part:CreateTexture(nil,"OVERLAY")
                layer:SetTexture(slice:GetTexture())
                layer:SetAllPoints(slice)
                layer:SetBlendMode(blend)
                layer:SetAlpha(alpha)
            end
        end
    end

    local function skinList(bg)
        local scroll,bar=ClassTrainerListScrollFrame,ClassTrainerListScrollFrameScrollBar
        place(scroll,"TOPLEFT",bg,"TOPLEFT",9,-65)
        scroll:SetWidth(302)
        scroll:SetHeight(LIST_HEIGHT)
        DFUI.HidePanelTextures(scroll)
        hideSlider(bar)
        local inset=DFUI.CreateRetailInset(bg,{
            name="DFUI_TrainerListInset",levelOffset=0,anchors={4,-60,-6,26}
        })
        art(inset.bg,299,1,335)
        inset:Show()
        -- 原生选择、确认及费用判断仍需详情对象，只隐藏整个滚动父框。
        ClassTrainerDetailScrollFrame:Hide()
        ClassTrainerSkillHighlight:SetAlpha(0)
        local last,visible,gap=0,7,0
        local function move(offset)
            bar:SetValue(math.max(0,math.min(last,offset))*ROW_HEIGHT)
        end
        local function step(d)
            move((FauxScrollFrame_GetOffset(scroll) or 0)+d)
        end
        local function wheel() step(-arg1) end
        local sb=DFUI.CreateMinimalScrollbar(ClassTrainerFrame,scroll,{
            slim=true,scale=.8,width=18,xOffset=17,arrowTopPad=0,arrowBotPad=0,topInset=2,botInset=2,gap=5,
            onScrollDelta=step,onScrollAbs=function(r) move(math.floor(r*last+.5)) end,
        })
        reinforce(sb.track,"BLEND",.5)
        reinforce(sb.thumb,"ADD",.55)
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel",wheel)
        for i=1,11 do
            local btn=getglobal("ClassTrainerSkill"..i)
            if i==1 then place(btn,"TOPLEFT",scroll,"TOPLEFT",0,0) end
            btn:EnableMouseWheel(true)
            btn:SetScript("OnMouseWheel",wheel)
        end
        local function fitList()
            _G.CLASS_TRAINER_SKILLS_DISPLAYED=visible
            _G.CLASS_TRAINER_SKILL_HEIGHT=ROW_HEIGHT
            scroll:SetHeight(LIST_HEIGHT)
        end
        -- 旧版 hooksecurefunc 按回调保存原函数，不同入口须使用独立回调。
        hooksecurefunc("ClassTrainer_SetToTradeSkillTrainer",function() fitList() end,true)
        hooksecurefunc("ClassTrainer_SetToClassTrainer",fitList,true)
        hooksecurefunc("ClassTrainerFrame_Update",function()
            local count=GetNumTrainerServices()
            last=count-capacity(count,count,-1)
            -- 空列表首次打开时原生滚动条可能没触发过 OnVerticalScroll。
            -- 基础客户端会直接用 offset 做加法，需同时初始化原生值。
            local offset=FauxScrollFrame_GetOffset(scroll)
            if not offset or offset<0 or offset>last then
                offset=math.max(0,math.min(offset or 0,last))
                FauxScrollFrame_SetOffset(scroll,offset)
            end
            local rows,space=capacity(count,offset+1,1)
            visible=math.max(7,rows)
            -- 只分配装不下下一条技能的余量。短列表不拉伸，普通七行仍为 7×47。
            gap=rows>=7 and space<ROW_HEIGHT and math.min(MAX_ROW_GAP,math.floor(space/(rows-1))) or 0
        end)
        fitList()
        return function(count,selected,firstHeader)
            local offset=FauxScrollFrame_GetOffset(scroll) or 0
            local width=last>0 and 298 or 318
            -- FauxScrollFrame 的固定步长只用来换算服务号，滑块全程按末页校正。
            if last>0 then
                if count-visible~=last then bar:SetMinMaxValues(0,last*ROW_HEIGHT) end
                sb:Show()
                -- 标题比技能矮，逐页拿可见行数算滑块会在拖动中伸缩。
                -- 使用与最大偏移量相同的末页容量，整段行程保持不变。
                sb.UpdateThumb(offset,last,count-last,count)
            else sb:Hide() end
            local cash,top=GetMoney(),0
            for i=1,11 do
                local btn=getglobal("ClassTrainerSkill"..i)
                if i>visible then btn:Hide()
                elseif btn:IsShown() then
                    bindRow(btn,i,width,selected,cash,firstHeader,top)
                    top=top+btn:GetHeight()+gap
                    if selected==btn:GetID() then
                        ClassTrainerSkillHighlightFrame:SetWidth(btn:GetWidth())
                        ClassTrainerSkillHighlightFrame:SetHeight(btn:GetHeight())
                    end
                end
            end
        end
    end

    local function SkinClassTrainerFrame()
        local frame=ClassTrainerFrame
        if not frame or frame._dfTrainerSkinned then return end
        frame._dfTrainerSkinned=true
        DFUI.HidePanelTextures(frame,{skip=ClassTrainerFramePortrait,match="ClassTrainer"})
        ClassTrainerFrameCloseButton:Hide()
        ClassTrainerCancelButton:Hide()
        local bg=DFUI.CreatePaperDollFrame("DFUI_TrainerBg",frame,338,424,1,-1)
        bg:SetPoint("TOPLEFT",frame,"TOPLEFT",12,-12)
        DFUI.AttachPortrait(bg,ClassTrainerFramePortrait)
        ClassTrainerNameText:SetParent(bg)
        DFUI.StylePanelTitle(bg,ClassTrainerNameText)
        local close=DFUI.CreateRedButton(bg,"close",function() HideUIPanel(frame) end)
        close:SetPoint("TOPRIGHT",bg,"TOPRIGHT",0,-1)
        close:SetWidth(20)
        close:SetHeight(20)
        close:SetFrameLevel(bg:GetFrameLevel()+3)

        local train=ClassTrainerTrainButton
        place(train,"BOTTOMRIGHT",bg,"BOTTOMRIGHT",-4,3)
        train:SetWidth(90)
        DFUI.SkinActionButtons(train)
        place(ClassTrainerMoneyFrame,"LEFT",bg,"BOTTOMLEFT",12,14)
        local wallet=DFUI.Inventory:CreateCoinStrip(bg)
        place(wallet,"LEFT",bg,"BOTTOMLEFT",6,14)
        wallet:SetWidth(156)
        local updateBar=toolbar(bg)
        local updateList=skinList(bg)

        -- 原生 OnClick 在判断 header 前就把它写入 selectedService。
        -- 分类、筛选和重排之后，旧选中号不能再驱动训练或专业确认。
        local active,confirming,barCount,barTrade
        local function invalidate()
            if active then
                for i=1,CLASS_TRAINER_SKILLS_DISPLAYED do
                    local btn=getglobal("ClassTrainerSkill"..i)
                    if btn.dfTrainer and btn:GetID()==active.id then
                        btn.dfTrainer.selected:Hide()
                        if btn.dfTrainer.kind~="header" then btn.dfTrainer.hover:Show() end
                        btn:UnlockHighlight()
                    end
                end
            end
            active,confirming=nil,nil
            frame.selectedService=nil
            train:Disable()
            ClassTrainerSkillHighlightFrame:Hide()
            if StaticPopup_Visible("CONFIRM_PROFESSION") then StaticPopup_Hide("CONFIRM_PROFESSION") end
        end
        local function remember(id)
            if not id or id<1 or id>GetNumTrainerServices() or frame.selectedService~=id
                or not frame.showSkillDetails or GetTrainerSelectionIndex()~=id then
                invalidate()
                return
            end
            local name,rank,kind=GetTrainerServiceInfo(id)
            if not name or kind=="header" then invalidate() return end
            local price,cp1,cp2=GetTrainerServiceCost(id)
            active={id=id,name=name,rank=rank,kind=kind,price=price,cp1=cp1,cp2=cp2,
                affordable=price and price<=GetMoney() and hasPoints(cp1,cp2)}
        end
        local function current()
            if not active or active.id~=frame.selectedService or active.id~=GetTrainerSelectionIndex()
                or active.id>GetNumTrainerServices() then return end
            local name,rank,kind=GetTrainerServiceInfo(active.id)
            if name~=active.name or rank~=active.rank or kind~=active.kind then return end
            local price,cp1,cp2=GetTrainerServiceCost(active.id)
            if price==active.price and cp1==active.cp1 and cp2==active.cp2 then return active.id end
        end
        hooksecurefunc("ClassTrainer_SetSelection",remember,true)
        local function isService(index,count)
            if index>count then return false end
            local _,_,kind=GetTrainerServiceInfo(index)
            return kind and kind~="header"
        end
        -- 旧版首次打开时固定选择第 2 项。无分类时从第 1 项开始，
        -- 连续标题或只剩一个标题时保留折叠状态，避免触发原生的分类点击。
        local selectFirst=ClassTrainer_SelectFirstLearnableSkill
        _G.ClassTrainer_SelectFirstLearnableSkill=function()
            local count=GetNumTrainerServices()
            if count==0 then return selectFirst() end
            if isService(1,count) then
                frame.showSkillDetails=1
                ClassTrainer_SetSelection(1)
            elseif isService(2,count) then
                return selectFirst()
            else
                invalidate()
            end
            FauxScrollFrame_SetOffset(ClassTrainerListScrollFrame,0)
            ClassTrainerListScrollFrameScrollBar:SetValue(0)
        end
        hooksecurefunc("ClassTrainerCollapseAllButton_OnClick",function() invalidate() end)
        hooksecurefunc("ClassTrainerFrameFilterDropDown_OnClick",invalidate)
        -- 部分 1.12 客户端把数值 0 当作真。只在关闭动作未生效时，按
        -- trainerdata.lua 的方式补传 nil，保留玩家已勾选的过滤项。
        local function checkFilter(key)
            if GetTrainerServiceTypeFilter and _G["TRAINER_FILTER_"..strupper(key)]==0 then
                local on=GetTrainerServiceTypeFilter(key)
                if on and on~=0 then SetTrainerServiceTypeFilter(key,nil) end
            end
        end
        hooksecurefunc("ClassTrainerFrameFilterDropDown_OnClick",function() checkFilter(this.value) end,true)
        HookScript(frame,"OnShow",function()
            checkFilter("available")
            checkFilter("unavailable")
            checkFilter("used")
        end)
        HookScript(frame,"OnHide",function()
            barCount=nil
            invalidate()
        end)
        -- 弹窗与训练按钮共用同一份选择快照。打开弹窗后价格、名额和序号仍可能改变。
        local function canTrain()
            local enabled=train:IsEnabled()
            return enabled and enabled~=0 and frame:IsVisible() and current() and active.kind=="available"
                and active.price and active.price<=GetMoney() and hasPoints(active.cp1,active.cp2)
        end
        local function submit(handler,...)
            if not canTrain() then
                invalidate()
                if frame:IsVisible() then ClassTrainerFrame_Update() end
                return
            end
            handler(unpack(arg))
            -- patch-9 会在发出请求后立刻重选旧序号，阻止同一次选择重复提交。
            frame.showSkillDetails=nil
            invalidate()
        end
        local click=train:GetScript("OnClick")
        train:SetScript("OnClick",function(...)
            if IsTradeskillTrainer() and frame.showDialog and canTrain() then
                confirming=active
                return click(unpack(arg))
            end
            return submit(click,unpack(arg))
        end)
        local dialog=StaticPopupDialogs.CONFIRM_PROFESSION
        if dialog and dialog.OnAccept then
            local accept=dialog.OnAccept
            dialog.OnAccept=function(...)
                if not confirming or confirming~=active or not StaticPopup_Visible("CONFIRM_PROFESSION") then return end
                confirming=nil
                return submit(accept,unpack(arg))
            end
        end
        DFUI.GuardPanelPress(train,function() return active end)
        local function refresh()
            local count=GetNumTrainerServices()
            local id=current()
            if not id then invalidate() end
            -- 拖动滚动条时只绑定可见行，不重复扫描全部技能线。
            local trade=IsTradeskillTrainer()
            local firstHeader=updateBar(count,count~=barCount or trade~=barTrade)
            barCount,barTrade=count,trade
            updateList(count,id,firstHeader)
        end
        hooksecurefunc("ClassTrainerFrame_Update",refresh,true)
        frame:RegisterEvent("PLAYER_MONEY")
        frame:RegisterEvent("CHARACTER_POINTS_CHANGED")
        frame:RegisterEvent("SKILL_LINES_CHANGED")
        local nativeEvent=frame:GetScript("OnEvent")
        frame:SetScript("OnEvent",function(...)
            if event=="TRAINER_UPDATE" and frame:IsVisible() then
                barCount=nil
                -- 原生只会直接重选序号 > 1 的项目。筛选和折叠后先核实它仍是技能。
                local index=GetTrainerSelectionIndex() or 0
                if index>1 and not isService(index,GetNumTrainerServices()) then
                    invalidate()
                    ClassTrainerFrame_Update()
                    return
                end
            elseif (event=="PLAYER_MONEY" or event=="CHARACTER_POINTS_CHANGED" or event=="SKILL_LINES_CHANGED")
                and frame:IsVisible() then
                if event=="SKILL_LINES_CHANGED" then barCount=nil end
                local id=current()
                if id and active.kind=="available" and active.price and
                    active.affordable~=(active.price<=GetMoney() and hasPoints(active.cp1,active.cp2)) then
                    ClassTrainer_SetSelection(id)
                end
                refresh()
            end
            return nativeEvent(unpack(arg))
        end)
        if frame:IsVisible() then
            remember(frame.selectedService)
            ClassTrainerFrame_Update()
        end
    end

    if ClassTrainerFrame then
        SkinClassTrainerFrame()
    else
        local loader=CreateFrame("Frame")
        loader:RegisterEvent("ADDON_LOADED")
        loader:SetScript("OnEvent",function()
            if arg1=="Blizzard_TrainerUI" then
                SkinClassTrainerFrame()
                loader:UnregisterEvent("ADDON_LOADED")
            end
        end)
    end

    -- 诊断：开训练师面板后 /trdump [行号]，dump 该行(默认1)的真实结构——
    --   regions(FontString 名字/Texture) 各自 类型/文字/边界/左缘 + 子 frame(如 +/− 折叠按钮) 左缘，
    --   用来精确量"名字 vs +/−"间距、确认名字是不是 button 的 FontString region。
    local function dumpTrainer(msg)
        local function p(s) DEFAULT_CHAT_FRAME:AddMessage(s) end
        local function n(v) return v and string.format("%.0f", v) or "?" end
        local function bounds(o)
            return "R="..n(o:GetRight()).." T="..n(o:GetTop()).." B="..n(o:GetBottom())
        end
        local idx = tonumber(msg) or 1
        local btn = getglobal("ClassTrainerSkill" .. idx)
        if not btn then p("ClassTrainerSkill" .. idx .. " 不存在(先开训练师面板)"); return end
        p("== ClassTrainerSkill" .. idx .. " vis=" .. tostring(btn:IsVisible())
          .. " L=" .. n(btn:GetLeft()) .. " w=" .. n(btn:GetWidth())
          .. " " .. bounds(btn) .. " text=" .. tostring(btn.GetText and btn:GetText()) .. " ==")
        local rs = {btn:GetRegions()}
        for i = 1, table.getn(rs) do
            local r = rs[i]
            local ot = (r.GetObjectType and r:GetObjectType()) or "?"
            local extra = ""
            if ot == "FontString" and r.GetText then extra = " '" .. tostring(r:GetText()) .. "'"
            elseif ot == "Texture" and r.GetTexture then extra = " " .. tostring(r:GetTexture()) end
            p("  reg[" .. i .. "] " .. ot .. " L=" .. n(r:GetLeft()) .. " " .. bounds(r) .. extra)
        end
        local ks = {btn:GetChildren()}
        for i = 1, table.getn(ks) do
            local c = ks[i]
            p("  kid[" .. i .. "] " .. ((c.GetObjectType and c:GetObjectType()) or "?")
              .. " " .. tostring((c.GetName and c:GetName()) or "?")
              .. " L=" .. n(c:GetLeft()) .. " " .. bounds(c))
        end
    end

    DFUI.Tweaks:Login(function()
        DFUI.Tweaks:RegisterCommand("/trdump","DFTRDUMP",dumpTrainer,true)
    end)
    local callbacks = {}
    DFUI:NewCallbacks("Trainer", callbacks)
    initialized=true
end)

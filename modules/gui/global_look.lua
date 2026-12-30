-- An extra V2 page. Empty route list: the original objects still own every ID.
local G,T,L=DFUI.gui,DFUI.tools,DFUI.L
local W,S,page=G.Workspace,G.Settings,G.GlobalLook
local module="GUI-Dragonflight"

local function copy(v)
    if type(v)=="table" then return {v[1],v[2],v[3]} end
    return v
end

local same=W.SameSnapshot
local owners={Player="玩家",Target="目标",Mini="小型框体",Cast="施法条",Bars="动作条",Bags="背包",
    Chat="聊天",Map="小地图",Collector="按钮收纳",Micro="微型菜单",Xprep="经验/声望",ComboPoints="连击点",
    PVPIcon="PvP 图标",Ui="界面增强"}

local function value(id)
    local r=S.entries[id]
    return r and S:Values(r)
end

-- Legacy profiles use the phase 2 voters, even for a tie. Neither the new
-- switches nor the native border color can change the inferred baseline.
-- Prefer a strict majority. For mixed defaults (notably the two gold accents)
-- use the matching default cohort if unanimous, otherwise its factory value.
local function initial(group)
    local first=S.entries[group.ids[1]]
    local default=DFUI.defaults[first.m][first.k][1]
    local candidate,balance=nil,0
    local firstValue=value(first.id)
    local shared=true
    local n=group.legacyCount or table.getn(group.ids)
    for i=1,n do
        local id=group.ids[i]
        local r,v=S.entries[id],value(id)
        if balance==0 then candidate=v end
        if same(candidate,v) then balance=balance+1 else balance=balance-1 end
        if r and same(DFUI.defaults[r.m][r.k][1],default) and not same(v,firstValue) then shared=false end
    end
    local count=0
    for i=1,n do if same(value(group.ids[i]),candidate) then count=count+1 end end
    if count*2>n and page:ValidMetadata(group.key,candidate) then return copy(candidate) end
    return copy(shared and page:ValidMetadata(group.key,firstValue) and firstValue or default)
end

local function profile()
    return DFUI_CUR_PROFILE[UnitName("player")] or "Default"
end

local function current(group)
    if group.source then return value(group.source) end
    local saved=DFUI:GetTempDB(module,group.key)
    if page:ValidMetadata(group.key,saved) then return saved end
    if not page.values[group.kind] then page.values[group.kind]=initial(group) end
    return page.values[group.kind]
end

local function memberValue(r,base)
    if DFUI.defaults[r.m][r.k][2]=="checkbox" then return base>0 end
    return base
end

-- Sparse, per-profile markers distinguish a personal choice from a value
-- that happens to match the global setting. Reading a legacy save is inert.
function S:GlobalLookOverride(id)
    if not page.members[id] then return end
    local flags=DFUI:GetTempDB(module,"globalLookOverrides")
    return type(flags)=="table" and flags[id]==true
end

function S:RestoreGlobalLook(id,override)
    if not page.members[id] then return end
    local data=DFUI.tempDB[module]
    local flags=data.globalLookOverrides
    if override then
        if type(flags)~="table" then flags={} data.globalLookOverrides=flags end
        flags[id]=true
    elseif type(flags)=="table" then
        flags[id]=nil
        if not next(flags) then data.globalLookOverrides=nil end
    end
end

-- Presets can change every class in one callback, while the individual
-- colour sliders do not remount the page. Read the same working values.
local function updateSamples(key)
    for id,b in pairs(page.samples) do
        if not key or key=="colorScheme" or id=="Colors."..key then
            local rgb=value(id)
            b.color:SetTexture(rgb[1],rgb[2],rgb[3],1)
        end
    end
end

function S:TrackGlobalLook(m,k)
    if not W.batch then self:RestoreGlobalLook(m.."."..k,true) end
    if m=="Colors" and page.samples and W.current==page.object and not W.searching then
        updateSamples(k)
    end
end

local function follows(id,base)
    return not S:GlobalLookOverride(id) and same(value(id),memberValue(S.entries[id],base))
end

-- Do not retain an old working profile when the player switches profiles.
local owner=setmetatable({},{__mode="v"})

-- Snapshot membership before the first callback. Each RGB setting gets its
-- own table, and a per-member restore never writes the rest of the group.
local function apply(group,nextValue,restore)
    if W.current~=page.object or W.searching or not W.base.mainFrame:IsShown() then return end
    if owner.db~=DFUI.tempDB or page.profile~=profile() then return W:Refresh() end
    local old=current(group)
    if not same(old,group.row.value) then return W:Refresh() end
    local changes,collisions={},{}
    local function add(id)
        local r=S.entries[id]
        local v=memberValue(r,nextValue)
        if not same(value(id),v) then table.insert(changes,{record=r,value=v}) end
    end
    if restore then
        nextValue=old
        add(restore)
    else
        if same(old,nextValue) then return W:Refresh() end
        if group.source then add(group.source) end
        for _,id in ipairs(group.ids) do
            if follows(id,old) then add(id)
            elseif same(value(id),memberValue(S.entries[id],nextValue)) then
                -- Preserve inferred exceptions in older profiles at the point
                -- where equality would otherwise erase their identity.
                table.insert(collisions,id)
            end
        end
    end
    for _,change in ipairs(changes) do
        local r=change.record
        if S:GuardChoice(r.m,r.k,change.value) then return end
    end
    local batch=W.batch
    W.batch=true
    if restore then
        S:RestoreGlobalLook(restore,false)
        -- Relinking an equal value changes ownership without a widget write.
        if W.recentChanges then W.recentChanges[restore]=nil end
        if W.undo and W.undo.record==S.entries[restore] then W.undo=nil end
    else
        -- Reverting a personal edit against a newer baseline could restore
        -- an obsolete value while removing the explicit exception.
        for _,id in ipairs(group.ids) do
            if W.recentChanges then W.recentChanges[id]=nil end
            if W.undo and W.undo.record==S.entries[id] then W.undo=nil end
        end
    end
    for _,id in ipairs(collisions) do S:RestoreGlobalLook(id,true) end
    -- Sparse profile metadata has no widget, history entry or module callback.
    if group.key and not restore then
        DFUI:SetTempDBNoCallback(module,group.key,copy(nextValue))
    end
    local dependencies,failed=false,false
    for _,change in ipairs(changes) do
        local r=change.record
        if S:Write(r.m,r.k,copy(change.value))==false then failed=true end
        S:Sync(r)
        if type(change.value)=="boolean" then dependencies=true end
    end
    if dependencies and S.elements then S.elements:RefreshDependencies() end
    W.batch=batch
    W:Refresh()
    if failed then W:Feedback("应用失败，请重载重试","error") end
end

local function hex(rgb)
    local function channel(v) return math.floor(v*255+.5) end
    return string.format("#%02X%02X%02X",channel(rgb[1]),channel(rgb[2]),channel(rgb[3]))
end

local function palette(group,y)
    local f=group.palette
    if not f then
        f=CreateFrame("Frame",nil,W.content)
        group.palette=f
        for i,rgb in ipairs(page.palette) do
            local color=rgb
            local b=CreateFrame("Button",nil,f)
            b:SetWidth(30) b:SetHeight(24)
            b:SetPoint("TOPLEFT",f,"TOPLEFT",48+math.mod(i-1,15)*36,-3-math.floor((i-1)/15)*30)
            G.SettingsSkin.Inset(b,.05)
            local swatch=b:CreateTexture(nil,"ARTWORK")
            swatch:SetPoint("TOPLEFT",b,"TOPLEFT",2,-2)
            swatch:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-2,2)
            swatch:SetTexture(color[1],color[2],color[3],1)
            b.check=b:CreateTexture(nil,"OVERLAY")
            b.check:SetTexture(DFUI:GetInfoOrCons("tex").."gui\\settings\\menu-check")
            b.check:SetWidth(15) b.check:SetHeight(14)
            b.check:SetPoint("CENTER",b,"CENTER",0,0)
            b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
            b:SetScript("OnEnter",function()
                GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
                GameTooltip:SetText(hex(color))
                GameTooltip:Show()
            end)
            local function clear()
                if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
            end
            b:SetScript("OnLeave",clear)
            b:SetScript("OnHide",clear)
            b:SetScript("OnClick",function()
                page.colors=nil
                apply(group,color)
            end)
            f[i]=b
        end
    end
    for i,color in ipairs(page.palette) do
        local b=f[i]
        if same(color,group.row.value) then
            b.check:Show()
            b:SetBackdropBorderColor(1,.82,0,1)
        else
            b.check:Hide()
            b:SetBackdropBorderColor(.35,.32,.28,1)
        end
    end
    return W:Place(f,y,64)
end

local function reveal(row,extra)
    if row.yTop+row:GetHeight()+extra>W.base.scrollFrame:GetVerticalScroll()+W.viewportHeight then
        W.base:SyncScrollRange(row.yTop)
    end
end

local inputLeft,inputWidth=182,212
local function control(row,group)
    if group.source then
        local r=S.entries[group.source]
        local items=T.FontChoices(DFUI.defaults[r.m][r.k][3],r.k)
        local b=T.CreateIndiDropDown(row,nil,items,inputWidth,32,function(v) apply(group,v) end)
        b.choiceLabel=function(v) return S:DisplayValue(r.m,r.k,v) or v end
        return b
    elseif group.kind=="dark" then
        -- Keep exact menu selection alongside a native slider. Preview the
        -- percent while dragging and dispatch the whole group once on release.
        local items,values={},{}
        for n=0,10 do
            local label=(n*10).."%"
            table.insert(items,label)
            values[label]=n/10
        end
        local b=T.CreateIndiDropDown(row,nil,items,80,32,function(v) apply(group,values[v]) end)
        local slider=CreateFrame("Slider",nil,row)
        slider:SetOrientation("HORIZONTAL")
        slider:SetWidth(inputWidth-b:GetWidth()-6) slider:SetHeight(28)
        slider:SetPoint("LEFT",row,"LEFT",inputLeft,0)
        slider:SetMinMaxValues(0,10) slider:SetValueStep(1)
        G.SettingsSkin.Slider(slider)
        local function preview()
            if slider.dragging then
                slider.pending=math.floor(slider:GetValue()+.5)/10
                G.SettingsSkin.ChoiceLabel(b,string.format("%.0f%%",slider.pending*100))
            end
        end
        slider:SetScript("OnMouseDown",function()
            T.CloseDropDown()
            slider.dragging=true
            -- A native track click can move the thumb before OnMouseDown.
            -- It may not send another OnValueChanged before release.
            preview()
        end)
        slider:SetScript("OnValueChanged",preview)
        local function cancel() slider.dragging,slider.pending=nil,nil end
        slider:SetScript("OnHide",cancel)
        slider:SetScript("OnMouseUp",function()
            local v=slider.pending
            cancel()
            if v then apply(group,v) end
        end)
        row.slider=slider
        return b
    end
    local b=T.CreateButton(row,"",inputWidth,32,true)
    b.swatch=b:CreateTexture(nil,"OVERLAY")
    b.swatch:SetWidth(42) b.swatch:SetHeight(18)
    b.swatch:SetPoint("LEFT",b,"LEFT",14,0)
    b.text:ClearAllPoints()
    b.text:SetPoint("CENTER",b,"CENTER",22,0)
    b:SetScript("OnClick",function()
        if page.colors==group then page.colors=nil else page.colors=group end
        W:Refresh()
        if page.colors==group then reveal(row,64) end
    end)
    return b
end

local function moduleColor(group,id)
    if group.kind~="accent" or S:GlobalLookOverride(id) then return false end
    local r,first=S.entries[id],S.entries[group.ids[1]]
    local default=DFUI.defaults[r.m][r.k][1]
    return not same(default,DFUI.defaults[first.m][first.k][1]) and same(value(id),default)
end

local function summary(group,y)
    local row=group.row
    if not row then
        row=CreateFrame("Frame",nil,W.content)
        group.row=row
        row.label=T.CreateText(row,"body",group.title)
        row.label:SetPoint("LEFT",row,"LEFT",18,0)
        row.input=control(row,group)
        row.input:SetPoint("LEFT",row,"LEFT",inputLeft+inputWidth-row.input:GetWidth(),0)
        if row.input.popup and not row.input.dfMenuArrow then G.SettingsSkin.MenuArrow(row.input) end
        row.details=T.CreateButton(row,"",238,32,true,DFUI.Typography.gold)
        row.details:SetPoint("RIGHT",row,"RIGHT",-8,0)
        row.details.text:ClearAllPoints()
        row.details.text:SetPoint("RIGHT",row.details,"RIGHT",-3,0)
        row.details.text:SetJustifyH("RIGHT")
        row.details:SetScript("OnClick",function()
            group.open=not group.open
            page.colors=nil
            W:Refresh()
            if group.open then reveal(row,80) end
        end)
        -- The title and the count both open details. Leave the value control
        -- independent so a click on the label never edits the whole group.
        row.toggle=CreateFrame("Button",nil,row)
        row.toggle:SetPoint("LEFT",row,"LEFT",10,0)
        row.toggle:SetWidth(inputLeft-16) row.toggle:SetHeight(36)
        row.toggle:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
        row.toggle:SetScript("OnClick",row.details:GetScript("OnClick"))
        row.toggle:SetScript("OnEnter",function()
            GameTooltip:SetOwner(row.toggle,"ANCHOR_RIGHT")
            GameTooltip:SetText(L(group.title))
            GameTooltip:AddLine(page.guide.text.dfFullCaption or page.guide.text:GetText(),1,.94,.8,true)
            GameTooltip:Show()
        end)
        local function clear()
            if GameTooltip:IsOwned(row.toggle) then GameTooltip:Hide() end
        end
        row.toggle:SetScript("OnLeave",clear)
        row.toggle:SetScript("OnHide",clear)
    end
    W:Style(row.label,"button",nil,inputLeft-24)
    local v,b=current(group),row.input
    row.value=copy(v)
    W:Skin(b)
    if group.source then
        b.selectedValue=T.FontChoice(v,"globalFont")
        G.SettingsSkin.ChoiceLabel(b,b.choiceLabel(b.selectedValue))
    elseif group.kind=="dark" then
        row.slider:SetValue(v*10)
        b.selectedValue=string.format("%.0f%%",v*100)
        G.SettingsSkin.ChoiceLabel(b,b.selectedValue)
    else
        b.swatch:SetTexture(v[1],v[2],v[3],1)
        b.text:SetText(hex(v))
    end
    local linked,defaults=0,0
    for _,id in ipairs(group.ids) do
        if follows(id,v) then linked=linked+1
        elseif moduleColor(group,id) then defaults=defaults+1 end
    end
    local custom=table.getn(group.ids)-linked-defaults
    local text
    if defaults>0 then
        text=string.format(L("%d 跟随 · %d 模块色 · %d 单独"),linked,defaults,custom)
    else
        text=string.format(L("%d 处跟随 · %d 处单独设置"),linked,custom)
    end
    row.details.text:SetText((group.open and "-  " or "+  ")..text)
    W:Font(row.details.text,13,row.details:GetWidth()-6)
    y=W:Place(row,y,37)
    if page.colors==group then y=palette(group,y) end
    if group.open then
        for _,key in ipairs(group.ids) do
            local id,r=key,S.entries[key]
            if r then
                local text=L(owners[r.m]).." / "..S:Title(r).."  ·  "..S:ValueText(r)
                local function locate() W:Locate(r) end
                if follows(id,v) then
                    y=W:Line(y,text,L("定位"),locate)
                else
                    text=text.."  ·  "..L(moduleColor(group,id) and "模块自定色" or "单独设置")
                    y=W:Line(y,text,L("恢复跟随"),function() apply(group,nil,id) end,L("定位"),locate)
                end
            end
        end
        if group.links then
            for _,key in ipairs(group.links) do
                local r=S.entries[key]
                local text=S:Title(r).."  ·  "..L("在姓名板页修改")
                y=W:Line(y,text,L("定位"),function() W:Locate(r) end)
            end
        end
    end
    return y
end

local function entries(ids,y)
    for _,id in ipairs(ids) do
        local r=S.entries[id]
        if r then y=W:Entry(r,y) end
    end
    return y
end

-- These headings have no right-side reset or bulk actions. Centre the text
-- in a shorter band so all eight main settings and both folds fit at 1x.
local function sectionHeading(section,y)
    W:Heading(section,y)
    local header=section.header
    local title=header.title
    title:ClearAllPoints()
    title:SetPoint("LEFT",header,"LEFT",7,0)
    title:SetWidth(header:GetWidth()-222)
    local h=math.max(32,W:TextHeight(title,title:GetWidth())+8)
    header:SetHeight(h)
    return y+h
end

-- Keep the original stepped menu and its reset action unobstructed. The
-- colour strip lives on the section header and only locates existing rows.
local classes={"Warrior","Paladin","Hunter","Rogue","Priest","Shaman","Mage","Warlock","Druid"}
local function classSamples(section)
    if not page.samples then
        page.samples={}
        local header=section.header
        for i,class in ipairs(classes) do
            local id="Colors.color"..class
            local b=CreateFrame("Button",nil,header)
            page.samples[id]=b
            b:SetWidth(22) b:SetHeight(26)
            b:SetPoint("RIGHT",header,"RIGHT",-8-(table.getn(classes)-i)*22,0)
            b.color=b:CreateTexture(nil,"ARTWORK")
            b.color:SetPoint("CENTER",b,"CENTER",0,0)
            b.color:SetWidth(17) b.color:SetHeight(17)
            b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
            b:SetScript("OnEnter",function()
                GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
                GameTooltip:SetText(S:Title(S.entries[id]).."  "..hex(value(id)))
                GameTooltip:AddLine(L("定位"),1,.94,.8)
                GameTooltip:Show()
            end)
            local function clear()
                if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
            end
            b:SetScript("OnLeave",clear)
            b:SetScript("OnHide",clear)
            b:SetScript("OnClick",function()
                clear()
                if W.current~=page.object or W.searching then return end
                if not section.open then section.open=true W:Refresh() end
                local target=W.rows[id]
                if target and target:IsShown() then
                    W.base:SyncScrollRange(target.yTop-40)
                    S:Flash(target.input or target)
                end
            end)
        end
    end
    updateSamples()
end

local function sectionRows(section,y)
    y=sectionHeading(section,y)
    if section.name=="文字与窗口" then
        local scale=GetCVar("useUiScale")=="1" and tonumber(GetCVar("uiScale")) or 1
        local info=section.info
        if not info then
            info=CreateFrame("Frame",nil,W.content)
            section.info=info
            info.text=T.CreateText(info,"note")
            info.text:SetPoint("LEFT",info,"LEFT",18,0)
            info.sizes=T.CreateText(info,"note","标准 100% · 紧凑 85% · 调整字号后需重载")
            info.sizes:SetPoint("RIGHT",info,"RIGHT",-10,0)
            info:SetScript("OnEnter",function()
                GameTooltip:SetOwner(info,"ANCHOR_RIGHT")
                GameTooltip:SetText(info.text.dfFullCaption or info.text:GetText())
                GameTooltip:AddLine(info.sizes.dfFullCaption or info.sizes:GetText(),1,.94,.8,true)
                GameTooltip:Show()
            end)
            local function clear()
                if GameTooltip:IsOwned(info) then GameTooltip:Hide() end
            end
            info:SetScript("OnLeave",clear)
            info:SetScript("OnHide",clear)
        end
        info.text:SetText(string.format(L("客户端界面缩放 %.2f"),scale))
        W:Style(info.text,"note",nil,185)
        W:Style(info.sizes,"note",nil,W.listWidth-230)
        info:EnableMouse((info.text.dfFullCaption or info.sizes.dfFullCaption) and true or false)
        y=W:Place(info,y,30)
    elseif section.name=="配色" then
        classSamples(section)
    end
    y=entries(section.ids,y)
    local top=y
    y=W:Line(y,L(section.fold),section.open and "收起" or "展开",function()
        section.open=not section.open
        W:Refresh()
        local first=W.rows[section.more[1]]
        if section.open and first and first:IsShown()
            and first.yTop+first:GetHeight()>W.base.scrollFrame:GetVerticalScroll()+W.viewportHeight then
            W.base:SyncScrollRange(top)
        end
    end)
    if section.open then y=entries(section.more,y) end
    return y
end

local heading={name="全局外观"}
local function draw()
    page.object=W.current
    if owner.db~=DFUI.tempDB or page.profile~=profile() then
        owner.db,page.profile,page.values=DFUI.tempDB,profile(),{}
        page.colors=nil
    end
    heading.object=W.current
    local y=sectionHeading(heading,0)
    if not page.guide then
        local guide=CreateFrame("Frame",nil,W.content)
        guide.text=T.CreateText(guide,"note","只更改跟随项。点击右侧数量，查看单独设置或恢复跟随。")
        guide.text:SetPoint("LEFT",guide,"LEFT",18,0)
        guide.text:SetJustifyH("LEFT")
        page.guide=guide
    end
    local guide=page.guide
    guide.text:SetWidth(W.listWidth-32)
    W:Style(guide.text,"note",nil,W.listWidth-32)
    y=W:Place(guide,y,24)
    for _,group in ipairs(page.groups) do y=summary(group,y) end
    for _,section in ipairs(page.sections) do
        section.object=W.current
        y=sectionRows(section,y)
    end
    local saved=W.positions[page.name]
    W:EndList(y,saved and saved.scroll)
end

-- Let the shell handle search, preview, navigation, widget release and scroll
-- history first. Only the extra, route-free page has a custom body.
local open=W.Open
function W:Open(name,id,plan)
    if not self.v2 or name~=page.name then
        page.colors=nil
        return open(self,name,id,plan)
    end
    open(self,name,id,plan)
    if self.current and self.current.name==name then draw() end
end

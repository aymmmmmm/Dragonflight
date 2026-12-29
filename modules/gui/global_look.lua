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

local function valid(group,v)
    if group.kind=="dark" then return type(v)=="number" and v>=0 and v<=1 end
    if type(v)~="table" or v[4]~=nil then return false end
    for i=1,3 do
        if type(v[i])~="number" or not (v[i]>=0 and v[i]<=1) then return false end
    end
    return true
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
    if count*2>n and valid(group,candidate) then return copy(candidate) end
    return copy(shared and valid(group,firstValue) and firstValue or default)
end

local function profile()
    return DFUI_CUR_PROFILE[UnitName("player")] or "Default"
end

local function current(group)
    if group.source then return value(group.source) end
    local saved=DFUI:GetTempDB(module,group.key)
    if valid(group,saved) then return saved end
    if not page.values[group.kind] then page.values[group.kind]=initial(group) end
    return page.values[group.kind]
end

local function memberValue(r,base)
    if DFUI.defaults[r.m][r.k][2]=="checkbox" then return base>0 end
    return base
end

local function follows(id,base)
    return same(value(id),memberValue(S.entries[id],base))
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
    local changes={}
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
            if follows(id,old) then add(id) end
        end
    end
    for _,change in ipairs(changes) do
        local r=change.record
        if S:GuardChoice(r.m,r.k,change.value) then return end
    end
    local batch=W.batch
    W.batch=true
    -- Sparse profile metadata has no widget, history entry or module callback.
    if group.key and not restore then
        DFUI:SetTempDBNoCallback(module,group.key,copy(nextValue))
    end
    local dependencies=false
    for _,change in ipairs(changes) do
        local r=change.record
        S:Write(r.m,r.k,copy(change.value))
        S:Sync(r)
        if type(change.value)=="boolean" then dependencies=true end
    end
    if dependencies and S.elements then S.elements:RefreshDependencies() end
    W.batch=batch
    W:Refresh()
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
            local swatch=b:CreateTexture(nil,"ARTWORK")
            swatch:SetAllPoints(b)
            swatch:SetTexture(color[1],color[2],color[3],1)
            b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
            b:SetScript("OnEnter",function()
                GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
                GameTooltip:SetText(hex(color))
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave",function() GameTooltip:Hide() end)
            b:SetScript("OnClick",function()
                page.colors=nil
                apply(group,color)
            end)
            f[i]=b
        end
    end
    return W:Place(f,y,64)
end

local function control(row,group)
    if group.source then
        local r=S.entries[group.source]
        local items=T.FontChoices(DFUI.defaults[r.m][r.k][3],r.k)
        local b=T.CreateIndiDropDown(row,nil,items,176,32,function(v) apply(group,v) end)
        b.choiceLabel=function(v) return S:DisplayValue(r.m,r.k,v) or v end
        return b
    elseif group.kind=="dark" then
        -- A single selection cannot sweep through an override on the way
        -- to a darker value and accidentally pick it up on the next tick.
        local items,values={},{}
        for n=0,10 do
            local label=(n*10).."%"
            table.insert(items,label)
            values[label]=n/10
        end
        return T.CreateIndiDropDown(row,nil,items,176,32,function(v) apply(group,values[v]) end)
    end
    local b=T.CreateButton(row,"",176,32,true)
    b.swatch=b:CreateTexture(nil,"OVERLAY")
    b.swatch:SetWidth(18) b.swatch:SetHeight(18)
    b.swatch:SetPoint("LEFT",b,"LEFT",15,0)
    b:SetScript("OnClick",function()
        if page.colors==group then page.colors=nil else page.colors=group end
        W:Refresh()
    end)
    return b
end

local function moduleColor(group,id)
    if group.kind~="accent" then return false end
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
        row.input:SetPoint("LEFT",row,"LEFT",195,0)
        if row.input.popup and not row.input.dfMenuArrow then G.SettingsSkin.MenuArrow(row.input) end
        row.details=T.CreateButton(row,"",250,32,true,DFUI.Typography.gold)
        row.details:SetPoint("RIGHT",row,"RIGHT",-8,0)
        row.details:SetScript("OnClick",function()
            group.open=not group.open
            page.colors=nil
            W:Refresh()
        end)
    end
    W:Style(row.label,"body",nil,168)
    local v,b=current(group),row.input
    row.value=copy(v)
    W:Skin(b)
    if group.source then
        b.selectedValue=T.FontChoice(v,"globalFont")
        G.SettingsSkin.ChoiceLabel(b,b.choiceLabel(b.selectedValue))
    elseif group.kind=="dark" then
        b.selectedValue=string.format("%.0f%%",v*100)
        b.text:SetText(b.selectedValue)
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
    W:Font(row.details.text,13,240)
    y=W:Place(row,y,41)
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

local function sectionRows(section,y)
    y=W:Heading(section,y)
    if section.name=="文字与窗口" then
        local scale=GetCVar("useUiScale")=="1" and tonumber(GetCVar("uiScale")) or 1
        y=W:Line(y,string.format(L("客户端界面缩放 %.2f"),scale))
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
    local y=W:Heading(heading,0)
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
    if not self.v2 or name~=page.name then return open(self,name,id,plan) end
    open(self,name,id,plan)
    if self.current and self.current.name==name then draw() end
end

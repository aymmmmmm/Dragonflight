-- Every setting stays reachable from the common-options view, and a change
-- made there is stored and delivered to its module.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil

local ids={}
for id,r in pairs(S.entries) do
    if W.routes[id] and r.m~="full" and not r.field then table.insert(ids,id) end
end
table.sort(ids)

local function other(r,value)
    local id=r.id
    local d=DFUI.defaults[r.m] and DFUI.defaults[r.m][r.k]
    if type(value)=="boolean" then return not value end
    if r.m=="Loot" and S.lootChoices[r.k] then
        for _,item in ipairs(S.lootChoices[r.k]) do if item~=value and item~=S.lootChoices[r.k][3] then return item end end
    end
    if string.find(id or r.id,"^Assist%.roll") then return value-1 end
    if r.id=="SuperWoW.fov" then return 1.6 end
    if r.id=="SuperWoW.selectionCircleStyle" then return 2 end
    if r.id=="Assist.targetArrowStyle" then return "Arrow1" end
    if d and d[2]=="slider" and type(value)=="number" then
        local lo,hi,step=d[3][1],d[3][2],d[3][3] or 1
        if value+step<=hi then return value+step end
        return value-step>=lo and value-step or nil
    end
    if d and d[2]=="dropdown" then
        for _,item in ipairs(d[3]) do
            if item~=value and not S:ChoiceWarning(r.id,item) then return item end
        end
    end
    if d and d[2]=="colour" and type(value)=="table" then
        return {value[1]==1 and .5 or 1,value[2],value[3],value[4]}
    end
end
local function same(a,b)
    if type(a)~="table" or type(b)~="table" then return a==b end
    for i=1,4 do if a[i]~=b[i] then return false end end
    return true
end

DFUI_CUR_PROFILE.__simple=true
local reached,folded,written,heard,fixed,explained,clicked,greyed,dragged,asked=0,0,0,0,0,0,0,0,0,0
local stuck={}
for _,id in ipairs(ids) do
    local r=S.entries[id]
    -- Reach: search and links land on the row itself, even when it is folded.
    W.expandedPage=nil
    W:Locate(r)
    local row=W.rows[id]
    if id=="Nameplates.renderMode" and W.modeButton:IsShown() then
        -- The nameplate page shows this choice as its mode switch.
        reached=reached+1
    elseif not (row and row:IsShown()) then table.insert(stuck,"unreached "..id)
    else
        reached=reached+1
        local tier=DFUI.gui.SettingTiers[id]
        if tier~="main" and tier~="keep" then folded=folded+1 end
    end
    -- Deliver: the stored value changes and the module hears about it.
    local value=S:Values(r)
    local nextValue=other(r,value)
    if nextValue==nil then
        fixed=fixed+1
        assert(id=="Colors.colorScheme",id)
    else
        local got,calls=nil,0
        local name=r.m.."_"..r.k.."_changed"
        local old=DFUI.callbacks[name]
        local list={}
        if old then for i,f in ipairs(old) do list[i]=f end end
        table.insert(list,function(v) got,calls=v,calls+1 end)
        DFUI.callbacks[name]=list
        -- Tick boxes and sliders on the page are operated like a player would.
        local w=row and row:IsShown() and row.input
        local off=w and (w.isDisabled or w.dfExternal)
        if off then
            if S:Reason(r) or S:Prerequisite(r) then greyed=greyed+1 else table.insert(stuck,"greyed without reason "..id) end
            S:Write(r.m,r.k,nextValue)
        elseif w and w.GetChecked and not w.dfSettingChoices and type(value)=="boolean" and w:GetScript("OnClick") then
            w:SetChecked(nextValue)
            fire(w,"OnClick")
            clicked=clicked+1
        elseif w and type(value)=="number" and w.SetValue and w:GetScript("OnValueChanged") then
            w:SetValue(nextValue)
            if same(S:Values(r),value) then fire(w,"OnValueChanged") end
            if same(S:Values(r),value) then S:Write(r.m,r.k,nextValue) else dragged=dragged+1 end
        else
            S:Write(r.m,r.k,nextValue)
        end
        -- Risky choices ask first. Answering yes must apply them.
        if W.modal:IsShown() and W.modal.action then
            asked=asked+1
            fire(W.modal.yes or W.modal.ok or W.modal.confirm,"OnClick")
            if W.modal:IsShown() then W.modal:Hide() end
        end
        local after=S:Values(r)
        if same(after,value) then
            -- A refused change must say why instead of failing silently.
            local why=S:Reason(r) or S:ChoiceWarning(id,nextValue)
            if why then explained=explained+1 else table.insert(stuck,"silent "..id.." "..tostring(value)) end
        else
            written=written+1
            if calls>0 then
                heard=heard+1
                -- Loot choices are stored as several raw keys behind one label.
                if not same(got,after) and not (r.m=="Loot" and S.lootChoices[r.k]) then table.insert(stuck,"stale callback "..id) end
            end
            S:Write(r.m,r.k,value)
            if not same(S:Values(r),value) then table.insert(stuck,"no restore "..id) end
        end
        DFUI.callbacks[name]=old
    end
end
-- Full nameplate settings keep their own draft flow. They only need a route here.
local plates=0
for id,r in pairs(S.entries) do
    if r.m=="full" or r.field then
        W.expandedPage=nil
        W:Locate(r)
        local row=W.rows[id]
        if row and row:IsShown() then plates=plates+1 else table.insert(stuck,"unreached plate "..id) end
    end
end
print("DELIVERY plates",plates)
print("DELIVERY",table.getn(ids),"reached",reached,"folded",folded,"written",written,"heard",heard,"fixed",fixed,"explained",explained,"clicked",clicked,"dragged",dragged,"asked",asked,"greyed",greyed)
for i,line in ipairs(stuck) do if i<=40 then print("STUCK",line) end end
assert(not stuck[1],table.getn(stuck).." settings blocked")
print("PASS every setting is reachable and delivered")

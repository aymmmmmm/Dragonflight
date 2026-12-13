local N=DFUI.Tweaks
local scan=DFUI_Libs.libtipscan:GetScanner("actioninfo")
local A={buttons={},macros={},cache={},counts={}}
N.Actions=A
local function trim(s) return (string.gsub(s,"^%s*(.-)%s*$","%1")) end
function A:Parse(body)
    if type(body)~="string" then return end
    for _,pattern in ipairs({"^#showtooltip%s+(.+)","%-%-showtooltip%s+(.+)","^/cast%s+(.+)","^/pfcast%s+(.+)",'CastSpellByName%("([^"]+)"%)',"CastSpellByName%('([^']+)'%)"}) do
        for line in string.gfind(body,"[^\r\n]+") do
            local _,_,value=string.find(trim(line),pattern)
            if value then
                local _,_,name,rank=string.find(value,"^(.-)%s*%(([^()]*)%)$")
                if rank=="" then rank=nil end
                return trim(name or value),rank
            end
        end
    end
end
local function macros()
    A.macros={}
    for i=1,36 do
        local name,_,body=GetMacroInfo(i)
        if name and name~="" then
            if A.macros[name]~=nil then A.macros[name]=false else A.macros[name]=body or false end
        end
    end
end
local function countBags()
    local ids={}
    A.counts={}
    for bag=0,4 do
        for slot=1,GetContainerNumSlots(bag) or 0 do
            local link=GetContainerItemLink(bag,slot)
            local _,_,id,name=string.find(link or "","item:(%d+).-|h%[(.-)%]")
            if name then
                local _,n=GetContainerItemInfo(bag,slot)
                if A.counts[name]==false or (ids[name] and ids[name]~=id) then A.counts[name]=false
                else A.counts[name]=(A.counts[name] or 0)+(n or 1) end
                ids[name]=id
            end
        end
    end
end
local function info(slot)
    if A.cache[slot] then return A.cache[slot] end
    local d={}
    if HasAction(slot) then
        local name,rank=A:Parse(A.macros[GetActionText(slot)])
        local index,book=DFUI_Libs.libspell:GetSpellIndex(name,rank)
        if index then d.texture=GetSpellTexture(index,book) end
        if SPELL_REAGENTS and N:On(40) then
            if index then scan:SetSpell(index,book) else scan:SetAction(slot) end
            local pattern=string.gsub(SPELL_REAGENTS,"([%(%)%.%%%+%-%*%?%[%]%^%$])","%%%1")
            local _,item=scan:FindText(pattern.."(.+)")
            if item then
                item=string.gsub(item,"|c%x%x%x%x%x%x%x%x","")
                item=string.gsub(item,"|r","")
                d.item=trim(string.gsub(item,"%s*%(%d+%)%s*$",""))
            end
        end
    end
    A.cache[slot]=d
    return d
end
local function update(btn,data)
    local slot=ActionButton_GetPagedID(btn)
    local d=slot and slot>0 and info(slot) or {}
    if N:On(36) and d.texture then
        data.icon:SetTexture(d.texture)
        data.owned=d.texture
    elseif data.owned then
        if data.icon:GetTexture()==data.owned then data.icon:SetTexture(slot and GetActionTexture(slot)) end
        data.owned=nil
    end
    if N:On(40) and d.item and A.counts[d.item]~=false and not IsConsumableAction(slot) then
        if not data.count then
            data.count=btn:CreateFontString(nil,"OVERLAY","NumberFontNormal")
            data.count:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",-2,2)
        end
        data.count:SetText(A.counts[d.item] or 0)
        data.count:Show()
    elseif data.count then data.count:Hide() end
end
N:Login(function()
    if not DFUI.tempDB.Bars.enabled then return end
    local f=CreateFrame("Frame")
    local bags,all=true,true
    local function rebuild()
        all=true f:Show()
    end
    for _,prefix in ipairs({"Action","BonusAction","MultiBarRight","MultiBarLeft","MultiBarBottomLeft","MultiBarBottomRight"}) do
        for i=1,12 do
            local key=prefix.."Button"..i
            local btn,icon=_G[key],_G[key.."Icon"]
            if btn and icon then A.buttons[btn]={icon=icon} end
        end
    end
    for _,e in ipairs({"PLAYER_ENTERING_WORLD","UPDATE_MACROS","ACTIONBAR_SLOT_CHANGED","ACTIONBAR_PAGE_CHANGED",
        "UPDATE_BONUS_ACTIONBAR","ACTIONBAR_SHOWGRID","SPELLS_CHANGED","LEARNED_SPELL_IN_TAB","BAG_UPDATE","UPDATE_SHAPESHIFT_FORMS"}) do f:RegisterEvent(e) end
    f:SetScript("OnEvent",function()
        if event=="BAG_UPDATE" then bags=true
        elseif event=="ACTIONBAR_SLOT_CHANGED" and arg1 and arg1>0 then A.cache[arg1]=nil
        else all=true end
        f:Show()
    end)
    f:SetScript("OnUpdate",function()
        f:Hide()
        if all then A.cache={} macros() end
        if (bags or all) and N:On(40) then countBags() end
        bags,all=false,false
        for btn,data in pairs(A.buttons) do update(btn,data) end
    end)
    DFUI:NewCallbacks("Bars",{macroIcons=rebuild,reagentCount=rebuild})
end)

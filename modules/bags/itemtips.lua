-- Uses the same item resolvers as vendor prices. No hooks on hidden tooltip scanners.
setfenv(1,DFUI:GetEnv())
local T,I=DFUI.ItemInfo,DFUI.Inventory
DFUI:NewDefaults("Items",{
    itemDetails={true,"checkbox",nil,nil,"物品与商人",31,"提示框显示装等、附魔、物品编号和堆叠"},
    stockDetails={true,"checkbox",nil,nil,"物品与商人",32,"提示框显示各角色背包与银行库存"},
    professionDetails={true,"checkbox",nil,nil,"物品与商人",33,"提示框显示材料用途和采集需求"},
})

local function on(key)
    local db=DFUI.tempDB.Items
    return db and db.enabled~=false and db[key] and not T.externalTips
end
local function left(t,i)
    local line=_G[t:GetName().."TextLeft"..i]
    return line and line:GetText()
end
local function add(t,title,text)
    t:AddDoubleLine(title,tostring(text),.72,.72,.72,1,1,1)
end

-- 1.12 没有插行接口。沿用第二行的正文字体，保留标题、原生换行和钱币锚点。
function T:ShowItemLevel(t,id)
    if not id or not on("itemDetails") then return end
    local level=self:Level(id)
    if not level then return end
    local text=string.format(DFUI.L("物品等级 %d"),level)
    if t:NumLines()==1 then
        t:AddLine(text,1,.82,0)
        return
    end
    local name=t:GetName()
    local line=_G[name.."TextLeft2"]
    local original=line and line:GetText()
    local prefix="|cffffd100"..text.."|r\n"
    if not original or original==text or string.find(original,prefix,1,true)==1 then return end
    line:SetText(prefix..original)
    local right=_G[name.."TextRight2"]
    if right and right:IsShown() and right:GetText() then right:SetText("\n"..right:GetText()) end
end

-- Snapshots are replaced atomically. Index each once and let old indices expire.
local indexes=setmetatable({},{__mode="k"})
local function count(snap,id)
    if type(snap)~="table" or type(snap.slots)~="table" then return 0 end
    if not indexes[snap] then
        local counts={}
        for _,s in ipairs(snap.slots) do
            if type(s)=="table" and (type(s.id)=="number" or type(s.id)=="string")
                and type(s.count)=="number" and s.count>0 then
                local code=tostring(s.id)
                counts[code]=(counts[code] or 0)+s.count
            end
        end
        indexes[snap]=counts
    end
    return indexes[snap][id] or 0
end

local function stock(t,id)
    if type(DFUI_InventoryDB)~="table" or not I:Option("rememberStock") then return end
    local total,rows=0,{}
    for key,owner in pairs(DFUI_InventoryDB) do
        if type(key)=="string" and type(owner)=="table" then
            local n=count(owner.bags,id)+count(owner.bank,id)
            if n>0 then
                total=total+n
                table.insert(rows,key)
            end
        end
    end
    if total==0 then return end
    table.sort(rows)
    add(t,DFUI.L("库存合计"),total)
    local realm=GetRealmName().." / "
    for _,key in ipairs(rows) do
        local owner=DFUI_InventoryDB[key]
        local name=key
        if string.sub(key,1,string.len(realm))==realm then name=string.sub(key,string.len(realm)+1) end
        local bags=owner.bags and count(owner.bags,id) or "?"
        local bank=owner.bank and count(owner.bank,id) or "?"
        add(t,name,DFUI.L("背包 ")..bags..DFUI.L("  银行 ")..bank)
    end
end

function T:Append(t,link,method)
    local details,uses,counts=on("itemDetails"),on("professionDetails"),on("stockDetails")
    if not (details or uses or counts) then return end
    local code=I:ItemId(link)
    local id=tonumber(code)
    if not id or not t:GetName() then return end
    local lines={}
    for i=1,t:NumLines() do
        local s=left(t,i)
        if s then lines[s]=true end
    end
    -- 任务物品的长说明会撑宽提示框，数值跟随标签，避免被推到最右端。
    local quest=method=="SetQuestLogItem" or method=="SetQuestItem"
    local label=DFUI.L("物品 ID")
    local idLine=quest and (label.."  |cffffffff"..id.."|r")
    if details and not lines[label] and not lines[idLine] then
        local _,_,item=string.find(link,"(item:[^|]+)")
        local _,_,_,_,_,_,limit,equip=GetItemInfo(item)
        if equip and equip~="" and equip~="INVTYPE_BAG" and equip~="INVTYPE_AMMO" then
            self:ShowItemLevel(t,id)
        end
        local effect,stone=self:Effect(link)
        if effect and not lines[effect] then
            add(t,DFUI.L(stone and "附魔 / 宝石效果" or "附魔"),effect)
        end
        if limit and limit>1 then add(t,DFUI.L("堆叠上限"),limit) end
        if quest then t:AddLine(idLine,.72,.72,.72)
        else add(t,label,id) end
    end
    local groups=uses and self.uses[id]
    if groups then
        for i=1,table.getn(groups),2 do
            if not lines[groups[i]] then add(t,groups[i],groups[i+1]) end
        end
    end
    if counts and not lines[DFUI.L("库存合计")] then stock(t,code) end
end

function T:Gather(t)
    if not on("professionDetails") or not GetMouseFocus or not GetNumSkillLines then return end
    local focus=GetMouseFocus()
    if not focus or (focus~=WorldFrame and focus~=Minimap) then return end
    local label=DFUI.L("采集需求")
    local node=self.nodes[left(t,1)]
    local skill,req
    if node then skill,req=node[1],node[2] end
    for i=1,t:NumLines() do
        local line=left(t,i)
        if line==label then return end
        if focus==WorldFrame and UNIT_SKINNABLE and line and string.find(line,UNIT_SKINNABLE,1,true) then
            local level=UnitLevel("mouseover")
            if level and level>0 then
                skill=GetLocale()=="enUS" and "Skinning" or "剥皮"
                req=level>=20 and level*5 or math.max(0,(level-10)*10)
            end
        end
    end
    if not skill then return end
    for i=1,GetNumSkillLines() do
        local name,_,_,rank=GetSkillLineInfo(i)
        if name==skill and rank then
            local ok=rank>=req
            t:AddDoubleLine(label,skill.." "..rank.." / "..req,.72,.72,.72,ok and .4 or 1,ok and 1 or .35,.35)
            t:Show()
            return
        end
    end
end

-- Bagshui owns its windows and movement. Read complete snapshots only, without
-- initializing inventory automation or touching another addon's controls.
local function watchExternalBags()
    local f=CreateFrame("Frame")
    local bank,delay,retries
    local function save(owner,area)
        local list=I:Scan(I[area])
        if not list.complete then return end
        for _,s in ipairs(list) do if s.locked or s.unresolved then return end end
        I:SaveStock(owner,list,area)
        return true
    end
    for _,e in ipairs({"PLAYER_ENTERING_WORLD","BAG_UPDATE","BANKFRAME_OPENED","BANKFRAME_CLOSED",
            "PLAYERBANKSLOTS_CHANGED","PLAYERBANKBAGSLOTS_CHANGED","ITEM_LOCK_CHANGED"}) do f:RegisterEvent(e) end
    f:SetScript("OnEvent",function()
        if event=="BANKFRAME_OPENED" then bank=true
        elseif event=="BANKFRAME_CLOSED" or event=="PLAYER_ENTERING_WORLD" then bank=false end
        delay,retries=.15,0
        f:Show()
    end)
    f:SetScript("OnUpdate",function()
        delay=delay-arg1
        if delay>0 then return end
        f:Hide()
        if not on("stockDetails") or not I:Option("rememberStock") or I:Active() then return end
        local key=I:CharacterKey()
        local owner=I:SavedOwner(key)
        if owner==false then return end
        _G.DFUI_InventoryDB=DFUI_InventoryDB or {}
        owner=owner or {}
        DFUI_InventoryDB[key]=owner
        if CursorHasItem() or not save(owner,"bags") or (bank and not save(owner,"bank")) then
            retries=retries+1
            if retries<10 then delay=.25 f:Show() end
        end
    end)
    f:Hide()
    return f
end

DFUI.Tweaks:Login(function()
    if not DFUI.tempDB.Items.enabled then return end
    -- Leave legacy tooltip lines alone on characters that have not switched yet.
    T.externalTips=IsAddOnLoaded and IsAddOnLoaded("S_ItemTip")
    if GameTooltip and not T.externalTips then
        HookScript(GameTooltip,"OnShow",function() T:Gather(GameTooltip) end)
        if I:External() or not I:Option("enabled") then T.stockWatcher=watchExternalBags() end
    end
end)

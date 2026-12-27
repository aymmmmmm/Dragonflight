-- Plan one or two replacements. No inventory actions are performed here.
local C,E=DFUI.ItemCompare,DFUI.Equipment
local TWO,ONE,MAIN,OFF="INVTYPE_2HWEAPON","INVTYPE_WEAPON","INVTYPE_WEAPONMAINHAND","INVTYPE_WEAPONOFFHAND"
local labels={DFUI.L("头部"),DFUI.L("颈部"),DFUI.L("肩部"),DFUI.L("衬衣"),DFUI.L("胸部"),DFUI.L("腰部"),DFUI.L("腿部"),DFUI.L("脚"),DFUI.L("手腕"),DFUI.L("手"),DFUI.L("戒指").." 1",DFUI.L("戒指").." 2",
    DFUI.L("饰品").." 1",DFUI.L("饰品").." 2","背部","主手","副手","远程","战袍",[0]="弹药"}
local function key(link)
    local _,_,item=string.find(link or "","(item:[%d:%-]+)")
    return item
end
C.Key=key
local function id(item)
    local _,_,n=string.find(item or "","item:(%d+)")
    return tonumber(n)
end
local function dual(kind)
    if kind==ONE or kind==OFF then return true end
    if GetNumSkillLines then
        for i=1,GetNumSkillLines() do
            local name,header=GetSkillLineInfo(i)
            if not header and (name=="Dual Wield" or name=="双武器" or name=="双持") then return true end
        end
    end
    if BOOKTYPE_SPELL and GetSpellName then
        local i=1
        while i<=512 do
            local name=GetSpellName(i,BOOKTYPE_SPELL)
            if not name then break end
            if name=="Dual Wield" or name=="双武器" or name=="双持" then return true end
            i=i+1
        end
    end
    return false
end
local function worn(slot,read)
    local inv=GetInventorySlotInfo(slot==0 and "AmmoSlot" or E.slots[slot].."Slot")
    local row={slot=slot,inv=inv,label=labels[slot]}
    if not read then return row end
    row.item=key(GetInventoryItemLink("player",inv))
    if row.item then
        local name,_,_,_,_,_,_,kind=GetItemInfo(row.item)
        row.kind=kind
        row.pending=not name or not kind or kind==""
    elseif GetInventoryItemTexture("player",inv) or (GetInventoryItemQuality and GetInventoryItemQuality("player",inv)) then
        row.pending=true
    else
        row.empty=true
    end
    return row
end
local function pairedChoices(item,needMain,canDual)
    local choices,seen={},{}
    for _,s in ipairs(DFUI.Inventory:Scan(DFUI.Inventory.bags)) do
        local k=s.equip
        if s.item and not seen[s.item] and s.item~=item and
            ((needMain and (k==MAIN or k==ONE)) or
            (not needMain and (k=="INVTYPE_SHIELD" or k=="INVTYPE_HOLDABLE" or (canDual and (k==ONE or k==OFF))))) then
            table.insert(choices,{item=s.item,name=s.name,label=needMain and DFUI.L("主手") or DFUI.L("副手")})
            seen[s.item]=true
        end
    end
    return choices
end
local function sameWeapon(a,b)
    if a==MAIN or a==OFF then a=ONE end
    if b==MAIN or b==OFF then b=ONE end
    return a==b and (a==ONE or a==TWO or a=="INVTYPE_RANGED" or a=="INVTYPE_RANGEDRIGHT" or a=="INVTYPE_THROWN")
end

function C:Build(item,kind,slot,index,delta)
    local plan={}
    local function read(k)
        local stats=self:Read(k)
        if not stats then plan.pending=true end
        return stats
    end
    local first=worn(slot,item)
    local second,combined,partner,paired
    if slot==11 or slot==13 then
        second=worn(slot+1,item)
        if second.empty and not first.empty then first,second=second,first end
    elseif not item then
        if kind==ONE then second=worn(17) end
    elseif slot==16 or slot==17 then
        local main=slot==16 and first or worn(16,true)
        local off=slot==17 and first or worn(17,true)
        if main.pending or off.pending then
            plan.pending=true
        elseif kind==TWO then
            if not off.empty then second,combined=off,true end
        elseif main.kind==TWO then
            local needMain=slot==17
            first=main
            if needMain then first.warning=DFUI.L("需搭配主手")
            else first.title=DFUI.L("仅换主手，副手留空") end
            if delta then
                local candidates=pairedChoices(item,needMain,dual(off.kind))
                plan.count=table.getn(candidates)
                partner=candidates[index]
                if partner then
                    first.warning=nil
                    first.title=DFUI.L("替换主副手后")
                    second,paired=partner,true
                end
            end
        elseif kind==ONE and dual(off.kind) then
            second=off
        end
    end
    plan[1],plan[2]=first,second
    if first.pending or (second and second.pending) then plan.pending=true end
    if not item or not delta or plan.pending then return plan end
    local new=read(item)
    if not new then return plan end
    local extra
    if combined or paired then
        extra=read(second.item)
        if not extra then return plan end
        first.title=DFUI.L("替换主副手后")
    end
    for i,row in ipairs(plan) do
        if not row.warning and (i==1 or not (combined or paired)) then
            local other=i==1 and second or first
            if new.unique and other and not combined and id(other.item)==id(item) then
                row.warning=DFUI.L("唯一装备冲突")
            else
                local old=row.empty and {values={}} or read(row.item)
                if old then
                    local pattern=string.find(row.label,"%d$") and DFUI.L("替换%s 后") or DFUI.L("替换%s后")
                    row.title=row.title or (row.empty and DFUI.L("填入空槽") or string.format(pattern,row.label))
                    row.rows,row.partial,row.known=self:Delta(new,old,paired and extra,combined and extra,sameWeapon(kind,row.kind))
                end
            end
        end
    end
    return plan
end

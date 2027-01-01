-- Server-confirmed personal receipts only. No prediction from loot slots,
-- roll submission, chat sender names or inventory deltas.
local M=DFUI.Motion
local receipts,results={},{}
local function pattern(fmt)
    if not fmt or fmt=="" then return end
    fmt=string.gsub(fmt,"%%%d+%$([sd])","%%%1")
    fmt=string.gsub(fmt,"%%s|Hitem:%%d:%%d:%%d:%%d|h%[%%s%]|h%%s","%%s")
    fmt=string.gsub(fmt,"([%(%)%.%+%-%*%?%[%]%^%$])","%%%1")
    fmt=string.gsub(fmt,"%%s","(.+)")
    fmt=string.gsub(fmt,"%%d","(%%d+)")
    return "^"..fmt.."$"
end
-- Match quantities first. The single-item %s can also swallow a trailing xN.
for _,key in ipairs({"LOOT_ITEM_SELF_MULTIPLE","LOOT_ITEM_PUSHED_SELF_MULTIPLE","LOOT_ITEM_SELF","LOOT_ITEM_PUSHED_SELF"}) do
    if _G[key] then table.insert(receipts,pattern(_G[key])) end
end
for _,key in ipairs({"LOOT_ROLL_ROLLED_NEED_SELF","LOOT_ROLL_ROLLED_GREED_SELF","LOOT_ROLL_ROLLED_SELF",
        "LOOT_ROLL_YOU_WON_NO_SPAM_NEED","LOOT_ROLL_YOU_WON_NO_SPAM_GREED"}) do
    if _G[key] then table.insert(results,pattern(_G[key])) end
end
function M.receipt(message)
    local _,_,key,name=string.find(message,"|H(item:[%d:%-]+)|h%[(.-)%]|h")
    if not key or not name or name=="" then return end
    for _,pat in ipairs(results) do
        local _,_,a,b=string.find(message,pat)
        if a and b then
            local num=tonumber(a) or tonumber(b)
            if num and num>0 and num<=100 then return "roll",key,name,num end
        end
    end
    for _,pat in ipairs(receipts) do
        local _,_,a,b=string.find(message,pat)
        if a then return "item",key,name,tonumber(a) or tonumber(b) or 1 end
    end
end

local function fly(e,t)
    local icon=M.layer(e,1)
    if t==0 then icon:SetTexture(e.data) DFUI.ItemArt.Icon(icon) end
    local w=e.host:GetWidth()*(.2+.65*t)
    local left=not e.preview and e.host:GetCenter()
    local side=left and left<UIParent:GetWidth()/2 and 1 or -1
    local u=1-t
    M.place(icon,w,w,side*(30*u+45*u*u),60*u,t<.75 and t/.75 or 4*u)
end

local function label(parent,template,x,y,w,h,align)
    local text=parent:CreateFontString(nil,"OVERLAY",template)
    text:SetWidth(w)
    text:SetHeight(h)
    text:SetJustifyH(align or "CENTER")
    text:SetJustifyV("MIDDLE")
    text:SetPoint("CENTER",parent,"CENTER",x,y)
    return text
end

local received={zhCN="你获得了",zhTW="你獲得了",enUS="You received",deDE="Ihr erhaltet",
    frFR="Vous recevez",esES="Has recibido",ruRU="Вы получили",koKR="획득한 아이템"}
function M.lootPanel(parent,roll)
    local f=CreateFrame("Frame",nil,parent)
    f:EnableMouse(false)
    f:SetWidth(276)
    f:SetHeight(roll and 80 or 96)
    if roll then
        f.item=label(f,"GameFontNormal",0,-49,244,32)
        f.number=label(f,"GameFontNormalLarge",0,0,80,30)
        DFUI.LootRoll.art.Font(f.number,true,21)
        f.number:SetShadowColor(0,0,0,1)
        f.number:SetShadowOffset(1,-1)
    else
        -- LootWonAlertFrameTemplate uses a 52px icon at (22,23).
        f.title=label(f,"GameFontNormal",26.5,22,167,16,"LEFT")
        f.title:SetText(YOU_RECEIVED_LABEL or received[GetLocale()] or received.enUS)
        f.item=label(f,"GameFontNormal",29.5,-10.5,167,33,"LEFT")
        f.count=label(f,"GameFontHighlight",-89,-13,42,18,"RIGHT")
        DFUI.LootRoll.art.Font(f.count,true,14)
        f.count:SetShadowColor(0,0,0,1)
        f.count:SetShadowOffset(1,-1)
    end
    return f
end

local function itemName(f,info,w)
    M.noticeText(f.item,info.name,w)
    local color=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[info.quality]
    if color then f.item:SetTextColor(color.r,color.g,color.b)
    else f.item:SetTextColor(1,.82,0) end
end

local function toast(e,t)
    local f=e.host
    local alpha=M.unit(t/.2)*M.unit((e.duration-t)/.7)
    if t==0 then
        local bg=M.sprite(e,1,609618,276,96)
        bg:SetDrawLayer("BACKGROUND")
        local icon=M.layer(e,2)
        icon:SetTexture(e.data.texture)
        DFUI.ItemArt.Icon(icon)
        icon:SetDrawLayer("BORDER")
        M.place(icon,52,52,-90,-1)
        local rim=M.layer(e,3)
        DFUI.LootRoll.art.Rim(rim,e.data.quality)
        rim:SetDrawLayer("ARTWORK")
        M.place(rim,58,58,-90,-1)
        f.count:SetText(e.data.count and e.data.count>1 and tostring(e.data.count) or "")
        itemName(f,e.data,167)
    end
    f:SetAlpha(alpha)
    M.sprite(e,4,3550,286,109,0,0,M.unit(t/.2)*M.unit((.7-t)/.5)):SetBlendMode("ADD")
    M.sprite(e,5,3556,171,75,-62.5+165*M.unit((t-.1)/.425),1.5,M.unit(t/.1)*M.unit((.525-t)/.25)):SetBlendMode("ADD")
end

local function sequence(e,i,id,x,y,start,length,t)
    if t>=start and t<start+length then
        local a=DFUI.MotionArt[id]
        M.sprite(e,i,id,a[1],a[2],x,y,1,(t-start)/length):SetDrawLayer("ARTWORK")
    else M.layer(e,i):Hide() end
end

-- The existing Need button plays the 1.47s roll. Start the reveal at
-- the glow, independently of the lifetime/reuse of that clickable frame.
local function reveal(e,t)
    local f=e.host
    if t==0 then
        itemName(f,e.data,244)
        f.number:SetText(tostring(e.data.number))
        local shade=M.sprite(e,6,397908,268,42,0,-49,.8)
        shade:SetDrawLayer("BACKGROUND")
        shade:SetTexCoord(1/512,285/512,124/512,200/512)
    end
    f:SetAlpha(M.unit((e.duration-t)/.4))
    f.number:SetAlpha(M.unit((t-1.92)/.1))
    sequence(e,1,22064,0,0,0,1.67,t)
    sequence(e,2,22058,-3,28,1.67,.3,t)
    sequence(e,3,22058,10,28,1.72,.35,t)
    sequence(e,4,22057,6,6,1.82,.4,t)
    sequence(e,5,22065,0,43,1.92,.7,t)
end

M.preview.fly,M.preview.toast,M.preview.reveal=fly,toast,reveal

local function hide(e) e.host:Hide() end
local function notify(info)
    local roll=info.number~=nil
    local kind=roll and "roll" or "item"
    local frames=M.notices[kind]
    local n=1
    for i=1,3 do
        if not frames[i] or not frames[i]:IsShown() then n=i break end
        if frames[i].started<frames[n].started then n=i end
    end
    local f=frames[n]
    if not f then
        f=M.lootPanel(UIParent,roll)
        f:SetFrameStrata("HIGH")
        frames[n]=f
    end
    M.stop(f,"notice")
    f.started=GetTime()
    f:Show()
    M.layoutNotices()
    M.play(f,"notice",roll and 3.4 or 3,roll and reveal or toast,info,hide)
end

local pending={}
local function receipt(key,name,count,retry)
    local _,_,q,_,_,_,_,_,texture=GetItemInfo(key)
    if not texture or not q then
        if not retry then pending[key]={name=name,count=count,untilTime=GetTime()+1.5} end
        return false
    end
    local bag=MainMenuBarBackpackButton
    if bag and bag:IsVisible() and DFUI.tempDB.Bags and DFUI.tempDB.Bags.enabled
        and not (DFUIInventory and DFUIInventory:IsVisible()) then
        M.play(bag,"fly",1,fly,texture)
    end
    if q>=3 then notify({name=name,texture=texture,quality=q,count=count}) end
    return true
end
local function allowed()
    local cfg=DFUI.tempDB.Loot
    return M.enabled and cfg and cfg.enabled and not cfg.no_animation
end
local function retry()
    local now=GetTime()
    if this.at and now<this.at then return end
    this.at=now+.15
    for key,data in pairs(pending) do
        if not allowed() or now>=data.untilTime or receipt(key,data.name,data.count,true) then pending[key]=nil end
    end
    if not next(pending) then this:SetScript("OnUpdate",nil) end
end
local events=CreateFrame("Frame")
events:RegisterEvent("CHAT_MSG_LOOT")
events:RegisterEvent("PLAYER_LEAVING_WORLD")
events:SetScript("OnEvent",function()
    if event=="PLAYER_LEAVING_WORLD" then
        pending={}
        this:SetScript("OnUpdate",nil)
    elseif allowed() and arg1 then
        local kind,key,name,value=M.receipt(arg1)
        if kind=="roll" then
            local _,_,quality=GetItemInfo(key)
            notify({name=name,number=value,quality=quality})
        elseif kind=="item" then
            -- Multiple receipts can arrive before the first cache lookup succeeds.
            local previous=pending[key]
            if previous and GetTime()<previous.untilTime then value=value+previous.count end
            if receipt(key,name,value) then pending[key]=nil else this:SetScript("OnUpdate",retry) end
        end
    end
end)

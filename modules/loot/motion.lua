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
for _,key in ipairs({"LOOT_ITEM_SELF","LOOT_ITEM_SELF_MULTIPLE","LOOT_ITEM_PUSHED_SELF","LOOT_ITEM_PUSHED_SELF_MULTIPLE"}) do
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
        if string.find(message,pat) then return "item",key,name end
    end
end

local function fly(e,t)
    local icon=M.layer(e,1)
    if t==0 then icon:SetTexture(e.data) end
    local w=e.host:GetWidth()*(.2+.65*t)
    local left=not e.preview and e.host:GetCenter()
    local side=left and left<UIParent:GetWidth()/2 and 1 or -1
    local u=1-t
    M.place(icon,w,w,side*(30*u+45*u*u),60*u,t<.75 and t/.75 or 4*u)
end

local function label(parent,template,x,y,w)
    local text=parent:CreateFontString(nil,"OVERLAY",template)
    text:SetWidth(w)
    text:SetHeight(29)
    text:SetPoint("CENTER",parent,"CENTER",x,y)
    return text
end

local function toast(e,t)
    local f=e.host
    local alpha=M.unit(t/.2)*M.unit((e.duration-t)/.7)
    if t==0 then
        local bg=M.sprite(e,1,5003,276,96)
        bg:SetDrawLayer("BACKGROUND")
        local icon=M.layer(e,2)
        icon:SetTexture(e.data.texture)
        M.place(icon,38,38,-90,0)
        f.item:SetText(e.data.name)
        local color=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[e.data.quality]
        if color then f.item:SetTextColor(color.r,color.g,color.b) end
    end
    f:SetAlpha(alpha)
    M.sprite(e,3,3550,286,109,0,0,.65*M.unit(1-(t-.2)/.5)):SetBlendMode("ADD")
    M.sprite(e,4,3556,171,75,-85+165*M.unit(t/.525),0,.7*M.unit((.525-t)/.25)):SetBlendMode("ADD")
end

local function sequence(e,i,id,x,y,start,length,t)
    if t>=start and t<start+length then
        local a=DFUI.MotionArt[id]
        M.sprite(e,i,id,a[1],a[2],x,y,1,(t-start)/length)
    else M.layer(e,i):Hide() end
end

-- The existing Need button plays the 1.47s roll. Start the reveal at
-- the glow, independently of the lifetime/reuse of that clickable frame.
local function reveal(e,t)
    local f=e.host
    if t==0 then
        f.item:SetText(e.data.name)
        f.number:SetText(tostring(e.data.number))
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

local pool={}
local function hide(e) e.host:Hide() end
local function notify(info)
    local roll=info.number~=nil
    local kind=roll and "roll" or "item"
    if not pool[kind] then pool[kind]={} end
    local frames=pool[kind]
    local n=1
    for i=1,3 do
        if not frames[i] or not frames[i]:IsShown() then n=i break end
        if frames[i].started<frames[n].started then n=i end
    end
    local f=frames[n]
    if not f then
        f=CreateFrame("Frame",nil,UIParent)
        f:EnableMouse(false)
        f:SetFrameStrata("HIGH")
        f:SetWidth(276)
        f:SetHeight(80)
        f.item=label(f,"GameFontNormal",roll and 0 or 22,roll and -42 or 0,roll and 244 or 170)
        if roll then f.number=label(f,"GameFontNormalLarge",0,0,80) end
        frames[n]=f
    end
    M.stop(f,"notice")
    f.started=GetTime()
    f:ClearAllPoints()
    if roll then
        f:SetPoint("BOTTOM",UIParent,"BOTTOM",0,160+(n-1)*98)
    else
        f:SetPoint("TOP",UIParent,"TOP",0,-85-(n-1)*80)
    end
    f:Show()
    M.play(f,"notice",roll and 3.4 or 3,roll and reveal or toast,info,hide)
end

local pending={}
local function receipt(key,name,retry)
    local _,_,q,_,_,_,_,_,texture=GetItemInfo(key)
    if not texture or not q then
        if not retry then pending[key]={name=name,untilTime=GetTime()+1.5} end
        return false
    end
    local bag=MainMenuBarBackpackButton
    if bag and bag:IsVisible() and DFUI.tempDB.Bags and DFUI.tempDB.Bags.enabled
        and not (DFUIInventory and DFUIInventory:IsVisible()) then
        M.play(bag,"fly",1,fly,texture)
    end
    if q>=3 then notify({name=name,texture=texture,quality=q}) end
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
        if not allowed() or now>=data.untilTime or receipt(key,data.name,true) then pending[key]=nil end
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
        local kind,key,name,num=M.receipt(arg1)
        if kind=="roll" then
            notify({name=name,number=num})
        elseif kind=="item" then
            if receipt(key,name) then pending[key]=nil else this:SetScript("OnUpdate",retry) end
        end
    end
end)

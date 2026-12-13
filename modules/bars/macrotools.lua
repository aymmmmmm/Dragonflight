local N=DFUI.Tweaks
local function parse(msg)
    msg=string.gsub(msg,"^%s*(.-)%s*$","%1")
    local _,_,b,s=string.find(msg,"^(%d+)%s+(%d+)$")
    if b then return "bag",tonumber(b),tonumber(s) end
    if string.find(msg,"^%d+$") then return "inventory",tonumber(msg) end
    if msg~="" then return "name",string.lower(msg) end
end
N.ParseUse=parse
local function use(msg)
    if not N:On(37) or not msg or CursorHasItem() then return end
    local typ,b,s=parse(msg)
    if typ=="inventory" then
        if b>=0 and b<=23 and GetInventoryItemLink("player",b) then UseInventoryItem(b) end
        return
    end
    if typ=="name" then
        local found
        for bag=4,0,-1 do
            for slot=1,GetContainerNumSlots(bag) or 0 do
                local link=GetContainerItemLink(bag,slot)
                local _,_,name=string.find(link or "","%[(.-)%]")
                if name and string.lower(name)==b then found={bag,slot} break end
            end
            if found then break end
        end
        if not found then return end
        b,s=unpack(found)
    end
    if not b or b<0 or b>4 or not s or s<1 or s>(GetContainerNumSlots(b) or 0) then return end
    local texture,_,locked=GetContainerItemInfo(b,s)
    if texture and not locked then UseContainerItem(b,s) end
end
local function register(alias,key)
    for name,value in pairs(_G) do
        if type(name)=="string" and string.find(name,"^SLASH_") and type(value)=="string" and string.lower(value)==alias then
            N.commandOwners[alias]=name
            DEFAULT_CHAT_FRAME:AddMessage("DFUI 保留已有命令 "..alias.." ("..name..")")
            return
        end
    end
    _G["SLASH_"..key.."1"]=alias
    SlashCmdList[key]=use
    N.commandOwners[alias]="DFUI"
end

DFUI:NewMod("MacroTools",22,function()
    N:Login(function()
        if not N:On(37) then return end
        N.commandOwners={}
        register("/use","DFUINATIVEUSE")
        register("/equip","DFUINATIVEEQUIP")
        -- Only suppress directives during an identified synchronous macro call.
        -- Never infer macro origin from the contents of a typed chat line.
        local depth=0
        local function finish(ok,...)
            depth=depth-1
            if not ok then error(arg[1]) end
            return unpack(arg)
        end
        local function wrap(key)
            local old=_G[key]
            if type(old)~="function" then return end
            _G[key]=function(...)
                if key=="UseAction" and not (arg[1] and GetActionText(arg[1])) then return old(unpack(arg)) end
                depth=depth+1
                return finish(pcall(old,unpack(arg)))
            end
        end
        wrap("UseAction")
        wrap("RunMacro")
        local send=_G.SendChatMessage
        _G.SendChatMessage=function(...)
            local text=arg[1]
            if depth>0 and text and (text=="#showtooltip" or string.find(text,"^#showtooltip%s")) then return end
            return send(unpack(arg))
        end
        local history=ChatFrameEditBox.AddHistoryLine
        ChatFrameEditBox.AddHistoryLine=function(...)
            if depth>0 then return end
            return history(unpack(arg))
        end
    end)
end)

-- Lua 5.0.3. Optional second argument: extracted patch-9 FrameXML directory.
local log,stock=print,arg[2]
local function read(path)
    local f=assert(io.open(path,"r"))
    local text=f:read("*a")
    f:close()
    return text
end
local onMouseover
if stock then
    dofile(stock.."/TargetFrame.lua")
    local _,_,script=string.find(read(stock.."/GameTooltip.xml"),"<OnEvent>(.-)</OnEvent>")
    onMouseover=assert(loadstring(script))
else
    -- Minimal native cache contract for runners without client files.
    function TargetFrame_CheckChallenges(unit)
        local _,guid=UnitExists(unit)
        local cache=Turtle_ChallengesCache[GetRealmName()]
        if guid and not cache[guid] then
            cache[guid]=0
            SendAddonMessage("TW_UI","REQUEST_PLAYER_CHALLENGES;"..guid,"GUILD")
        end
    end
    function TargetFrame_HandleChallenges(message)
        local parts=explode(message,";")
        Turtle_ChallengesCache[GetRealmName()][parts[1]]=tonumber(parts[2])
    end
    onMouseover=function() TargetFrame_CheckChallenges("mouseover") end
end
local source=read("tests/ui_interaction.lua")
local run=assert(loadstring(string.sub(source,1,assert(string.find(source,"DFUI.gui.Base=",1,true))-1).."return run"))()
DFUI.gui.Base={scrollChildren={[6]=CreateFrame()}}
SUPERWOW_VERSION=1
run("Gui-superwow")
local realm,over,requests,changes="New",nil,0,0
local old={other=9}
Turtle_ChallengesCache={version="keep",Old=old}
function GetRealmName() return realm end
function UnitExists(unit)
    if unit=="mouseover" then unit=over end
    return unit~=nil,unit
end
function UnitIsUnit(a,b) return a==b end
function UnitIsPlayer(unit) return UnitExists(unit) end
function SendAddonMessage(prefix,message,channel)
    assert(prefix=="TW_UI" and message=="REQUEST_PLAYER_CHALLENGES;"..over and channel=="GUILD")
    requests=requests+1
end
function explode(text,delimiter)
    local _,_,guid,mask=string.find(text,"^(.-)"..delimiter.."(%d+)$")
    return {guid,mask}
end
ADDON_MSG_ARRAY_DELIMITER=";"
Turtle_AvailableChallenges={"challenge"}
GameTooltip=CreateFrame("Frame","GameTooltip")
GameTooltipTextLeft1=CreateFrame()
GameTooltip_UnitColor=noop
UnitFrame_OnEnter,UnitFrame_OnLeave=noop,noop
function SetMouseoverUnit(unit)
    changes=changes+1
    over=unit
    local frame=this
    this,event=GameTooltip,"UPDATE_MOUSEOVER_UNIT"
    onMouseover()
    this=frame
end
DFUI.gui.SuperWoW:InstallHooks()
this=CreateFrame()
this.unit="player"
UnitFrame_OnEnter()
assert(over=="player" and requests==1 and Turtle_ChallengesCache.New.player==0)
UnitFrame_OnLeave()
assert(not over and changes==2)
UnitFrame_OnEnter()
assert(over=="player" and requests==1)
Turtle_ChallengesCache.New=nil
TargetFrame_HandleChallenges("player;3")
assert(Turtle_ChallengesCache.New.player==3)
TargetFrame_CheckChallenges("mouseover")
assert(requests==1 and Turtle_ChallengesCache.New.player==3)
assert(Turtle_ChallengesCache.Old==old and old.other==9 and Turtle_ChallengesCache.version=="keep")
UnitFrame_OnLeave()
realm=nil
this.unit="target"
UnitFrame_OnEnter()
assert(over=="target" and requests==1)
UnitFrame_OnLeave()
realm="Other"
Turtle_ChallengesCache=nil
UnitFrame_OnEnter()
assert(over=="target" and requests==2 and Turtle_ChallengesCache.Other.target==0)
UnitFrame_OnLeave()
DFUI.tempDB.SuperWoW.mouseoverCast=false
UnitFrame_OnEnter()
UnitFrame_OnLeave()
assert(not over and changes==8)
log("PASS: challenge cache, native request and reply, mouseover enter/leave and opt-out")

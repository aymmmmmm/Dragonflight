-- Disposable Lua 5.0 VM. Load real DFUI defaults and upstream registration
-- metadata. Never activate a game hook or an original module's enable function.
local output,abort=print,error
local f=assert(io.open("tests/native.lua"))
local src=f:read("*a")
f:close()
assert(loadstring(string.sub(src,1,assert(string.find(src,"local N=DFUI.Tweaks",1,true))-1)))()
DFUI:InitTempDB()
local N=DFUI.Tweaks
local function emit(...)
    local row={}
    for i=1,arg.n do
        local x=arg[i]
        if type(x)=="table" then
            if x.r then x=table.concat({x.r,x.g,x.b,x.a},",") else x=table.concat(x,",") end
        end
        row[i]=tostring(x)
    end
    output(table.concat(row,"\t"))
end
gsub,strsub,strlen=string.gsub,string.sub,string.len
FRIENDS_LEVEL_TEMPLATE="%d %s"
local folder=arg[2]
local function loadFile(addon,path) dofile(folder.."/"..addon.."/"..path) end
local lang=arg[1]
local base,extra="ShaguTweaks","ShaguTweaks-extras"
ShaguTweaks_locale={enUS={}}
loadFile(base,"locales/translations_"..lang..".lua")
loadFile(base,"main.lua")
error=abort
function GetAddOnInfo(n) return n,n end
function ShaguTweaks.GetGlobalEnv() return _G end
function ShaguTweaks.GetExpansion() return "vanilla" end
if arg[3]=="enhanced" then
    TargetHPText,TargetHPPercText=CreateFrame(),CreateFrame()
    GetPlayerBuffID,CombatLogAdd,SpellInfo=noop,noop,noop
end
local filename,records,sentinel=nil,{},{}
local register=ShaguTweaks.register
function ShaguTweaks:register(mod)
    register(self,mod)
    records[filename]=mod
    mod.enable=noop
    -- Stop at registration. Top-level edits, global hooks and game interactions
    -- in the rest of the module are outside this metadata probe.
    abort(sentinel)
end
local function eventFor(frame,e,name)
    this,event,arg1=frame,e,name
    frame:GetScript("OnEvent")()
end
for _,addon in ipairs({base,extra}) do
    if addon==extra then
        loadFile(extra,"locales/translations_"..lang..".lua")
        loadFile(extra,"main.lua")
    end
    for row in io.lines(folder.."/"..addon.."/"..addon..".toc") do
        filename=string.gsub(row,"\\","/")
        if string.find(filename,"^mods/.*%.lua$") then
            local ok,err=pcall(loadFile,addon,filename)
            if not ok and err~=sentinel then abort(filename..": "..tostring(err)) end
        end
    end
    eventFor(ShaguTweaks,"ADDON_LOADED",addon)
end
eventFor(ShaguTweaks,"VARIABLES_LOADED")
local T=ShaguTweaks.T
local found=0
for _,m in pairs(records) do found=found+1 end
emit("COUNT",found)
for i,s in ipairs(N.sources) do
    local title=N:Title(s)
    local db=DFUI.tempDB[s[3]]
    local v=N:Resolve(s,ShaguTweaks_config)
    if title then
        assert(title==T[s[1]],s[1])
        for _,bit in ipairs({0,1}) do
            assert(N:Resolve(s,{[title]=bit})==bit,s[1])
        end
    end
    emit("ROW",i,title,v,db[s[4]],db.enabled,N.Translate(i,v))
end
for k,v in pairs(ShaguTweaks.overwrites) do emit("PARAM",k,v) end
for _,key in ipairs({"Map.showSunMoon","Assist.autoStand","Assist.enabled","TargetCast.showBar",
    "Player.textShow","Mini.miniTextShow","Chat.chatURLDetect","WorldMap.markers","Chat.timestampFormat",
    "Chat.timestampBrackets","Chat.chatTimestampColor","Ui.darkTint","Bags.bagScale","Micro.microScale",
    "Raid.width","Raid.height","Raid.rows","Raid.scale","Nameplates.renderMode"}) do
    local _,_,group,name=string.find(key,"^(%w+)%.(%w+)$")
    emit("OTHER",key,DFUI.tempDB[group][name])
end

local busy,last,untilTime=false,nil,0
local _,class=UnitClass("player")
local function escape(s) return (string.gsub(s,"([%(%)%.%%%+%-%*%?%[%]%^%$])","%%%1")) end
local template=SPELL_FAILED_ONLY_SHAPESHIFT
local pattern
if template then
    local a,b=string.find(template,"%%%d*%$?s")
    if a then pattern="^"..escape(string.sub(template,1,a-1)).."(.+)"..escape(string.sub(template,b+1)).."$" end
end
local function switch()
    if not DFUI.Tweaks:Own(24) or busy or not pattern or not arg1 or (class~="DRUID" and class~="WARRIOR") then return end
    if last==arg1 and GetTime()<untilTime then return end
    local _,_,forms=string.find(arg1,pattern)
    if not forms then return end
    forms=string.gsub(string.gsub(forms,"，",","),"、",",")
    for wanted in string.gfind(forms,"[^,]+") do
        wanted=string.gsub(wanted,"^%s*(.-)%s*$","%1")
        for i=1,GetNumShapeshiftForms() do
            local _,name,active,castable=GetShapeshiftFormInfo(i)
            if name==wanted then
                if active then return end
                if castable then
                    busy,last,untilTime=true,arg1,GetTime()+.6
                    local ok,err=pcall(CastShapeshiftForm,i)
                    busy=false
                    if not ok then geterrorhandler()(err) end
                    return
                end
            end
        end
    end
end
DFUI.Assist:register({key="autoStance",title=DFUI.Assist.L.autoStance,default=false,
    desc=DFUI.Assist.L.autoStanceDesc,events={UI_ERROR_MESSAGE=switch}})

-- Test-only instrumentation. Do not count initialization, serialization,
-- mock assertions, defaults or generic settings enumeration as consumers.
local enabled=arg and arg[2]=="trace"
local seen={}
local function output(s) io.write(s,"\n") end
local gui={menuFont=true,menuFontSize=true,settingsLanguage=true,reloadMarker=true,showUnsupported=true}
local function track(values)
    if not enabled then return values end
    return setmetatable({},{
        __index=function(_,key)
            if not seen[key] then
                local info=debug.getinfo(2,"Sl")
                local file=info.source
                if string.find(file,"^@modules/gui/plate_") then
                    if not gui[key] then return values[key] end
                elseif not string.find(file,"^@modules/unit/") and not string.find(file,"^@libs/")
                    and file~="@modules/ui/cooldowns.lua" and file~="@data/plate_settings.lua" then
                    return values[key]
                end
                seen[key]=true
                output("PLATE_READ "..key.." "..string.sub(file,2).." "..info.currentline)
            end
            return values[key]
        end,
        __newindex=function(_,key,value) values[key]=value end,
    })
end
return track

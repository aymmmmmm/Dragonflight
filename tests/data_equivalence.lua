-- Offline Lua 5.0.3: run from Dragonflight with the unpacked reference data folder as arg[1].
local ref=assert(arg[1],"Provide the original data folder")
local function count(t)
    local n=0
    for _ in pairs(t) do n=n+1 end
    return n
end

-- Check both missing and extra keys, primitive types, and aliasing (including zhTW).
local function equal(a,b)
    local forward,backward={},{}
    local function visit(x,y,key)
        if type(x)~="table" then assert(x==y,tostring(key)) return end
        assert(type(y)=="table",tostring(key))
        if forward[x] or backward[y] then
            assert(forward[x]==y and backward[y]==x,tostring(key))
            return
        end
        forward[x],backward[y]=y,x
        for k,v in pairs(x) do visit(v,y[k],k) end
        for k in pairs(y) do assert(x[k]~=nil,tostring(k)) end
    end
    visit(a,b,"root")
end

local function records(path)
    dofile(path.."/questxp.lua")
    dofile(path.."/talents_desc.lua")
    DFUI_Libs={}
    dofile(path.."/vendor.lua")
    local v,t=DFUI_Libs.loadVendorVanilla(),DFUI_Libs.loadVendorTurtle()
    local k=next(v)
    local old=v[k]
    v[k]=-1
    assert(DFUI_Libs.loadVendorVanilla()[k]==old)
    v[k]=old
    return {v,t,DFUI_QuestXPDB,DFUI_QuestXPNames,DFUI_TalentDescriptions,DFUI_TalentSpellMap}
end
local before=records(ref)
-- Exercise the addon loader, not just the eager standalone export fallback.
local noop=function() end
CreateFrame=function() return {SetScript=noop,RegisterEvent=noop} end
local log=print
dofile("core/core.lua")
print=log
local after=records("data")
for i=3,6 do
    local t=after[i]
    assert(next(t)==nil and getmetatable(t))
    local k=next(before[i])
    assert(t[k]~=nil and not getmetatable(t))
    for j=i+1,6 do assert(not next(after[j])) end
end
equal(before,after)
for i,name in ipairs({"vanilla","turtle","rewards","names","descriptions","ranks"}) do
    print("PASS",name,count(after[i]))
end
before,after=nil,nil

local function spells(path,lang)
    GetLocale=function() return lang end
    DFUI_Libs={}
    dofile("data/debuffs.lua")
    dofile("data/casts_enUS.lua")
    dofile("data/casts_zhCN.lua")
    dofile(path.."/plate_data.lua")
    return {DFUI_Libs,DFUI_DebuffData}
end
for _,lang in ipairs({"zhCN","zhTW","enUS","deDE","frFR","esES","ruRU","koKR"}) do
    local old,new=spells(ref,lang),spells("data",lang)
    equal(old,new)
    print("PASS",lang,count(new[1].spells))
end

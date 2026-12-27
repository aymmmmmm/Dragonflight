-- No client, addon dependencies or saved variables. Load the runtime tables
-- the same way as the TOC and compare the actual value returned per language.
local languages={"zhCN","zhTW","enUS","deDE","frFR","esES","ruRU","koKR"}
local base,manifest={},{}
local count=0
local function formats(text)
    local sig=""
    for spec in string.gfind(text,"%%%.?%d*[dsf]") do sig=sig..spec end
    return sig
end
for _,lang in ipairs(languages) do
    DFUI={}
    function GetLocale() return lang end
    dofile("data/preset_locale.lua")
    dofile("data/ui_locale.lua")
    local current={}
    for _,t in ipairs({DFUI.PresetLocale,DFUI.UIStrings}) do
        for key,value in pairs(t) do
            assert(type(value)=="string" and string.find(value,"%S"),lang.." "..key)
            assert(not current[key] or current[key]==value,"conflicting term: "..key)
            assert(not string.find(value,"\239\191\189",1,true),"bad encoding: "..key)
            assert(formats(key)==formats(value),lang.." format "..key)
            if lang~="zhCN" and lang~="zhTW" then
                assert(not string.find(value,"[\228-\233][\128-\191][\128-\191]"),lang.." untranslated "..key)
            end
            assert(DFUI.L(key)==value,key)
            if not current[key] and lang=="zhCN" then count=count+1 end
            current[key]=value
        end
    end
    if lang=="zhCN" then base=current end
    for k in pairs(base) do assert(current[k],lang.." missing "..k) end
    for k in pairs(current) do assert(base[k],lang.." extra "..k) end
    manifest[lang]=current
    assert(DFUI.L("profile:123")=="profile:123" and not DFUI.L(nil))
end
assert(count>=3300)
for _,lang in ipairs(languages) do
    if lang~="enUS" then
        for _,k in ipairs({"删除","姓名板","法术书","背包管理","设置已变化，请重新预览","按键范围","治疗预读","角色属性","自动修理"}) do
            assert(manifest[lang][k] and manifest[lang][k]~=manifest.enUS[k],lang.." English fallback "..k)
        end
    end
end
print("PASS locale catalogs",count,table.getn(languages))

-- Guard direct captions as well as the lookup tables. Match only complete
-- first string literals. Saved IDs, search aliases and parser inputs stay raw.
local setters={SetText=true,AddLine=true,AddDoubleLine=true,SetLabel=true,
    SetTitle=true,SetFormattedText=true}
local scripts,lookups=0,0
local function scan(path)
    local file=assert(io.open(path,"r"))
    for line in file:lines() do
        if not string.find(line,"^%s*%-%-") then
            for method,key in string.gfind(line,":(%a+)%(%s*[\"']([^\"']+)[\"']") do
                if setters[method] then
                    assert(not string.find(key,"[\228-\233][\128-\191][\128-\191]"),path.." hardcoded "..key)
                end
            end
            for key in string.gfind(line,"DFUI%.L%(%s*[\"']([^\"']+)[\"']") do
                if string.find(key,"[\228-\233][\128-\191][\128-\191]") then
                    assert(base[key],path.." missing "..key)
                    lookups=lookups+1
                end
            end
        end
    end
    file:close()
    scripts=scripts+1
end
for line in io.lines("Dragonflight.toc") do
    local _,_,path=string.find(line,"^%s*([^#%s]+%.lua)%s*$")
    if path then scan((string.gsub(path,"\\","/"))) end
end
assert(scripts>0 and lookups>0)
for _,lang in ipairs(languages) do
    for _,n in ipairs({5,10,20,25,40}) do
        local label=assert(manifest[lang][n.." 人"])
        assert(string.find(label,tostring(n),1,true),lang.." "..label)
    end
end
print("PASS direct captions and lookups",scripts,lookups)

-- Read the bundled TrueType Unicode BMP character map in the isolated copy.
-- This checks coverage, not client font selection, shaping or rasterization.
local f=assert(io.open("media/fnt/PlateLabels.ttf","rb"))
local bytes=f:read("*a") f:close()
local function short(at)
    return 256*string.byte(bytes,at+1)+string.byte(bytes,at+2)
end
local function long(at) return short(at)*65536+short(at+2) end
local cmap
for i=0,short(4)-1 do
    local rec=12+i*16
    if string.sub(bytes,rec+1,rec+4)=="cmap" then cmap=long(rec+8) end
end
local base
for i=0,short(cmap+2)-1 do
    local rec=cmap+4+8*i
    local off=cmap+long(rec+4)
    if short(off)==4 and (short(rec)==0 or short(rec)==3) then base=off end
end
assert(base,"Unicode BMP cmap missing")
local n=short(base+6)/2
local coverage={}
for i=0,n-1 do
    local endAt=base+14+2*i
    local startAt=endAt+2*n+2
    local first,last=short(startAt),short(endAt)
    local delta,rangeAt=short(startAt+2*n),startAt+4*n
    local range=short(rangeAt)
    for c=first,last do
        local glyph=range==0 and c or short(rangeAt+range+2*(c-first))
        if (range==0 or glyph~=0) and math.mod(glyph+delta,65536)~=0 then coverage[c]=true end
    end
end
function GetLocale() return "enUS" end
DFUI={defaults={}}
function DFUI:GetInfoOrCons() return '' end
function DFUI:NewDefaults(m,t) self.defaults[m]=self.defaults[m] or {} for k,v in pairs(t) do self.defaults[m][k]=v end end
dofile("data/preset_locale.lua")
dofile("data/ui_locale.lua")
dofile("data/plate_settings.lua")
dofile("modules/gui/plate_locale.lua")
local P=DFUI.PlateSettings
local failed=0
for _,locale in ipairs({"zhTW","koKR","ruRU"}) do
    DFUI.Plates={active={config={settingsLanguage=locale}}}
    local seen,chars,count={},0,0
    local function check(s,key)
        for ch in string.gfind(s,"[%z\1-\127\194-\244][\128-\191]*") do
            if not seen[ch] then
                seen[ch]=true
                local c=string.byte(ch)
                if c>=224 then c=(c-224)*4096+(string.byte(ch,2)-128)*64+string.byte(ch,3)-128
                elseif c>=192 then c=(c-192)*64+string.byte(ch,2)-128 end
                if not coverage[c] then print("MISSING",locale,key,s,ch) failed=failed+1 end
                chars=chars+1
            end
        end
    end
    for _,d in ipairs(P.fields) do
        count=count+1
        check(P:Label(locale,d),d.key)
        if d.kind=="number" then check(" ("..d.spec[1].."–"..d.spec[2]..")",d.key) end
        if P:RequiresEnhanced(d) then check(" (SuperWoW)",d.key) end
        if d.kind=="choice" or d.key=="minImprovements" then
            for _,v in ipairs(d.spec) do
                check(v=="dragonflight" and P:SceneText("layoutOnly") or P:Text(locale,tostring(v)),tostring(v))
            end
        end
    end
    print("GLYPHS",locale,count,chars)
end
assert(failed==0,failed)
print("PASS static plate font")

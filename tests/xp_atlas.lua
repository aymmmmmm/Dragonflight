-- Offline only. Run from the addon root with Lua 5.0.3 and --write to rebuild.
-- Both pages are uncompressed, bottom-up BGRA. Coordinates below are top-down.
local function read(path)
    local f=assert(io.open(path,"rb"))
    local data=f:read("*a")
    f:close()
    return data
end
local base="media/tex/xprep/"
local source=read(base.."xp-hud.tga")
assert(string.len(source)==18+1024*256*4 and string.byte(source,3)==2)
assert(string.sub(source,13,18)==string.char(0,4,0,1,32,8))
local function span(x,y,w)
    local start=19+4*((255-y)*1024+x)
    return string.sub(source,start,start+w*4-1)
end
local lines={string.sub(source,1,12)..string.char(0,2,0,2,32,8)}
for y=511,0,-1 do
    local row=""
    if y<63 then
        -- Only the five horizontal strips exceed the limit. Keep both gutters
        -- and take the nearest source texel at each destination pixel center.
        local src,dst=563,503
        if y>=44 then src,dst=571,510 end
        local data={span(0,y,1)}
        for x=0,dst-1 do
            table.insert(data,span(1+math.floor((x+.5)*src/dst),y,1))
        end
        table.insert(data,span(src+1,y,1))
        row=table.concat(data)
    elseif y>=72 and y<226 then
        row=span(0,y,464)           -- 28 XP flare frames, including padding
    elseif y>=226 and y<380 then
        row=span(464,y-154,464)     -- 28 rested flare frames
    elseif y>=380 and y<446 then
        row=span(574,y-380,115)     -- clock and skull
    end
    table.insert(lines,row..string.rep(string.char(0),2048-string.len(row)))
end
local data=table.concat(lines)
local target=base.."xp-hud-512.tga"
if arg[1]=="--write" then
    local f=assert(io.open(target,"wb"))
    assert(f:write(data))
    f:close()
end
assert(read(target)==data,"XP fallback differs from the packed source")
print("PASS: XP fallback strips, 56 full-resolution flare frames and two icons")

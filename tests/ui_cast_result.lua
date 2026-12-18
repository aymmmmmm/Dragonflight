-- Lua 5.0.3. Use the layout suite's casting frame, without the map scenario.
local log=print
local file=assert(io.open("tests/ui_layout.lua"))
local s=file:read("*a") file:close()
local a=assert(string.find(s,"-- 07:",1,true))
local run,fire=assert(loadstring(string.sub(s,1,a-1).."\nreturn run,fire"))()
local create=CreateFrame
local flash
function CreateFrame(kind,name,parent,template)
 local f=create(kind,name,parent,template)
 local make=f.CreateTexture
 function f:CreateTexture(...)
  local t=make(self,unpack(arg))
  local set=t.SetTexture
  function t:SetTexture(p,...)
   if type(p)=="string" and string.find(p,"CastingBarFrameFlash",1,true) then flash=self end
   return set(self,p,unpack(arg))
  end
  function t:SetVertexColor(...) self.tint=arg end
  function t:SetTexCoord(...) self.uv=arg end
  return t
 end
 return f
end
CastingBarFrame=CreateFrame("Frame")
run("Cast")
local f=DFUI.castbar
assert(flash)
for _,dir in ipairs({"left","right","center"}) do
 DFUI:SetTempDB("Cast","setFillDirection",dir)
 for _,ev in ipairs({"SPELLCAST_FAILED","SPELLCAST_INTERRUPTED"}) do
  fire(f,"OnEvent","Test",3000,"SPELLCAST_START")
  fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
  assert(f.bar.tint[2]==1 and flash:IsShown())
  fire(f,"OnEvent","Test",3000,"SPELLCAST_START")
  fire(f,"OnEvent",nil,nil,ev)
  assert(f.bar.tint[1]==1 and f.bar.tint[2]==0)
  fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
  assert(f.bar.tint[2]==0 and not flash:IsShown(),"late STOP replaced failure with a success flash")
  fire(f,"OnEvent",3000,"Test","SPELLCAST_CHANNEL_START")
  assert(not flash:IsShown())
  fire(f,"OnEvent",nil,nil,"SPELLCAST_CHANNEL_STOP")
  assert(f.bar.tint[2]==1 and flash:IsShown())
 end
end
log("PASS: cast result, interrupted, failed, duplicate stop, channel and flash reset")

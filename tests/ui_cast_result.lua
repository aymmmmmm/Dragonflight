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
local restored=0
do
 local function original()
  assert(this==CastingBarFrame)
  restored=restored+1
 end
 CastingBarFrame:SetScript("OnEvent",original)
 CastingBarFrame:SetScript("OnUpdate",original)
 CastingBarFrame:Show()
 local function verify()
  assert(CastingBarFrame:IsShown() and CastingBarFrame:GetScript("OnEvent")==original
      and CastingBarFrame:GetScript("OnUpdate")==original,"failed construction took over the native bar")
  assert(not DFUI.castbar and DFUICastbar and not DFUICastbar:IsShown())
  assert(not DFUICastbar:GetScript("OnEvent") and not DFUICastbar:GetScript("OnUpdate"))
 end
 local old=DFUI.tempDB.Cast.castColor
 DFUI.tempDB.Cast.castColor=nil
 assert(not pcall(run,"Cast"))
 verify()
 DFUI.tempDB.Cast.castColor=old
 assert(not DFUI.callbacks.Cast_castColor_changed)
 log("PASS: failed cast initialization retains native events, hides custom frame and rolls back settings")
end
local now=85
GetTime=function() return now end
run("Cast")
local f=DFUI.castbar
assert(not CastingBarFrame:IsShown() and not CastingBarFrame:GetScript("OnEvent") and not CastingBarFrame:GetScript("OnUpdate"))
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
  fire(f,"OnEvent",500,nil,"SPELLCAST_DELAYED")
  fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
  assert(f.bar.tint[2]==0 and not flash:IsShown(),"late STOP replaced failure with a success flash")
  fire(f,"OnEvent",3000,"Test","SPELLCAST_CHANNEL_START")
  assert(not flash:IsShown())
  fire(f,"OnEvent",nil,nil,"SPELLCAST_CHANNEL_STOP")
  assert(f.bar.tint[2]==1 and flash:IsShown())
 end
end
log("PASS: cast result, interrupted, failed, duplicate stop, channel and flash reset")
DFUI:SetTempDB("Cast","showPushback",true)
fire(f,"OnEvent","Test",3000,"SPELLCAST_START")
fire(f,"OnEvent",500,nil,"SPELLCAST_DELAYED")
assert(f.pushback:IsShown() and f.pushback:GetText()=="+0.5")
fire(f,"OnEvent",500,nil,"SPELLCAST_DELAYED")
assert(f.pushback:GetText()=="+1.0")
local offset=DFUI.tempDB.Cast.timeX
DFUI:SetTempDB("Cast","timeX",-DFUI.tempDB.Cast.barWidth)
assert(not f.pushback:IsShown(),"narrow text space must prefer the timer")
DFUI:SetTempDB("Cast","timeX",offset)
assert(f.pushback:IsShown())
fire(f,"OnEvent",nil,nil,"SPELLCAST_INTERRUPTED")
fire(f,"OnEvent",350,nil,"SPELLCAST_DELAYED")
assert(not f.pushback:IsShown())
fire(f,"OnEvent","Test",3000,"SPELLCAST_START")
assert(not f.pushback:IsShown())
DFUI:SetTempDB("Cast","showPushback",false)
fire(f,"OnEvent",500,nil,"SPELLCAST_DELAYED")
assert(not f.pushback:IsShown())
log("PASS: cumulative pushback resets on interruption, late hit and disabled option")
local function playing(key)
    local e=f.dfEffects and f.dfEffects[key]
    return e and e.draw
end
local P=DFUI.Motion.preview
fire(f,"OnEvent","Test",1500,"SPELLCAST_START")
now=now+1.5
fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
assert(playing("finish")==P.finish)
fire(f,"OnEvent","Test",1500,"SPELLCAST_START")
assert(not playing("finish"))
now=now+.6
fire(f,"OnEvent",nil,nil,"SPELLCAST_INTERRUPTED")
assert(playing("interrupt"))
fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
assert(not playing("finish"))
fire(f,"OnEvent",2000,"Test","SPELLCAST_CHANNEL_START")
now=now+.5
fire(f,"OnEvent",0,nil,"SPELLCAST_CHANNEL_UPDATE")
fire(f,"OnEvent",nil,nil,"SPELLCAST_CHANNEL_STOP")
assert(not playing("finish") and not playing("interrupt"))
fire(f,"OnEvent",2000,"Test","SPELLCAST_CHANNEL_START")
now=now+2
fire(f,"OnEvent",nil,nil,"SPELLCAST_CHANNEL_STOP")
assert(playing("finish")==P.channel)
DFUI.Motion.craftName,DFUI.Motion.craftStart="Craft",now
fire(f,"OnEvent","Craft",1500,"SPELLCAST_START")
now=now+1.5
fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
assert(playing("finish")==P.craft)
log("PASS: standard finish, interruption, early channel stop, channel finish, profession sweep")
local errors=0
geterrorhandler=function() return function(msg)
 assert(string.find(msg,"icon fault",1,true))
 errors=errors+1
end end
DFUI_Libs.libcast.PlayerTexture=function() error("icon fault") end
fire(f,"OnEvent","Test",3000,"SPELLCAST_START")
assert(restored==1 and errors==1 and not DFUI.castbar and not f:IsShown())
assert(not f:GetScript("OnUpdate") and not f:GetScript("OnEvent") and CastingBarFrame:GetScript("OnUpdate"))
fire(CastingBarFrame,"OnEvent","Other",2000,"SPELLCAST_START")
assert(restored==2)
log("PASS: live cast failure restored the native bar, delivered current event and next cast")

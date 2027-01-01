-- Lua 5.0.3. Use the layout suite's casting frame, without the map scenario.
local log=print
local file=assert(io.open("tests/ui_layout.lua"))
local s=file:read("*a") file:close()
local a=assert(string.find(s,"-- 07:",1,true))
local run,fire=assert(loadstring(string.sub(s,1,a-1).."\nreturn run,fire"))()
local create=CreateFrame
local flash,border,tail
local loadMode=arg[4] or "loaded"
function CreateFrame(kind,name,parent,template)
 local f=create(kind,name,parent,template)
 local make=f.CreateTexture
 function f:CreateTexture(...)
  local t=make(self,unpack(arg))
  local layer=arg[2]
  local draw=t.SetDrawLayer
  function t:SetDrawLayer(v) layer=v if draw then draw(self,v) end end
  function t:testLayer() return layer end
  local set=t.SetTexture
  function t:GetTexture() return self.path end
  function t:SetAllPoints(target) self.allPointsTarget=target end
  function t:SetTexture(p,...)
   if type(p)=="string" and string.find(p,"cast-fill.tga",1,true) then
    if loadMode=="missing" then return false end
    if loadMode=="stale" then self.path=nil return nil end
    self.path=p
    return true
   end
   self.path=p
   if type(p)=="string" and string.find(p,"CastingBarFrameFlash",1,true) then flash=self end
   if type(p)=="string" and string.find(p,"CastingBarFrame.blp",1,true) then border=self end
   if type(p)=="string" and string.find(p,"tail-cast.tga",1,true) then tail=self end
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
local function checkFill(mode,row)
 local b=f.bar
 assert(b.path==DFUI:GetInfoOrCons("tex").."castbar\\CastingBarStandard3.tga")
 assert(b.castMode==mode and b.uv[3]==0 and b.uv[4]==1)
 if loadMode=="loaded" then
  assert(b.castDetail and b.castDetail.allPointsTarget==b and b.castDetail.uv[3]==row/64)
 else assert(not b.castDetail) end
end
for _,dir in ipairs({"left","right","center"}) do
 DFUI:SetTempDB("Cast","setFillDirection",dir)
 for _,v in ipairs({{"圣光术",2500,1.1},{"骑乘乌龟",3000,.8}}) do
  fire(f,"OnEvent",v[1],v[2],"SPELLCAST_START")
  now=now+v[3]
  fire(f,"OnUpdate",.016)
  checkFill("cast",0)
  local p=v[3]*1000/v[2]
  local x=dir=="right" and 1-p or dir=="center" and (1-p)/2 or 0
  assert(math.abs(f.bar:GetWidth()-p*f:GetWidth())<.001)
  assert(math.abs(f.bar.uv[1]-x)<.001 and math.abs(f.bar.uv[2]-x-p)<.001)
  assert(f.bar.tint[1]==1 and f.bar.tint[2]==.82 and f.bar.tint[3]==0)
  fire(f,"OnEvent",nil,nil,"SPELLCAST_INTERRUPTED")
  checkFill("failed",48)
 end
end
log("PASS: independent cast fill, Holy Light and mount, 3 directions",loadMode)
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
fire(f,"OnEvent","圣光闪现",1500,"SPELLCAST_START")
now=now+.75
fire(f,"OnUpdate",.016)
assert(border:testLayer()=="OVERLAY" and tail:testLayer()=="ARTWORK")
checkFill("cast",0)
now=now+.75
fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
assert(playing("finish")==P.finish)
local done=f.dfEffects.finish
local y=done.layers[1].uv[3]
done.draw(done,.25)
assert(done.layers[1].edgeKey=="finish-standard" and done.layers[1].uv[3]>y and not done.layers[2])
fire(f,"OnEvent","圣光闪现",1500,"SPELLCAST_START")
assert(not playing("finish") and not done.layers[1]:IsShown())
now=now+.4
fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
assert(not playing("finish"),"premature stop triggered finish particles")
fire(f,"OnEvent","Test",1500,"SPELLCAST_START")
assert(not playing("finish"))
now=now+.6
fire(f,"OnEvent",nil,nil,"SPELLCAST_INTERRUPTED")
assert(playing("interrupt"))
fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
assert(not playing("finish"))
fire(f,"OnEvent",2000,"Test","SPELLCAST_CHANNEL_START")
checkFill("channel",16)
now=now+.5
fire(f,"OnEvent",0,nil,"SPELLCAST_CHANNEL_UPDATE")
fire(f,"OnEvent",nil,nil,"SPELLCAST_CHANNEL_STOP")
assert(not playing("finish") and not playing("interrupt"))
fire(f,"OnEvent",2000,"Test","SPELLCAST_CHANNEL_START")
now=now+2
fire(f,"OnEvent",nil,nil,"SPELLCAST_CHANNEL_STOP")
assert(playing("finish")==P.channel)
assert(done.layers[1].edgeKey=="finish-channel")
DFUI.Motion.craftName,DFUI.Motion.craftStart="Craft",now
fire(f,"OnEvent","Craft",1500,"SPELLCAST_START")
now=now+.75
fire(f,"OnUpdate",.016)
checkFill("craft",32)
now=now+.75
fire(f,"OnEvent",nil,nil,"SPELLCAST_STOP")
checkFill("success",48)
assert(f.bar.tint[2]==1)
assert(playing("finish")==P.craft)
assert(done.layers[1].edgeKey=="finish-craft")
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

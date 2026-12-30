-- Lua 5.0.3. Exercise the loaded addon with simulated regions and a manual clock.
local log=print
local f=assert(io.open("tests/ui_interaction.lua"))
local source=f:read("*a") f:close()
local frames,call,run=assert(loadstring(string.sub(source,1,assert(string.find(source,"DFUI.gui.Base=",1,true))-1).."\nreturn frames,call,run"))()
DFUI:InitTempDB()
local make=CreateFrame
local events,clock
local tracking=false
function CreateFrame(kind,name,parent)
 local t=make(kind,name,parent)
 if tracking and not clock then clock=t end
 if kind=="Frame" then events=t end
 function t:GetName() return name end
 function t:CreateTexture() return CreateFrame("Texture",nil,self) end
 function t:CreateFontString() return CreateFrame("FontString",nil,self) end
 function t:SetTexture(path) self.path=path end
 function t:GetTexture() return self.path end
 function t:SetVertexColor(...) self.tint=arg end
 function t:SetAlpha(n) self.opacity=n end
 function t:SetTexCoord(...) self.uv=arg end
 function t:GetBottom() return 0 end
 function t:GetTop() return self:GetHeight() end
 local function state(k)
   local tex=make("Texture")
   t["Get"..k.."Texture"]=function() return tex end
   t["Set"..k.."Texture"]=function(self,path) tex.path=path end
   function tex:SetTexCoord(...) self.uv=arg end
   function tex:SetVertexColor(...) self.tint=arg end
   function tex:SetTexture(p) self.path=p end
 end
 for _,k in ipairs({"Normal","Highlight","Pushed","Disabled","Thumb"}) do state(k) end
 return t
end
local root=CreateFrame()
root:SetWidth(300) root:SetHeight(180)
DFUI.APPLY_INNER_FRAME_ENABLED=false
DFUI.ApplyInnerFrame(root)
DFUI.APPLY_INNER_FRAME_ENABLED=true
for _,h in ipairs({20,40,180,380}) do
 root:SetHeight(h)
 local b=DFUI.ApplyInnerFrame(root)
 assert(b.edges.top.path and b.edges.right.path)
 if h>20 then assert(b.edges.left.uv and b.edges.bot.uv) end
end
local t=root:CreateTexture()
DFUI.FitIllustCrop(t,root,50,600)
assert(t.uv[3]>0 and t.uv[4]<1)
DFUI.FitIllustCrop(t,root,600,50)
assert(t.uv[1]>0 and t.uv[2]==1)
DFUI.FitIllustCrop(t,root,600,50,{uAlign="center"})
assert(math.abs(t.uv[1]+t.uv[2]-1)<.001)
DFUI.ApplyDiamondMetalBorder(root,{showBackground=true})
local hdr=DFUI.CreateDiamondMetalHeader(root)
assert(hdr.tile.uv[4]==156/256 and hdr.left.uv[4]==hdr.right.uv[4])
DFUI.CreateRetailScrollbar(root,root)
DFUI.CreateRetailScrollbar(root,root,{textures={up=t.path or "Interface\\Buttons\\WHITE8X8",down="Interface\\Buttons\\WHITE8X8",thumb="Interface\\Buttons\\WHITE8X8",trackColor={1,1,1,.6}}})
log("edges OK")
local now=100
GetTime=function() return now end
tracking=true
dofile("core/statusbar.lua")
tracking=false
local bar=DFUI.env.CreateStatusBar(root,200,16,{barAnim=false})
bar.max=100
bar:EnablePrediction()
bar:EnableAbsorb()
bar:SetTextures("Interface\\TargetingFrame\\UI-StatusBar","Interface\\Buttons\\WHITE8X8")
bar:SetPredictionColor(.1,.9,.2,.6)
bar:SetBgColor(.1,.1,.1,.7)
bar:SetFillDirection("RIGHT_TO_LEFT")
bar:SetValue(95,true)
bar:SetPrediction(40)
assert(bar.predict:IsShown())
bar:SetValue(60)
bar:SetPulseAnimation(false)
bar:SetPulseAnimation(true)
bar.cutoutTexCoord={.1,.9,0,1}
bar:SetFillColor(.2,.6,.3,.4)
bar:SetPulseColor(1,1,1,.7)
bar:SetValue(40)
assert(clock:GetScript("OnUpdate"))
now=100.02 call(clock,"OnUpdate",.02)
assert(math.abs(bar.fill.tint[4]-.6)<.0001)
now=100.5 call(clock,"OnUpdate",.48)
bar:SetPrediction(0)
assert(bar.fill.tint[4]==.4)
bar:SetAbsorb(55)
assert(not bar.absorb.fill:IsShown())
bar:SetFillDirection("LEFT_TO_RIGHT")
bar:SetValue(40,true)
bar:SetAbsorb(55)
assert(bar.absorb.fill.x==80 and math.abs(bar.absorb.fill:GetWidth()-110)<.01)
assert(bar.absorb.fill.y==0 and bar.absorb.fill:GetHeight()==16)
bar:SetPrediction(20)
assert(bar.predict:GetWidth()+bar.predictCap:GetWidth()==40)
assert(bar.absorb.fill.x==120 and bar.absorb.fill:GetWidth()==80 and bar.absorb.glow:IsShown(),"shield did not follow prediction")
bar:SetPrediction(0)
assert(bar.absorb.fill.x==80 and not bar.absorb.glow:IsShown())
bar:SetPrediction(1)
assert(not bar.predictCap:IsShown() and bar.absorb.fill.x==82)
bar:SetPrediction(80)
assert(not bar.absorb.fill:IsShown() and bar.absorb.glow:IsShown())
bar:SetAbsorb(0)
assert(not bar.absorb.glow:IsShown())
do
 local hp=DFUI.env.CreateStatusBar(root,130,30,{barAnim=false})
 hp:SetTextures("Interface\\AddOns\\Dragonflight\\media\\tex\\unitframes\\healthDF2.tga")
 hp.max=5869
 local a=hp:EnableAbsorb()
 local function checkBand(t)
  assert(t:IsShown() and t.y==-30*5/32 and t:GetHeight()==30*20/32)
 end
 hp:SetValue(5389,true)
 hp:SetAbsorb(289)
 checkBand(a.fill)
 checkBand(a.stripes[1])
 assert(math.abs(a.fill.x-130*5389/5869)<.001 and math.abs(a.fill:GetWidth()-130*289/5869)<.001)
 assert(a.stripes[1].uv[4]==a.fill:GetHeight()/32 and not a.glow:IsShown())
 hp:SetValue(2000,true)
 hp:SetAbsorb(4000)
 checkBand(a.stripes[3])
 checkBand(a.glow)
 hp:SetValue(5869,true)
 checkBand(a.glow)
 assert(not a.fill:IsShown() and not a.stripes[1]:IsShown())
end
do
 local hp=DFUI.env.CreateStatusBar(root,200,16,{pulse=false,cutout=false})
 local body=hp:EnablePrediction()
 local cap,writes=hp.predictCap,0
 local function observe(t)
  local set=t.SetPoint
  t.SetPoint=function(...) writes=writes+1 return set(unpack(arg)) end
 end
 observe(body) observe(cap)
 hp.max=1000 hp:SetValue(400,true) hp:SetPrediction(200)
 assert(writes==2 and body.x==80 and body:GetWidth()+cap:GetWidth()==40)
 for i=1,20 do hp:SetPrediction(200) end
 assert(writes==2,"stable prediction reanchored")
 hp.max=2000 hp:SetPrediction(200)
 assert(body.x==40 and body:GetWidth()+cap:GetWidth()==20)
 body:Hide() cap:SetHeight(4) hp:SetPrediction(200)
 assert(body:IsShown() and cap:GetHeight()==16)
 root:Hide() hp:SetWidth(300) hp:SetHeight(24) hp:SetPrediction(200) root:Show()
 assert(body:IsVisible() and body.x==60 and body:GetHeight()==24)
 hp:SetFillDirection("RIGHT_TO_LEFT")
 assert(body.x==-60 and body.anchorPoint=="TOPRIGHT")
 hp:SetFillDirection("BOTTOM_TO_TOP")
 assert(body.y==24*.2 and body:GetHeight()==24*.1 and not cap:IsShown())
 hp:SetValue(1950,true)
 assert(math.abs(body:GetHeight()-.6)<.001)
 hp:SetFillDirection("LEFT_TO_RIGHT") hp:SetPredictionOverheal(0)
 assert(math.abs(body:GetWidth()+cap:GetWidth()-7.5)<.001)
 hp:SetPredictionOverheal(20)
 assert(body:GetWidth()+cap:GetWidth()==30)
 hp:SetValue(500,false)
 now=now+.02 call(clock,"OnUpdate",.02)
 assert(hp.val_>500 and hp.val_<1950 and math.abs(body.x-300*hp.val_/2000)<.001)
 hp:SetValue(500,true)
 hp.max=0 hp:Update()
 assert(not body:IsShown() and not cap:IsShown())
 hp.max=2000 hp:SetPrediction(200)
 assert(body:IsShown() and cap:IsShown() and body.x==75)
 local previous=writes
 hp:SetTextures("health") hp:SetPrediction(200)
 assert(writes==previous+2)
 hp.fillUV=function(t,a,b) t:SetTexCoord(a,b,.1,.9) end
 hp:SetPrediction(200)
 assert(body.uv[3]==.1 and cap.uv[4]==.9)
 local set=body.SetPoint
 body.SetPoint=function() error("injected prediction failure") end
 local ok=pcall(hp.SetPrediction,hp,100)
 body.SetPoint=set
 previous=writes
 hp:SetPrediction(200)
 assert(not ok and writes>previous,"incomplete placement must be retried")
 hp:SetPrediction(0)
 assert(not body:IsShown() and not cap:IsShown())
end
log("status OK")
DFUI.tempDB.Scrollbar.enabled=true
run("Scrollbar")
local sb=CreateFrame("Slider","TestSB",root)
for _,k in ipairs({"ScrollUpButton","ScrollDownButton","Top","Bottom","Middle"}) do _G["TestSB"..k]=CreateFrame() end
DFUI.SkinScrollbar(sb)
for _,k in ipairs({"Normal","Pushed","Disabled","Highlight"}) do
 assert(TestSBScrollUpButton["Get"..k.."Texture"]().uv[3]==1)
 assert(TestSBScrollDownButton["Get"..k.."Texture"]().uv[3]==0)
end
local page=CreateFrame()
DFUI.SkinPageButton(page)
assert(page:GetHighlightTexture().tint[4]==.4 and page:GetDisabledTexture().tint[4]==.5)
ComboFrame=CreateFrame()
DFUI.tempDB.ComboPoints.enabled=true
run("ComboPoints")
local updater=events
assert(updater.PLAYER_COMBO_POINTS)
for i=0,5 do
 GetComboPoints=function() return i end
 call(updater,"OnEvent")
 for j=1,5 do
   local q=_G["DFUI_ComboPoint"..j]
   assert(q:IsShown()==(i>0))
   if i>0 then assert(q.full:IsShown()==(j<=i)) end
 end
end
DFUI:SetTempDB("ComboPoints","color",{.1,.2,.3})
assert(DFUI_ComboPoint1.full.tint[1]==.1)
log("PASS: inner borders, illustration crop, header, scroll buttons, combo points, pulse, prediction and shield")

-- Run from the addon root with lua50.exe tests/ui_talents.lua zhCN [8].
-- Only load the offline FrameXML fixture and TOC. Never read character saves.
local log = print
local file = assert(io.open("tests/native.lua", "r"))
local source = file:read("*a")
file:close()
local stop = assert(string.find(source, "local N=DFUI.Tweaks", 1, true))
assert(loadstring(string.sub(source, 1, stop-1)))()
local base, frames = CreateFrame, {}
local makeTalentFrame
function makeTalentFrame(kind, name, parent)
    local f = base(kind, name)
    table.insert(frames, f)
    f.parent, f.kind = parent, kind
    function f:Show() self.hidden = false end
    function f:Hide() self.hidden = true end
    function f:IsVisible() return not self.hidden end
    function f:SetWidth(w) self.w = w end
    function f:SetHeight(h) self.h = h end
    function f:GetWidth() return self.w or 0 end
    function f:GetHeight() return self.h or 0 end
    function f:GetFrameLevel() return self.level or 5 end
    function f:SetFrameLevel(level) self.level = level end
    function f:SetPoint(...) self.point = arg end
    function f:SetTexture(tex) self.tex = tex end
    function f:GetTexture() return self.tex end
    function f:SetDesaturated(v) self.desaturated=v end
    function f:SetTexCoord(...) self.uv = arg end
    function f:SetAlpha(v) self.alpha = v end
    function f:SetVertexColor(r,g,b) self.tint={r,g,b} end
    function f:SetTextColor(r,g,b) self.color={r,g,b} end
    function f:SetHitRectInsets(...) self.hit=arg end
    function f:CreateFontString(n,_,template)
        local fs=makeTalentFrame("FontString",n,self)
        fs._needsFont=template==nil or template==""
        return fs
    end
    function f:SetText(s)
        if self._needsFont then error("<unnamed>:SetText(): Font not set",2) end
        self.content = s
    end
    function f:SetFont(path, size, flags) if path~=nil and size~=nil then self._needsFont=false end; self.fontSize, self.fontFlags = size, flags end
    function f:SetFontObject(o) if o~=nil then self._needsFont=false end end
    function f:SetScale(scale) self.scale = scale end
    function f:SetChecked(v) self.checked = v end
    function f:GetChecked() return self.checked end
    return f
end
CreateFrame = makeTalentFrame
local tiers = tonumber(arg[2]) or 7
local learned, shift = 0, false
local unspent, ranks = 8, {}
DFUI:InitTempDB()
DFUI_CUR_PROFILE = {}
GameTooltip, TalentMicroButton = CreateFrame(), CreateFrame()
PlaySound, UpdateMicroButtons = noop, noop
local failMask, failedHeader = arg[3]=="missing-mask", nil
SetPortraitToTexture = function(tex, path)
    if failMask and path=="icon2" then failedHeader=tex error("mask unavailable") end
    tex:SetTexture(path)
    tex.round=true
end
UnitCharacterPoints = function() return unspent end
IsShiftKeyDown = function() return shift end
GetTalentTabInfo = function(tab) return "Test"..tab, "icon"..tab, 0, "magefire" end
GetNumTalents = function() return 5 end
local grid = {{1,1}, {1,2}, {2,1}, {tiers,3}, {tiers,4}}
function GetTalentInfo(tab, id)
    return "talent"..id, "icon"..id, grid[id][1], grid[id][2], ranks[id] or 0, 5, nil, 1
end
function GetTalentPrereqs(tab, id)
    if id == 3 then return 1,1,nil end
    if id == 5 then return tiers,3,nil end
end
function LearnTalent(tab, id)
    assert(tab == 1 and id == 1)
    learned = learned + 1
end
local function fire(f, script, key)
    this, arg1 = f, key
    assert(f:GetScript(script), script)()
end
local init = DFUI.modules.Talents.func
setfenv(init, DFUI:GetEnv())
init()
-- First manual open
do
    local getTalent=GetTalentInfo
    function GetTalentInfo(tab,id)
        if tab==2 and id==3 then return end
        return getTalent(tab,id)
    end
    ToggleTalentFrame()
    assert(not BLF_TalentFrame:IsVisible(),"an incomplete tree was finalized")
    GetTalentInfo=getTalent
end
ToggleTalentFrame()
local main = BLF_TalentFrame
assert(main.w == 888 and main.h == 555 and main.pointsLeft.content == "8")
assert(not getglobal("DFUI_TalentInnerFrame"))
local trimPath = "Interface\\AddOns\\Dragonflight\\media\\tex\\talents\\talent_trim.blp"
local trim = assert(io.open("media/tex/talents/talent_trim.blp", "rb"))
local header = trim:read(20)
assert(string.sub(header, 1, 4)=="BLP2" and string.byte(header, 9)==3)
assert(string.sub(header, 13, 20)==string.char(0,1,0,0,0,1,0,0))
assert(trim:seek("end")==1172+256*256*4)
trim:close()
local trimPieces = {}
local tabs, buttons, scale, links = {}, {}, nil, {}
local close, title
local headerIcons={}
if failMask then
    assert(failedHeader and failedHeader.tex=="icon2" and not failedHeader.round)
    assert(failedHeader.uv[1]==4/64 and failedHeader.uv[2]==60/64)
    headerIcons[failedHeader.point[2]]=failedHeader
    log("PASS: talent header falls back to cropped icon on mask failure")
end
for _, f in ipairs(frames) do
    if type(f.tex)=="string" then
        assert(not string.find(f.tex, "talents\\frame_", 1, true))
        if string.find(f.tex, "df_portrait_ring.tga", 1, true) then
            local icon=f.point[2]
            assert(f.w==36 and f.h==36 and f.point[1]=="CENTER" and f.point[3]=="CENTER")
            assert(icon.round and icon.w==32 and icon.h==32)
            local name=icon.point[2]
            assert(icon.point[1]=="RIGHT" and icon.point[3]=="LEFT" and icon.point[4]<=-10)
            assert(name.point[4]==9 and name.point[5]==-70)
            headerIcons[name]=icon
        end
        if f.tex == trimPath then
            local uv=f.uv
            for i=1,4 do assert(uv[i]>=0 and uv[i]<=1) end
            local key=math.min(uv[1],uv[2])*256 .. "/" .. uv[3]*256
            trimPieces[key]=(trimPieces[key] or 0)+1
        end
    end
    if f.currentType=="close" and f.parent==main then close=f end
    if f.content==DFUI.L("天赋") and f.point and f.point[2]==DFUI_TalentBg then title=f end
    if f._label then tabs[f._label.content] = f end
    if f.kind == "CheckButton" then scale = f end
    if f.tabIndex == 1 then buttons[f.talentIndex] = f end
    if f.shadow then table.insert(links, f) end
end
assert(trimPieces["4/102"]==2 and trimPieces["71/102"]==2) -- corner ornaments
assert(trimPieces["178/4"]==2 and trimPieces["140/86"]==3) -- point box and divider
assert(trimPieces["233/4"]==2 and trimPieces["4/220"]==7) -- sides and stone backing
for i=1,3 do
    local inset = getglobal("DFUI_TalentInset"..i)
    assert(inset.illust.tex == inset.illustPath and string.find(inset.illustPath,"dfbg_magefire"))
    local tree = inset.parent
    assert(tree.point[4] == 6 + (i-1)*tree.w and tree.w*3 == main.w-12)
    assert(-buttons[1].point[5]-16 > 106 and -buttons[5].point[5]+17 < tree.h)
end
local total=main.pointsLabel.point[2]
local bar=total.parent
assert(bar.w==main.w-12 and bar.point[5]==-27 and bar.h==34)
assert(total.w==37 and total.h==26 and total.point[5]==0)
assert(tabs[DFUI.L("已学")].point[3]=="BOTTOMLEFT" and tabs[DFUI.L("已学")].point[4]==22 and tabs[DFUI.L("已学")].point[5]==2)
assert(tabs[DFUI.L("规划")].point[2]==tabs[DFUI.L("已学")] and tabs[DFUI.L("规划")].point[4]==1)
assert(main.pointsLabel.fontSize==DFUI.Typography.style.note.size and main.pointsLeft.fontSize==DFUI.Typography.style.windowTitle.size)
assert(main.planHint.hidden and main.planHint.fontSize==DFUI.Typography.style.note.size and main.planHint.point[4]==14)
assert(main.planSummary.hidden and main.pointsLabel.content==DFUI.L("可用天赋点"))
assert(tabs[DFUI.L("已学")]._label.fontSize==12 and tabs[DFUI.L("规划")]._label.fontSize==12)
assert(scale.label.fontSize==DFUI.Typography.style.check.size and main.planLabel.fontSize==DFUI.Typography.style.note.size and main.resetBtn.label.fontSize==13)
assert(scale.w==20 and scale.h==20 and scale.hit[2]==-57 and scale.hit[3]==-2 and scale.hit[4]==-2)
assert(scale.areaGlow.w==77 and scale.areaGlow.h==24 and scale.label.fontFlags=="")
assert(buttons[1].rankText.fontSize==DFUI.Typography.style.count.size and buttons[1].rankText.fontFlags=="OUTLINE")
assert(close.w==20 and close.h==20 and close.hit[1]==-2 and close.point[2]==DFUI_TalentBg)
assert(close.point[4]==0 and close.point[5]==-1 and title.point[4]==-24)
local function checkTabs(selected,idle)
    local on,off=tabs[DFUI.L(selected)],tabs[DFUI.L(idle)]
    assert(on.LeftActive:IsVisible() and on.Left.hidden and off.LeftActive.hidden and off.Left:IsVisible())
    assert(on.LeftActive.h==42 and on.LeftActive.w==35 and off.Right.w==37)
    assert(on._label.point[5]==-3 and off._label.point[5]==2)
    assert(on._label.color[2]==1 and on._label.color[3]==1)
    assert(off._label.color[1]==1 and off._label.color[2]==.82 and off._label.color[3]==0)
end
checkTabs("已学","规划")
assert(buttons[2].point[4]-buttons[1].point[4]==44)
assert(buttons[1].point[5]-buttons[3].point[5]==(tiers==8 and 46 or 51))
assert(-bar.point[5]-buttons[5].point[5]==(tiers==8 and 483 or 467))
assert(buttons[1].lockShade.hidden and buttons[3].lockShade:IsVisible())
assert(buttons[3].lockShade.alpha == 0.7)
assert(buttons[3].nodeState=="locked" and buttons[1].nodeState=="green")
assert(buttons[1].border.tex==buttons[1].hoverBorder.tex)
assert(string.find(buttons[1].border.tex,"node_square.blp",1,true))
assert(buttons[3].glow.hidden and buttons[1].glow:IsVisible())
fire(main, "OnUpdate", 1)
assert(buttons[1].glow.alpha == 0.15)
fire(main, "OnUpdate", 1)
assert(buttons[1].glow.alpha == 0)
assert(table.getn(links)==6)
local a, b = buttons[1].point, buttons[3].point
assert(links[1].point[4]==a[4] and links[1].point[5]==(a[5]+b[5])/2)
assert(links[2].point[4]==(buttons[4].point[4]+buttons[5].point[4])/2)
assert(buttons[3].rankText.hidden and main.resetBtn.hidden)
fire(buttons[1], "OnClick", "LeftButton")
fire(buttons[1], "OnClick", "LeftButton")
assert(learned==1,"duplicate learning request before rank confirmation")
-- 聊天框打开时按住 Shift 点击只插入乌龟服的天赋链接，两种模式都不加点。
local function chatLink()
    local before,chat,handler,inserted=learned,ChatFrameEditBox,SpellChatLinks_HandleMessage,{}
    local open=true
    ChatFrameEditBox={IsVisible=function() return open end,Insert=function(_,s) table.insert(inserted,s) end}
    SpellChatLinks_HandleMessage=noop
    shift=true
    fire(buttons[2],"OnClick","LeftButton")
    assert(learned==before and table.getn(inserted)==1,"shift click learned the talent instead of linking it")
    assert(inserted[1]=="|cFF71D5FF|Htalent:1:2:"..UnitName("player")..":|h[talent2]|h|r",inserted[1])
    open=false
    local save=LearnTalent
    LearnTalent=function() learned=learned+1 end
    fire(buttons[2],"OnClick","LeftButton")
    assert(table.getn(inserted)==1,"a closed chat box received a link")
    learned,LearnTalent=before,save
    shift,ChatFrameEditBox,SpellChatLinks_HandleMessage=false,chat,handler
end
chatLink()
do
    local now,old=10,GetTime
    GetTime=function() return now end
    ranks[1]=1
    fire(buttons[1],"OnClick","LeftButton")
    assert(learned==2)
    now=now+4
    fire(buttons[1],"OnClick","LeftButton")
    assert(learned==3)
    ranks[1],GetTime=nil,old
end
fire(tabs[DFUI.L("规划")], "OnClick")
checkTabs("规划","已学")
local plans=DFUI_CUR_PROFILE.TalentPlans
assert(main.pointsLeft.content=="51" and main.resetBtn:IsVisible())
do
    local set,owned,add=GameTooltip.SetOwner,GameTooltip.IsOwned,GameTooltip.AddLine
    local owner,lines=nil,{}
    function GameTooltip:SetOwner(widget) owner=widget end
    function GameTooltip:IsOwned(widget) return widget==owner end
    function GameTooltip:AddLine(s,r,g,b) table.insert(lines,{s,r,g,b}) end
    fire(main.resetBtn,"OnEnter")
    assert(GameTooltip.content==DFUI.L("重置规划") and owner==main.resetBtn and table.getn(lines)==3)
    assert(lines[1][1]==DFUI.L("清空当前方案的全部规划点。") and lines[2][1]==DFUI.L("按住 Shift 点击即可重置。") and lines[3][1]==DFUI.L("已学天赋和其他方案不受影响。"))
    assert(lines[1][3]==1 and lines[2][3]==DFUI.Typography.pale[2] and lines[3][3]==.74)
    owner=scale
    fire(main.resetBtn,"OnLeave")
    fire(main.resetBtn,"OnHide")
    assert(GameTooltip:IsVisible())
    owner=main.resetBtn
    fire(main.resetBtn,"OnHide")
    assert(GameTooltip.hidden)
    GameTooltip.SetOwner,GameTooltip.IsOwned,GameTooltip.AddLine=set,owned,add
    log("PASS: talent scale hit area and reset tooltip ownership")
end
assert(main.planSummary:IsVisible() and main.planSummary.content==DFUI.L("已规划").." 0/51")
assert(main.planHint:IsVisible() and main.planHint.content==DFUI.L("左键加点 · 右键减点 · 滚轮调整"))
fire(buttons[1],"OnClick","LeftButton")
assert(main.planHint.hidden and plans.plans[1].points==1)
fire(buttons[1],"OnClick","RightButton")
assert(main.planHint:IsVisible() and plans.plans[1].points==0)
assert(main.pointsLabel.content==DFUI.L("剩余点数") and main.planSummary.fontSize==DFUI.Typography.style.note.size)
local learnedLabels = {}
for _, f in ipairs(frames) do
    if f.content==DFUI.L("已学").." 0" then
        local spent=f.point[2]
        local header=spent.point[2]
        assert(headerIcons[header] and header.point[4]==-16)
        assert(f.point[3]=="RIGHT" and spent.point[1]=="LEFT" and spent.point[3]=="RIGHT")
        assert(spent.content=="0" and spent.fontSize==14 and spent.color[1]==.6 and spent.color[2]==.85 and spent.color[3]==1)
        assert(f.fontSize==DFUI.Typography.style.note.size and header.fontSize==DFUI.Typography.style.groupTitle.size and string.find(header.content, "^Test%d$"))
        assert(f:IsVisible())
        table.insert(learnedLabels, f)
    end
end
assert(table.getn(learnedLabels)==3)
fire(buttons[1], "OnEnter")
assert(buttons[1].rankText.content=="0")
fire(buttons[1], "OnUpdate", 0.04)
assert(buttons[1].hoverBorder.alpha==0.5)
fire(buttons[1], "OnLeave")
fire(buttons[1], "OnUpdate", 0.03)
assert(buttons[1].hoverBorder.alpha==0.25)
fire(buttons[1], "OnEnter")
fire(buttons[1], "OnUpdate", 0.08)
assert(buttons[1].hoverBorder.alpha==1 and not buttons[1]:GetScript("OnUpdate"))
for i=1,5 do fire(buttons[1], "OnClick", "LeftButton") end
assert(buttons[1].rankText.content=="5" and buttons[3].rankText:IsVisible())
assert(buttons[1].nodeState=="yellow" and buttons[1].glow.hidden)
assert(buttons[3].nodeState=="green" and buttons[3].glow:IsVisible())
for i=1,4 do assert(buttons[1].border.uv[i]==buttons[1].hoverBorder.uv[i]) end
assert(buttons[3].lockShade.hidden)
fire(buttons[1], "OnLeave")
fire(buttons[1], "OnUpdate", 0.12)
assert(buttons[1].rankText.content=="5" and buttons[1].hoverBorder.hidden)
assert(not buttons[1]:GetScript("OnUpdate"))
fire(buttons[3], "OnMouseWheel", 1)
do
    local before=plans.plans[1].points
    local chat,handler,text=ChatFrameEditBox,SpellChatLinks_HandleMessage,nil
    ChatFrameEditBox={IsVisible=function() return true end,Insert=function(_,s) text=s end}
    SpellChatLinks_HandleMessage,shift=noop,true
    fire(buttons[1],"OnClick","RightButton")
    fire(buttons[3],"OnClick","LeftButton")
    assert(plans.plans[1].points==before and string.find(text,"|Htalent:1:3:",1,true),"shift click changed the plan")
    ChatFrameEditBox,SpellChatLinks_HandleMessage,shift=chat,handler,false
end
fire(buttons[1], "OnClick", "RightButton")
assert(plans.plans[1].points==6 and main.pointsLeft.content=="45")
assert(main.planSummary.content==DFUI.L("已规划").." 6/51")
do
    local info=GetTalentInfo
    function GetTalentInfo(tab,id)
        if id==1 then return end
        return info(tab,id)
    end
    fire(buttons[1],"OnEnter")
    fire(buttons[1],"OnClick","LeftButton")
    fire(buttons[1],"OnMouseWheel",-1)
    fire(buttons[3],"OnMouseWheel",1)
    fire(buttons[1],"OnLeave")
    assert(plans.plans[1].points==6,"missing prerequisite changed the plan")
    GetTalentInfo=info
    local total,prereq=GetNumTalents,GetTalentPrereqs
    GetNumTalents=function() return 0 end
    fire(buttons[2],"OnMouseWheel",1)
    fire(buttons[3],"OnMouseWheel",-1)
    GetNumTalents=total
    assert(plans.plans[1].points==6 and not plans.plans[1][1][2])
    function GetTalentPrereqs(tab,id)
        if id==3 then return 9,1,1 end
        return prereq(tab,id)
    end
    fire(tabs[DFUI.L("规划")],"OnClick")
    fire(buttons[3],"OnMouseWheel",1)
    assert(plans.plans[1].points==6)
    GetTalentPrereqs=prereq
    fire(tabs[DFUI.L("规划")],"OnClick")
end
fire(buttons[3], "OnMouseWheel", -1)
fire(buttons[1], "OnClick", "RightButton")
assert(plans.plans[1].points==4)
assert(buttons[3].lockShade:IsVisible())
local count=table.getn(frames)
fire(main.prevPlanBtn, "OnClick")
assert(plans.selectedPlan==20 and main.pointsLeft.content=="51" and main.planHint:IsVisible())
fire(main.nextPlanBtn, "OnClick")
assert(main.planHint.hidden)
fire(tabs[DFUI.L("已学")], "OnClick")
assert(main.planSummary.hidden and main.pointsLabel.content==DFUI.L("可用天赋点"))
for _, label in ipairs(learnedLabels) do
    local spent=label.point[2]
    assert(label.hidden and spent.content=="0" and spent.color[1]==1 and spent.point[2].point[4]==9)
end
assert(buttons[1].plannedRank:IsVisible() and buttons[1].plannedRank.content==DFUI.L("拟").."4")
assert(buttons[1].planBacking:IsVisible() and buttons[1].rankText.content=="0")
assert(buttons[1].plannedRank.fontSize==10 and buttons[1].plannedRank.fontFlags=="OUTLINE")
local originalAddLine, tooltipLine = GameTooltip.AddLine
function GameTooltip:AddLine(line) tooltipLine = (tooltipLine or "") .. line end
fire(buttons[1], "OnEnter")
assert(string.find(tooltipLine,string.format(DFUI.L("已学 %d/%d  →  目标 %d/%d"),0,5,4,5),1,true))
assert(string.find(tooltipLine,string.format(DFUI.L("距方案目标还差 %d 级"),4),1,true) and string.find(tooltipLine,DFUI.L("左键将实际学习 1 级。"),1,true))
fire(buttons[1], "OnLeave")
-- The target is absolute, including when the actual rank already matches it.
for _,actual in ipairs({1,4,5}) do
    ranks[1]=actual
    fire(tabs[DFUI.L("已学")], "OnClick")
    assert(buttons[1].plannedRank.content==DFUI.L("拟").."4" and buttons[1].rankText.content==tostring(actual))
    tooltipLine=nil
    fire(buttons[1],"OnEnter")
    assert(string.find(tooltipLine,actual==1 and string.format(DFUI.L("距方案目标还差 %d 级"),3) or actual==4 and DFUI.L("已达到方案目标") or string.format(DFUI.L("已超过方案目标 %d 级"),1),1,true))
    if actual==5 then assert(not string.find(tooltipLine,DFUI.L("左键将实际学习 1 级。"),1,true)) end
    fire(buttons[1],"OnLeave")
end
ranks[1]=0
fire(tabs[DFUI.L("规划")], "OnClick")
assert(buttons[1].plannedRank.hidden and buttons[1].planBacking.hidden)
fire(main.resetBtn, "OnClick")
assert(plans.plans[1].points==4)
shift=true
fire(main.resetBtn, "OnClick")
assert(plans.plans[1].points==0 and learned==3 and main.planHint:IsVisible())
fire(tabs[DFUI.L("已学")], "OnClick")
assert(main.planHint.hidden)
log("PASS: empty plan guidance, 0-1-0, switching, Shift reset and learned mode")
assert(buttons[1].plannedRank.hidden and buttons[1].planBacking.hidden)
tooltipLine=nil
fire(buttons[1], "OnEnter")
assert(not tooltipLine)
fire(buttons[1], "OnLeave")
GameTooltip.AddLine=originalAddLine
scale:SetChecked(true)
fire(scale, "OnClick")
assert(main.scale==0.8 and DFUI_CUR_PROFILE.TalentFrameSmall==1)
ToggleTalentFrame()
ToggleTalentFrame()
assert(main:IsVisible() and count==table.getn(frames))
-- With no points left, learned nodes must still stand out from locked ones.
unspent, ranks = 0, {5, 2}
fire(tabs[DFUI.L("已学")], "OnClick")
assert(main.pointsLeft.content=="0")
dofile("tests/panel_matrix.lua")(log,"talents",function(w,h)
    fire(tabs[DFUI.L("已学")],"OnClick")
    assert(main.w*main.scale<=w and main.h*main.scale<=h)
    assert(table.getn(frames)==count and buttons[1].rankText.content=="5")
end)
do
    local info,total=GetTalentInfo,GetNumTalents
    function GetTalentInfo(tab,id)
        if tab==1 and id==3 then return "partial","icon" end
        return info(tab,id)
    end
    fire(tabs[DFUI.L("已学")],"OnClick")
    assert(buttons[1].hidden and buttons[3].hidden)
    GetTalentInfo=info
    GetNumTalents=function() return 0 end
    fire(tabs[DFUI.L("已学")],"OnClick")
    assert(buttons[1].hidden)
    GetNumTalents=total
    fire(tabs[DFUI.L("已学")],"OnClick")
    assert(not buttons[1].hidden and not buttons[3].hidden)
end
do
    local info=GetTalentInfo
    local btn=buttons[1]
    local icon=btn.icon
    local bind=icon.SetTexture
    local attempts=0
    function GetTalentInfo(tab,id)
        if tab==1 and id==1 then return "new","newIcon",1,1,5,5,nil,1 end
        return info(tab,id)
    end
    function icon:SetTexture(path)
        if path=="newIcon" then
            attempts=attempts+1
            if attempts==1 then return 0 end -- native failure retains the last icon
        end
        bind(self,path) -- nil return with successful readback
    end
    fire(tabs[DFUI.L("已学")],"OnClick")
    assert(not btn.iconPath and icon.tex=="Interface\\Icons\\INV_Misc_QuestionMark")
    fire(tabs[DFUI.L("已学")],"OnClick")
    fire(tabs[DFUI.L("已学")],"OnClick")
    assert(attempts==2 and icon.tex=="newIcon" and btn.iconPath=="newIcon")
    icon:SetTexture(nil)
    fire(tabs[DFUI.L("已学")],"OnClick")
    assert(attempts==3 and icon.tex=="newIcon")
    icon.SetTexture=bind
    GetTalentInfo=info
    fire(tabs[DFUI.L("已学")],"OnClick")
    assert(icon.tex=="icon1")
    log("PASS talent icon: failed switch, retry, stable cache and cleared texture recovery")
end
assert(buttons[1].lockShade.hidden and buttons[1].rankText.content=="5")
assert(buttons[2].lockShade.hidden and buttons[2].rankText.content=="2")
assert(buttons[3].lockShade:IsVisible() and buttons[3].rankText.hidden)
assert(not main:GetScript("OnUpdate"))
fire(buttons[3], "OnEnter")
fire(buttons[3], "OnUpdate", 0.1)
assert(buttons[3].rankText.hidden and buttons[3].hoverBorder.alpha==0.4)
fire(buttons[3], "OnLeave")
fire(buttons[3], "OnHide")
assert(not buttons[3]:GetScript("OnUpdate") and buttons[3].hoverBorder.hidden)
assert(buttons[3].rankText.hidden and count==table.getn(frames))
local partial=buttons[2]
assert(buttons[1].nodeState=="yellow" and buttons[1].rankText.color[2]==.82)
assert(partial.nodeState=="gray" and partial.border.uv[1]==2/256 and partial.glow.hidden)
assert(partial.rankText.color[1]==DFUI.Typography.style.count.color[1] and partial.rankText.color[3]==DFUI.Typography.style.count.color[3] and not partial.icon.desaturated)
fire(partial,"OnEnter")
fire(partial,"OnUpdate",.1)
assert(partial.hoverBorder.alpha==1)
ranks[2]=0
fire(tabs[DFUI.L("已学")], "OnClick")
assert(partial.nodeState=="gray" and partial.rankText.hidden and partial.icon.desaturated)
assert(partial.lockShade.alpha==.25 and partial.hoverBorder.alpha==.4)
ranks[2]=2
fire(tabs[DFUI.L("已学")], "OnClick")
assert(partial.nodeState=="gray" and partial.hoverBorder.alpha==1 and not partial.icon.desaturated)
assert(partial.lockShade.hidden and partial.rankText:IsVisible())
unspent=1
fire(tabs[DFUI.L("已学")],"OnClick")
assert(partial.nodeState=="green" and partial.glow:IsVisible() and partial.rankText.color[2]==1)
assert(buttons[1].nodeState=="yellow" and buttons[1].glow.hidden)
fire(partial,"OnLeave")
local plan=plans.plans[1]
plan.points,plan[1].points,plan[1][1],plan[1][2]=51,7,5,2
fire(tabs[DFUI.L("规划")],"OnClick")
assert(main.pointsLeft.content=="0" and buttons[1].nodeState=="yellow" and partial.nodeState=="gray")
assert(partial.rankText.color[1]==.6 and partial.rankText.color[3]==1 and partial.rankText.content=="2")
fire(tabs[DFUI.L("已学")],"OnClick")
assert(partial.nodeState=="green" and partial.plannedRank.content==DFUI.L("拟").."2" and partial.rankText.color[3]==.4)
log("PASS: partial, capped, gray reuse under hover, point recovery and exhausted plan")
do
    local owner,lines
    function GameTooltip:SetOwner(btn) owner=btn;lines="" end
    function GameTooltip:IsOwned(btn) return btn==owner end
    function GameTooltip:AddLine(text) lines=lines..text.." " end
    local function check(text) assert(string.find(lines,text,1,true),lines) end
    local function planCase(points,first,second,third)
        plan.points,plan[1].points=points,points
        plan[1][1],plan[1][2],plan[1][3]=first,second,third
        fire(tabs[DFUI.L("规划")],"OnClick")
    end
    fire(tabs[DFUI.L("规划")],"OnClick")
    fire(partial,"OnEnter")
    check(DFUI.L("规划").." 2/5")
    check(DFUI.L("规划点数已用尽"))
    fire(partial,"OnMouseWheel",1)
    assert(plan.points==51 and plan[1][2]==2)
    fire(partial,"OnLeave")
    planCase(3,3)
    fire(buttons[3],"OnEnter")
    check(string.format(DFUI.L("%s还差 %d 点"),"Test1",2))
    check("3/5")
    fire(buttons[3],"OnClick","LeftButton")
    assert(plan.points==3)
    fire(buttons[3],"OnMouseWheel",-1)
    check(DFUI.L("尚未投入点数"))
    planCase(5,3,2)
    check(DFUI.L("前置天赋未满"))
    check(string.format(DFUI.L("先将%s从 %d/%d 加到 %d/%d。"),"talent1",3,5,5,5))
    assert(buttons[1].relationBorder:IsVisible() and links[1].tint[1]==.94)
    fire(buttons[3],"OnMouseWheel",1)
    assert(plan.points==5 and not plan[1][3])
    fire(buttons[3],"OnLeave")
    assert(buttons[1].relationBorder.hidden and links[1].tint[1]==.14)
    planCase(6,5,nil,1)
    fire(buttons[1],"OnEnter")
    check(DFUI.L("暂时不能减点"))
    check(string.format(DFUI.L("请先移除%s的 %d 点。"),"talent3",1))
    fire(buttons[1],"OnMouseWheel",-1)
    assert(plan.points==6 and buttons[3].relationBorder:IsVisible())
    fire(buttons[1],"OnClick","LeftButton")
    check(DFUI.L("已满级"))
    assert(not string.find(lines,DFUI.L("暂时不能减点")) and buttons[3].relationBorder.hidden)
    fire(buttons[1],"OnClick","RightButton")
    check(DFUI.L("暂时不能减点"))
    assert(buttons[3].relationBorder:IsVisible())
    owner=scale
    fire(buttons[1],"OnClick","RightButton")
    assert(owner==scale and plan.points==6)
    fire(buttons[1],"OnHide")
    assert(buttons[3].relationBorder.hidden and links[1].tint[1]==.94)
    local floor=(tiers-1)*5
    -- A second-tier node without an explicit link cannot fund its own tier.
    local prereq = GetTalentPrereqs
    GetTalentPrereqs = noop
    planCase(7,3,2,2)
    fire(partial,"OnClick","RightButton")
    fire(partial,"OnMouseWheel",0)
    assert(plan.points==7 and plan[1][2]==2)
    fire(buttons[3],"OnClick","RightButton")
    assert(plan.points==6 and plan[1][3]==1)
    planCase(6,3,1,2)
    fire(buttons[3],"OnClick","LeftButton")
    fire(buttons[3],"OnMouseWheel",1)
    assert(plan.points==6 and plan[1][3]==2 and buttons[3].glow.hidden)
    fire(buttons[3],"OnClick","RightButton")
    assert(plan.points==5 and plan[1][3]==1)
    planCase(5,3,1,1)
    fire(buttons[3],"OnEnter")
    check(string.format(DFUI.L("%s还差 %d 点"),"Test1",1))
    fire(buttons[3],"OnLeave")
    fire(partial,"OnClick","LeftButton")
    fire(buttons[3],"OnMouseWheel",1)
    assert(plan.points==7 and plan[1][3]==2)
    GetTalentPrereqs = prereq
    plan[1][4],plan[1][5]=2,nil
    planCase(floor,1,2)
    fire(partial,"OnEnter")
    check(string.format(DFUI.L("%s需要本系至少投入 %d 点。"),"talent4",floor))
    fire(partial,"OnClick","RightButton")
    assert(plan.points==floor and plan[1][2]==2)
    fire(partial,"OnLeave")
    fire(buttons[5],"OnEnter")
    check(string.format(DFUI.L("%s还差 %d 点"),"Test1",floor-3))
    assert(buttons[5].nodeState=="locked" and buttons[4].relationBorder.hidden)
    -- Complete the intervening rows. The remaining blocker is the horizontal prerequisite.
    local oldCount=GetNumTalents
    for tier=3,tiers-1 do
        grid[tier+3]={tier,1}
        plan[1][tier+3]=5
    end
    GetNumTalents=function() return table.getn(grid) end
    planCase(floor+2,5,nil,5)
    check(DFUI.L("前置天赋未满"))
    assert(links[2].tint[1]==.94 and buttons[4].relationBorder:IsVisible())
    fire(tabs[DFUI.L("已学")],"OnClick")
    assert(buttons[4].relationBorder.hidden and not string.find(lines,DFUI.L("前置天赋未满")))
    GetNumTalents=oldCount
    fire(buttons[5],"OnLeave")
    assert(table.getn(frames)==count and learned==3)
    log("PASS: plan limits, horizontal and vertical focus, removal guards, live mode and target deltas")
end
local micro
function TalentMicroButton:SetButtonState(state) micro=state end
main:Hide()
fire(main,"OnHide")
assert(micro=="NORMAL")
ToggleTalentFrame()
assert(micro=="PUSHED")
do
    local events
    for _,f in ipairs(frames) do
        if rawget(f,"CHARACTER_POINTS_CHANGED") then events=f end
    end
    local function send(e)
        assert(rawget(events,e),e)
        event=e
        fire(events,"OnEvent")
        event=nil
    end
    -- The small frame fixture normally leaves lifecycle callbacks to the test.
    local hide,show=main.Hide,main.Show
    function main:Hide()
        if not self:IsVisible() then return end
        hide(self)
        fire(buttons[1],"OnHide")
        fire(self,"OnHide")
    end
    function main:Show()
        if self:IsVisible() then return end
        show(self)
        if self:GetScript("OnShow") then fire(self,"OnShow") end
    end
    local old,oldTime=UnitAffectingCombat,GetTime
    GetTime=function() return 1000 end
    ranks[1]=0
    send("CHARACTER_POINTS_CHANGED")
    assert(buttons[1].nodeState=="green")
    local fighting=true
    UnitAffectingCombat=function() return fighting end
    -- Instant state can change before the event. Do not start the request cooldown.
    local request=buttons[1].requestUntil
    fire(buttons[1],"OnClick","LeftButton")
    assert(learned==3 and buttons[1].requestUntil==request)
    fighting=false
    fire(buttons[1],"OnMouseDown","LeftButton")
    local stops=0
    local oldLeft,oldTop=main.GetLeft,main.GetTop
    function main:GetLeft() return stops==0 and 412 or 0 end
    function main:GetTop() return stops==0 and 711 or 0 end
    function main:StopMovingOrSizing() stops=stops+1 end
    fire(main,"OnDragStart","LeftButton")
    send("PLAYER_REGEN_DISABLED")
    assert(main:IsVisible() and stops==0)
    fire(main,"OnDragStop")
    assert(stops==1)
    assert(main.point[4]==412 and main.point[5]==711,"talent drop lost during combat transition")
    main.GetLeft,main.GetTop=oldLeft,oldTop
    send("PLAYER_REGEN_ENABLED")
    fire(buttons[1],"OnClick","LeftButton")
    assert(learned==3,"late mouse release learned a talent")
    fire(buttons[1],"OnMouseDown","LeftButton")
    fire(buttons[1],"OnClick","LeftButton")
    assert(learned==4,"normal learning did not recover")
    ranks[1]=1
    send("CHARACTER_POINTS_CHANGED")
    local fx=assert(buttons[1].dfEffects.talent)
    assert(fx.draw and fx.layers[1].motionID==17723,"confirmed mage talent did not light up")
    fire(tabs[DFUI.L("规划")],"OnClick")
    assert(not fx.draw,"learn effect leaked into planning")
    local selected=plans.selectedPlan
    local saved=plans.plans[selected]
    local points,rank=saved.points,saved[1][1]
    local small=DFUI_CUR_PROFILE.TalentFrameSmall
    send("PLAYER_REGEN_DISABLED")
    shift=true
    fire(main.resetBtn,"OnClick")
    fire(main.nextPlanBtn,"OnClick")
    fire(buttons[1],"OnMouseWheel",-1)
    fire(buttons[1],"OnClick","RightButton")
    fire(tabs[DFUI.L("已学")],"OnClick")
    scale:SetChecked(not small)
    fire(scale,"OnClick")
    send("PLAYER_REGEN_ENABLED")
    assert(main:IsVisible() and plans.selectedPlan==selected and plans.plans[selected]==saved)
    assert(saved.points==points and saved[1][1]==rank and DFUI_CUR_PROFILE.TalentFrameSmall==small)
    checkTabs("已学","规划")
    fighting=true
    send("PLAYER_ENTERING_WORLD")
    assert(main:IsVisible())
    ToggleTalentFrame()
    assert(not main:IsVisible())
    ToggleTalentFrame()
    assert(main:IsVisible() and micro=="PUSHED" and main.scale==.8)
    fire(buttons[1],"OnMouseDown","LeftButton")
    fire(buttons[1],"OnClick","LeftButton")
    assert(learned==4)
    GetTime,UnitAffectingCombat=oldTime,old
    log("PASS: combat allows read-only talents, cancels stale input and preserves plan, mode and scale")
end
log("PASS: DFUI talent layout, rank badges, planning and learning, tiers",tiers)

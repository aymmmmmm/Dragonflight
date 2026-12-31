-- Exercise only addon hooks, on an isolated 1.12 frame fixture.
local log=print
local file=assert(io.open("tests/ui_interaction.lua","r"))
local src=file:read("*a")
file:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
local function unsafe() error("unexpected native anchor read") end
do
    GameTooltip=CreateFrame("GameTooltip","GameTooltip")
    local tip=GameTooltip
    tip.GetPoint=unsafe
    local writes=0
    function tip:SetPoint(p,ref,rp,x,y)
        self.p,self.ref,self.rp,self.x,self.y=p,ref,rp,x,y
        writes=writes+1
    end
    CONTAINER_OFFSET_X,CONTAINER_OFFSET_Y=44,68
    if arg[2] then
        local source=assert(io.open(arg[2],"r"))
        local body=source:read("*a")
        source:close()
        local start=assert(string.find(body,"function GameTooltip_SetDefaultAnchor(",1,true))
        local stop=assert(string.find(body,"function GameTooltip_OnLoad(",start,true))
        assert(loadstring(string.sub(body,start,stop-1)))()
    else
        function GameTooltip_SetDefaultAnchor(tooltip,parent)
            tooltip:SetOwner(parent,"ANCHOR_NONE")
            tooltip:SetPoint("BOTTOMRIGHT","UIParent","BOTTOMRIGHT",-CONTAINER_OFFSET_X-13,CONTAINER_OFFSET_Y)
            tooltip.default=1
        end
    end
    run("Tooltip")
    GameTooltip_SetDefaultAnchor(tip,UIParent)
    assert(writes==1 and tip.x==-57 and tip.y==68)
    DFUI:SetTempDB("Tooltip","toolTipX",-37)
    DFUI:SetTempDB("Tooltip","toolTipY",22)
    CONTAINER_OFFSET_X=50
    GameTooltip_SetDefaultAnchor(tip,UIParent)
    assert(tip.p=="BOTTOMRIGHT" and tip.x==-100 and tip.y==90)
    DFUI:SetTempDB("Tooltip","toolTipMouse",true)
    GameTooltip_SetDefaultAnchor(tip,UIParent)
    assert(tip.x==-63 and tip.y==68)
    function GetCursorPosition() return 240,180 end
    tip:SetScale(.8)
    call(tip,"OnUpdate",.016)
    assert(tip.p=="BOTTOMLEFT" and tip.x==263 and tip.y==247)
    log("PASS: default tooltip, offsets, changed container and cursor tracking")
    local anchor=assert(DFUITooltipAnchor)
    anchor:PrepareHUD()
    assert(anchor.x==-100 and anchor.y==90 and not anchor:IsShown())
    DFUI_FRAMEPOS.DFUITooltipAnchor={point="TOPLEFT",ox=125,oy=-150}
    anchor:SetScale(1.5)
    assert(DFUI:ApplyFramePos(anchor,DFUI_FRAMEPOS.DFUITooltipAnchor))
    DFUI:SetTempDB("Tooltip","toolTipMouse",false)
    for i=1,3 do
        GameTooltip_SetDefaultAnchor(tip,UIParent)
        assert(tip.p=="TOPLEFT" and tip.rp==tip.p and tip.ref==anchor and tip.x==0 and tip.y==0)
        assert(math.abs(tip:GetScale()-1.2)<.0001)
    end
    tip:SetOwner(UIParent,"ANCHOR_RIGHT")
    assert(tip:GetScale()==.8)
    GameTooltip_SetDefaultAnchor(tip,UIParent)
    tip:Hide()
    assert(tip:GetScale()==.8)
    GameTooltip_SetDefaultAnchor(tip,UIParent)
    tip:SetScale(.9)
    tip:SetOwner(UIParent,"ANCHOR_LEFT")
    assert(tip:GetScale()==.9)
    local other=CreateFrame("GameTooltip")
    other.GetPoint=unsafe
    GameTooltip_SetDefaultAnchor(other,UIParent)
    assert(other.anchorTarget~=anchor and other:GetScale()==1)
    DFUI:SetTempDB("Tooltip","toolTipMouse",true)
    tip:SetScale(1)
    GameTooltip_SetDefaultAnchor(tip,UIParent)
    call(tip,"OnUpdate",.016)
    assert(tip:GetScale()==1.5 and tip.p=="BOTTOMLEFT" and tip.x==123 and tip.y==142)
    DFUI:SetTempDB("Tooltip","toolTipMouse",false)
    GameTooltip_SetDefaultAnchor(tip,UIParent)
    assert(tip.ref==anchor and tip:GetScale()==1.5)
    DFUI_FRAMEPOS.DFUITooltipAnchor=nil
    GameTooltip_SetDefaultAnchor(tip,UIParent)
    assert(tip.ref==UIParent and tip.x==-100 and tip.y==90 and tip:GetScale()==1)
    log("PASS: HUD tooltip fixed pin, scoped scale, owner handoff, follow and reset")
end
do
    DEFAULT_CHAT_FRAME=CreateFrame()
    local lines={}
    function DEFAULT_CHAT_FRAME:AddMessage(s) table.insert(lines,s) end
    local function item(name)
        local f=CreateFrame("Button",name)
        f.GetPoint=unsafe
        function f:GetLeft() return 8 end
        function f:GetRight() return 38 end
        function f:GetTop() return 121 end
        function f:GetBottom() return 101 end
        return f
    end
    local btn,region,child=item("ClassTrainerSkill1"),item(),item("Expand")
    function region:GetObjectType() return "FontString" end
    region:SetText("Training")
    function child:GetObjectType() return "Button" end
    function btn:GetRegions() return region end
    function btn:GetChildren() return child end
    local first=table.getn(frames)+1
    run("Trainer")
    assert(not SlashCmdList.DFTRDUMP)
    event="PLAYER_LOGIN"
    for i=first,table.getn(frames) do
        if rawget(frames[i],event) then call(frames[i],"OnEvent") end
    end
    SlashCmdList.DFTRDUMP("1")
    assert(table.getn(lines)==3 and string.find(lines[1],"R=38 T=121 B=101",1,true))
    assert(string.find(lines[2],"Training",1,true) and string.find(lines[3],"Expand",1,true))
    log("PASS: trainer row, regions and children with native anchor reads blocked")
end

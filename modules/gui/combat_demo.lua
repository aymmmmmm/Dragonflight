-- Visual checks for the client renderer. All frames belong to this window.
-- No profile writes, simulated game events, real unit bars or swing clocks.
local A = DFUI.Assist
local panel
local zh = GetLocale()=="zhCN" or GetLocale()=="zhTW"
local function L(cn,en) if zh then return cn end return en end
local function at(obj,parent,x,y)
    obj:SetPoint("CENTER",parent,"TOP",x,-y)
    return obj
end
local function label(parent,y,size,text,x)
    local fs=parent:CreateFontString(nil,"OVERLAY")
    fs:SetFont(DFUI.Typography.face,size,"OUTLINE")
    fs:SetTextColor(1,.89,.68)
    fs:SetText(text or "")
    return at(fs,parent,x or 0,y)
end
local function rect(parent,w,h,y,r,g,b)
    local t=parent:CreateTexture(nil,"BACKGROUND")
    t:SetWidth(w)
    t:SetHeight(h)
    t:SetTexture(r,g,b,1)
    return at(t,parent,0,y)
end

local function bannerScene(scene)
    local art=A.CombatAlertArt
    local banner=at(art.Create(scene),scene,0,144)
    local caption=label(scene,216,15)
    local phases={
        L("进入战斗","Enter combat"), L("脱离战斗","Leave combat"),
        L("重新触发","Retrigger"), L("模拟关闭提示","Simulated disable")
    }
    function scene:Paint(t)
        local index=t<5 and 1 or t<10 and 2 or t<11 and 3 or 4
        if self.phase~=index then
            self.phase=index
            caption:SetText(phases[index])
            if index==4 then art.Cancel(banner) else art.Start(banner,index==2) end
        end
        if index~=4 then art.Paint(banner,t-(index-1)*5) end
    end
    scene.banner=banner
end

local function targetScene(scene)
    local list=A.TargetArrowStyles
    local arrow=scene:CreateTexture(nil,"OVERLAY")
    local name=label(scene,151,15,L("晨雾守卫","Mistguard"))
    local caption=label(scene,102,14,nil,-175)
    rect(scene,204,18,173,.09,.07,.05)
    local plate=rect(scene,200,14,173,.61,.12,.08)
    plate:SetTexture(DFUI.PlateSettings:BarPath(1))
    plate:SetVertexColor(.80,.18,.13)
    label(scene,173,12,"100%")
    local attack=at(A.AttackBarArt.CreateSample(scene),scene,0,214)
    label(scene,214,13,L("主手","Main hand"),-175)
    -- Same anchor convention as the live nameplate.
    arrow.dfAnchor=name
    arrow.dfRise=0
    function scene:Paint(t)
        if not self.phase then attack:RefreshStyle() end
        local i=math.min(table.getn(list),1+math.floor(t*table.getn(list)/self.duration))
        if self.phase~=i then
            self.phase=i
            A.PaintTargetArrow(arrow,list[i].name)
            caption:SetText(i.." / "..table.getn(list).."  "..L(list[i].zh,list[i].en))
        end
        local elapsed=math.mod(t,2.6)
        attack:Paint(elapsed/2.6,2.6-elapsed)
    end
    scene.arrow,scene.attack=arrow,attack
end

local function healthScene(scene)
    local hp=DFUI.env.CreateStatusBar(scene,300,26,{barAnim=false,pulse=false,cutout=false})
    at(hp,scene,0,151)
    hp.max=100
    hp:SetTextures("Interface\\AddOns\\Dragonflight\\media\\tex\\unitframes\\healthDF2.tga",
        "Interface\\Buttons\\WHITE8X8")
    hp:SetBgColor(.04,.06,.09,1)
    hp:SetFillColor(.12,.74,.31,.82)
    hp:SetPulseColor(1,1,1,1)
    hp:EnableAbsorb()
    hp:SetPredictionColor(.43,1,.59,.68)
    local text=label(scene,108,15)
    local values=label(scene,200,14)
    local stages={
        {40,0,30,L("基础护盾","Shield")},
        {40,20,30,L("治疗预读推移护盾","Incoming heal moves the shield")},
        {40,0,30,L("取消治疗，护盾回位","Heal cancelled")},
        {40,20,55,L("溢出时显示右侧光柱","Overflow glow")},
        {40,1,30,L("小额治疗预读","Small incoming heal")},
        {25,0,0,L("受击闪色，恢复原色","Damage pulse and recovery")}
    }
    function scene:Paint(t)
        local i=1+math.floor(t/2)
        if self.phase~=i then
            self.phase=i
            local v=stages[i]
            hp:SetValue(v[1],true)
            hp:SetPrediction(v[2])
            hp:SetAbsorb(v[3])
            text:SetText(v[4])
            values:SetText(string.format(L("生命 %d     预读 +%d     护盾 %d","Health %d     Heal +%d     Shield %d"),v[1],v[2],v[3]))
        end
        if i==6 then DFUI.PaintStatusBarPulse(hp,t-10) end
    end
    scene.hp=hp
end

local function castScene(scene)
    local cast=DFUI.CreateCastSample(scene)
    at(cast.frame,scene,0,150)
    local text=label(scene,101,15)
    local result=label(scene,207,15)
    local cases={
        {"left","SPELLCAST_STOP",L("向右填充","Left to right"),L("成功","Success")},
        {"right","SPELLCAST_FAILED",L("向左填充","Right to left"),L("失败","Failed")},
        {"center","SPELLCAST_INTERRUPTED",L("从中心填充","From center"),L("中断","Interrupted")},
        {"left","SPELLCAST_CHANNEL_STOP",L("引导法术","Channel"),L("引导完成","Channel complete")}
    }
    function scene:Paint(t)
        if not self.phase then
            local db=DFUI.tempDB.Cast
            local c,light=db.castColor,1-db.castDarkMode
            cast.backdrop:SetVertexColor(c[1]*light,c[2]*light,c[3]*light)
            cast.borderframe:SetVertexColor(c[1]*light,c[2]*light,c[3]*light)
        end
        local i=1+math.floor(t/3)
        local v=cases[i]
        local elapsed=t-(i-1)*3
        if self.phase~=i then
            self.phase=i
            self.finished=false
            text:SetText(v[3])
            result:SetText("")
            cast.config.fillDirection=v[1]
            if i==4 then cast:HandleEvent("SPELLCAST_CHANNEL_START",2000,v[3])
            else cast:HandleEvent("SPELLCAST_START",v[3],2000) end
        end
        if elapsed<2 then
            local pct=elapsed/2
            cast:UpdateBarVisual(i==4 and 1-pct or pct)
        elseif not self.finished then
            self.finished=true
            cast:HandleEvent(v[2])
            if i==2 or i==3 then cast:HandleEvent("SPELLCAST_STOP") end
            result:SetText(v[4])
        end
        -- Sample the flash ramp only. Never run the live frame's fade/idle handler.
        if self.finished and cast.state.flash then
            cast.flashTex:SetAlpha(math.min(1,(elapsed-2)*cast.config.flashSpeed))
        end
    end
    scene.cast=cast
end

local scenes={
    {bannerScene,L("战斗横幅","Combat banner"),L("前 0.5 秒淡入，2 秒后淡出。最后一次模拟关闭应立即隐藏。","Fade in for 0.5 s, fade after 2 s. Disable hides the banner immediately.")},
    {targetScene,L("目标箭头与攻击计时","Target markers and swing timer"),L("八款标记应居中且不变形。观察金属边框与移动亮点。","Check marker proportions, alignment, metal trim and moving spark.")},
    {healthScene,L("治疗预读、护盾与受击","Incoming heals, shields and damage"),L("护盾应紧贴预读末端，不重叠。受击闪色后恢复原色。","Shield starts at the heal edge. The damage pulse returns to the base color.")},
    {castScene,L("施法与引导","Casting and channeling"),L("成功显示绿色。失败和中断后即使收到结束事件，也应保持红色。","Success is green. Failure and interruption stay red after a late stop.")}
}

local function display(f,t)
    local scene=f.pages[f.index]
    f.elapsed=t
    scene:Paint(t)
    f.progress:SetWidth(math.max(.1,520*t/scene.duration))
    local tick=math.floor(t*10)
    if f.tick~=tick then
        f.tick=tick
        f.clock:SetText(string.format("%.1f / %d s",tick/10,scene.duration))
    end
end
local function selectPage(f,index)
    if f.index then f.pages[f.index]:Hide() end
    if index>table.getn(scenes) then index=1 elseif index<1 then index=table.getn(scenes) end
    f.index=index
    local page=f.pages[index]
    page.phase=nil
    page:Show()
    f.heading:SetText(index.." / "..table.getn(scenes).."     "..scenes[index][2])
    f.hint:SetText(scenes[index][3])
    display(f,0)
end
local function advance()
    local f=this
    local elapsed=f.elapsed+arg1
    if elapsed>=f.pages[f.index].duration then selectPage(f,f.index+1)
    else display(f,elapsed) end
end
local function pause(f,paused)
    f.paused=paused
    f.pause:SetLabel(paused and L("继续","Resume") or L("暂停","Pause"))
    if paused then f:SetScript("OnUpdate",nil) else f:SetScript("OnUpdate",advance) end
end

local function create()
    local f=DFUI.CreatePaperDollFrame("DFUICombatDemo",UIParent,580,350,2)
    f:Hide()
    f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() this:StartMoving() end)
    f:SetScript("OnDragStop",function() this:StopMovingOrSizing() end)
    if UISpecialFrames then table.insert(UISpecialFrames,"DFUICombatDemo") end
    local title=f:CreateFontString(nil,"OVERLAY")
    DFUI.StylePanelTitle(f,title,nil,{font=DFUI.Typography.face})
    title:SetText(L("DFUI  ·  战斗效果演示","DFUI  ·  Combat preview"))
    f.close=DFUI.CreateRedButton(f,"close",function() f:Hide() end,f)
    f.heading=label(f,53,17)
    f.hint=label(f,251,13)
    f.hint:SetWidth(540)
    f.hint:SetHeight(40)
    f.hint:SetTextColor(.83,.85,.9)
    f.clock=label(f,53,12,nil,217)
    rect(f,520,3,282,.18,.17,.15)
    f.progress=f:CreateTexture(nil,"ARTWORK")
    f.progress:SetTexture(.98,.76,.23,1)
    f.progress:SetHeight(3)
    f.progress:SetPoint("LEFT",f,"TOPLEFT",30,-282)
    f.pages={}
    for i,s in ipairs(scenes) do
        local page=CreateFrame("Frame",nil,f)
        page:SetAllPoints(f)
        page:Hide()
        page.duration=12
        s[1](page)
        f.pages[i]=page
    end
    local function button(x,title,click)
        return at(DFUI.CreateActionButton(f,114,title,click),f,x,314)
    end
    f.prev=button(-198,L("上一项","Previous"),function() selectPage(f,f.index-1) end)
    f.pause=button(-66,L("暂停","Pause"),function() pause(f,not f.paused) end)
    f.replay=button(66,L("重播本项","Replay"),function() selectPage(f,f.index) pause(f,false) end)
    f.next=button(198,L("下一项","Next"),function() selectPage(f,f.index+1) end)
    f:SetScript("OnHide",function()
        this:SetScript("OnUpdate",nil)
        this:StopMovingOrSizing()
        this:UnregisterEvent("PLAYER_REGEN_DISABLED")
        this:UnregisterEvent("PLAYER_LEAVING_WORLD")
    end)
    f:SetScript("OnEvent",function() this:Hide() end)
    return f
end

SLASH_DFUICOMBATDEMO1="/dftest"
SlashCmdList.DFUICOMBATDEMO=function(msg)
    local cmd=string.lower(string.gsub(msg or "","%s+",""))
    if cmd=="stop" or (cmd=="" and panel and panel:IsShown()) then
        if panel then panel:Hide() end
        return
    end
    local index=tonumber(cmd)
    if cmd~="" and not scenes[index] then
        DEFAULT_CHAT_FRAME:AddMessage("/dftest   ·   /dftest 1-4   ·   /dftest stop")
        return
    end
    if UnitAffectingCombat and UnitAffectingCombat("player") then
        DEFAULT_CHAT_FRAME:AddMessage(L("DFUI 请在脱战后打开演示。","DFUI preview is available out of combat."))
        return
    end
    if not panel then panel=create() end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if w and h and w>0 and h>0 then panel:SetScale(math.min(1,w/610,h/380)) end
    panel:RegisterEvent("PLAYER_REGEN_DISABLED")
    panel:RegisterEvent("PLAYER_LEAVING_WORLD")
    panel:Show()
    selectPage(panel,index or 1)
    pause(panel,false)
end

setfenv(1, DFUI:GetEnv())

-- 各单位框体把自己的血条注册到这里, 供治疗预读模块消费
-- (血条都存在各模块 NewMod 闭包内的 local Setup 表里, 外部拿不到)
DFUI.predictBars = DFUI.predictBars or {}

-- These callbacks can run before either bar is created. Resolve the two
-- live widgets on each settings change, independent of their unit lifecycle.
function DFUI.BindBarEffects(callbacks, setup)
    local function color(method,v)
        local hp,mp=setup.healthBar,setup.manaBar
        if hp then hp[method](hp,v[1],v[2],v[3],1) end
        if mp then mp[method](mp,v[1],v[2],v[3],1) end
    end
    callbacks.cutoutColor=function(v) color("SetCutoutColor",v) end
    callbacks.pulseColor=function(v) color("SetPulseColor",v) end
    callbacks.enablePulse=function(v)
        if setup.healthBar then setup.healthBar:SetPulseAnimation(v) end
        if setup.manaBar then setup.manaBar:SetPulseAnimation(v) end
    end
    callbacks.enableCutout=function(v)
        if setup.healthBar then setup.healthBar:SetCutoutAnimation(v) end
        if setup.manaBar then setup.manaBar:SetCutoutAnimation(v) end
    end
end

local animations = setmetatable({}, { __mode = "k" })
local pulses = setmetatable({}, { __mode = "k" })
local cutouts = setmetatable({}, { __mode = "k" })
local EnsureAnimating

local ANIMATION_RATE = 6
local PULSE_DURATION = 0.3
local PULSE_FADE_IN = 0.1
local PULSE_CURVE = 0.7
local CUTOUT_DURATION = .3
local CUTOUT_ALPHA = 1
local ABSORB_PATH = DFUI:GetInfoOrCons("tex")..'unitframes\\'
local HEALTH_DF = ABSORB_PATH .. 'healthDF2.tga'

-- healthDF2 的 32 行中，主体为第 5 到 24 行（从 0 起算）。
-- 护盾素材没有血条的透明留白，实装和预览都按主体计算上沿和高度。
function DFUI.HealthFillBounds(height)
    return height * (5 / 32), height * (20 / 32)
end

-- Cutout texture pool per bar (avoids permanent texture allocation leak)
local cutoutPools = setmetatable({}, { __mode = "k" })

local function AcquireCutoutTexture(bar,last,now)
    local pool = cutoutPools[bar]
    if not pool then
        pool = {}
        cutoutPools[bar] = pool
    end
    -- Only fold a completed run of damage. Its final width is unknown
    -- until the next separate drop. The new run can still extend freely.
    local done = last and cutouts[last]
    if done and done.startTime ~= now then done = nil end
    local free
    for i = 1, table.getn(pool) do
        local tex = pool[i]
        if not tex._inUse then
            free = free or tex
            if not done then break end
        elseif done and tex ~= last then
            local prior = cutouts[tex]
            if prior and prior.startTime == now and prior.duration == done.duration
                and prior.first == done.first and prior.last == done.last and prior.max == done.max
                and prior.width == done.width and prior.height == done.height and prior.direction == done.direction
                and prior.texture == done.texture and prior.coord == done.coord and prior.uv == done.uv
                and prior.tint == done.tint then
                prior.layers = (prior.layers or 1) + 1
                last:ClearAllPoints()
                return last
            end
        end
    end
    if free then
        free._inUse = true
        free:Show()
        free:ClearAllPoints()
        return free
    end
    local tex = bar:CreateTexture(nil, 'ARTWORK')
    tex._inUse = true
    table.insert(pool, tex)
    return tex
end

local function ReleaseCutoutTexture(tex)
    tex._inUse = false
    tex:Hide()
    -- A reused cutout must be visible even before the next animation tick.
    tex:SetAlpha(CUTOUT_ALPHA)
end

local function ClearCutouts(bar)
    local pool = cutoutPools[bar]
    if not pool then return end
    for _,tex in ipairs(pool) do
        if tex._inUse then
            cutouts[tex] = nil
            ReleaseCutoutTexture(tex)
        end
    end
end

-- public
-- Player and Target both restyle a small number of existing regions. Snapshot
-- those regions during construction only, before touching the native bars.
-- Older clients may not expose every getter. Never query unrelated UI objects.
local function rememberRegion(undo,region)
    if not region then return end
    local function record(setter,...)
        local values=arg
        table.insert(undo,function() setter(region,unpack(values)) end)
    end
    local function save(key)
        local get,set=region["Get"..key],region["Set"..key]
        if type(get)=="function" and type(set)=="function" then
            local function store(ok,...)
                if ok and arg.n>0 and (arg[1]~=nil or key=="Texture") then record(set,unpack(arg)) end
            end
            store(pcall(get,region))
        end
    end
    if region.IsShown then record(region:IsShown() and region.Show or region.Hide) end
    for _,key in ipairs({"Scale","Width","Height","Alpha","TexCoord","VertexColor","DrawLayer",
        "Texture","Font","TextColor","ShadowOffset","ShadowColor","JustifyH"}) do save(key) end
end

-- 只记录相对所属单位框的已排版坐标。原生 GetPoint 可能不可用，
-- 也不能假定其返回的相对对象安全。单位框的纹理和文字继承父框缩放。
local function rememberPosition(region,owner)
    local x,y=region:GetLeft(),region:GetBottom()
    local left,bottom=owner:GetLeft(),owner:GetBottom()
    if x and y and left and bottom then
        return {"BOTTOMLEFT",owner,"BOTTOMLEFT",x-left,y-bottom}
    end
end
local function pointCount(region)
    local ok,count=pcall(region.GetNumPoints,region)
    if ok and type(count)=="number" then return count end
end
local function place(region,point)
    region:ClearAllPoints()
    region:SetPoint(unpack(point))
end
function DFUI:PlaceUnitRegion(setup,region,...)
    if setup.pendingPoints then setup.pendingPoints[region]=arg
    else place(region,arg) end
end

local function commitPoint(region,point,old,restore,borderFrame)
    local count=pointCount(region)
    local multiple=count and count>1
    -- 多锚点不能再叠加约束。没有可靠的回退位置时保留原链。
    if multiple and not old and not borderFrame then error("Cannot safely replace unresolved unit anchors",0) end
    local function rollback()
        if count==0 then region:ClearAllPoints()
        elseif old and pcall(place,region,old) then return
        -- 原生边框铺满所属单位框。未排版或持续拒绝 SetPoint 时仍可恢复边框。
        elseif borderFrame then region:SetAllPoints(borderFrame)
        else region:SetPoint(unpack(point)) end
    end
    if not multiple then
        -- 首次写入可能在原生调用前被拒绝，也可能写完后才由其他插件报错。
        -- 紧贴调用比较位置，避免把缩放、移动父框误判为区域定位已改变。
        local _,before=pcall(rememberPosition,region,point[2])
        local ok,err=pcall(region.SetPoint,region,unpack(point))
        if not ok then
            local _,now=pcall(rememberPosition,region,point[2])
            if count~=pointCount(region) or type(before)=="table" and
                (type(now)~="table" or now[4]~=before[4] or now[5]~=before[5]) then
                table.insert(restore,rollback)
            end
            error(err,0)
        end
    end
    table.insert(restore,rollback)
    -- 同名锚点已被原地更新。不同名或缺少计数接口时需要消除旧约束。
    if multiple or (count~=0 and pointCount(region)~=1) then place(region,point) end
end

DFUI.PreviewUnitText={}
function DFUI:InitUnitBars(mod,setup,callbacks,driver,...)
    local regions=arg
    local undo,positions,restore={},{},{}
    for i=1,regions.n do
        local region=regions[i]
        pcall(rememberRegion,undo,region)
        if i>1 and region then
            local ok,old=pcall(rememberPosition,region,regions[1])
            if ok then positions[region]=old end
        end
    end
    local points,rollback={}
    setup.pendingPoints=points
    local ok,err=pcall(function()
        setup:Run()
        rollback=self:NewCallbacks(mod,callbacks)
        -- 按注册顺序先写边框，再写背景和文字，避免 pairs 顺序影响回退。
        for i=2,regions.n do
            local region=regions[i]
            if points[region] then
                local border=i==2 and type(region.SetAllPoints)=="function" and regions[1]
                commitPoint(region,points[region],positions[region],restore,border)
            end
        end
    end)
    setup.pendingPoints=nil
    if ok then
        -- HUD drafts repaint only the live text, without notifying settings
        -- listeners or publishing a changed value to the active profile.
        self.PreviewUnitText[mod]={healthSize=callbacks.healthSize,manaSize=callbacks.manaSize,
            nameSize=callbacks.nameSize,levelSize=callbacks.levelSize}
        return true
    end
    if rollback then rollback() end
    -- None of these controls are shared with the stock unit frame.
    local function stop(f)
        if not f then return end
        f:UnregisterAllEvents()
        f:SetScript("OnEvent",nil)
        f:SetScript("OnUpdate",nil)
        f:Hide()
    end
    pcall(stop,driver)
    for _,k in ipairs({"healthBar","manaBar","combatOverlay","restingOverlay","energyTickFrame",
        "stateDriver","hideFrame"}) do pcall(stop,setup[k]) end
    pcall(stop,setup.texts.healthTextFrame)
    pcall(stop,setup.texts.manaTextFrame)
    if callbacks.classPortrait and self.portraitEvents then pcall(callbacks.classPortrait,false,true) end
    for i=table.getn(undo),1,-1 do pcall(undo[i]) end
    for i=table.getn(restore),1,-1 do pcall(restore[i]) end
    return nil,err
end

-- 预读的两段纹理均由此处定位。按最终几何去重，血条动画、上限和方向变化
-- 仍逐帧参与计算。IsShown 检查纹理自身，父框暂时隐藏不影响之后重显。
local function hidePrediction(t)
    if t and t:IsShown() then t:Hide() end
end

local function placePrediction(bar,t,offset,w,h,a,b)
    local dir,uv=bar.fillDirection,bar.fillUV
    -- 仅对纹理尺寸回读容许很小的舍入误差，起点和采样区间仍按原值比较。
    if t.predictDir==dir and t.predictUV==uv and t.predictOffset==offset
        and t.predictA==a and t.predictB==b and t:IsShown() then
        local width,height=t:GetWidth(),t:GetHeight()
        if width and height and math.abs(width-w)<.0001 and math.abs(height-h)<.0001 then return end
    end
    -- 写入中断时不得把部分成功的几何当成下一轮可复用的结果。
    t.predictDir=nil
    t:ClearAllPoints()
    t:SetWidth(w)
    t:SetHeight(h)
    if dir=='BOTTOM_TO_TOP' then
        t:SetPoint('BOTTOMLEFT',bar,'BOTTOMLEFT',0,offset)
        t:SetTexCoord(0,1,a,b)
    elseif dir=='RIGHT_TO_LEFT' then
        t:SetPoint('TOPRIGHT',bar,'TOPRIGHT',-offset,0)
        t:SetTexCoord(1-b,1-a,0,1)
    else
        t:SetPoint('TOPLEFT',bar,'TOPLEFT',offset,0)
        if uv then uv(t,a,b) else t:SetTexCoord(a,b,0,1) end
    end
    t:Show()
    t.predictDir,t.predictUV,t.predictOffset,t.predictA,t.predictB=dir,uv,offset,a,b
end

function CreateStatusBar(parent, width, height, animConfig)
    local bar = CreateFrame('Frame', nil, parent)
    bar:SetWidth(width or 200)
    bar:SetHeight(height or 20)

    bar.bg = bar:CreateTexture(nil, 'BACKGROUND')
    bar.bg:SetPoint('TOPLEFT', bar, 'TOPLEFT', 0, 0)
    bar.bg:SetPoint('BOTTOMRIGHT', bar, 'BOTTOMRIGHT', 0, 0)
    bar.bg:SetTexture('Interface\\Buttons\\WHITE8X8')
    bar.bg:SetVertexColor(0, 0, 0, 0.5)

    bar.fill = bar:CreateTexture(nil, 'ARTWORK')
    bar.fill:SetPoint('TOPLEFT', bar, 'TOPLEFT', 0, 0)
    bar.fill:SetTexture('Interface\\TargetingFrame\\UI-StatusBar')
    bar.fill:SetVertexColor(0, 0.9, 0.2, 1)

    bar.val = 0
    bar.val_ = 0
    bar.max = 1
    -- 上一次真正重绘时用的 max。max 是裸字段(调用方 bar.max = x 直接赋值, 没有 setter),
    -- SetValue 只比 val 会丢掉"值没变但 max 变了"的重绘, 见 SetValue 注释。
    bar.maxPainted = nil
    bar.baseColor = {0, 0.9, 0.2, 1}
    bar.pulseColor = {1, 1, 1, 1}
    bar.cutoutColor = {0, 0.9, 0.2, 1}
    bar.bgColor = {0, 0, 0, 0.5}
    bar.cutoutDuration = CUTOUT_DURATION
    bar.cutoutTexture = 'Interface\\TargetingFrame\\UI-StatusBar'
    bar.fillDirection = 'LEFT_TO_RIGHT'
    bar.cutoutSuppressed = 0
    -- 治疗预读层 (惰性创建, 见 EnablePrediction)
    bar.predictColor = {0, 1, 0, 0.6}
    bar.predictOverheal = 20
    bar.predictAmount = 0
    -- 护盾吸收层 (惰性创建, 见 EnableAbsorb)。默认值取自 retail:
    -- unitframe.xml OverAbsorbGlowTemplate <Size x="16"/> + unitframe.lua:106 的 -7 偏移
    -- + UnitFrame_Initialize 里的 overlay.tileSize = 32
    bar.absorbAmount = 0
    bar.absorbGlowWidth = 16
    bar.absorbGlowOffset = -7
    bar.absorbTileSize = 32
    bar.absorbAlpha = 1
    bar.absorbTint = {1, 1, 1}
    bar.absorbOverlay = true
    bar.absorbGlowShow = true

    animConfig = animConfig or {}
    bar.enableBarAnim = animConfig.barAnim ~= false
    bar.enablePulse = animConfig.pulse ~= false
    bar.enableCutout = animConfig.cutout ~= false

    function bar:Update()
        if self.max <= 0 then
            self.fill:SetWidth(0)
            if self.dfValueTip then self.dfValueTip:Hide() end
            self.fill:SetHeight(self:GetHeight())
            hidePrediction(self.predict)
            hidePrediction(self.predictCap)
            if self.absorb then self:HideAbsorb() end
            return
        end
        local pct = self.val_ / self.max
        if pct <= 0.001 then
            pct = 0.001
        elseif pct > 1 then
            pct = 1
        end
        if self.fillDirection == 'BOTTOM_TO_TOP' then
            self.fill:SetTexCoord(0,1,1-pct,1)
            self.fill:SetWidth(self:GetWidth())
            self.fill:SetHeight(self:GetHeight()*pct)
        else
            if self.fillDirection == 'RIGHT_TO_LEFT' then
                self.fill:SetTexCoord(1-pct, 1, 0, 1)
            elseif self.fillUV then
                self.fillUV(self.fill,0,pct)
            else
                self.fill:SetTexCoord(0, pct, 0, 1)
            end
            self.fill:SetWidth(self:GetWidth() * pct)
            self.fill:SetHeight(self:GetHeight())
        end
        if self.miniHealth and DFUI.Motion then
            -- 小型血条已按遮罩裁好，没有 healthDF2 的上下透明留白。
            DFUI.Motion.tip(self,pct,self:GetWidth(),self:GetHeight(),self.fill,0)
        elseif self.cutoutTexture==HEALTH_DF and self.fillDirection~='RIGHT_TO_LEFT'
            and self.fillDirection~='BOTTOM_TO_TOP' and DFUI.Motion then
            local top,h=DFUI.HealthFillBounds(self:GetHeight())
            DFUI.Motion.tip(self,pct,self:GetWidth(),h,self.fill,(self:GetHeight()-h)/2-top)
        elseif self.dfValueTip then self.dfValueTip:Hide() end
        -- 预读层必须跟着重算: 血条是 lerp 平滑动画的, 只在轮询时算一次
        -- 会让预读条起点在动画期间与血条末端脱节
        if self.predict then self:UpdatePrediction() end
        -- 护盾层同理: 它锚在"血量末端(+预读段)"之后, 不跟着 lerp 走就会脱节
        if self.absorb then self:UpdateAbsorb() end
    end

    local lastCutout
    local fixedTint = animConfig.fixedTint
    function bar:SetValue(val, instant)
        -- 值变了要处理; max 变了也必须处理。调用方一律"先 bar.max = x 再 :SetValue(y)",
        -- 若只比 val, 则 reload 后的这条时序会让条永久空着:
        --   UnitHealthMax 未就绪返回 0 → max=0 → Update() 走 max<=0 分支 → fill 宽度 0
        --   → 服务器补真 max(UNIT_MAXHEALTH) → 下一个 UNIT_HEALTH 血量没变 → val 相同
        --   → 短路 → Update() 永不执行 → 填充停在 0 宽, 直到血量数值本身再变一次。
        -- An instant write can interrupt a transition to this very value.
        instant = instant or self.instant
        if instant and lastCutout then ClearCutouts(self) end
        if self.val ~= val or self.maxPainted ~= self.max
            or (instant and (animations[self] or pulses[self])) then
            self.maxPainted = self.max
            -- 团框静态条已由 SetFillColor 负责着色。没有待中断的动画时，
            -- 保留即时几何、预读和吸收刷新，跳过取时、重复染色和清空动画表。
            if fixedTint and instant and not animations[self] and not pulses[self] then
                self.val, self.val_ = val, val
                self:Update()
                return
            end
            local currentTime = GetTime()
            local oldVal = self.val
            local queued
            if val < oldVal and not instant and self.enableCutout and currentTime > self.cutoutSuppressed and self.max > 0 then
                -- Contiguous drops in one frame have the same fade. Extend
                -- the original span instead of growing the texture pool.
                local data = lastCutout and cutouts[lastCutout]
                if not data or data.startTime ~= currentTime or data.last ~= oldVal
                    or data.max ~= self.max or data.duration ~= self.cutoutDuration then
                    lastCutout = AcquireCutoutTexture(self,lastCutout,currentTime)
                    data = {startTime=currentTime, endTime=currentTime+self.cutoutDuration,
                        duration=self.cutoutDuration, first=oldVal, max=self.max}
                    cutouts[lastCutout] = data
                end
                data.last = val
                local width,height=self:GetWidth(),self:GetHeight()
                data.width,data.height,data.direction=width,height,self.fillDirection
                data.texture,data.coord,data.uv,data.tint=self.cutoutTexture,self.cutoutTexCoord,self.fillUV,self.cutoutColor
                -- calculate old and new percentages (clamped to [0,1] so a power-type
                -- switch — where oldVal belongs to the previous power and far exceeds the
                -- new max — can't drive TexCoord/width out of bounds)
                local oldPct = data.first / self.max
                local newPct = val / self.max
                if oldPct > 1 then oldPct = 1 elseif oldPct < 0 then oldPct = 0 end
                if newPct > 1 then newPct = 1 elseif newPct < 0 then newPct = 0 end
                local cutWidth = width * (oldPct - newPct)

                local cutout = lastCutout
                cutout:SetTexture(self.cutoutTexture)
                cutout:SetVertexColor(self.cutoutColor[1], self.cutoutColor[2], self.cutoutColor[3], CUTOUT_ALPHA)
                -- set texture coordinates for cutout portion
                if self.cutoutTexCoord then
                    cutout:SetTexCoord(self.cutoutTexCoord[1], self.cutoutTexCoord[2], self.cutoutTexCoord[3], self.cutoutTexCoord[4])
                else
                    if self.fillDirection == 'RIGHT_TO_LEFT' then
                        cutout:SetTexCoord(1-oldPct, 1-newPct, 0, 1)
                    elseif self.fillUV then
                        self.fillUV(cutout,newPct,oldPct)
                    else
                        cutout:SetTexCoord(newPct, oldPct, 0, 1)
                    end
                end
                -- constrain cutout width to bar boundaries
                local maxCutWidth = width * (self.fillDirection == 'RIGHT_TO_LEFT' and oldPct or (1 - newPct))
                cutWidth = math.min(cutWidth, maxCutWidth)
                -- position cutout at the lost value area
                if self.fillDirection == 'RIGHT_TO_LEFT' then
                    cutout:SetPoint('TOPLEFT', self, 'TOPLEFT', width * (1-oldPct), 0)
                else
                    cutout:SetPoint('TOPLEFT', self, 'TOPLEFT', width * newPct, 0)
                end
                cutout:SetWidth(cutWidth)
                cutout:SetHeight(height)

                queued = true
            end

            -- determine if we should use instant update
            local useInstant = instant or (currentTime <= self.cutoutSuppressed)
            self.val = val
            -- handle animated vs instant updates
            if not useInstant and (self.enableBarAnim or self.enablePulse) then
                -- register for smooth value animation
                if self.enableBarAnim then
                    animations[self] = true
                    queued = true
                end
                -- register for pulse color animation (damage only — recovery should not flash)
                if self.enablePulse and val < oldVal then
                    pulses[self] = GetTime() + PULSE_DURATION
                    queued = true
                end
                -- if no bar animation, update display value immediately
                if not self.enableBarAnim then
                    self.val_ = val
                    self:Update()
                end
            else
                -- instant update - no animations
                animations[self] = nil
                pulses[self] = nil
                self.fill:SetVertexColor(self.baseColor[1], self.baseColor[2], self.baseColor[3], self.baseColor[4])
                self.val_ = val
                self:Update()
            end
            if queued then EnsureAnimating() end
        end
    end

    function bar:SetInstant(instant)
        self.instant = instant
    end

    function bar:SetBarAnimation(enabled)
        self.enableBarAnim = enabled
        if not enabled and animations[self] then
            animations[self] = nil
            self.val_ = self.val
            self:Update()
        end
    end

    function bar:SetPulseAnimation(enabled)
        self.enablePulse = enabled
        if not enabled and pulses[self] then
            pulses[self] = nil
            self.fill:SetVertexColor(unpack(self.baseColor))
        end
    end

    function bar:SetCutoutAnimation(enabled)
        self.enableCutout = enabled
        if not enabled then ClearCutouts(self) end
    end

    function bar:SuppressCutout(duration)
        self.cutoutSuppressed = GetTime() + (duration or 0.1)
        -- A new target may have exactly the same health and maximum.
        if animations[self] or pulses[self] then self:SetValue(self.val, true)
        else ClearCutouts(self) end
    end

    function bar:SetTextures(fillTex, bgTex)
        self.fill:SetTexture(fillTex)
        self.bg:SetTexture(bgTex)
        self.cutoutTexture = fillTex
        -- 预读层复用血条同一张真实素材, 仅靠 vertexColor 染绿
        if self.predict then
            self.predict.predictDir=nil
            self.predict:SetTexture(fillTex)
            self.predict:SetVertexColor(self.predictColor[1], self.predictColor[2],
                self.predictColor[3], self.predictColor[4])
        end
        if self.predictCap then
            self.predictCap.predictDir=nil
            self.predictCap:SetTexture(fillTex)
            self.predictCap:SetVertexColor(self.predictColor[1], self.predictColor[2],
                self.predictColor[3], self.predictColor[4])
        end
    end

    function bar:SetFillColor(r, g, b, a)
        self.baseColor = {r, g, b, a}
        self.fill:SetVertexColor(r, g, b, a)
    end

    function bar:SetCutoutColor(r, g, b, a)
        self.cutoutColor = {r, g, b, a}
    end

    function bar:SetPulseColor(r, g, b, a)
        self.pulseColor = {r, g, b, a}
    end

    function bar:SetBgColor(r, g, b, a)
        self.bgColor = {r, g, b, a}
        self.bg:SetVertexColor(r, g, b, a)
    end

    -- ═══ 治疗预读层 ═══
    -- 右端增量式: 从当前血量末端往右画增量长度, 允许溢出满血线 predictOverheal%
    -- texture 挂在 bar 内部(而非独立 frame), 同一 frame 内 layer 顺序确定,
    -- 天然规避跨 frame 同 (strata, level) 随机互盖的问题

    function bar:EnablePrediction()
        if self.predict then return self.predict end
        local tex = self:CreateTexture(nil, 'OVERLAY')
        tex:SetTexture(self.cutoutTexture)
        tex:SetVertexColor(self.predictColor[1], self.predictColor[2],
            self.predictColor[3], self.predictColor[4])
        tex:Hide()
        self.predict = tex
        -- 圆角帽: 单独一张贴纹理最右端。血条纹理是左暗右亮的横向渐变(约 1.6 倍),
        -- 若整条预读都去取纹理尾段, 颜色会比血条末端亮一大截, 像贴上去的亮块。
        -- 所以拆两段: 中段接着血条继续采样(保住渐变), 只有右缘这一小顶取纹理最右,
        -- 把素材自带的圆角收边带过来。
        local cap = self:CreateTexture(nil, 'OVERLAY')
        cap:SetTexture(self.cutoutTexture)
        cap:SetVertexColor(self.predictColor[1], self.predictColor[2],
            self.predictColor[3], self.predictColor[4])
        cap:Hide()
        self.predictCap = cap
        return tex
    end

    function bar:SetPredictionColor(r, g, b, a)
        self.predictColor = {r, g, b, a}
        if self.predict then self.predict:SetVertexColor(r, g, b, a) end
        if self.predictCap then self.predictCap:SetVertexColor(r, g, b, a) end
    end

    function bar:SetPredictionOverheal(pct)
        self.predictOverheal = pct or 20
        if self.predict then
            self:UpdatePrediction()
            if self.absorb then self:UpdateAbsorb() end
        end
    end

    -- 圆角帽在纹理里占的宽度比例。healthDF2.tga 头尾各 2 列是 alpha 收边,
    -- 取 3 列留一点余量; 显示宽度按同比例算, 所以圆角是 1:1 过来的不会变形。
    local PREDICT_CAP = 3 / 128

    function bar:UpdatePrediction()
        local tex, cap = self.predict, self.predictCap
        if not tex then return end

        local amount = self.predictAmount or 0
        if amount <= 0 or self.max <= 0 then
            hidePrediction(tex)
            hidePrediction(cap)
            return
        end

        local W = self:GetWidth()
        local H = self:GetHeight()
        local hpPct = self.val_ / self.max
        if hpPct > 1 then hpPct = 1 elseif hpPct < 0 then hpPct = 0 end

        -- Vertical raid cells must not paint incoming healing over the next member.
        if self.fillDirection == 'BOTTOM_TO_TOP' then
            local gain=math.min(1-hpPct,amount/self.max)
            hidePrediction(cap)
            if gain<=0 then hidePrediction(tex) return end
            placePrediction(self,tex,H*hpPct,W,H*gain,1-hpPct-gain,1-hpPct)
            return
        end

        local healthWidth = W * hpPct
        local incWidth = W * (amount / self.max)

        -- 溢出封顶
        local limit = W * (1 + (self.predictOverheal or 20) / 100)
        if healthWidth + incWidth > limit then
            incWidth = limit - healthWidth
        end

        if incWidth <= 0 then
            hidePrediction(tex)
            hidePrediction(cap)
            return
        end

        local capW = W * PREDICT_CAP

        if not cap or incWidth <= capW then
            -- 太短了放不下"中段+帽子", 整段当帽子用(圆角会被压窄一点, 可接受)
            local frac = incWidth / W
            if frac > 1 then frac = 1 end
            placePrediction(self,tex,healthWidth,incWidth,H,1-frac,1)
            hidePrediction(cap)

        else
            -- 中段接着血条末端继续采样(亮度平滑接续) + 右缘一顶圆角帽。
            -- ⚠ 满血溢出时也走这里, 别再给它开"整张纹理"的特殊分支:
            -- 溢出段只有 W*overheal% 宽(默认约 26px), 把 128px 纹理整个压进去,
            -- 两端 3/128 的圆角会被压成 0.6px = 肉眼等于直角。帽子必须保持
            -- 1:1 比例(capW = W*3/128 对应采样 3/128)圆角才画得出来。
            -- 满血时 bodyU1=1 会让下面的区间反向, 由 fallback 兜住。
            local bodyW = incWidth - capW
            local bodyU1 = hpPct
            local bodyU2 = hpPct + bodyW / W
            -- 中段的采样终点必须给帽子让位, 不能自己采进纹理尾部的收边区 ——
            -- 否则中段右缘先收窄一次, 帽子再画一次圆角, 拼缝处会露出一条竖线。
            local BODY_MAX = 1 - PREDICT_CAP
            if bodyU2 > BODY_MAX then bodyU2 = BODY_MAX end
            if bodyU2 <= bodyU1 then
                -- 血量已经高到没有可用采样区间了(接近满血), 退一小段实色区顶上
                bodyU1 = BODY_MAX - 0.05
                bodyU2 = BODY_MAX
            end
            placePrediction(self,tex,healthWidth,bodyW,H,bodyU1,bodyU2)
            placePrediction(self,cap,healthWidth+bodyW,capW,H,1-PREDICT_CAP,1)
        end
    end

    -- amount 为绝对治疗量; 0/nil 表示隐藏
    -- 换目标时相同的治疗量可能对应不同的上限，护盾起点也可能随之变化。
    function bar:SetPrediction(amount)
        self.predictAmount = amount or 0
        self:UpdatePrediction()
        -- 预读变化不一定触发血量或护盾事件。
        if self.absorb then self:UpdateAbsorb() end
    end

    -- ═══ 护盾吸收层 ═══
    -- 严格复刻 retail DF 10.1 (_references/.../framexml/unitframe.lua):
    --   :283-405 计算与钳位   :437-470 段宽公式   :104-107 溢出光柱锚点
    -- 核心规则(暴雪原注释): "We don't fill outside the health bar with absorbs.
    -- Instead, an overAbsorbGlow is shown." → 护盾段被截断到剩余空槽,
    -- 满血时段宽恒为 0, 只剩右端一根光柱。
    --
    -- 与预读层同样把 texture 挂在 bar 内部: 同一 frame 内 layer 顺序确定(创建顺序),
    -- 天然规避跨 frame 同 (strata, level) 随机互盖。创建次序必须是
    --   predict → fill → stripes[] → glow
    -- 才能得到 retail 的叠放关系(glow 在 stripes 之上, 见 unitframe.xml:116-119)。

    function bar:EnableAbsorb()
        if self.absorb then return self.absorb end
        -- 幂等: 保证预读纹理先于护盾纹理创建, 护盾恒画在预读之上
        self:EnablePrediction()

        local A = {stripes = {}}

        A.fill = self:CreateTexture(nil, 'OVERLAY')
        A.fill:SetTexture(ABSORB_PATH .. 'shield-fill.blp')
        A.fill:Hide()

        -- 斜纹池一次建满。1.12 没有 SetTexture 的 wrap 参数, retail 的
        -- horizTile 平铺只能靠 N 张 tileSize 宽的贴图手工拼接。
        -- 条宽创建后不再变更(DFUI 全局无 healthBar:SetWidth), 所以池尺寸在此定死;
        -- 万一将来条被加宽, UpdateAbsorb 会把最后一张拉伸兜底(见那里的注释),
        -- 绝不会在 glow 之后新建纹理而破坏叠放次序。
        local n = math.ceil((self:GetWidth() or 0) / (self.absorbTileSize or 32)) + 2
        if n < 3 then n = 3 end
        for i = 1, n do
            local t = self:CreateTexture(nil, 'OVERLAY')
            t:SetTexture(ABSORB_PATH .. 'shield-overlay.blp')
            t:Hide()
            A.stripes[i] = t
        end

        A.glow = self:CreateTexture(nil, 'OVERLAY')
        A.glow:SetTexture(ABSORB_PATH .. 'shield-overshield.blp')
        -- retail alphaMode="ADD"。这张图无 alpha 通道, 纯黑靠 ADD 变透明,
        -- 所以绝不能用 SetVertexColor 调色/调暗(纯黑染不动, ADD 下压暗只会整体消失),
        -- 要调强度只能走 SetAlpha。
        A.glow:SetBlendMode('ADD')
        A.glow:Hide()

        self.absorb = A
        return A
    end

    function bar:HideAbsorb()
        local A = self.absorb
        if not A then return end
        A.fill:Hide()
        if A.tip then A.tip:Hide() end
        A.glow:Hide()
        for i = 1, table.getn(A.stripes) do A.stripes[i]:Hide() end
    end

    function bar:UpdateAbsorb()
        local A = self.absorb
        if not A then return end

        local amount = self.absorbAmount or 0
        if amount <= 0 or self.max <= 0 then
            self:HideAbsorb()
            return
        end
        -- 反向填充条(目标框法力条那类)几何是镜像的, 本层只服务玩家血条, 不猜
        if self.fillDirection == 'RIGHT_TO_LEFT' then
            self:HideAbsorb()
            return
        end

        local W = self:GetWidth()
        local H = self:GetHeight()

        local top = 0
        if self.cutoutTexture == HEALTH_DF then
            top, H = DFUI.HealthFillBounds(H)
        end

        -- 起点 = 血量末端(+预读段), 即 retail 的 appendTexture 链
        -- (unitframe.lua:395-404: 护盾接在治疗预读之后)
        local hpPct = self.val_ / self.max
        if hpPct > 1 then hpPct = 1 elseif hpPct < 0 then hpPct = 0 end
        local startX = W * hpPct
        if self.predict and self.predict:IsShown() then
            startX = startX + self.predict:GetWidth()
            if self.predictCap and self.predictCap:IsShown() then
                startX = startX + self.predictCap:GetWidth()
            end
        end
        -- 预读允许溢出满血线(predictOverheal), 护盾不允许
        if startX > W then startX = W end

        -- retail 钳位 (unitframe.lua:327-337)
        local want = (amount / self.max) * W
        local room = W - startX
        local over = false
        if want >= room then
            over = true
            want = room
        end
        if want < 0 then want = 0 end

        local alpha = self.absorbAlpha or 1
        local tint = self.absorbTint or {1, 1, 1}

        -- ── 护盾段主体: 整张纹理横向拉伸。这张图是竖向渐变、横向均匀,
        --    所以 TexCoord 保持默认(纵向取满), 只改宽度。
        if want > 0.5 then
            A.fill:ClearAllPoints()
            A.fill:SetPoint('TOPLEFT', self, 'TOPLEFT', startX, -top)
            A.fill:SetWidth(want)
            A.fill:SetHeight(H)
            A.fill:SetVertexColor(tint[1], tint[2], tint[3], 1)
            A.fill:SetAlpha(alpha)
            A.fill:Show()
        else
            A.fill:Hide()
        end

        -- ── 斜纹叠层: retail 是 overlay:SetTexCoord(0, barSize/32, 0, height/32) + 平铺。
        --    这里逐张 32px 拼, 末张按余量截 u。纹理本身可平铺(u=1 接 u=0 连续), 无拼缝。
        local TS = self.absorbTileSize or 32
        local vMax = H / TS
        if vMax > 1 then vMax = 1 end
        local slots = table.getn(A.stripes)
        local used = 0
        if self.absorbOverlay and want > 0.5 then
            local rest = want
            while rest > 0.5 and used < slots do
                used = used + 1
                local t = A.stripes[used]
                local w = rest
                if w > TS then w = TS end
                -- 池耗尽兜底(仅当条被加宽到超出建池时的假设): 最后一张吃掉全部余量。
                -- 这会损失该段的平铺重复, 但绝不越界、也绝不新建纹理破坏叠放次序。
                if used == slots and rest > TS then w = rest end
                t:ClearAllPoints()
                t:SetPoint('TOPLEFT', self, 'TOPLEFT', startX + (used - 1) * TS, -top)
                local u2 = w / TS
                if u2 > 1 then u2 = 1 end
                t:SetWidth(w)
                t:SetHeight(H)
                t:SetTexCoord(0, u2, 0, vMax)
                t:SetAlpha(alpha)
                t:Show()
                rest = rest - w
            end
        end
        for i = used + 1, slots do A.stripes[i]:Hide() end

        -- ── 溢出光柱: retail 锚在血条右端内缩 7px, 宽 16 (unitframe.lua:104-107)
        -- Never shade a different segment or overlap the overflow marker.
        if want>=1 and not over and DFUI.Motion then
            if not A.tip then
                A.tip=self:CreateTexture(nil,'OVERLAY')
                A.tipReady=DFUI.TrySetTexture(A.tip,DFUI.Motion.edges..'tip.tga')
                A.tip:SetPoint('RIGHT',A.fill,'RIGHT',0,0)
            end
            A.tip:SetWidth(math.min(want,H*.5))
            A.tip:SetHeight(H)
            A.tip:SetAlpha(alpha*math.min(1,want/3,(room-want)/2))
            if A.tipReady then A.tip:Show() else A.tip:Hide() end
        elseif A.tip then A.tip:Hide() end
        if over and self.absorbGlowShow ~= false then
            local off = self.absorbGlowOffset or -7
            A.glow:ClearAllPoints()
            A.glow:SetPoint('TOPLEFT', self, 'TOPRIGHT', off, -top)
            A.glow:SetHeight(H)
            A.glow:SetWidth(self.absorbGlowWidth or 16)
            A.glow:SetAlpha(alpha)
            A.glow:Show()
        else
            A.glow:Hide()
        end
    end

    -- amount 为绝对吸收量; 0/nil 表示隐藏。
    -- 与 SetPrediction 同理不做"值没变就 return"的短路: max 变了几何也要重算。
    function bar:SetAbsorb(amount)
        self.absorbAmount = amount or 0
        if self.absorb then self:UpdateAbsorb() end
    end

    -- 样式一次性设置; 传 nil 的字段保持原值
    function bar:SetAbsorbStyle(opts)
        if not opts then return end
        if opts.alpha ~= nil then self.absorbAlpha = opts.alpha end
        if opts.tint ~= nil then self.absorbTint = opts.tint end
        if opts.overlay ~= nil then self.absorbOverlay = opts.overlay and true or false end
        if opts.glow ~= nil then self.absorbGlowShow = opts.glow and true or false end
        if opts.glowWidth ~= nil then self.absorbGlowWidth = opts.glowWidth end
        if opts.glowOffset ~= nil then self.absorbGlowOffset = opts.glowOffset end
        if self.absorb then self:UpdateAbsorb() end
    end

    function bar:SetFillDirection(direction)
        self.fillDirection = direction
        if direction == 'BOTTOM_TO_TOP' then
            self.fill:ClearAllPoints()
            self.fill:SetPoint('BOTTOMLEFT', self, 'BOTTOMLEFT', 0, 0)
        elseif direction == 'RIGHT_TO_LEFT' then
            self.fill:ClearAllPoints()
            self.fill:SetPoint('TOPRIGHT', self, 'TOPRIGHT', 0, 0)
        else
            self.fill:ClearAllPoints()
            self.fill:SetPoint('TOPLEFT', self, 'TOPLEFT', 0, 0)
        end
        self:Update()
    end

    return bar
end

-- update functions
local function UpdateBarAnimations(dt)
    -- frame-rate independent lerp factor; clamp so big dt still completes in one step
    local factor = ANIMATION_RATE * dt
    if factor > 1 then factor = 1 end
    for bar in pairs(animations) do
        if bar.enableBarAnim then
            -- Interpolation can stall a few floating-point steps short of the
            -- target. Finish below one ten-millionth of the bar, including zero.
            bar.val_ = bar.val_ + (bar.val - bar.val_) * factor
            if bar.instant or math.abs(bar.val - bar.val_) <= math.max(1,bar.max) * 1e-7 then
                bar.val_ = bar.val
                animations[bar] = nil
            end
            -- update bar visual width
            bar:Update()
        else
            -- remove disabled bars
            animations[bar] = nil
        end
    end
end

-- Render at a given age so a paused preview needs no real animation timer.
function DFUI.PaintStatusBarPulse(bar, elapsed)
    local timeLeft = math.max(0, PULSE_DURATION - elapsed)
    local progress
    if timeLeft > PULSE_DURATION * (1 - PULSE_FADE_IN) then
        progress = 1 - ((timeLeft - PULSE_DURATION * (1 - PULSE_FADE_IN)) / (PULSE_DURATION * PULSE_FADE_IN))
    else
        progress = (timeLeft / (PULSE_DURATION * (1 - PULSE_FADE_IN))) ^ PULSE_CURVE
    end
    local r = bar.baseColor[1] + (bar.pulseColor[1] - bar.baseColor[1]) * progress
    local g = bar.baseColor[2] + (bar.pulseColor[2] - bar.baseColor[2]) * progress
    local b = bar.baseColor[3] + (bar.pulseColor[3] - bar.baseColor[3]) * progress
    local baseAlpha = bar.baseColor[4] or 1
    local alpha = baseAlpha + ((bar.pulseColor[4] or baseAlpha) - baseAlpha) * progress
    bar.fill:SetVertexColor(r, g, b, alpha)
end

local function UpdatePulseAnimations(now)
    for bar, endTime in pairs(pulses) do
        if bar.enablePulse then
            -- check if pulse is finished
            if now >= endTime then
                -- reset to base color
                bar.fill:SetVertexColor(bar.baseColor[1], bar.baseColor[2], bar.baseColor[3], bar.baseColor[4])
                bar:Update()
                -- remove from pulse table
                pulses[bar] = nil
            else
                bar:Update()
                DFUI.PaintStatusBarPulse(bar, PULSE_DURATION - (endTime - now))
            end
        else
            -- remove disabled pulses
            pulses[bar] = nil
        end
    end
end

local function UpdateCutoutAnimations(now)
    for cutout, data in pairs(cutouts) do
        -- check if cutout fade is complete
        if now >= data.endTime then
            -- release cutout back to pool for reuse
            ReleaseCutoutTexture(cutout)
            cutouts[cutout] = nil
        else
            -- A coarse client clock can repeat the same timestamp next frame.
            data.startTime = nil
            -- calculate fade progress
            local progress = (data.endTime - now) / data.duration
            -- Identical simultaneous hits fade together. Preserve the
            -- combined opacity of their filled area until the same deadline.
            if data.layers then progress = 1 - (1-progress)^data.layers end
            cutout:SetAlpha(CUTOUT_ALPHA * progress)
        end
    end
end

-- handler (auto-disables when idle, re-enabled by SetValue)
local animate = CreateFrame'Frame'
local lastUpdate = GetTime()
local function AnimateOnUpdate()
    local now = GetTime()
    local dt = now - lastUpdate
    lastUpdate = now
    UpdateBarAnimations(dt)
    UpdatePulseAnimations(now)
    UpdateCutoutAnimations(now)
    -- disable when all tables are empty
    if not next(animations) and not next(pulses) and not next(cutouts) then
        animate:SetScript('OnUpdate', nil)
    end
end

EnsureAnimating = function()
    if not animate:GetScript('OnUpdate') then
        -- reset clock so the first frame after idle doesn't snap with a huge dt
        lastUpdate = GetTime()
        animate:SetScript('OnUpdate', AnimateOnUpdate)
    end
end

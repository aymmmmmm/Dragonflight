DFUI:NewDefaults("Auras", {
    enabled = {true},
    -- Buff Bar (top-right player buffs) - category index 1 so it appears first
    watchBars = {false,"checkbox",nil,nil,"增益栏",17,"重要增益条","在独立增益栏按 Alt 左键选择或移除增益，最多三个。输入 /dfbuff clear 清空。"},
    watchCombat = {false,"checkbox",nil,"watchBars","增益栏",18,"仅在战斗中显示追踪条"},
    watchKeep = {false,"checkbox",nil,"watchBars","增益栏",19,"增益失效后保留空位"},
    watchNames = {""},
    buffBarMode = {"Buff Bar", "dropdown", {"Default", "Buff Bar", "Disabled"}, nil, "增益栏", 1, "玩家增益显示", "切换后需重载。", nil},
    buffBarShowBuffs = {true, "checkbox", nil, nil, "增益栏", 2, "显示增益", nil, nil},
    buffBarShowDebuffs = {true, "checkbox", nil, nil, "增益栏", 3, "显示减益", nil, nil},
    buffBarShowWeapons = {true, "checkbox", nil, nil, "增益栏", 4, "显示武器附魔", nil, nil},
    buffBarSize = {25, "slider", {16, 50, 1}, nil, "增益栏", 5, "图标大小", nil, nil},
    buffBarPerRow = {8, "slider", {4, 16, 1}, nil, "增益栏", 6, "每行图标数", nil, nil},
    buffBarSpacing = {5, "slider", {0, 20, 1}, nil, "增益栏", 7, "图标间距", nil, nil},
    buffBarFrameSpacing = {15, "slider", {0, 50, 1}, nil, "增益栏", 8, "分区间距", "增益区固定预留 16 格，从预留区底部开始计算间距。关闭「显示增益」后，减益不会上移。", nil},
    buffBarTimerInside = {false, "checkbox", nil, nil, "增益栏", 9, "计时器显示在图标内", nil, nil},
    buffBarTimerFontSize = {10, "slider", {6, 20, 1}, nil, "增益栏", 10, "计时器字号", nil, nil},
    buffBarTimerStyle = {"White + Red", "dropdown", {"Gold", "White + Red"}, nil, "增益栏", 11, "计时器颜色风格", nil, nil},
    buffBarSortOrder = {"Default", "dropdown", {"Default", "Duration ascending", "Duration descending"}, nil, "增益栏", 12, "排序方式", "按剩余时间排序。永久增益按 0 秒计算，从短到长时排在最前，从长到短时排在最后。", nil},
    buffBarShowSpiral = {true, "checkbox", nil, nil, "增益栏", 13, "显示减益旋转动画", nil, nil},
    -- 玩家（默认隐藏单位框架上的增益/减益）
    playerBuffs = {false, "checkbox", nil, nil, "玩家", 1, "显示增益", nil, nil},
    playerDebuffs = {false, "checkbox", nil, nil, "玩家", 2, "显示减益", nil, nil},
    playerShowBuffTimer = {true, "checkbox", nil, "playerBuffs", "玩家", 3, "显示增益计时器", nil, nil},
    playerShowDebuffTimer = {true, "checkbox", nil, "playerDebuffs", "玩家", 4, "显示减益计时器", nil, nil},
    playerShowSpiral = {true, "checkbox", nil, "playerShowDebuffTimer", "玩家", 5, "显示减益旋转动画", nil, nil},
    playerAuraSize = {20, "slider", {10, 30, 1}, nil, "玩家", 6, "图标大小", nil, nil},
    playerAuraSpacing = {2, "slider", {0, 6, 1}, nil, "玩家", 7, "图标间距", nil, nil},
    playerAurasPerRow = {5, "slider", {3, 8, 1}, nil, "玩家", 8, "每行图标数", nil, nil},
    playerGrowRight = {true, "checkbox", nil, nil, "玩家", 9, "图标向右增长", nil, nil},
    playerTimerFontSize = {12, "slider", {6, 20, 1}, nil, "玩家", 10, "计时器字号", nil, nil},
    playerTimerStyle = {"White + Red", "dropdown", {"Gold", "White + Red"}, nil, "玩家", 11, "计时器颜色风格", nil, nil},
    playerAuraX = {100, "slider", {-200, 200, 1}, nil, "玩家", 12, "光环X偏移", nil, nil},
    playerAuraY = {-68, "slider", {-200, 200, 1}, nil, "玩家", 13, "光环Y偏移", nil, nil},
    -- 目标
    targetBuffs = {true, "checkbox", nil, nil, "目标", 1, "显示增益", nil, nil},
    targetDebuffs = {true, "checkbox", nil, nil, "目标", 2, "显示减益", nil, nil},
    targetShowBuffTimer = {true, "checkbox", nil, "targetBuffs", "目标", 3, "显示增益计时器", "需要 SuperWoW。施放时不在附近的光环可能没有计时。", nil},
    targetShowDebuffTimer = {true, "checkbox", nil, "targetDebuffs", "目标", 4, "显示减益计时器", nil, nil},
    targetShowSpiral = {true, "checkbox", nil, "targetShowDebuffTimer", "目标", 5, "显示减益旋转动画", nil, nil},
    targetAuraSize = {20, "slider", {10, 30, 1}, nil, "目标", 6, "图标大小", nil, nil},
    targetAuraSpacing = {2, "slider", {0, 6, 1}, nil, "目标", 7, "图标间距", nil, nil},
    targetAurasPerRow = {5, "slider", {3, 8, 1}, nil, "目标", 8, "每行图标数", nil, nil},
    targetGrowRight = {false, "checkbox", nil, nil, "目标", 9, "图标向右增长", nil, nil},
    targetTimerFontSize = {12, "slider", {6, 20, 1}, nil, "目标", 10, "计时器字号", nil, nil},
    targetTimerStyle = {"White + Red", "dropdown", {"Gold", "White + Red"}, nil, "目标", 11, "计时器颜色风格", nil, nil},
    targetAuraX = {-100, "slider", {-200, 200, 1}, nil, "目标", 12, "光环X偏移", nil, nil},
    targetAuraY = {-68, "slider", {-200, 200, 1}, nil, "目标", 13, "光环Y偏移", nil, nil},
    -- 宠物
    petBuffs = {true, "checkbox", nil, nil, "宠物", 1, "显示增益", nil, nil},
    petDebuffs = {true, "checkbox", nil, nil, "宠物", 2, "显示减益", nil, nil},
    petShowBuffTimer = {true, "checkbox", nil, "petBuffs", "宠物", 3, "显示增益计时器", nil, nil},
    petShowDebuffTimer = {true, "checkbox", nil, "petDebuffs", "宠物", 4, "显示减益计时器", nil, nil},
    petShowSpiral = {true, "checkbox", nil, "petShowDebuffTimer", "宠物", 5, "显示减益旋转动画", nil, nil},
    petAuraSize = {20, "slider", {10, 30, 1}, nil, "宠物", 6, "图标大小", nil, nil},
    petAuraSpacing = {2, "slider", {0, 6, 1}, nil, "宠物", 7, "图标间距", nil, nil},
    petAurasPerRow = {5, "slider", {3, 8, 1}, nil, "宠物", 8, "每行图标数", nil, nil},
    petGrowRight = {true, "checkbox", nil, nil, "宠物", 9, "图标向右增长", nil, nil},
    petTimerFontSize = {12, "slider", {6, 20, 1}, nil, "宠物", 10, "计时器字号", nil, nil},
    petTimerStyle = {"White + Red", "dropdown", {"Gold", "White + Red"}, nil, "宠物", 11, "计时器颜色风格", nil, nil},
    petAuraX = {30, "slider", {-200, 200, 1}, nil, "宠物", 12, "光环X偏移", nil, nil},
    petAuraY = {-2, "slider", {-200, 200, 1}, nil, "宠物", 13, "光环Y偏移", nil, nil},
    -- 队伍
    partyEnhanced = {false, "checkbox", nil, nil, "队伍", 0, "增强小队光环", "关闭时使用巨龙头像布局，常驻最多 4 个减益，悬停查看增益和减益。开启后恢复常驻增益、自定义排列和数字计时。两种模式共用增益、减益显隐开关。", nil},
    partyBuffs = {true, "checkbox", nil, nil, "队伍", 1, "显示增益", "巨龙头像模式下，增益显示在鼠标悬停面板中。", nil},
    partyDebuffs = {true, "checkbox", nil, nil, "队伍", 2, "显示减益", nil, nil},
    partyShowBuffTimer = {true, "checkbox", nil, "partyBuffs", "队伍", 3, "显示增益计时器", "需要 SuperWoW。施放时不在附近的光环可能没有计时。", nil},
    partyShowDebuffTimer = {true, "checkbox", nil, "partyDebuffs", "队伍", 4, "显示减益计时器", "需要 SuperWoW。施放时不在附近的光环可能没有计时。", nil},
    partyShowSpiral = {true, "checkbox", nil, "partyShowDebuffTimer", "队伍", 5, "显示减益旋转动画", nil, nil},
    partyAuraSize = {20, "slider", {10, 30, 1}, nil, "队伍", 6, "图标大小", nil, nil},
    partyAuraSpacing = {2, "slider", {0, 6, 1}, nil, "队伍", 7, "图标间距", nil, nil},
    partyAurasPerRow = {5, "slider", {3, 8, 1}, nil, "队伍", 8, "每行图标数", nil, nil},
    partyGrowRight = {true, "checkbox", nil, nil, "队伍", 9, "图标向右增长", nil, nil},
    partyTimerFontSize = {12, "slider", {6, 20, 1}, nil, "队伍", 10, "计时器字号", nil, nil},
    partyTimerStyle = {"White + Red", "dropdown", {"Gold", "White + Red"}, nil, "队伍", 11, "计时器颜色风格", nil, nil},
    partyAuraX = {30, "slider", {-200, 200, 1}, nil, "队伍", 12, "光环X偏移", nil, nil},
    partyAuraY = {-2, "slider", {-200, 200, 1}, nil, "队伍", 13, "光环Y偏移", nil, nil},
})

-- Only root frames and event drivers need explicit cleanup. Children inherit
-- visibility from those roots. Do not publish a failed anchor to TargetCast.
local function discard(roots)
    for _,frame in ipairs(roots) do
        frame:UnregisterAllEvents()
        frame:SetScript("OnUpdate",nil)
        frame:SetScript("OnEvent",nil)
        frame:Hide()
        local name=frame:GetName()
        if name and _G[name]==frame then _G[name]=nil end
    end
end

-- Keep pure helpers out of the large initialization frame on Lua 5.0.
local function auraFields(guid)
    if not guid or type(GetUnitField)~="function" then return end
    local ok,slots=pcall(GetUnitField,guid,"aura")
    if ok and type(slots)=="table" then return slots end
end
local function validSpell(id)
    return type(id)=="number" and id>0 and id-id==0
end
-- A cast or an exact duration can arrive before its aura. Retire only the
-- record observed in the old slot. Never erase the incoming replacement.
local function retireMissing(records,old,new)
    if not records or not old then return end
    for key,entry in pairs(old) do
        if not new[key] and entry~=true then
            if records[entry.spellId]==entry then records[entry.spellId]=nil end
            if records[entry.texKey]==entry then records[entry.texKey]=nil end
        end
    end
end
-- 目标框会在点击时整体抬层。图标跟随其层级，但字号、间距和 HUD 偏移仍用 UIParent 单位。
local function syncTargetAuraScale(container)
    local scale=DFUI:UIParentToFrameScale(TargetFrame)
    if math.abs(container:GetScale()-scale)>.0001 then container:SetScale(scale) end
end

local function resetBinding(data,hide)
    for _,row in ipairs({data.buffs,data.debuffs}) do
        for i=1,16 do
            local btn=row[i]
            if btn then
                btn.timerStart,btn.timerDuration,btn._lastTimerText,btn.timerSpell=nil,nil,nil,nil
                btn.dfTimedEnd=nil
                if DFUI.Motion then DFUI.Motion.stop(btn,"expiry") end
                if btn.timer then btn.timer:Hide() end
                if btn.cooldown then btn.cooldown:Hide() end
                if hide then btn:Hide() end
            end
        end
    end
end

-- UnitIsUnit has already verified the alias. Only a matching, nonempty
-- GUID guarantees both tokens share the snapshot just updated by libdebuff.
local function syncAlias(lib,unit,source)
    local guid=DFUI_Libs.libunitscan:Guid(unit)
    if guid and guid~="" then
        local other=DFUI_Libs.libunitscan:Guid(source)
        if guid==other then return guid,true end
    end
    lib:Snapshot(unit,guid,true)
    return guid
end

-- Consume the independent bar's live slots, including the collapsed long buffs.
-- No second tooltip scan or event driver. Each entry is a name in the current profile.
local function makeWatch()
    local watch={entries={},byName={},boxes={}}
    function watch:Read(db)
        local names=type(db.watchNames)=="string" and db.watchNames or ""
        if self.names==names then return end
        self.names,self.entries,self.byName=names,{},{}
        for name in string.gfind(names,"[^|]+") do
            if not self.byName[name] and string.len(name)<=128 and not string.find(name,"[%c]") then
                local item={name=name}
                self.byName[name]=item
                table.insert(self.entries,item)
                if table.getn(self.entries)==3 then break end
            end
        end
    end
    function watch:Choose(name)
        local db=DFUI.tempDB.Auras
        if not db.watchBars or not db.buffBarShowBuffs or db.buffBarMode~="Buff Bar" then return end
        self:Read(db)
        local names={}
        if name then
            if name=="" or string.len(name)>128 or string.find(name,"[|%c]") then return end
            for _,entry in ipairs(self.entries) do
                if entry.name~=name then table.insert(names,entry.name) end
            end
            if not self.byName[name] then
                if table.getn(names)>=3 then
                    DEFAULT_CHAT_FRAME:AddMessage(DFUI.L("最多追踪三个增益，请先移除一个。")) return
                end
                table.insert(names,name)
            end
        end
        DFUI:SetTempDB("Auras","watchNames",table.concat(names,"|"))
        self:Read(db)
        DEFAULT_CHAT_FRAME:AddMessage(DFUI.L("重要增益条").."  "..(names[1] and table.concat(names," / ") or "—"))
    end
    function watch:Create()
        local f=CreateFrame("Frame","DFUIWatchBars",UIParent)
        f:Hide() f:SetFrameStrata("LOW") f:EnableMouse(false)
        f:SetWidth(176) f:SetHeight(72)
        f:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-252,-206)
        self.frame=f
        f.rows={}
        for i=1,3 do
            local r=CreateFrame("Frame",nil,f)
            r:EnableMouse(false) r:SetWidth(176) r:SetHeight(22)
            r:SetPoint("TOPLEFT",f,"TOPLEFT",0,-25*(i-1))
            local bg=r:CreateTexture(nil,"BACKGROUND")
            bg:SetAllPoints(r) bg:SetTexture(.035,.055,.085,.94)
            r.icon=r:CreateTexture(nil,"ARTWORK")
            r.icon:SetWidth(20) r.icon:SetHeight(20)
            r.icon:SetPoint("LEFT",r,"LEFT",1,0)
            r.icon:SetTexCoord(.08,.92,.08,.92)
            r.fill=r:CreateTexture(nil,"BORDER")
            r.fill:SetHeight(18) r.fill:SetPoint("LEFT",r,"LEFT",23,0)
            r.fill:SetTexture(DFUI:GetInfoOrCons("tex").."panels\\df\\professions\\rankbar_fill_blue.tga")
            r.title=DFUI.Typography.Apply(r:CreateFontString(nil,"OVERLAY"),"barValue")
            r.title:SetJustifyH("LEFT") r.title:SetPoint("LEFT",r,"LEFT",28,0)
            r.time=DFUI.Typography.Apply(r:CreateFontString(nil,"OVERLAY"),"barValue")
            r.time:SetPoint("RIGHT",r,"RIGHT",-5,0)
            f.rows[i]=r
        end
    end
    function watch:Position()
        local f=self.frame
        if DFUI.activeScripts.FrameControlScript then return end
        local saved=DFUI_FRAMEPOS and DFUI_FRAMEPOS.DFUIWatchBars
        if saved and DFUI.tempDB.Frames and DFUI.tempDB.Frames.enabled and DFUI:ApplyFramePos(f,saved) then
            f:Show() return
        end
        local boxes=self.boxes
        DFUI.HUDReservations(boxes,false,true)
        local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
        local scale=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
        local w,h=f:GetWidth()*scale,f:GetHeight()*scale
        local l,b,r=DFUI.HUDBounds(DFUI_BuffBar_Buffs)
        if not l then f:Hide() return end
        for _,x in ipairs({r-w,l-w-12,sw-w-14}) do
            for offset=0,6 do
                local y=b-h-12-offset*26
                if y>=sh*.51 and DFUI.HUDFree(boxes,x,y,w,h,sw,sh,7) then
                    f:ClearAllPoints()
                    f:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x/scale,y/scale)
                    f:Show() return
                end
            end
        end
        f:Hide()
    end
    function watch:Paint(r,item)
        local aura=item.aura
        local name=item.name
        local text="—"
        if aura then
            local seconds=aura.timeLeft
            if not item.expires or aura.expires>item.expires+1 then
                item.duration=math.max(seconds,self.duration(name) or 0)
            end
            item.expires,item.icon=aura.expires,aura.texture
            -- Visible buttons already read stacks in this pass. A collapsed
            -- buff can still be tracked, so sample it here if needed.
            local count=aura.applications or GetPlayerBuffApplications(aura.index) or 0
            if count>1 then name=name.." ×"..count end
            text=seconds>=60 and string.format("%d:%02d",math.floor(seconds/60),math.mod(math.floor(seconds),60))
                or string.format("%.1f",math.max(.1,seconds))
            r.fill:SetWidth(math.max(1,152*math.min(1,seconds/item.duration)))
            if not r.fill:IsShown() then r.fill:Show() end
        else
            item.expires=nil
            if r.fill:IsShown() then r.fill:Hide() end
        end
        local icon=item.icon or "Interface\\Icons\\INV_Misc_QuestionMark"
        if r.lastIcon~=icon then r.icon:SetTexture(icon) r.lastIcon=icon end
        local alpha=aura and 1 or .6
        if r.lastAlpha~=alpha then r:SetAlpha(alpha) r.lastAlpha=alpha end
        local font,size,flags=r.time:GetFont()
        if text~=r.lastTime or font~=r.timeFont or size~=r.timeSize or flags~=r.timeFlags then
            r.time:SetText(text)
            r.lastTime,r.timeFont,r.timeSize,r.timeFlags=text,font,size,flags
            r.titleWidth=math.max(1,137-DFUI.MeasureWidth(text,r.time))
        end
        font,size,flags=r.title:GetFont()
        if name~=r.lastName or r.titleWidth~=r.lastWidth or font~=r.nameFont or size~=r.nameSize or flags~=r.nameFlags then
            if r.lastWidth~=r.titleWidth then r.title:SetWidth(r.titleWidth) end
            r.title:SetText(DFUI.TruncateToWidth(name,r.titleWidth-1,r.title))
            r.lastName,r.lastWidth=name,r.titleWidth
            r.nameFont,r.nameSize,r.nameFlags=font,size,flags
        end
        if not r:IsShown() then r:Show() end
    end
    function watch:Update(frame)
        local db=DFUI.tempDB.Auras
        if not db.watchBars or not db.buffBarShowBuffs or db.buffBarMode~="Buff Bar"
            or (db.watchCombat and not UnitAffectingCombat("player")) then
            if self.frame then self.frame:Hide() end
            self.nextCheck=nil
            return
        end
        self:Read(db)
        if not self.entries[1] then
            if self.frame then self.frame:Hide() end
            self.nextCheck=nil
            return
        end
        if not self.frame then self:Create() end
        for _,item in ipairs(self.entries) do item.aura=nil end
        for slot=0,frame.liveCount-1 do
            local a=frame.cache[slot]
            local item=self.byName[a.name]
            if item and a.timeLeft>0 and (not item.aura or a.timeLeft<item.aura.timeLeft) then item.aura=a end
        end
        local n=0
        for _,item in ipairs(self.entries) do
            if item.aura or db.watchKeep then
                n=n+1
                self:Paint(self.frame.rows[n],item)
            else item.expires=nil end
        end
        for i=n+1,3 do
            local row=self.frame.rows[i]
            if row:IsShown() then row:Hide() end
        end
        if n==0 then self.frame:Hide() self.nextCheck=nil return end
        if n~=self.count or not self.nextCheck or GetTime()>=self.nextCheck then
            self.count,self.nextCheck=n,GetTime()+.25
            self.frame:SetHeight(25*n-3)
            self:Position()
        end
    end
    return watch
end

local function buildAuras(roots)
    local function createRoot(name,parent)
        local f=CreateFrame("Frame",name,parent)
        if roots then table.insert(roots,f) end
        return f
    end

    local DEBUFF_COLORS = {
        none    = {0.8, 0.0, 0.0},
        Magic   = {0.2, 0.6, 1.0},
        Disease = {0.6, 0.4, 0.0},
        Poison  = {0.0, 0.6, 0.0},
        Curse   = {0.6, 0.0, 1.0},
    }

    -- Only the six layout fields per unit have an edit-mode override.
    -- Live aura events continue to resolve their own units, icons and timers.
    local draft
    local function layout(key)
        if draft and draft[key]~=nil then return draft[key] end
        return DFUI:GetTempDB("Auras",key)
    end

    -- Per-unit appearance getters
    local function GetAuraSize(prefix)
        return layout(prefix .. "AuraSize") or 20
    end
    local function GetAuraSpacing(prefix)
        return layout(prefix .. "AuraSpacing") or 2
    end
    local function GetAurasPerRow(prefix)
        return layout(prefix .. "AurasPerRow") or 5
    end

    -- reference to libdebuff (loaded via libs/libdebuff.lua)
    local libdebuff = DFUI_Libs and DFUI_Libs.libdebuff

    -------------------------------------------------------------------
    -- Buff duration tracking (SuperWoW + Nampower)
    -------------------------------------------------------------------

    -- Duration tracking: [targetGuid] = { [spellId] = { start, duration } }
    local auraDurations = {}

    -- Max duration cache: [normalizedTexture] = maxSeenTimeLeft (pfUI-style)
    -- Naturally converges to total buff duration over time
    local maxdurations = {}

    -- Learned durations from Nampower AURA_CAST events: [spellName] = durationSec
    local learnedDurations = {}

    -- Normalize texture path for reliable comparison
    -- Strips "Interface\Icons\" prefix and lowercases
    local function NormalizeTexture(tex)
        if not tex then return nil end
        tex = string.lower(tex)
        tex = string.gsub(tex, "^interface[/\\]+icons[/\\]+", "")
        return tex
    end

    -- Spell icon cache
    local iconCache = {}
    local function CachedGetSpellIcon(spellId)
        if not validSpell(spellId) then return nil end
        if iconCache[spellId] then return iconCache[spellId] end
        if type(GetSpellRecField)=="function" and type(GetSpellIconTexture)=="function" then
            local ok,iconId = pcall(GetSpellRecField,spellId,"spellIconID")
            if ok and validSpell(iconId) then
                local found,tex = pcall(GetSpellIconTexture,iconId)
                if found and type(tex)=="string" and tex~="" then
                    if not string.find(tex, "\\") then
                        tex = "Interface\\Icons\\" .. tex
                    end
                    iconCache[spellId] = tex
                    return tex
                end
            end
        end
        return nil
    end

    -- Spell name cache
    local nameCache = {}
    local function CachedGetSpellName(spellId)
        if not validSpell(spellId) then return nil end
        if nameCache[spellId] then return nameCache[spellId] end
        local name = DFUI_Libs.libcast.SpellInfo(spellId)
        if name then nameCache[spellId] = name end
        return name
    end

    -- Common buff durations (libdebuff only covers debuffs)
    local buffDurations = {
        -- ═══════════════════════════════════════
        -- Priest
        -- ═══════════════════════════════════════
        ["Power Word: Fortitude"] = 1800,
        ["Prayer of Fortitude"] = 3600,
        ["Power Word: Shield"] = 30,
        ["Divine Spirit"] = 1800,
        ["Prayer of Spirit"] = 3600,
        ["Shadow Protection"] = 600,
        ["Prayer of Shadow Protection"] = 1200,
        ["Inner Fire"] = 600,
        ["Renew"] = 15,
        ["Fear Ward"] = 600,
        ["Inspiration"] = 15,
        ["Lightwell Renew"] = 6,
        ["Abolish Disease"] = 20,
        ["Elune's Grace"] = 15,
        -- ═══════════════════════════════════════
        -- Druid
        -- ═══════════════════════════════════════
        ["Mark of the Wild"] = 1800,
        ["Gift of the Wild"] = 3600,
        ["Thorns"] = 600,
        ["Rejuvenation"] = 12,
        ["Regrowth"] = 21,
        ["Innervate"] = 20,
        ["Barkskin"] = 15,
        ["Abolish Poison"] = 8,
        ["Frenzied Regeneration"] = 10,
        -- ═══════════════════════════════════════
        -- Mage
        -- ═══════════════════════════════════════
        ["Arcane Intellect"] = 1800,
        ["Arcane Brilliance"] = 3600,
        ["Ice Armor"] = 1800,
        ["Frost Armor"] = 1800,
        ["Mage Armor"] = 1800,
        ["Ice Barrier"] = 60,
        ["Dampen Magic"] = 600,
        ["Amplify Magic"] = 600,
        ["Arcane Power"] = 15,
        ["Combustion"] = 0,
        ["Fire Ward"] = 30,
        ["Frost Ward"] = 30,
        ["Mana Shield"] = 60,
        ["Evocation"] = 8,
        -- ═══════════════════════════════════════
        -- Paladin
        -- ═══════════════════════════════════════
        -- Turtle：单体祝福 10 分钟（vanilla 为 5 分钟）
        ["Blessing of Might"] = 600,
        ["Blessing of Wisdom"] = 600,
        ["Blessing of Kings"] = 600,
        ["Blessing of Salvation"] = 600,
        ["Blessing of Light"] = 600,
        ["Blessing of Sanctuary"] = 600,
        ["Blessing of Protection"] = 10,
        ["Blessing of Freedom"] = 16,
        ["Blessing of Sacrifice"] = 30,
        ["Greater Blessing of Might"] = 900,
        ["Greater Blessing of Wisdom"] = 900,
        ["Greater Blessing of Kings"] = 900,
        ["Greater Blessing of Salvation"] = 900,
        ["Greater Blessing of Light"] = 900,
        ["Greater Blessing of Sanctuary"] = 900,
        ["Divine Shield"] = 12,
        ["Divine Protection"] = 8,
        ["Holy Shield"] = 10,
        ["Avenging Wrath"] = 20,
        ["Devotion Aura"] = 0,
        ["Retribution Aura"] = 0,
        ["Concentration Aura"] = 0,
        ["Sanctity Aura"] = 0,
        -- ═══════════════════════════════════════
        -- Warlock
        -- ═══════════════════════════════════════
        ["Demon Armor"] = 1800,
        ["Demon Skin"] = 1800,
        ["Unending Breath"] = 600,
        ["Shadow Ward"] = 30,
        ["Sacrifice"] = 30,
        ["Fel Domination"] = 15,
        ["Soulstone Resurrection"] = 1800,
        ["Soul Link"] = 0,
        ["Life Tap"] = 0,
        -- ═══════════════════════════════════════
        -- Warrior
        -- ═══════════════════════════════════════
        ["Battle Shout"] = 120,
        ["Shield Wall"] = 10,
        ["Last Stand"] = 20,
        ["Berserker Rage"] = 10,
        ["Recklessness"] = 15,
        ["Retaliation"] = 15,
        ["Bloodrage"] = 10,
        ["Death Wish"] = 30,
        ["Enrage"] = 12,
        ["Shield Block"] = 5,
        ["Bloodthirst"] = 8,
        -- ═══════════════════════════════════════
        -- Hunter
        -- ═══════════════════════════════════════
        ["Rapid Fire"] = 15,
        ["Bestial Wrath"] = 18,
        ["Mend Pet"] = 15,
        ["Quick Shots"] = 12,
        ["Trueshot Aura"] = 0,
        ["Aspect of the Hawk"] = 0,
        ["Aspect of the Monkey"] = 0,
        ["Aspect of the Cheetah"] = 0,
        ["Aspect of the Pack"] = 0,
        ["Aspect of the Wild"] = 0,
        ["Spirit Bond"] = 0,
        ["Deterrence"] = 10,
        -- ═══════════════════════════════════════
        -- Rogue
        -- ═══════════════════════════════════════
        ["Evasion"] = 15,
        ["Sprint"] = 15,
        ["Blade Flurry"] = 15,
        ["Adrenaline Rush"] = 15,
        ["Vanish"] = 10,
        ["Slice and Dice"] = 21,
        -- ═══════════════════════════════════════
        -- Shaman
        -- ═══════════════════════════════════════
        ["Lightning Shield"] = 600,
        ["Water Shield"] = 600,
        ["Windfury Totem"] = 0,
        ["Strength of Earth Totem"] = 0,
        ["Grace of Air Totem"] = 0,
        ["Mana Spring Totem"] = 0,
        ["Mana Tide Totem"] = 12,
        ["Nature's Swiftness"] = 0,
        -- ═══════════════════════════════════════
        -- Consumables / Elixirs
        -- ═══════════════════════════════════════
        ["Flask of the Titans"] = 7200,
        ["Flask of Supreme Power"] = 7200,
        ["Flask of Distilled Wisdom"] = 7200,
        ["Flask of Chromatic Resistance"] = 7200,
        ["Greater Arcane Elixir"] = 3600,
        ["Elixir of the Mongoose"] = 3600,
        ["Elixir of Greater Firepower"] = 3600,
        ["Elixir of Brute Force"] = 3600,
        ["Elixir of the Giants"] = 3600,
        ["Elixir of Frost Power"] = 3600,
        ["Elixir of Shadow Power"] = 3600,
        ["Elixir of Greater Agility"] = 3600,
        ["Elixir of the Sages"] = 3600,
        ["Elixir of Greater Intellect"] = 3600,
        ["Elixir of Superior Defense"] = 3600,
        ["Elixir of Fortitude"] = 3600,
        ["Winterfall Firewater"] = 1200,
        ["Juju Power"] = 1800,
        ["Juju Might"] = 600,
        ["Juju Flurry"] = 20,
        ["R.O.I.D.S."] = 3600,
        ["Ground Scorpok Assay"] = 3600,
        ["Lung Juice Cocktail"] = 3600,
        ["Cerebral Cortex Compound"] = 3600,
        ["Gizzard Gum"] = 3600,
        ["Blessed Sunfruit"] = 3600,
        ["Blessed Sunfruit Juice"] = 3600,
        ["Dirge's Kickin' Chimaerok Chops"] = 3600,
        ["Runn Tum Tuber Surprise"] = 600,
        ["Mana Regeneration"] = 1800,
        ["Well Fed"] = 900,
        ["Food"] = 900,
        ["Drink"] = 900,
        -- ═══════════════════════════════════════
        -- World Buffs
        -- ═══════════════════════════════════════
        ["Spirit of Zanza"] = 7200,
        ["Rallying Cry of the Dragonslayer"] = 7200,
        ["Songflower Serenade"] = 3600,
        ["Fengus' Ferocity"] = 7200,
        ["Mol'dar's Moxie"] = 7200,
        ["Slip'kik's Savvy"] = 7200,
        ["Warchief's Blessing"] = 3600,
        ["Sayge's Dark Fortune of Damage"] = 7200,
        ["Sayge's Dark Fortune of Intelligence"] = 7200,
        ["Sayge's Dark Fortune of Spirit"] = 7200,
        ["Sayge's Dark Fortune of Stamina"] = 7200,
        ["Sayge's Dark Fortune of Strength"] = 7200,
        ["Sayge's Dark Fortune of Agility"] = 7200,
        ["Sayge's Dark Fortune of Armor"] = 7200,
        ["Sayge's Dark Fortune of Resistance"] = 7200,
    }

    -- 中文客户端：添加中文 buff 名称及持续时间（来源：Babble-Spell-2.2 + ShaguPlates locales_zhCN）
    if GetLocale() == "zhCN" then
        -- ═══ 永久光环（duration = 0）═══
        -- 圣骑士
        buffDurations["虔诚光环"] = 0
        buffDurations["惩罚光环"] = 0
        buffDurations["专注光环"] = 0
        buffDurations["圣洁光环"] = 0
        -- 术士
        buffDurations["灵魂联结"] = 0       -- Soul Link / Spirit Bond
        buffDurations["生命分流"] = 0
        -- 猎人
        buffDurations["强击光环"] = 0
        buffDurations["雄鹰守护"] = 0
        buffDurations["灵猴守护"] = 0
        buffDurations["猎豹守护"] = 0
        buffDurations["豹群守护"] = 0
        buffDurations["野性守护"] = 0
        -- 萨满
        buffDurations["风怒图腾"] = 0
        buffDurations["大地之力图腾"] = 0
        buffDurations["风之优雅图腾"] = 0
        buffDurations["法力之泉图腾"] = 0
        buffDurations["自然迅捷"] = 0
        -- 法师
        buffDurations["燃烧"] = 0
        -- ═══ 有持续时间的 buff ═══
        -- 牧师
        buffDurations["真言术：韧"] = 1800
        buffDurations["坚韧祷言"] = 3600
        buffDurations["真言术：盾"] = 30
        buffDurations["神圣之灵"] = 1800
        buffDurations["精神祷言"] = 3600
        buffDurations["防护暗影"] = 600
        buffDurations["暗影防护祷言"] = 1200
        buffDurations["心灵之火"] = 600
        buffDurations["恢复"] = 15
        buffDurations["防护恐惧结界"] = 600
        buffDurations["灵感"] = 15
        buffDurations["驱除疾病"] = 20
        buffDurations["艾露恩的赐福"] = 15
        -- 德鲁伊
        buffDurations["野性印记"] = 1800
        buffDurations["野性赐福"] = 3600
        buffDurations["荆棘"] = 600
        buffDurations["回春术"] = 12
        buffDurations["愈合"] = 21
        buffDurations["激活"] = 20
        buffDurations["树皮术"] = 15
        buffDurations["驱毒术"] = 8
        buffDurations["狂暴回复"] = 10
        -- 法师
        buffDurations["奥术智慧"] = 1800
        buffDurations["奥术光辉"] = 3600
        buffDurations["冰甲术"] = 1800
        buffDurations["霜甲术"] = 1800
        buffDurations["魔甲术"] = 1800
        buffDurations["寒冰护体"] = 60
        buffDurations["魔法抑制"] = 600
        buffDurations["魔法增效"] = 600
        buffDurations["奥术强化"] = 15
        buffDurations["防护火焰结界"] = 30
        buffDurations["防护冰霜结界"] = 30
        buffDurations["法力护盾"] = 60
        buffDurations["唤醒"] = 8
        -- 圣骑士
        -- Turtle：单体祝福 10 分钟（vanilla 为 5 分钟）
        buffDurations["力量祝福"] = 600
        buffDurations["智慧祝福"] = 600
        buffDurations["王者祝福"] = 600
        buffDurations["拯救祝福"] = 600
        buffDurations["光明祝福"] = 600
        buffDurations["庇护祝福"] = 600
        buffDurations["保护祝福"] = 10
        buffDurations["自由祝福"] = 16
        buffDurations["牺牲祝福"] = 30
        buffDurations["强效力量祝福"] = 900
        buffDurations["强效智慧祝福"] = 900
        buffDurations["强效王者祝福"] = 900
        buffDurations["强效拯救祝福"] = 900
        buffDurations["强效光明祝福"] = 900
        buffDurations["强效庇护祝福"] = 900
        buffDurations["圣盾术"] = 12
        buffDurations["圣佑术"] = 8
        buffDurations["神圣之盾"] = 10
        buffDurations["复仇之怒"] = 20
        -- 术士
        buffDurations["恶魔护甲"] = 1800
        buffDurations["恶魔皮肤"] = 1800
        buffDurations["魔息术"] = 600
        buffDurations["防护暗影结界"] = 30
        buffDurations["牺牲"] = 30
        buffDurations["恶魔支配"] = 15
        buffDurations["灵魂石复活"] = 1800
        -- 战士
        buffDurations["战斗怒吼"] = 120
        buffDurations["盾墙"] = 10
        buffDurations["破釜沉舟"] = 20
        buffDurations["狂暴之怒"] = 10
        buffDurations["鲁莽"] = 15
        buffDurations["反击风暴"] = 15
        buffDurations["血性狂暴"] = 10
        buffDurations["死亡之愿"] = 30
        buffDurations["激怒"] = 12
        buffDurations["盾牌格挡"] = 5
        buffDurations["嗜血"] = 8
        -- 猎人
        buffDurations["急速射击"] = 15
        buffDurations["狂野怒火"] = 18
        buffDurations["治疗宠物"] = 15
        buffDurations["快速射击"] = 12
        buffDurations["威慑"] = 10
        -- 盗贼
        buffDurations["闪避"] = 15
        buffDurations["疾跑"] = 15
        buffDurations["剑刃乱舞"] = 15
        buffDurations["冲动"] = 15
        buffDurations["消失"] = 10
        buffDurations["切割"] = 21
        -- 萨满
        buffDurations["闪电之盾"] = 600
        buffDurations["水盾"] = 600
        buffDurations["法力之潮图腾"] = 12
    end

    -- Threshold: any timeleft >= 24h is treated as a permanent aura (no timer)
    local PERMANENT_THRESHOLD = 86400

    -- Find the GetPlayerBuff index that matches a given texture from UnitBuff
    -- UnitBuff and GetPlayerBuff may NOT enumerate in the same order on Turtle WoW
    local function FindPlayerBuffIndex(texture, filter)
        if not texture then return nil end
        for idx = 0, 31 do
            local bIdx = GetPlayerBuff(idx, filter)
            if bIdx < 0 then return nil end
            if GetPlayerBuffTexture(bIdx) == texture then
                return bIdx
            end
        end
        return nil
    end

    -- Check if a player buff index corresponds to a permanent aura (buffDurations == 0)
    local function IsPermanentPlayerBuff(buffIndex)
        local scanner = DFUI_Libs and DFUI_Libs.libtipscan and DFUI_Libs.libtipscan:GetScanner("aura_timer")
        if scanner then
            scanner:SetPlayerBuff(buffIndex)
            local name = scanner:GetLine(1)
            if name and buffDurations[name] ~= nil and buffDurations[name] == 0 then
                return true, name
            end
            return false, name
        end
        return false
    end

    -- Look up duration by spell name (debuff table first, then buff table)
    local function LookupDuration(name,rank)
        if not name then return nil end
        -- 永久/光环类法术（buffDurations 明确标记为 0）：绝不显示计时器
        if buffDurations[name] ~= nil and buffDurations[name] == 0 then
            return nil
        end
        -- 优先使用 Nampower 学习到的精确持续时间
        if learnedDurations[name] and learnedDurations[name] > 0 then
            return learnedDurations[name]
        end
        if libdebuff then
            local dur = libdebuff:GetDuration(name, rank)
            if dur and dur > 0 then return dur end
        end
        local dur = buffDurations[name]
        if dur and dur > 0 then return dur end
        return nil
    end

    -- 过期记录要到 60 秒一次的清理才删除，判断时不能只看是否存在
    local function HasActiveDuration(guid, key)
        local data = auraDurations[guid] and auraDurations[guid][key]
        return data and data.start + data.duration > GetTime()
    end

    -- Record a duration for a spell on a target
    local function TrackDuration(targetGuid, spellId, durationSec, ownName, exact)
        if not targetGuid or not spellId or not durationSec or durationSec <= 0 then return end
        if not auraDurations[targetGuid] then auraDurations[targetGuid] = {} end
        local data = {
            start = GetTime(),
            duration = durationSec, exact = exact,
            effect = ownName or CachedGetSpellName(spellId),
        }
        local spells = auraDurations[targetGuid]
        -- Also store by normalized texture as fallback key (in case BuildTexToSpellMap fails)
        local tex = CachedGetSpellIcon(spellId)
        local texKey = tex and "tex:" .. NormalizeTexture(tex)
        data.spellId,data.texKey=spellId,texKey
        if ownName then
            local entry = libdebuff:CastUndo(targetGuid, ownName, data.start)
            if not entry.aura or entry.aura.data ~= spells[spellId] then
                entry.aura = { spellId = spellId, texKey = texKey,
                    old = spells[spellId], oldTex = texKey and spells[texKey] }
            end
            entry.aura.data = data
        end
        spells[spellId] = data
        if texKey then spells[texKey] = data end
    end

    -- Get tracked duration for a spell
    local function GetTrackedDuration(guid, spellId, effect)
        if not guid or not spellId then return nil, nil end
        if auraDurations[guid] and auraDurations[guid][spellId] then
            local data = auraDurations[guid][spellId]
            if effect and data.effect and effect~=data.effect then return nil,nil end
            local remaining = (data.start + data.duration) - GetTime()
            if remaining > 0 then
                return data.duration, remaining, data.exact
            else
                auraDurations[guid][spellId] = nil
            end
        end
        return nil, nil
    end

    -- Build texture->spellId map from GetUnitField for a unit's auras
    local function BuildTexToSpellMap(guid, auras)
        local map, complete = {}, true
        auras = auras or auraFields(guid)
        if not auras then return map end
        for slot = 1, 48 do
            local spellId = auras[slot]
            if validSpell(spellId) then
                local tex = CachedGetSpellIcon(spellId)
                if tex then
                    local key=NormalizeTexture(tex)
                    map[key]=map[key]==nil and spellId or false
                else
                    complete=false
                end
            end
        end
        return map, complete
    end

    -- A sample belongs to one synchronous target refresh. Check the live
    -- binding on each row, and retry unavailable fields/icons on the next row.
    local targetRevision=0
    local function timerMap(unit, showTimer, sample)
        if not showTimer then return end
        local guid=DFUI_Libs.libunitscan:Guid(unit)
        if not guid then return end
        if sample and sample.revision~=targetRevision then return end
        if not sample or sample.guid~=guid then return guid, BuildTexToSpellMap(guid) end
        if sample.map then return guid, sample.map end
        local map,complete=BuildTexToSpellMap(guid,sample.fields)
        if complete then sample.map=map else sample.fields=nil end
        return guid,map
    end

    local FormatTime = DFUI.Typography.AuraTime

    -- Get timer style setting for a given prefix (player/target/pet/party)
    local function GetTimerStyle(prefix)
        return layout(prefix .. "TimerStyle") or "White + Red"
    end

    local function GetTimerFontSize(prefix)
        return layout(prefix .. "TimerFontSize") or 8
    end

    local function ApplyTimerColor(label,style,left)
        local level=0
        if style~="Gold" and left and left>0 then
            level=left<=3 and 3 or left<=5 and 2 or left<=10 and 1 or 0
        end
        if label.dfTimerStyle==style and label.dfWarningLevel==level then return end
        label.dfTimerStyle,label.dfWarningLevel=style,level
        if level==3 then label:SetTextColor(1,.24,.18)
        elseif level==2 then label:SetTextColor(1,.55,.12)
        elseif level==1 then label:SetTextColor(1,.89,.25)
        else DFUI.Typography.AuraColor(label,style) end
    end

    -------------------------------------------------------------------
    -- Event tracking for buff/debuff durations (UNIT_CASTEVENT + Nampower)
    -------------------------------------------------------------------

    -- 自学习：玩家给自己施放 buff 后，用 GetPlayerBuffTimeLeft 读取真实总时长
    -- （Turtle 改动过持续时间的法术，静态表不可靠；Nampower 未安装无精确事件）
    -- 2 秒窗口内取最大 timeleft 再提交：重施刷新时客户端 timeleft 可能滞后一拍
    -- 仍是旧值，首观测即学会把半程值当总时长覆盖正确静态表
    local pendingLearn = nil

    local function ProcessPendingLearn()
        local pl = pendingLearn
        if not pl then return end
        local now = GetTime()
        if pl.nextTry and now < pl.nextTry and now <= pl.deadline then return end
        pl.nextTry = now + 0.1

        local name = pl.name
        -- 永久/光环类法术不学习
        if buffDurations[name] ~= nil and buffDurations[name] == 0 then
            pendingLearn = nil
            return
        end

        if now <= pl.deadline then
            -- 采样阶段：定位玩家身上对应 buff，记录窗口内最大 timeleft
            local bIdx = nil
            local tex = CachedGetSpellIcon(pl.spellId)
            if tex then
                bIdx = FindPlayerBuffIndex(tex, "HELPFUL")
            end
            local scanner = DFUI_Libs and DFUI_Libs.libtipscan and DFUI_Libs.libtipscan:GetScanner("aura_learn")
            if scanner then
                -- 名字校验防同图标误配，失败退化为按名字全扫
                if bIdx and bIdx >= 0 then
                    scanner:SetPlayerBuff(bIdx)
                    if scanner:GetLine(1) ~= name then bIdx = nil end
                end
                if not bIdx then
                    for idx = 0, 31 do
                        local b = GetPlayerBuff(idx, "HELPFUL")
                        if b < 0 then break end
                        scanner:SetPlayerBuff(b)
                        if scanner:GetLine(1) == name then
                            bIdx = b
                            break
                        end
                    end
                end
            end
            if bIdx and bIdx >= 0 then
                local tl = GetPlayerBuffTimeLeft(bIdx)
                if tl and tl > 0 and tl < PERMANENT_THRESHOLD then
                    if not pl.best or tl > pl.best then pl.best = tl end
                end
            end
            return
        end

        -- 窗口结束：提交学习值（长 buff 上取整 5s，短 buff 上取整 1s 保住
        -- 愈合 21s/回春 12s 这类非 5 倍数时长），只增不减收敛
        if pl.best and pl.best > 1 then
            local learned
            if pl.best >= 60 then
                learned = math.ceil(pl.best / 5) * 5
            else
                learned = math.ceil(pl.best - 0.01)
            end
            if not learnedDurations[name] or learnedDurations[name] < learned then
                learnedDurations[name] = learned
            end
        end
        pendingLearn = nil
    end

    local leavingWorld
    local castTracker = createRoot()
    local function onCast(casterGuid,targetGuid,eventType,spellId)
        if leavingWorld then return end
        -- 自施 buff：排队真值学习（空 targetGuid 视为自身目标）
        if eventType == "CAST" and spellId and casterGuid then
            local pg = DFUI_Libs.libunitscan:Guid("player")
            if pg and casterGuid == pg and (not targetGuid or targetGuid == "" or targetGuid == pg) then
                local lname = CachedGetSpellName(spellId)
                if lname then
                    pendingLearn = { spellId = spellId, name = lname, deadline = GetTime() + 2.0 }
                end
            end
        end

        if eventType == "CAST" and targetGuid and targetGuid ~= "" and spellId then
            local name = CachedGetSpellName(spellId)
            local rank
            if (name=="Moonfire" or name=="月火术") and DFUI.Tweaks:Turtle() then
                local _,r=DFUI_Libs.libcast.SpellInfo(spellId)
                rank=r
            end
            local dur = LookupDuration(name,rank)
            if dur then
                local pg = DFUI_Libs.libunitscan:Guid("player")
                TrackDuration(targetGuid, spellId, dur, pg and casterGuid == pg and name)
            end
        end
    end

    -- Feed exact Nampower durations into both consumers from one registration.
    local function trackExact(targetGuid,spellId,duration,name,caster)
        if leavingWorld then return end
        name=name or CachedGetSpellName(spellId)
        if duration>=PERMANENT_THRESHOLD or (name and buffDurations[name]==0) then return end
        local pg=DFUI_Libs.libunitscan:Guid("player")
        TrackDuration(targetGuid,spellId,duration,pg and caster==pg and name,true)
        if name then learnedDurations[name]=duration end
    end

    -- Aura snapshots table (declared early so cleanup can reference it)
    -- Store the observed record, true if untimed, or false for a missing
    -- field sample. Recovery establishes a baseline without restarting timers.
    local auraSnapshots,textureSnapshots = {},{}
    local snapshotUnits = {"player","target","pet","party1","party2","party3","party4"}

    -- Periodic cleanup of expired durations (every 60s)
    local cleanupTick = 0
    castTracker:SetScript("OnUpdate", function()
        if pendingLearn then ProcessPendingLearn() end
        if cleanupTick > GetTime() then return end
        cleanupTick = GetTime() + 60
        local now = GetTime()
        for guid, spells in pairs(auraDurations) do
            local empty = true
            for spellId, data in pairs(spells) do
                if data.start + data.duration < now then
                    spells[spellId] = nil
                else
                    empty = false
                end
            end
            -- 快照由下面按单位是否在场统一释放：在场单位要保留它来区分新旧光环
            if empty then auraDurations[guid] = nil end
        end
        -- A unit with only permanent or unknown auras never enters auraDurations.
        -- Keep the current diff baselines, release snapshots left by old targets.
        if next(auraSnapshots) then
            local live = {}
            for _,unit in ipairs(snapshotUnits) do
                local guid = DFUI_Libs.libunitscan:Guid(unit)
                if guid then live[guid] = true end
            end
            for guid in pairs(auraSnapshots) do
                if not live[guid] and not auraDurations[guid] then
                    auraSnapshots[guid],textureSnapshots[guid]=nil,nil
                end
            end
        end
    end)

    -------------------------------------------------------------------
    -- Tooltip 天赋感知修正
    -- 1.12 buff tooltip 数值由本地 Spell.dbc 基础值生成，天赋加成
    -- （强化虔诚光环/强化怒吼等）不反映，服务器也不下发实际值。
    -- 修正：从天赋自身描述现场解析加成百分比（免硬编码 Turtle 数值），
    -- 在 tooltip 末尾追加一行换算值。
    -- 局限：只能按玩家自己的天赋换算（1.12 无 API 查 buff 施放者天赋），
    -- 故仅在玩家自己身上的 buff tooltip 生效；若同名 buff 来自他人施放
    -- （如别的战士的战斗怒吼），换算值可能与实际有出入。
    -------------------------------------------------------------------

    -- buff 名 → { talents = { { name = 天赋名, percentIndex = 描述中第几个%(默认1) }, ... }（多条加法叠加）,
    --             patterns = 描述行中数值的匹配模式列表（须锚定单位词，彼此不重叠） }
    -- 数据依据 data\talents_desc.lua（Turtle 客户端 DBC 导出）全职业排查，见 docs 计划
    local tooltipTalentFixes = {
        ["Devotion Aura"] = { talents = { { name = "Improved Devotion Aura" } }, patterns = { "(%d+) additional armor" } },
        ["Battle Shout"]  = { talents = { { name = "Improved Battle Shout" } },  patterns = { "by (%d+)" } },
    }
    if GetLocale() == "zhCN" then
        local function RegisterFix(buffNames, talents, patterns)
            for _, bn in ipairs(buffNames) do
                tooltipTalentFixes[bn] = { talents = talents, patterns = patterns }
            end
        end
        -- 圣骑士（强效祝福假设与单体同受"强化祝福"加成，待游戏内验证）
        RegisterFix({ "力量祝福", "强效力量祝福" }, { { name = "强化祝福" } }, { "提高(%d+)点", "增加(%d+)点" })
        RegisterFix({ "智慧祝福", "强效智慧祝福" }, { { name = "强化祝福" } }, { "恢复(%d+)点" })
        RegisterFix({ "虔诚光环" }, { { name = "强化虔诚光环" } }, { "提高(%d+)点", "增加(%d+)点" })
        RegisterFix({ "惩罚光环" }, { { name = "强化惩罚光环" } }, { "造成(%d+)点" })
        -- 牧师（真言术：盾两条天赋加法叠加）
        RegisterFix({ "真言术：韧", "坚韧祷言" }, { { name = "强化真言术：韧" } }, { "提高(%d+)点", "增加(%d+)点" })
        RegisterFix({ "真言术：盾" }, { { name = "强化真言术：盾" }, { name = "意志之力" } }, { "吸收(%d+)点" })
        RegisterFix({ "心灵之火" }, { { name = "强化心灵之火" } }, { "提高(%d+)点", "增加(%d+)点" })
        -- 德鲁伊（野性印记多数值：属性/护甲/抗性全量换算）
        RegisterFix({ "野性印记", "野性赐福" }, { { name = "强化野性印记" } }, { "提高(%d+)点", "增加(%d+)点" })
        -- 法师（护甲+抗性换算；减速"降低N%"不带"点"自然排除）
        RegisterFix({ "冰甲术", "霜甲术" }, { { name = "冰霜障壁" } }, { "提高(%d+)点", "增加(%d+)点" })
        -- 术士（天赋"恶魔庇护"描述误写"魔甲术"，键用真实 buff 名；血契双名待实测）
        RegisterFix({ "恶魔护甲", "恶魔皮肤" }, { { name = "恶魔庇护" } }, { "提高(%d+)点", "增加(%d+)点", "恢复(%d+)点" })
        RegisterFix({ "血之契约", "血之契印" }, { { name = "虚空研究" } }, { "提高(%d+)点", "增加(%d+)点" })
        -- 萨满（图腾 buff 名可能不带"图腾"后缀，双名登记；
        -- 强化图腾第2个%才是石肤；恢复图腾第1个%是法力之泉消耗、第2个才是治疗之泉）
        RegisterFix({ "大地之力", "大地之力图腾" }, { { name = "强化图腾" } }, { "提高(%d+)点", "增加(%d+)点" })
        RegisterFix({ "风之优雅", "风之优雅图腾" }, { { name = "强化图腾" } }, { "提高(%d+)点", "增加(%d+)点" })
        RegisterFix({ "石肤", "石肤图腾" }, { { name = "强化图腾", percentIndex = 2 } }, { "降低(%d+)点" })
        RegisterFix({ "治疗之泉", "治疗之泉图腾" }, { { name = "恢复图腾", percentIndex = 2 } }, { "恢复(%d+)点" })
        -- 战士（Turtle 天赋名"强化怒吼"，合并战斗/挫志怒吼；第1个%是战斗怒吼）
        RegisterFix({ "战斗怒吼" }, { { name = "强化怒吼" } }, { "提高(%d+)点", "增加(%d+)点" })
    end

    local TALENT_FIX_LABEL = GetLocale() == "zhCN" and "强化天赋" or "Talent bonus"

    -- 在已填充的 GameTooltip 末尾追加天赋换算行（须在 SetPlayerBuff/SetUnitBuff 之后调用）
    -- 全量换算：遍历所有行 × 所有 pattern × 行内多次命中（野性印记等多数值 buff）
    local function ApplyTooltipTalentFix()
        local nameFS = getglobal("GameTooltipTextLeft1")
        local buffName = nameFS and nameFS:GetText()
        local fix = buffName and tooltipTalentFixes[buffName]
        if not fix then return end
        local percent = 0
        for _, t in ipairs(fix.talents) do
            percent = percent + DFUI.GetTalentBonusPercent(t.name, t.percentIndex, "talent_fix")
        end
        if percent <= 0 then return end
        local parts = nil
        for i = 2, GameTooltip:NumLines() do
            local fs = getglobal("GameTooltipTextLeft" .. i)
            local text = fs and fs:GetText()
            if text then
                for _, pat in ipairs(fix.patterns) do
                    local init = 1
                    while true do
                        local _, e, num = string.find(text, pat, init)
                        if not num then break end
                        local boosted = math.floor(tonumber(num) * (1 + percent / 100) + 0.5)
                        if parts then
                            parts = parts .. ", " .. num .. " -> " .. boosted
                        else
                            parts = num .. " -> " .. boosted
                        end
                        init = e + 1
                    end
                end
            end
        end
        if parts then
            GameTooltip:AddLine(TALENT_FIX_LABEL .. " +" .. percent .. "%: " .. parts, 0.4, 1, 0.4)
            GameTooltip:Show()
        end
    end

    -------------------------------------------------------------------
    -- Aura snapshot diffing (detect new auras on non-player units)
    -------------------------------------------------------------------

    -- Texture-based snapshots for units (fallback when GetUnitField unavailable)

    -- Seed snapshot for a unit (pure snapshot, no timer creation)
    -- Only records current aura state for diff detection by SnapshotAndDetectNewAuras
    local function SeedSnapshot(guid, unit)
        -- SpellId-based snapshot (requires GetUnitField / SuperWoW)
        local records=auraDurations[guid]
        local auras = auraFields(guid)
        if guid then
            if auras then
                local snap = {}
                for slot = 1, 48 do
                    local spellId = auras[slot]
                    if validSpell(spellId) then
                        snap[spellId] = records and records[spellId] or true
                    end
                end
                retireMissing(records,auraSnapshots[guid],snap)
                auraSnapshots[guid] = snap
            else auraSnapshots[guid]=false end
        end
        -- Texture-based snapshot (always works, as fallback)
        if unit then
            local texSnap = {}
            for i = 1, 16 do
                local tex = UnitBuff(unit, i)
                if tex then texSnap[NormalizeTexture(tex)] = true end
            end
            local sampled=libdebuff:Snapshot(unit,DFUI_Libs.libunitscan:Guid(unit))
            for i = 1, 16 do
                local tex = libdebuff:Slot(unit,i,sampled)
                if not tex then break end
                texSnap[NormalizeTexture(tex)] = true
            end
            -- The same token may now be a different player. Compare this
            -- GUID to its own previous sample, even after a target switch.
            retireMissing(records,textureSnapshots[guid],texSnap)
            if records then
                for key in pairs(texSnap) do texSnap[key]=records["tex:"..key] or true end
            end
            textureSnapshots[guid] = texSnap
        end
        return auras
    end

    -- Detect newly appeared auras and start timers for them
    local function SnapshotAndDetectNewAuras(guid, unit)
        if not guid then return end

        -- 目标是玩家自己：精确路径（GetPlayerBuffTimeLeft）已覆盖，
        -- 跳过估算学习防止 start=GetTime() 污染，仅刷新快照供 diff
        if unit and UnitIsUnit(unit, "player") then
            return SeedSnapshot(guid, unit)
        end

        -- === SpellId-based detection (GetUnitField available) ===
        local auras = auraFields(guid)
        do
            if auras then
                local recovering=auraSnapshots[guid]==false
                local oldSnap = auraSnapshots[guid] or {}
                local newSnap = {}
                for slot = 1, 48 do
                    local spellId = auras[slot]
                    if validSpell(spellId) then
                        if not recovering and not oldSnap[spellId] then
                            if not HasActiveDuration(guid, spellId) then
                                local name = CachedGetSpellName(spellId)
                                local dur = LookupDuration(name)
                                if dur and dur > 0 then
                                    TrackDuration(guid, spellId, dur)
                                end
                            end
                        end
                        newSnap[spellId]=auraDurations[guid] and auraDurations[guid][spellId] or true
                    end
                end
                retireMissing(auraDurations[guid],oldSnap,newSnap)
                auraSnapshots[guid] = newSnap
            else auraSnapshots[guid]=false end
        end

        -- === Texture-based detection (always works as fallback) ===
        if unit then
            local oldTexSnap = textureSnapshots[guid] or {}
            local newTexSnap = {}
            -- Scan buffs
            for i = 1, 16 do
                local tex = UnitBuff(unit, i)
                if not tex then break end
                local normTex = NormalizeTexture(tex)
                newTexSnap[normTex] = true
                if not oldTexSnap[normTex] then
                    -- New buff appeared — try to find duration by tooltip name
                    local texKey = "tex:" .. normTex
                    if not HasActiveDuration(guid, texKey) then
                        local tipScanner = DFUI_Libs and DFUI_Libs.libtipscan and DFUI_Libs.libtipscan:GetScanner("aura_snap")
                        if tipScanner then
                            tipScanner:SetUnitBuff(unit, i)
                            local name = tipScanner:GetLine(1)
                            if name and name ~= "" then
                                local dur = LookupDuration(name)
                                if dur and dur > 0 then
                                    if not auraDurations[guid] then auraDurations[guid] = {} end
                                    local d = { start = GetTime(), duration = dur, effect = name, texKey=texKey }
                                    auraDurations[guid][texKey] = d
                                end
                            end
                        end
                    end
                end
            end
            -- Scan the same rows as the plate and target frame.
            local sampled=libdebuff:Snapshot(unit,DFUI_Libs.libunitscan:Guid(unit))
            for i = 1, 16 do
                local tex,_,_,effect,record=libdebuff:Slot(unit,i,sampled)
                if not tex then break end
                local normTex = NormalizeTexture(tex)
                newTexSnap[normTex] = true
                local texKey = "tex:" .. normTex
                if not oldTexSnap[normTex] and not HasActiveDuration(guid, texKey) then
                    local dur = record and record.duration or LookupDuration(effect)
                    if dur and dur>0 then
                        auraDurations[guid]=auraDurations[guid] or {}
                        auraDurations[guid][texKey]={start=record and record.start or GetTime(),duration=dur,effect=effect,texKey=texKey}
                    end
                end
            end
            local records=auraDurations[guid]
            retireMissing(records,oldTexSnap,newTexSnap)
            if records then
                for key in pairs(newTexSnap) do newTexSnap[key]=records["tex:"..key] or true end
            end
            textureSnapshots[guid] = newTexSnap
        end
        return auras
    end

    -------------------------------------------------------------------
    -- Unit data
    -------------------------------------------------------------------

    local unitData = {
        player = { buffs = {}, debuffs = {}, unit = "player" },
        target = { buffs = {}, debuffs = {}, unit = "target" },
        pet    = { buffs = {}, debuffs = {}, unit = "pet" },
    }
    local partyData, partyIndex, pendingParty = {}, {}, {}
    for i = 1, 4 do
        partyData[i] = { buffs = {}, debuffs = {}, unit = "party" .. i }
        partyIndex[partyData[i].unit] = i
    end

    -------------------------------------------------------------------
    -- Hide default Blizzard target buff/debuff frames
    -------------------------------------------------------------------

    local function HideOnShow() this:Hide() end
    local function HideNativeAura(button)
        if button:IsShown() then button:Hide() end
        if button:GetScript("OnShow") ~= HideOnShow then button:SetScript("OnShow", HideOnShow) end
    end
    local acquired=false
    local function HideBlizzardTargetAuras()
        if not acquired then return end
        -- Turtle 客户端把 TargetFrameBuff/Debuff 扩展到了 32 个槽（vanilla 只有 16）。
        -- 不隐藏 17-32 会在目标框下方留下 8+ 个空白框。
        for i = 1, 32 do
            local buff = _G["TargetFrameBuff" .. i]
            if buff then
                HideNativeAura(buff)
            end
            local debuff = _G["TargetFrameDebuff" .. i]
            if debuff then
                HideNativeAura(debuff)
                -- 隐藏 ShaguTweaks Debuff Timer 创建的 cooldown + readable 文字
                if debuff.cd then
                    debuff.cd:Hide()
                    if debuff.cd.readable then debuff.cd.readable:Hide() end
                end
            end
        end
    end

    -- Hide default party member buff/debuff frames
    local function HideBlizzardPartyAuras(index)
        if not acquired then return end
        for p = index or 1, index or 4 do
            for i = 1, 4 do
                local buff = _G["PartyMemberFrame" .. p .. "Buff" .. i]
                if buff then
                    HideNativeAura(buff)
                end
            end
            for i = 1, 4 do
                local debuff = _G["PartyMemberFrame" .. p .. "Debuff" .. i]
                if debuff then
                    HideNativeAura(debuff)
                end
            end
        end
    end

    -- Hide default pet buff/debuff frames
    local function HideBlizzardPetAuras()
        if not acquired then return end
        for i = 1, 4 do
            local buff = _G["PetFrameBuff" .. i]
            if buff then
                HideNativeAura(buff)
            end
            local debuff = _G["PetFrameDebuff" .. i]
            if debuff then
                HideNativeAura(debuff)
            end
        end
    end

    local function takeUnitAuras()
        acquired=true
        HideBlizzardTargetAuras()
        HideBlizzardPartyAuras()
        HideBlizzardPetAuras()
        if PartyMemberBuffTooltip then
            PartyMemberBuffTooltip:Hide()
            PartyMemberBuffTooltip.Show = function(self) self:Hide() end
        end
        -- Only party unit icons are replaced. Keep native pet and ToT results.
        local refresh=_G.RefreshBuffs
        if type(refresh)=="function" then
            _G.RefreshBuffs=function(...)
                if not partyIndex[arg[3]] then return refresh(unpack(arg)) end
            end
        end
        if _G.TargetDebuffButton_Update then _G.TargetDebuffButton_Update=function() end end
        hooksecurefunc("TargetFrame_UpdateAuras",HideBlizzardTargetAuras,true)
        hooksecurefunc("PartyMemberFrame_UpdateMember",function() HideBlizzardPartyAuras() end,true)
        hooksecurefunc("PetFrame_Update",HideBlizzardPetAuras,true)
    end

    -------------------------------------------------------------------
    -- Button creation
    -------------------------------------------------------------------

    -- create a high-level container for aura buttons so they render above pet/party frames
    -- 头像光环放在 LOW，避免法术书等 MEDIUM 窗口层级变化时被图标遮挡。
    local function CreateAuraContainer(parent, name)
        local container = createRoot(name,parent)
        container:SetAllPoints(parent)
        container:SetFrameStrata("LOW")
        container:SetFrameLevel(10)
        return container
    end

    -- Aura anchor: positioned relative to parent unit frame, offset via settings sliders
    local function CreateAuraAnchor(parent, name, xOffset, yOffset, anchorPoint, relPoint)
        local anchor = createRoot(name,UIParent)
        anchor:SetWidth(16)
        anchor:SetHeight(16)
        anchor:SetFrameStrata("LOW")
        anchor:SetFrameLevel(10)
        anchor:SetPoint(anchorPoint, parent, relPoint, xOffset, yOffset)
        return anchor
    end

    local function RepositionAnchor(anchor, parent, anchorPoint, relPoint, xOffset, yOffset)
        anchor:ClearAllPoints()
        anchor:SetPoint(anchorPoint, parent, relPoint, xOffset, yOffset)
    end

    local playerAnchor, targetAnchor, petAnchor
    do
        local pAX = DFUI:GetTempDB("Auras", "playerAuraX") or 100
        local pAY = DFUI:GetTempDB("Auras", "playerAuraY") or -68
        local tAX = DFUI:GetTempDB("Auras", "targetAuraX") or -100
        local tAY = DFUI:GetTempDB("Auras", "targetAuraY") or -68
        local petAX = DFUI:GetTempDB("Auras", "petAuraX") or 30
        local petAY = DFUI:GetTempDB("Auras", "petAuraY") or -2
        playerAnchor = CreateAuraAnchor(PlayerFrame, "DFUI_AuraAnchor_Player", pAX, pAY, "TOPLEFT", "TOPLEFT")
        targetAnchor = CreateAuraAnchor(TargetFrame, "DFUI_AuraAnchor_Target", tAX, tAY, "TOPRIGHT", "TOPRIGHT")
        petAnchor = CreateAuraAnchor(PetFrame, "DFUI_AuraAnchor_Pet", petAX, petAY, "TOPLEFT", "BOTTOMLEFT")
    end
    local partyAnchors = {}
    local function PositionPartyAnchors()
        local x=layout("partyAuraX") or 30
        local y=layout("partyAuraY") or -2
        local follow
        if DFUI.PartyArt.active then x,y,follow=DFUI.PartyArt.AuraPoint(x,y) end
        for i=1,4 do
            local pf=_G["PartyMemberFrame"..i]
            if pf then
                local anchor=partyAnchors[i]
                if not anchor then
                    anchor=CreateAuraAnchor(pf,"DFUI_AuraAnchor_Party"..i,x,y,"TOPLEFT","BOTTOMLEFT")
                    partyAnchors[i]=anchor
                end
                -- Only the stock location inherits the member's scale. Keep
                -- custom offsets and icon sizes in their original UIParent units.
                local owner=follow and pf or UIParent
                if anchor:GetParent()~=owner then anchor:SetParent(owner) end
                RepositionAnchor(anchor,pf,"TOPLEFT","BOTTOMLEFT",x,y)
            end
        end
    end
    PositionPartyAnchors()

    -- 仅 DFUI 自有小队图标可以跳过重复清理。重新显示时立即使记录失效。
    local partyCleared
    local function invalidateParty() partyCleared=nil end
    local function auraEnter()
        GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
        if this.debuffIndex then
            GameTooltip:SetUnitDebuff(this.parentUnit, this.debuffIndex)
        else
            GameTooltip:SetUnitBuff(this.parentUnit, this.buffIndex)
            if UnitIsUnit(this.parentUnit, "player") then ApplyTooltipTalentFix() end
        end
    end
    local function auraLeave()
        if GameTooltip:IsOwned(this) then GameTooltip:Hide() end
    end
    local function CreateAuraButton(parent, unit, index, isDebuff)
        local btn = CreateFrame("Button", nil, parent)
        btn:SetWidth(20)
        btn:SetHeight(20)
        btn.icon = btn:CreateTexture(nil, "ARTWORK")
        btn.icon:SetAllPoints(btn)
        if isDebuff then
            btn.border = btn:CreateTexture(nil, "OVERLAY")
            DFUI.StyleDebuffBorder(btn.border, btn)
        end
        -- 单位增益只使用文字计时。保留所有减益转圈及独立的右上角增益栏。
        if isDebuff then
            btn.cooldown = CreateFrame("Model", nil, btn, "CooldownFrameTemplate")
            btn.cooldown:SetAllPoints(btn)
            btn.cooldown.noCooldownCount = true
            btn.cooldown:Hide()
        end
        btn.timer = btn:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.CombatFont(btn.timer, DFUI.Typography.face, DFUI.Typography.small)
        btn.timer:SetTextColor(1, 1, 1)
        btn.timer:SetPoint("BOTTOM", btn, "BOTTOM", 0, isDebuff and 0 or -2)
        btn.timer:SetJustifyH("CENTER")
        btn.timer:Hide()
        if isDebuff then
            -- 层数放在高于 cooldown Model 的子帧上：1.12 同帧同层 FontString
            -- 绘制顺序无保证，跨 frame 按 frameLevel 排序才可靠，保证层数永远压在倒计时/转圈之上
            local countFrame = CreateFrame("Frame", nil, btn)
            countFrame:SetAllPoints(btn)
            countFrame:SetFrameLevel(btn:GetFrameLevel() + 2)
            btn.count = countFrame:CreateFontString(nil, "OVERLAY")
            DFUI.Typography.Apply(btn.count, "stack")
            btn.count:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0)
            btn.count:Hide()
            btn.debuffIndex = index
        else
            btn.buffIndex = index
        end
        btn.parentUnit = unit
        btn:SetScript("OnEnter", auraEnter)
        btn:SetScript("OnLeave", auraLeave)
        if unit=="target" then
            btn:EnableMouse(true)
            btn:SetScript("OnHide",auraLeave)
        end
        if partyIndex[unit] then btn:SetScript("OnShow",invalidateParty) end
        btn:Hide()
        return btn
    end

    -------------------------------------------------------------------
    -- Layout helpers (compact - no gaps between visible icons)
    -------------------------------------------------------------------

    local function LayoutAuras(buttons, anchor, anchorPoint, relPoint, xOff, yOff, growRight, iconSize, iconSpacing, perRow, extraRowOffset, hud)
        local limit=hud and hud.limit
        local detached=hud and (hud.x~=0 or hud.y~=0)
        local step = iconSize + iconSpacing
        local visCount = 0
        for i = 1, 16 do
            if limit and visCount>=limit then buttons[i]:Hide()
            elseif buttons[i]:IsShown() then
                local row = math.floor(visCount / perRow) + (extraRowOffset or 0)
                local col = math.mod(visCount, perRow)
                local colOff = growRight and (col * step) or (-col * step)
                buttons[i]:ClearAllPoints()
                buttons[i].hudDetached=detached
                buttons[i]:SetPoint(anchorPoint, anchor, relPoint, colOff + xOff, -row * step + yOff)
                visCount = visCount + 1
            end
        end
        return visCount
    end

    -------------------------------------------------------------------
    -- Update functions
    -------------------------------------------------------------------

    local function UpdateBuffs(data, anchor, anchorPoint, relPoint, xOff, yOff, growRight, showTimer, iconSize, iconSpacing, perRow, timerStyle, timerFontSize, sample)
        local hud=data.buffHUD
        if hud then
            iconSize,iconSpacing,perRow=iconSize*hud.scale,hud.gap or iconSpacing,hud.per or perRow
            xOff,yOff=xOff+hud.x,yOff+hud.y
        end
        local visible = 0
        timerStyle = timerStyle or "White + Red"
        timerFontSize = timerFontSize or 12
        local guid,texToSpell=timerMap(data.unit,showTimer,sample)
        local seen=showTimer and {}
        local alerts=DFUI.SkillAlerts
        local team=partyIndex[data.unit] and alerts and alerts.teamRules and {}
        for i = 1, 16 do
            local texture = UnitBuff(data.unit, i)
            local rule=team and alerts:TeamRule(data.unit,i,texture)
            if sample and sample.revision~=targetRevision then return end
            if texture and not (rule and rule.hidden) then
                if rule then team[i]=rule end
                local key=showTimer and NormalizeTexture(texture)
                local id=key and texToSpell and texToSpell[key]
                local other=seen and seen[key]
                if other then
                    other.timerStart,other.timerDuration=nil,nil
                    other.timer:Hide()
                elseif seen then seen[key]=data.buffs[i] end
                -- 检测 buff 变化，清除残留计时器
                local oldTex = data.buffs[i].icon:GetTexture()
                if oldTex and oldTex ~= texture or id and data.buffs[i].timerSpell and id~=data.buffs[i].timerSpell then
                    data.buffs[i].timerStart = nil
                    data.buffs[i].timerDuration = nil
                end
                data.buffs[i].timerSpell=id
                data.buffs[i].icon:SetTexture(texture)
                if sample and sample.revision~=targetRevision then return end
                data.buffs[i]:SetWidth(iconSize)
                data.buffs[i]:SetHeight(iconSize)
                data.buffs[i].buffTimerSize = timerFontSize

                -- Buff timer resolution cascade
                if showTimer and not other and id~=false then
                    local duration, timeleft = nil, nil

                    -- Check if this buff is a permanent aura (should never show timer)
                    local isPermanentBuff = false
                    local playerBIdx,buffName
                    local tipScanner = DFUI_Libs and DFUI_Libs.libtipscan and DFUI_Libs.libtipscan:GetScanner("aura_timer")
                    if tipScanner then
                        if data.unit == "player" then
                            -- Match by texture instead of assuming i-1 index alignment
                            playerBIdx = FindPlayerBuffIndex(texture, "HELPFUL")
                            if playerBIdx and playerBIdx >= 0 then
                                tipScanner:SetPlayerBuff(playerBIdx)
                            end
                        else
                            tipScanner:SetUnitBuff(data.unit, i)
                        end
                        buffName = tipScanner:GetLine(1)
                        if buffName=="" then buffName=nil end
                        if buffName and buffDurations[buffName] ~= nil and buffDurations[buffName] == 0 then
                            isPermanentBuff = true
                        end
                    end

                    if not isPermanentBuff then
                    -- 1) Player PRIMARY: GetPlayerBuffTimeLeft via texture-matched index
                    if GetPlayerBuffTimeLeft and (data.unit == "player" or UnitIsUnit(data.unit, "player")) then
                        local bIdx = playerBIdx or FindPlayerBuffIndex(texture, "HELPFUL")
                        if bIdx and bIdx >= 0 then
                            local tl = GetPlayerBuffTimeLeft(bIdx)
                            if tl and tl > 0 and tl < PERMANENT_THRESHOLD then
                                timeleft = tl
                                -- maxdurations 缓存：记录该纹理最大 timeleft，收敛到真实总持续时间
                                local normTex = NormalizeTexture(texture)
                                if normTex then
                                    if not maxdurations[normTex] or maxdurations[normTex] < tl then
                                        maxdurations[normTex] = tl
                                    end
                                    duration = maxdurations[normTex]
                                else
                                    duration = tl
                                end
                            end
                        end
                    end

                    local confirmed=timeleft
                    -- 2) GUID-based tracking (UNIT_CASTEVENT / Nampower)
                    if not timeleft and guid then
                        duration, timeleft, confirmed = GetTrackedDuration(guid, id)
                        if not timeleft then
                            duration, timeleft, confirmed = GetTrackedDuration(guid, "tex:" .. key, buffName)
                        end
                    end

                    -- Never call a first-sighting estimate a confirmed expiry.
                    if timeleft then data.buffs[i].dfTimedEnd=confirmed and GetTime()+timeleft or nil end
                    -- 3) Pet fallback: tooltip scan + LookupDuration
                    --    宠物 buff 来源明确（玩家施放），start=GetTime() 基本准确
                    if not timeleft and data.unit == "pet" and not data.buffs[i].timerStart then
                        local scanner = DFUI_Libs and DFUI_Libs.libtipscan and DFUI_Libs.libtipscan:GetScanner("aura_timer")
                        if scanner then
                            scanner:SetUnitBuff(data.unit, i)
                            local bname = scanner:GetLine(1)
                            if bname and bname ~= "" then
                                local dur = LookupDuration(bname)
                                if dur and dur > 0 then
                                    timeleft = dur
                                    duration = dur
                                end
                            end
                        end
                    end
                    else
                        data.buffs[i].timerStart,data.buffs[i].timerDuration=nil,nil
                    end -- isPermanentBuff

                    if duration and timeleft and timeleft > 0 then
                        local btn = data.buffs[i]
                        DFUI.Typography.CombatFont(btn.timer, DFUI.Typography.face, DFUI.Typography.BuffTimerSize(timerFontSize, timeleft))
                        btn._lastTimerText = FormatTime(timeleft, timerStyle, true)
                        btn.timer:SetText(btn._lastTimerText)
                        data.buffs[i].timer:Show()
                        data.buffs[i].timerStart = GetTime() + timeleft - duration
                        data.buffs[i].timerDuration = duration
                        data.buffs[i].timerStyle = timerStyle
                    else
                        if not data.buffs[i].timerStart then
                            data.buffs[i].timer:Hide()
                        end
                    end
                else
                    data.buffs[i].timer:Hide()
                    data.buffs[i].timerStart = nil
                    data.buffs[i].timerDuration = nil
                end

                if not data.buffs[i].timerStart then data.buffs[i].dfTimedEnd=nil end
                local ends=data.buffs[i].dfTimedEnd
                ApplyTimerColor(data.buffs[i].timer,timerStyle,data.unit=="player" and ends and ends-GetTime())
                data.buffs[i]:Show()
                visible = visible + 1
            else
                data.buffs[i]:Hide()
                data.buffs[i].timer:Hide()
                data.buffs[i].timerStart = nil
                data.buffs[i].timerDuration = nil
            end
        end
        if visible > 0 then
            LayoutAuras(data.buffs, anchor, anchorPoint, relPoint, xOff, yOff, growRight, iconSize, iconSpacing, perRow, nil, hud)
        end
        if team or data.skillPresent then alerts:DrawTeam(data,data.buffs,team,guid or UnitName(data.unit)) end
        return visible
    end

    local function UpdateDebuffs(data, anchor, anchorPoint, relPoint, xOff, yOff, growRight, extraRowOffset, showTimer, iconSize, iconSpacing, perRow, timerStyle, timerFontSize, showSpiral, sample)
        local hud=data.debuffHUD
        if hud then
            iconSize,iconSpacing,perRow=iconSize*hud.scale,hud.gap or iconSpacing,hud.per or perRow
            xOff,yOff=xOff+hud.x,yOff+hud.y
        end
        if showTimer == nil then showTimer = true end
        extraRowOffset = extraRowOffset or 0
        timerStyle = timerStyle or "White + Red"
        timerFontSize = timerFontSize or 12

        local guid,texToSpell=timerMap(data.unit,showTimer,sample)
        local rows=libdebuff:Snapshot(data.unit,DFUI_Libs.libunitscan:Guid(data.unit))
        for i = 1, 16 do
            local texture, stacks, debuffType, debuffName, observed, _, ambiguous = libdebuff:Slot(data.unit,i,rows)
            if sample and sample.revision~=targetRevision then return end
            local btn=data.debuffs[i]
            if texture then
                -- The same slot and texture may represent a different effect.
                if btn.icon:GetTexture()~=texture or btn.debuffName~=debuffName then
                    btn.timerStart,btn.timerDuration=nil,nil
                end
                btn.debuffName=debuffName
                data.debuffs[i].icon:SetTexture(texture)
                if sample and sample.revision~=targetRevision then return end
                data.debuffs[i]:SetWidth(iconSize)
                data.debuffs[i]:SetHeight(iconSize)
                -- debuff type border color
                local color = DEBUFF_COLORS[debuffType] or DEBUFF_COLORS.none
                data.debuffs[i].border:SetVertexColor(color[1], color[2], color[3])
                -- stack count
                if stacks and stacks > 1 then
                    data.debuffs[i].count:SetText(stacks)
                    data.debuffs[i].count:Show()
                else
                    data.debuffs[i].count:Hide()
                end
                local ts, cs = DFUI.DebuffSizes(iconSize, timerFontSize, DFUI.Typography.style.stack.size, showTimer and stacks and stacks > 1)
                btn.timerSize = ts
                DFUI.Typography.CombatFont(btn.count, DFUI.Typography.face, math.max(5,cs))
                -- Duplicate effects have no reliable per-slot owner.
                if showTimer and not ambiguous then
                    local duration, timeleft = nil, nil

                    -- 1) Player PRIMARY: GetPlayerBuffTimeLeft via texture-matched index
                    if GetPlayerBuffTimeLeft and (data.unit == "player" or UnitIsUnit(data.unit, "player")) then
                        local bIdx = FindPlayerBuffIndex(texture, "HARMFUL")
                        if bIdx and bIdx >= 0 then
                            local tl = GetPlayerBuffTimeLeft(bIdx)
                            if tl and tl > 0 and tl < PERMANENT_THRESHOLD then
                                timeleft = tl
                                -- maxdurations 缓存：记录该纹理最大 timeleft，收敛到真实总持续时间
                                local normTex = NormalizeTexture(texture)
                                if normTex then
                                    if not maxdurations[normTex] or maxdurations[normTex] < tl then
                                        maxdurations[normTex] = tl
                                    end
                                    duration = maxdurations[normTex]
                                else
                                    duration = tl
                                end
                            end
                        end
                    end

                    local confirmed=timeleft
                    -- Prefer the current named slot over a texture estimate from
                    -- before a dispel. The plate consumes the same record.
                    if not timeleft and guid and observed and observed.start then
                        confirmed=observed.exact
                        duration=observed.duration
                        timeleft=observed.start+duration-GetTime()
                    end
                    -- 2) GUID-based tracking (UNIT_CASTEVENT / Nampower)
                    if not timeleft and guid then
                        local spellId = texToSpell[NormalizeTexture(texture)]
                        duration, timeleft, confirmed = GetTrackedDuration(guid, spellId, debuffName)
                        if not timeleft and spellId~=false then
                            duration, timeleft, confirmed = GetTrackedDuration(guid, "tex:" .. NormalizeTexture(texture), debuffName)
                        end
                    end

                    -- Ordinary clients can only estimate a newly observed effect.
                    if not timeleft and not guid and data.unit=="target" and observed then
                        local dur,tl=libdebuff:TargetTimer(texture,observed)
                        if tl then duration,timeleft=dur,tl end
                    end
                    -- 3) libdebuff name-based tracking (player/pet only)
                    if not timeleft and libdebuff and (data.unit == "player" or data.unit == "pet") then
                        local _, _, _, _, _, dur, tl = libdebuff:UnitDebuff(data.unit, i,rows)
                        if tl and tl > 0 then
                            duration = dur
                            timeleft = tl
                        end
                    end

                    if not timeleft and data.unit=="pet" and not data.debuffs[i].timerStart then
                        local dur=LookupDuration(debuffName)
                        if dur and dur>0 then duration,timeleft=dur,dur end
                    end

                    if duration and timeleft and timeleft > 0 then
                        btn.dfTimedEnd=confirmed and GetTime()+timeleft or nil
                        local label, fitted = DFUI.FitDebuffText(btn.timer, FormatTime(timeleft, timerStyle, true), iconSize, DFUI.Typography.face, ts, "OUTLINE")
                        DFUI.Typography.CombatFont(btn.timer, DFUI.Typography.face, math.max(5,fitted))
                        btn.timer:SetText(label)
                        btn._lastTimerText = label
                        data.debuffs[i].timer:Show()
                        data.debuffs[i].timerStart = GetTime() + timeleft - duration
                        data.debuffs[i].timerDuration = duration
                        data.debuffs[i].timerStyle = timerStyle
                    else
                        if not data.debuffs[i].timerStart then
                            data.debuffs[i].timer:Hide()
                        end
                    end
                    if data.debuffs[i].cooldown then
                        if showSpiral and duration and timeleft and timeleft > 0 then
                            local start = GetTime() + timeleft - duration
                            CooldownFrame_SetTimer(data.debuffs[i].cooldown, start, duration, 1)
                        else
                            data.debuffs[i].cooldown:Hide()
                        end
                    end
                else
                    data.debuffs[i].timer:Hide()
                    data.debuffs[i].timerStart = nil
                    data.debuffs[i].timerDuration = nil
                    if data.debuffs[i].cooldown then data.debuffs[i].cooldown:Hide() end
                end
                if not btn.timerStart then btn.dfTimedEnd=nil end
                ApplyTimerColor(btn.timer,timerStyle,data.unit=="player" and btn.dfTimedEnd and btn.dfTimedEnd-GetTime())
                data.debuffs[i]:Show()
                -- 鼠标不动时同一槽位也会因驱散、切换目标而换成新效果。
                if data.unit=="target" and GameTooltip:IsOwned(btn) then
                    GameTooltip:SetUnitDebuff("target",i)
                end
            else
                btn:Hide()
                btn.timer:Hide()
                btn.count:Hide()
                btn.cooldown:Hide()
                btn.debuffName,btn.timerStart,btn.timerDuration=nil,nil,nil
            end
        end
        LayoutAuras(data.debuffs, anchor, anchorPoint, relPoint, xOff, yOff, growRight, iconSize, iconSpacing, perRow, extraRowOffset, hud)
    end

    -- Only separate populated groups. Keep the first debuff at the anchor when no buffs are visible.
    local function DebuffOffset(rows, size, spacing, data)
        local buff=data.buffHUD
        local debuff=data.debuffHUD
        if debuff and (debuff.x~=0 or debuff.y~=0) then return 0 end
        if buff then size,spacing=size*buff.scale,buff.gap or spacing end
        if rows == 0 then return 0 end
        return rows * (size + spacing) + math.max(0, 5 - spacing)
    end

    local function CountVisibleBuffRows(data, perRow)
        if data.buffHUD then perRow=data.buffHUD.per or perRow end
        if not data.buffs then return 0 end
        local count = 0
        for i = 1, 16 do
            if data.buffs[i] and data.buffs[i]:IsShown() then
                count = count + 1
            end
        end
        if count == 0 then return 0 end
        return math.floor((count - 1) / perRow) + 1
    end

    -------------------------------------------------------------------
    -- Create aura buttons (parented to high-level containers)
    -------------------------------------------------------------------

    do
        local player = CreateAuraContainer(UIParent, "DFUI_PlayerAuras")
        -- 作为原生框体的子层，不会被其透明点击区挡住，也不会盖住 MEDIUM 窗口。
        local target = createRoot("DFUI_TargetAuras",TargetFrame)
        target:SetAllPoints(TargetFrame)
        target:EnableMouse(false)
        target:SetFrameLevel(TargetFrame:GetFrameLevel()+1)
        unitData.target.container=target
        local pet = CreateAuraContainer(UIParent, "DFUI_PetAuras")
        local party = {}
        for i = 1, 4 do
            if _G["PartyMemberFrame" .. i] then
                party[i] = CreateAuraContainer(UIParent, "DFUI_PartyAuras" .. i)
            end
        end
        local function createRows(data, parent)
            for i = 1, 16 do data.buffs[i] = CreateAuraButton(parent, data.unit, i, false) end
            for i = 1, 16 do data.debuffs[i] = CreateAuraButton(parent, data.unit, i, true) end
        end
        createRows(unitData.player, player)
        createRows(unitData.target, target)
        createRows(unitData.pet, pet)
        for i = 1, 4 do
            if party[i] then createRows(partyData[i], party[i]) end
        end
    end

    -------------------------------------------------------------------
    -- Per-frame update functions
    -------------------------------------------------------------------

    local function UpdatePlayerAuras()
        local showBuffs = layout("playerBuffs")
        local showDebuffs = layout("playerDebuffs")
        local showBuffTimer = layout("playerShowBuffTimer")
        local showDebuffTimer = layout("playerShowDebuffTimer")
        local growRight = layout("playerGrowRight")
        if growRight == nil then growRight = true end
        local showSpiral = layout("playerShowSpiral")
        if showSpiral == nil then showSpiral = true end
        local sz = GetAuraSize("player")
        local sp = GetAuraSpacing("player")
        local pr = GetAurasPerRow("player")
        local tStyle = GetTimerStyle("player")
        local tSize = GetTimerFontSize("player")

        if showBuffs then
            UpdateBuffs(unitData.player, playerAnchor, "TOPLEFT", "TOPLEFT", 0, 0, growRight, showBuffTimer, sz, sp, pr, tStyle, tSize)
        else
            for i = 1, 16 do unitData.player.buffs[i]:Hide() end
        end

        local buffRows = showBuffs and CountVisibleBuffRows(unitData.player, pr) or 0

        if showDebuffs then
            UpdateDebuffs(unitData.player, playerAnchor, "TOPLEFT", "TOPLEFT", 0, -DebuffOffset(buffRows, sz, sp, unitData.player), growRight, 0, showDebuffTimer, sz, sp, pr, tStyle, tSize, showSpiral)
        else
            for i = 1, 16 do unitData.player.debuffs[i]:Hide() end
        end
    end

    local function UpdateTargetAuras(rosterOnly, sampleGuid, capture)
        -- A synchronous widget hook may already have painted a newer target.
        -- Roster checks that do not redraw must not cancel an in-flight row.
        local revision=targetRevision
        local fields=sampleGuid and capture(sampleGuid,"target")
        local data=unitData.target
        syncTargetAuraScale(data.container)
        local exists,guid=DFUI_Libs.libunitscan.UnitExists("target")
        if exists and (rosterOnly or data.offline or not UnitIsConnected("target")) then
            local unit=DFUI.ResolveToTrueUnit("target")
            if unit and unit~="player" and unit~="pet" and not UnitIsConnected(unit) then
                if not data.offline then
                    targetRevision=targetRevision+1
                    resetBinding(data,true)
                end
                data.offline=true
                libdebuff.targetTimerChanged=nil
                HideBlizzardTargetAuras()
                return
            end
        end
        if data.offline then
            data.offline=nil
            if exists then libdebuff:Snapshot("target",guid,true,true) end
        elseif rosterOnly then return end
        if revision~=targetRevision then return end
        targetRevision=targetRevision+1
        revision=targetRevision
        libdebuff.targetTimerChanged=nil
        local showBuffs = layout("targetBuffs")
        local showDebuffs = layout("targetDebuffs")
        local showBuffTimer = layout("targetShowBuffTimer")
        local showDebuffTimer = layout("targetShowDebuffTimer")
        local growRight = layout("targetGrowRight")
        if growRight == nil then growRight = false end
        local showSpiral = layout("targetShowSpiral")
        if showSpiral == nil then showSpiral = true end
        local sz = GetAuraSize("target")
        local sp = GetAuraSpacing("target")
        local pr = GetAurasPerRow("target")
        local tStyle = GetTimerStyle("target")
        local tSize = GetTimerFontSize("target")
        local sample
        if guid and (showBuffs and showBuffTimer or showDebuffs and showDebuffTimer~=false) then
            sample={guid=guid,revision=revision,fields=guid==sampleGuid and fields}
        end

        if showBuffs then
            UpdateBuffs(unitData.target, targetAnchor, "TOPRIGHT", "TOPRIGHT", 0, -(DFUI.targetCastSpace or 0), growRight, showBuffTimer, sz, sp, pr, tStyle, tSize, sample)
        else
            for i = 1, 16 do unitData.target.buffs[i]:Hide() end
        end

        if revision~=targetRevision then return end
        local buffRows = showBuffs and CountVisibleBuffRows(unitData.target, pr) or 0

        if showDebuffs then
            UpdateDebuffs(unitData.target, targetAnchor, "TOPRIGHT", "TOPRIGHT", 0, -(DFUI.targetCastSpace or 0) - DebuffOffset(buffRows, sz, sp, unitData.target), growRight, 0, showDebuffTimer, sz, sp, pr, tStyle, tSize, showSpiral, sample)
        else
            for i = 1, 16 do unitData.target.debuffs[i]:Hide() end
        end

        HideBlizzardTargetAuras()
    end


    -- 玩家的施法被抵抗、未命中或免疫：恢复被它覆盖的计时并让目标框重画
    local function onCastReverted(guid, name, undo)
        if undo then
            local spells = auraDurations[guid]
            if spells and spells[undo.spellId] == undo.data then spells[undo.spellId] = undo.old end
            if spells and undo.texKey and spells[undo.texKey] == undo.data then spells[undo.texKey] = undo.oldTex end
        end
        local target = DFUI_Libs.libunitscan:Guid("target")
        if target ~= guid then return end
        local sampled=libdebuff:Snapshot("target",target)
        for i = 1, 16 do
            local btn = unitData.target.debuffs[i]
            local _, _, _, effect = libdebuff:Slot("target", i,sampled)
            if btn and effect == name then btn.timerStart, btn.timerDuration = nil, nil end
        end
        libdebuff.targetTimerChanged = true
    end

    local function UpdatePetAuras()
        local showBuffs = layout("petBuffs")
        local showDebuffs = layout("petDebuffs")
        local showBuffTimer = layout("petShowBuffTimer")
        local showDebuffTimer = layout("petShowDebuffTimer")
        local growRight = layout("petGrowRight")
        if growRight == nil then growRight = true end
        local showSpiral = layout("petShowSpiral")
        if showSpiral == nil then showSpiral = true end
        local sz = GetAuraSize("pet")
        local sp = GetAuraSpacing("pet")
        local pr = GetAurasPerRow("pet")
        local tStyle = GetTimerStyle("pet")
        local tSize = GetTimerFontSize("pet")

        if showBuffs and UnitExists("pet") then
            UpdateBuffs(unitData.pet, petAnchor, "TOPLEFT", "TOPLEFT", 0, 0, growRight, showBuffTimer, sz, sp, pr, tStyle, tSize)
        else
            for i = 1, 16 do unitData.pet.buffs[i]:Hide() end
        end

        local buffRows = showBuffs and CountVisibleBuffRows(unitData.pet, pr) or 0

        if showDebuffs and UnitExists("pet") then
            UpdateDebuffs(unitData.pet, petAnchor, "TOPLEFT", "TOPLEFT", 0, -DebuffOffset(buffRows, sz, sp, unitData.pet), growRight, 0, showDebuffTimer, sz, sp, pr, tStyle, tSize, showSpiral)
        else
            for i = 1, 16 do unitData.pet.debuffs[i]:Hide() end
        end
        HideBlizzardPetAuras()
    end

    -- Dragonflight 10.1 PartyMemberAuraMixin. Keep original slot indices for
    -- mouseover even when an effect is moved to the front of the row.
    local stock={rows={},buffs={},debuffs={}}
    do
        local _,class=UnitClass("player")
        local function enabled()
            return DFUI.PartyArt and DFUI.PartyArt.active and not layout("partyEnhanced")
        end
        stock.enabled=enabled

        local function closeButton(btn)
            if GameTooltip:IsOwned(btn) then GameTooltip:Hide() end
            btn:Hide()
            if btn.cooldown then btn.cooldown:Hide() end
        end
        local function clear(pool)
            for _,btn in ipairs(pool) do closeButton(btn) end
        end
        function stock.close()
            if stock.owner then
                stock.owner=nil
                clear(stock.buffs)
                clear(stock.debuffs)
                stock.panel:Hide()
            end
        end
        function stock.hide(idx)
            local row=stock.rows[idx]
            if row then
                clear(row)
                row.status:Hide()
            end
            if stock.owner==idx then stock.close() end
        end

        local function color(region,kind)
            local c=DebuffTypeColor and DebuffTypeColor[kind or "none"]
            if c then region:SetVertexColor(c.r,c.g,c.b)
            else region:SetVertexColor(unpack(DEBUFF_COLORS[kind] or DEBUFF_COLORS.none)) end
        end

        local function button(pool,n,parent,unit,slot,harmful,dx,dy)
            local btn=pool[n]
            if not btn then
                btn=CreateAuraButton(parent,unit,slot,harmful)
                pool[n]=btn
                btn:SetWidth(15) btn:SetHeight(15)
                if harmful then
                    btn.border:ClearAllPoints()
                    btn.border:SetPoint("TOPLEFT",btn,"TOPLEFT",-1,1)
                    btn.border:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",1,-1)
                    local path=DFUI:GetInfoOrCons("tex").."unitframes\\raid\\ui-debuff-overlays.tga"
                    if not DFUI.TrySetTexture(btn.border,path) then
                        btn.border:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
                    end
                    btn.border:SetTexCoord(.296875,.5703125,0,.515625)
                    btn.count:ClearAllPoints()
                    btn.count:SetPoint("BOTTOMRIGHT",btn,"BOTTOMRIGHT",5,0)
                    btn.count:SetTextColor(1, 1, 1)
                    btn.cooldown:ClearAllPoints()
                    btn.cooldown:SetPoint("CENTER",btn,"CENTER",0,-1)
                    btn.cooldown:SetWidth(15) btn.cooldown:SetHeight(15)
                end
            end
            btn.parentUnit=unit
            if harmful then btn.debuffIndex=slot else btn.buffIndex=slot end
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT",parent,"TOPLEFT",dx,dy)
            btn:Show()
            if GameTooltip:IsOwned(btn) then
                if harmful then GameTooltip:SetUnitDebuff(unit,slot)
                else GameTooltip:SetUnitBuff(unit,slot) end
            end
            return btn
        end

        -- 1.12 exposes its dispel filter, but not retail boss or specialization
        -- metadata. Match filtered effects to the full list without renumbering it.
        local function checked(value)
            return value==1 or value=="1" or value==true
        end
        local function collect(unit,guid)
            local rows,dispels={},{}
            local sampled
            for i=1,16 do
                local tex,_,kind=UnitDebuff(unit,i,1)
                if not tex then break end
                if kind then
                    dispels[kind]=dispels[kind] or {}
                    dispels[kind][tex]=(dispels[kind][tex] or 0)+1
                end
            end
            local only=checked(SHOW_DISPELLABLE_DEBUFFS) and (not UnitCanAssist or UnitCanAssist("player",unit))
            for i=1,16 do
                local tex,stacks,kind=UnitDebuff(unit,i)
                if not tex then break end
                sampled=sampled or libdebuff:Snapshot(unit,DFUI_Libs.libunitscan:Guid(unit))
                local cached,_,_,name,record,_,ambiguous=libdebuff:Slot(unit,i,sampled)
                if cached~=tex then record,name=nil,nil end
                local priority=class=="PALADIN" and ((record and record.id==25771)
                    or (name and name==CachedGetSpellName(25771)))
                local matches=dispels[kind]
                local dispel=matches and (matches[tex] or 0)>0
                if dispel then matches[tex]=matches[tex]-1 end
                if not only or dispel or priority then
                    table.insert(rows,{slot=i,tex=tex,count=stacks,kind=kind,record=record,effect=name,
                        ambiguous=ambiguous,rank=priority and 1 or dispel and 2 or 3})
                end
            end
            table.sort(rows,function(a,b)
                if a.rank==b.rank then return a.slot<b.slot end
                return a.rank<b.rank
            end)
            local map
            for i=1,math.min(table.getn(rows),8) do
                local e=rows[i]
                local rec=e.record
                if not e.ambiguous then
                    if rec and rec.start and rec.duration and rec.duration>0 and rec.start+rec.duration>GetTime() then
                        e.start,e.duration=rec.start,rec.duration
                    elseif guid then
                        map=map or BuildTexToSpellMap(guid)
                        local key=NormalizeTexture(e.tex)
                        local duration,left=GetTrackedDuration(guid,map[key],e.effect)
                        if not left and map[key]~=false then duration,left=GetTrackedDuration(guid,"tex:"..key,e.effect) end
                        if left then e.start,e.duration=GetTime()+left-duration,duration end
                    end
                end
            end
            return rows
        end
        local function debuffs(pool,parent,unit,rows,limit,x,y)
            local n=math.min(table.getn(rows),limit)
            for i=1,n do
                local e=rows[i]
                local btn=button(pool,i,parent,unit,e.slot,true,x+17*(i-1),y)
                btn.icon:SetTexture(e.tex)
                color(btn.border,e.kind)
                if e.count and e.count>1 then
                    btn.count:SetText(e.count>=100 and (BUFF_STACKS_OVERFLOW or "*") or e.count)
                    btn.count:Show()
                else btn.count:Hide() end
                if e.start then CooldownFrame_SetTimer(btn.cooldown,e.start,e.duration,1)
                else btn.cooldown:Hide() end
            end
            for i=n+1,table.getn(pool) do closeButton(pool[i]) end
            return n
        end

        local function popup(member,unit,rows)
            local panel=stock.panel
            local n=0
            if DFUI.tempDB.Auras.partyBuffs then
                local only=checked(SHOW_CASTABLE_BUFFS)
                local filtered=only and UnitBuff(unit,1,1)
                for slot=1,32 do
                    if n==16 or (only and not filtered) then break end
                    local tex=UnitBuff(unit,slot)
                    if not tex then break end
                    if not only or filtered==tex then
                        local btn=button(stock.buffs,n+1,panel,unit,slot,false,8+17*math.mod(n,8),-8-17*math.floor(n/8))
                        btn.icon:SetTexture(tex)
                        n=n+1
                        if only then filtered=UnitBuff(unit,n+1,1) end
                    end
                end
            end
            for i=n+1,table.getn(stock.buffs) do closeButton(stock.buffs[i]) end
            local h=math.ceil(n/8)
            local m=debuffs(stock.debuffs,panel,unit,rows,8,8,-8-h*17)
            if n+m==0 then panel:Hide() return end
            panel:SetWidth(15+17*math.min(8,math.max(m,n)))
            panel:SetHeight(15+17*(h+(m>0 and 1 or 0)))
            panel:ClearAllPoints()
            panel:SetPoint("TOPLEFT",member,"TOPLEFT",47,-25)
            panel:Show()
        end

        function stock.paint(idx)
            local member=_G["PartyMemberFrame"..idx]
            local unit=partyData[idx].unit
            local exists,guid=DFUI_Libs.libunitscan.UnitExists(unit)
            if not member or not exists or not UnitIsConnected(unit) then stock.hide(idx) return end
            local rows=DFUI.tempDB.Auras.partyDebuffs and collect(unit,guid) or {}
            local row=stock.rows[idx]
            if not row and rows[1] then
                -- Vanilla's OnUpdate hides its Status region every frame.
                -- Keep our status independent of that native countdown.
                row={status=member:CreateTexture(nil,"OVERLAY")}
                stock.rows[idx]=row
                row.status:SetTexture(DFUI.PartyArt.path.."frame.tga")
                row.status:SetTexCoord(1/256,121/256,116/256,165/256)
                row.status:SetWidth(120) row.status:SetHeight(49)
                row.status:SetPoint("TOPLEFT",member,"TOPLEFT",1,-2)
            end
            if row then
                debuffs(row,member,unit,rows,4,48,-43)
                if rows[1] then color(row.status,rows[1].kind) row.status:Show()
                else row.status:Hide() end
            end
            if stock.owner==idx then popup(member,unit,rows) end
        end

        function stock.attach(refresh)
            local function over(frame)
                return frame and frame:IsVisible() and MouseIsOver(frame)
            end
            local function leave()
                if stock.owner and not over(_G["PartyMemberFrame"..stock.owner]) and not over(stock.panel) then
                    stock.close()
                end
            end
            local function enter(idx)
                if not enabled() or DFUI.raidHidesParty or DFUI.editorHidesParty then return end
                if not stock.panel then
                    local panel=CreateFrame("Frame",nil,UIParent)
                    stock.panel=panel
                    panel:Hide()
                    panel:SetFrameStrata("TOOLTIP")
                    panel:SetClampedToScreen(true)
                    panel:EnableMouse(true)
                    panel:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",
                        edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=14,
                        insets={left=3,right=3,top=3,bottom=3}})
                    panel:SetBackdropColor(.035,.04,.055,.96)
                    panel:SetScript("OnUpdate",leave)
                end
                if stock.owner~=idx then stock.close() end
                stock.owner=idx
                refresh(idx)
            end
            local function attach(member,idx)
                HookScript(member,"OnEnter",function() enter(idx) end)
                HookScript(member,"OnLeave",leave)
                HookScript(member,"OnHide",function() if stock.owner==idx then stock.close() end end)
            end
            for i=1,4 do
                local member=_G["PartyMemberFrame"..i]
                if member then attach(member,i) end
            end
        end
    end

    local function PaintPartyAuras(index)
        if not index then
            for idx in pairs(pendingParty) do pendingParty[idx] = nil end
        end
        if DFUI.raidHidesParty or DFUI.editorHidesParty then
            if index then return end
            if not partyCleared then
                for idx = 1, 4 do
                    stock.hide(idx)
                    for i = 1, 16 do
                        if partyData[idx].buffs[i] and partyData[idx].buffs[i]:IsShown() then partyData[idx].buffs[i]:Hide() end
                        if partyData[idx].debuffs[i] and partyData[idx].debuffs[i]:IsShown() then partyData[idx].debuffs[i]:Hide() end
                    end
                end
                partyCleared=true
            end
            -- 原生图标可能被客户端或其他插件重新创建，仍逐次核对。
            HideBlizzardPartyAuras()
            return
        end
        partyCleared=nil

        if stock.enabled() then
            for idx=index or 1,index or 4 do
                local data=partyData[idx]
                if not data.stockMode then
                    for i=1,16 do
                        if data.buffs[i] then data.buffs[i]:Hide() end
                        if data.debuffs[i] then data.debuffs[i]:Hide() end
                    end
                    data.stockMode=true
                end
                stock.paint(idx)
            end
            HideBlizzardPartyAuras(index)
            return
        end

        local showBuffs = layout("partyBuffs")
        local showDebuffs = layout("partyDebuffs")
        local showBuffTimer = layout("partyShowBuffTimer")
        local showDebuffTimer = layout("partyShowDebuffTimer")
        local growRight = layout("partyGrowRight")
        if growRight == nil then growRight = true end
        local showSpiral = layout("partyShowSpiral")
        if showSpiral == nil then showSpiral = true end
        local sz = GetAuraSize("party")
        local sp = GetAuraSpacing("party")
        local pr = GetAurasPerRow("party")
        local tStyle = GetTimerStyle("party")
        local tSize = GetTimerFontSize("party")

        for idx = index or 1, index or 4 do
            if not partyAnchors[idx] then break end
            if partyData[idx].stockMode then
                stock.hide(idx)
                partyData[idx].stockMode=nil
            end

            -- 队伍变化后同一格可能换了人，同图标的光环不能沿用上一个人的计时
            local data = partyData[idx]
            local present, guid = DFUI_Libs.libunitscan.UnitExists(data.unit)
            local online=present and UnitIsConnected(data.unit)
            local member = online and (guid or UnitName(data.unit))
            if data.member ~= member then
                data.member = member
                resetBinding(data,not online)
            end

            local exists = (showBuffs or showDebuffs) and online
            if showBuffs and exists then
                UpdateBuffs(partyData[idx], partyAnchors[idx], "TOPLEFT", "TOPLEFT", 0, 0, growRight, showBuffTimer, sz, sp, pr, tStyle, tSize)
            else
                for i = 1, 16 do
                    if partyData[idx].buffs[i] and partyData[idx].buffs[i]:IsShown() then partyData[idx].buffs[i]:Hide() end
                end
            end

            local buffRows = showBuffs and CountVisibleBuffRows(partyData[idx], pr) or 0

            if showDebuffs and exists then
                UpdateDebuffs(partyData[idx], partyAnchors[idx], "TOPLEFT", "TOPLEFT", 0, -DebuffOffset(buffRows, sz, sp, partyData[idx]), growRight, 0, showDebuffTimer, sz, sp, pr, tStyle, tSize, showSpiral)
            else
                for i = 1, 16 do
                    if partyData[idx].debuffs[i] and partyData[idx].debuffs[i]:IsShown() then partyData[idx].debuffs[i]:Hide() end
                end
            end
        end
        HideBlizzardPartyAuras(index)
    end

    local paintingParty, FlushPartyAuras, eventFrame
    local function UpdatePartyAuras(index)
        if paintingParty then
            pendingParty[index or "all"] = true
            eventFrame:SetScript("OnUpdate", FlushPartyAuras)
            return
        end
        paintingParty = true
        local ok,err = pcall(PaintPartyAuras,index)
        paintingParty = nil
        if not ok then error(err,0) end
    end
    stock.attach(UpdatePartyAuras)

    -------------------------------------------------------------------
    -- Timer refresh via OnUpdate (timers tick down continuously)
    -------------------------------------------------------------------

    -- Helper: tick down timers on a set of buttons
    local function RefreshTimers(buttons, count, unit, isDebuff)
        for i = 1, (count or 16) do
            local btn = buttons[i]
            if btn and btn:IsShown() then
                -- 如果还没有 timerStart，尝试从 libdebuff 补充（仅 player/pet）
                if not btn.timerStart and isDebuff and libdebuff and (unit == "player" or unit == "pet") then
                    local _, _, _, _, _, dur, tl = libdebuff:UnitDebuff(unit, i)
                    if tl and tl > 0 then
                        btn.timerStart = GetTime() + tl - dur
                        btn.timerDuration = dur
                        btn.dfTimedEnd=nil
                        btn.timerStyle = btn.timerStyle or GetTimerStyle("target")
                    end
                end

                -- Fallback for player buffs/debuffs: use GetPlayerBuffTimeLeft via texture-matched index
                if not btn.timerStart and GetPlayerBuffTimeLeft and (unit == "player" or UnitIsUnit(unit, "player")) then
                    local filter = isDebuff and "HARMFUL" or "HELPFUL"
                    local tex = btn.icon and btn.icon:GetTexture()
                    local bIdx = FindPlayerBuffIndex(tex, filter)
                    if bIdx and bIdx >= 0 then
                        local tl = GetPlayerBuffTimeLeft(bIdx)
                        -- 先看剩余时间，无时长的光环就不用每次扫描提示框
                        if tl and tl > 0 and tl < PERMANENT_THRESHOLD and not IsPermanentPlayerBuff(bIdx) then
                            -- maxdurations 缓存获取真实总持续时间
                            local normTex = tex and NormalizeTexture(tex)
                            local dur = tl
                            if normTex then
                                if not maxdurations[normTex] or maxdurations[normTex] < tl then
                                    maxdurations[normTex] = tl
                                end
                                dur = maxdurations[normTex]
                            end
                            btn.timerStart = GetTime() + tl - dur
                            btn.timerDuration = dur
                            btn.dfTimedEnd=GetTime()+tl
                            btn.timerStyle = btn.timerStyle or GetTimerStyle(unit)
                        end
                    end
                end

                if DFUI.Motion then
                    local ends=btn.timerDuration and btn.timerStart and btn.timerStart+btn.timerDuration
                    local timed=ends and btn.dfTimedEnd and math.abs(ends-btn.dfTimedEnd)<.15
                    local left=timed and (ends-GetTime()) or nil
                    DFUI.Motion.expiry(btn,left,ends,unit=="player")
                    if unit=="player" then ApplyTimerColor(btn.timer,btn.timerStyle,left) end
                end
                if btn.timerDuration and btn.timerStart then
                    local remaining = btn.timerDuration - (GetTime() - btn.timerStart)
                    if remaining > 0 then
                        local newText = FormatTime(remaining, btn.timerStyle, true)
                        if btn.buffTimerSize then
                            DFUI.Typography.CombatFont(btn.timer, DFUI.Typography.face, DFUI.Typography.BuffTimerSize(btn.buffTimerSize, remaining))
                        elseif btn.debuffIndex and btn.timerSize then
                            local fitted
                            newText, fitted = DFUI.FitDebuffText(btn.timer, newText, btn:GetWidth(), DFUI.Typography.face, btn.timerSize, "OUTLINE")
                            DFUI.Typography.CombatFont(btn.timer, DFUI.Typography.face, math.max(5,fitted))
                        end
                        if btn._lastTimerText ~= newText then
                            btn.timer:SetText(newText)
                            btn._lastTimerText = newText
                        end
                        btn.timer:Show()
                    else
                        btn.timer:SetText("")
                        btn._lastTimerText = nil
                        btn.timer:Hide()
                        btn.timerStart = nil
                        btn.timerDuration = nil
                    end
                end
            end
        end
    end

    -- Cache timer settings to avoid repeated GetTempDB calls in OnUpdate
    local timerSettings = {
        playerBuffTimer = false, playerBuffs = false,
        playerDebuffTimer = false, playerDebuffs = false,
        targetBuffTimer = false, targetBuffs = false,
        targetDebuffTimer = false, targetDebuffs = false,
        petBuffTimer = false, petBuffs = false,
        petDebuffTimer = false, petDebuffs = false,
        partyBuffTimer = false, partyBuffs = false,
        partyDebuffTimer = false, partyDebuffs = false,
    }
    local function RefreshTimerSettings()
        timerSettings.playerBuffTimer = layout("playerShowBuffTimer")
        timerSettings.playerBuffs = layout("playerBuffs")
        timerSettings.playerDebuffTimer = layout("playerShowDebuffTimer")
        timerSettings.playerDebuffs = layout("playerDebuffs")
        timerSettings.targetBuffTimer = layout("targetShowBuffTimer")
        timerSettings.targetBuffs = layout("targetBuffs")
        timerSettings.targetDebuffTimer = layout("targetShowDebuffTimer")
        timerSettings.targetDebuffs = layout("targetDebuffs")
        timerSettings.petBuffTimer = layout("petShowBuffTimer")
        timerSettings.petBuffs = layout("petBuffs")
        timerSettings.petDebuffTimer = layout("petShowDebuffTimer")
        timerSettings.petDebuffs = layout("petDebuffs")
        timerSettings.partyBuffTimer = layout("partyShowBuffTimer")
        timerSettings.partyBuffs = layout("partyBuffs")
        timerSettings.partyDebuffTimer = layout("partyShowDebuffTimer")
        timerSettings.partyDebuffs = layout("partyDebuffs")
    end
    RefreshTimerSettings()

    local timerFrame = createRoot()
    timerFrame.elapsed = 0
    timerFrame.settingsElapsed = 0
    timerFrame:SetScript("OnUpdate", function()
        timerFrame.elapsed = timerFrame.elapsed + arg1
        if timerFrame.elapsed < 0.1 then return end
        timerFrame.elapsed = 0

        -- Refresh cached settings every ~2 seconds
        timerFrame.settingsElapsed = timerFrame.settingsElapsed + 0.1
        if timerFrame.settingsElapsed >= 2 then
            RefreshTimerSettings()
            timerFrame.settingsElapsed = 0
        end

        local ts = timerSettings
        -- Player
        if ts.playerBuffTimer and ts.playerBuffs then
            RefreshTimers(unitData.player.buffs, 16, "player", false)
        end
        if ts.playerDebuffTimer and ts.playerDebuffs then
            RefreshTimers(unitData.player.debuffs, 16, "player", true)
        end
        -- Target
        if UnitExists("target") then
            syncTargetAuraScale(unitData.target.container)
            if ts.targetBuffTimer and ts.targetBuffs then
                RefreshTimers(unitData.target.buffs, 16, "target", false)
            end
            if ts.targetDebuffTimer and ts.targetDebuffs then
                -- Combat events can correct a visible timer without another UNIT_AURA.
                if libdebuff.targetTimerChanged then UpdateTargetAuras() end
                RefreshTimers(unitData.target.debuffs, 16, "target", true)
            end
        end
        -- Pet
        if UnitExists("pet") then
            if ts.petBuffTimer and ts.petBuffs then
                RefreshTimers(unitData.pet.buffs, 16, "pet", false)
            end
            if ts.petDebuffTimer and ts.petDebuffs then
                RefreshTimers(unitData.pet.debuffs, 16, "pet", true)
            end
        end
        -- Party
        if DFUI.raidHidesParty or DFUI.editorHidesParty or stock.enabled() then return end
        for idx = 1, 4 do
            if UnitExists("party" .. idx) then
                if ts.partyBuffTimer and ts.partyBuffs then
                    RefreshTimers(partyData[idx].buffs, 16, "party" .. idx, false)
                end
                if ts.partyDebuffTimer and ts.partyDebuffs then
                    RefreshTimers(partyData[idx].debuffs, 16, "party" .. idx, true)
                end
            end
        end
    end)

    -------------------------------------------------------------------
    -- libdebuff delivers UNIT_AURA, target changes and world entry after
    -- refreshing the shared snapshot. This frame owns the other events.
    -------------------------------------------------------------------

    eventFrame = createRoot()
    eventFrame:RegisterEvent("PLAYER_AURAS_CHANGED")
    eventFrame:RegisterEvent("PLAYER_LEAVING_WORLD")
    eventFrame:RegisterEvent("UNIT_PET")
    eventFrame:RegisterEvent("PARTY_MEMBERS_CHANGED")
    eventFrame:RegisterEvent("PARTY_MEMBER_ENABLE")
    eventFrame:RegisterEvent("PARTY_MEMBER_DISABLE")
    eventFrame:RegisterEvent("RAID_ROSTER_UPDATE")

    local auraBatch = {}
    FlushPartyAuras = function()
        eventFrame:SetScript("OnUpdate", nil)
        if pendingParty.all then
            UpdatePartyAuras()
            return
        end
        -- Leave the queue empty for events raised by the paint itself.
        for i=1,4 do auraBatch[i],pendingParty[i]=pendingParty[i],nil end
        for idx=1,4 do
            if auraBatch[idx] then UpdatePartyAuras(idx) end
        end
    end

    local function SeedUnit(unit)
        local exists,guid = DFUI_Libs.libunitscan.UnitExists(unit)
        if exists and guid then SeedSnapshot(guid,unit) end
    end

    local function onAuraEvent()
        if event == "PLAYER_LEAVING_WORLD" then
            leavingWorld = true
            partyCleared=nil
            pendingLearn=nil
            auraDurations,auraSnapshots,textureSnapshots={},{},{}
            targetRevision=targetRevision+1
            resetBinding(unitData.target,true)
            resetBinding(unitData.player,true)
            resetBinding(unitData.pet,true)
            for i=1,4 do stock.hide(i) resetBinding(partyData[i],true) end
            eventFrame:SetScript("OnUpdate", nil)
            for idx in pairs(pendingParty) do pendingParty[idx] = nil end
            return
        end
        if event == "PLAYER_ENTERING_WORLD" then leavingWorld = nil end
        if leavingWorld then return end
        if event == "UNIT_AURA" then
            if arg1 == "player" then
                UpdatePlayerAuras()
            elseif arg1 == "target" then
                local g = DFUI_Libs.libunitscan:Guid("target")
                UpdateTargetAuras(false,g,SnapshotAndDetectNewAuras)
            elseif arg1 == "pet" then
                local g = DFUI_Libs.libunitscan:Guid("pet")
                if g then SnapshotAndDetectNewAuras(g, "pet") end
                UpdatePetAuras()
            elseif partyIndex[arg1] then
                -- Capture duration and draw the affected row in this event.
                local index = partyIndex[arg1]
                local g = DFUI_Libs.libunitscan:Guid(arg1)
                if g then SnapshotAndDetectNewAuras(g, arg1) end
                if not DFUI.raidHidesParty then
                    UpdatePartyAuras(index)
                end
            end
            -- A single event may be the only notification for both frames.
            -- A GUID already shares the freshly scanned rows. Stock tokens
            -- have separate snapshots and must bypass their time cache here.
            -- A mouseover, target-of-target or raid token can be the only
            -- source. Check just the player, pet and up to four party rows.
            local scanned
            if arg1 and arg1~="player" and arg1~="pet" and not partyIndex[arg1] then
                local unit
                if (timerSettings.playerBuffs or timerSettings.playerDebuffs) and UnitIsUnit(arg1,"player") then unit="player"
                elseif (timerSettings.petBuffs or timerSettings.petDebuffs) and UnitIsUnit(arg1,"pet") then unit="pet"
                elseif not DFUI.raidHidesParty and GetNumPartyMembers()>0 then
                    for i=1,4 do
                        local slot=partyData[i].unit
                        if UnitIsUnit(arg1,slot) then unit=slot break end
                    end
                end
                if unit then
                    local g,shared=syncAlias(libdebuff,unit,arg1)
                    if g and (not shared or arg1~="target") then
                        SnapshotAndDetectNewAuras(g,unit)
                        scanned=g
                    end
                    if unit=="player" then UpdatePlayerAuras()
                    elseif unit=="pet" then UpdatePetAuras()
                    else UpdatePartyAuras(partyIndex[unit]) end
                end
            end
            if arg1 and arg1~="target" and UnitIsUnit(arg1,"target") then
                local g,shared=syncAlias(libdebuff,"target",arg1)
                local detect=g and g~=scanned and (not shared or not partyIndex[arg1] and arg1~="pet")
                UpdateTargetAuras(false,detect and g,SnapshotAndDetectNewAuras)
            end
        elseif event == "PLAYER_AURAS_CHANGED" then
            local selected=UnitIsUnit("target","player")
            local guid=DFUI_Libs.libunitscan:Guid("player")
            if DFUI:GetTempDB("Auras","playerDebuffs") or (selected and guid) then
                libdebuff:Snapshot("player",guid,true)
            end
            UpdatePlayerAuras()
            if selected then
                syncAlias(libdebuff,"target","player")
                UpdateTargetAuras()
            end
        elseif event == "PLAYER_TARGET_CHANGED" then
            local g = DFUI_Libs.libunitscan:Guid("target")
            -- 新目标同一格可能是同图标的光环，增益和减益的计时都不能沿用
            unitData.target.offline=nil
            resetBinding(unitData.target)
            UpdateTargetAuras(false,g,SeedSnapshot)
        elseif event == "PLAYER_ENTERING_WORLD" or event == "PARTY_MEMBERS_CHANGED" then
            local entering = event == "PLAYER_ENTERING_WORLD"
            if entering then
                SeedUnit("player")
                SeedUnit("target")
                SeedUnit("pet")
            end
            for i = 1, 4 do SeedUnit(partyData[i].unit) end
            if entering then
                UpdatePlayerAuras()
                UpdateTargetAuras()
                UpdatePetAuras()
            else UpdateTargetAuras(true) end
            UpdatePartyAuras()
        elseif event == "UNIT_PET" then
            if arg1 and arg1~="player" and arg1~="pet" and not UnitIsUnit(arg1,"player") then return end
            resetBinding(unitData.pet,true)
            libdebuff:ForgetUnit("pet")
            SeedUnit("pet")
            UpdatePetAuras()
        elseif event == "PARTY_MEMBER_ENABLE" or event == "PARTY_MEMBER_DISABLE" then
            local index=partyIndex[arg1] or tonumber(arg1)
            if not partyData[index] then index=nil end
            for i=index or 1,index or 4 do
                local unit=partyData[i].unit
                local exists,g=DFUI_Libs.libunitscan.UnitExists(unit)
                local online=exists and UnitIsConnected(unit)
                if online then libdebuff:Snapshot(unit,g,true,true) end
                if UnitIsUnit(unit,"target") then
                    if online and not unitData.target.offline then syncAlias(libdebuff,"target",unit) end
                    UpdateTargetAuras()
                end
            end
            UpdatePartyAuras(index)
        elseif event == "RAID_ROSTER_UPDATE" then
            UpdateTargetAuras(true)
            UpdatePartyAuras()
        end
    end
    eventFrame:SetScript("OnEvent", onAuraEvent)

    -------------------------------------------------------------------
    -- Buff Bar (top-right player buffs/debuffs/weapons, replaces Blizzard BuffFrame)
    -------------------------------------------------------------------

    local buffBar = {}
    local watch=makeWatch()
    watch.duration=LookupDuration
    buffBar.buffFrame = nil
    buffBar.debuffFrame = nil
    buffBar.weaponFrame = nil
    buffBar.active = false

    local BB_WARNING_TIME = 90 -- 与无限的 BUFF_DURATION_WARNING_TIME 一致（秒）

    local function BB_GetSetting(key)
        return DFUI:GetTempDB("Auras", key)
    end

    -- BB_FormatTime / BB_FormatTimeHHMM removed (redundant wrappers)

    local function BB_CreateButton(parent, name, id, buffFilter)
        local size = BB_GetSetting("buffBarSize") or 25
        local btn = CreateFrame("Button", name, parent)
        btn:SetWidth(size)
        btn:SetHeight(size)
        btn:SetID(id)
        btn.buffFilter = buffFilter

        btn.icon = btn:CreateTexture(nil, "BORDER")
        btn.icon:SetAllPoints(btn)

        btn.border = btn:CreateTexture(nil, "OVERLAY")
        DFUI.StyleDebuffBorder(btn.border, btn)
        btn.border:Hide()

        btn.cooldown = CreateFrame("Model", nil, btn, "CooldownFrameTemplate")
        btn.cooldown:SetAllPoints(btn)
        btn.cooldown.noCooldownCount = true
        btn.cooldown:Hide()

        btn.count = btn:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.Apply(btn.count, "stack")
        btn.count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)

        btn.duration = btn:CreateFontString(nil, "OVERLAY")
        DFUI.Typography.CombatFont(btn.duration, DFUI.Typography.face, 10)
        btn.duration:SetTextColor(1, 1, 1, 1)

        return btn
    end

    local function BB_UpdateTimerPosition(btn)
        local inside = BB_GetSetting("buffBarTimerInside") and true or false
        if btn.timerInside == inside then return end
        btn.timerInside = inside
        btn.duration:ClearAllPoints()
        if inside then
            btn.duration:SetPoint("CENTER", btn, "CENTER", 0, 0)
        else
            btn.duration:SetPoint("TOP", btn, "BOTTOM", 0, 0)
        end
    end

    local function BB_UpdateBorder(btn)
        if btn.buffFilter == "HARMFUL" then
            if btn.buffIndex and btn.buffIndex >= 0 then
                local debuffType = GetPlayerBuffDispelType(btn.buffIndex)
                local color = DEBUFF_COLORS[debuffType] or DEBUFF_COLORS.none
                btn.border:SetVertexColor(color[1], color[2], color[3])
                btn.border:Show()
            else
                btn.border:Hide()
            end
        end
    end

    local function BB_UpdateCount(btn)
        if btn.buffIndex and btn.buffIndex >= 0 then
            local count = GetPlayerBuffApplications(btn.buffIndex)
            btn.aura.applications=count
            if count > 1 then
                if btn.lastApplications~=count then btn.count:SetText(count) end
                btn.lastApplications=count
                if not btn.count:IsShown() then btn.count:Show() end
                return
            end
        end
        if btn.count:IsShown() then btn.count:Hide() end
    end

    local function BB_DrawDuration(label, timeLeft, style, fontSize,player)
        DFUI.Typography.CombatFont(label, DFUI.Typography.face, fontSize)
        ApplyTimerColor(label,style,player and timeLeft)
        local text=FormatTime(timeLeft,style)
        if label.timerText~=text then
            label:SetText(text)
            label.timerText=text
        end
        if not label:IsShown() then label:Show() end
    end

    local function BB_UpdateDuration(btn, timeLeft)
        if btn.buffIndex and btn.buffIndex >= 0 then
            if btn.isPermanent then
                btn.duration:Hide()
                if btn.cooldown then btn.cooldown:Hide() end
                btn.cdTotalDur = nil
                return
            end
            if timeLeft and timeLeft > 0 and timeLeft < PERMANENT_THRESHOLD then
                local style = BB_GetSetting("buffBarTimerStyle") or "White + Red"
                local fontSize = BB_GetSetting("buffBarTimerFontSize") or 10
                if btn.buffFilter == "HELPFUL" then fontSize = DFUI.Typography.BuffTimerSize(fontSize, timeLeft) end
                BB_DrawDuration(btn.duration,timeLeft,style,fontSize,true)
                -- Spiral only for debuffs (HARMFUL), not buffs
                if btn.buffFilter == "HARMFUL" then
                    local showSpiral = BB_GetSetting("buffBarShowSpiral")
                    if showSpiral == nil then showSpiral = true end
                    if btn.cooldown then
                        if showSpiral then
                            if not btn.cdTotalDur or btn.cdTotalDur < timeLeft then
                                btn.cdTotalDur = timeLeft
                            end
                            local start = GetTime() + timeLeft - btn.cdTotalDur
                            CooldownFrame_SetTimer(btn.cooldown, start, btn.cdTotalDur, 1)
                        else
                            btn.cooldown:Hide()
                            btn.cdTotalDur = nil
                        end
                    end
                elseif btn.cooldown then
                    btn.cooldown:Hide()
                end
            else
                btn.duration:Hide()
                if btn.cooldown then btn.cooldown:Hide() end
                btn.cdTotalDur = nil
            end
        else
            btn.duration:Hide()
            if btn.cooldown then btn.cooldown:Hide() end
            btn.cdTotalDur = nil
        end
    end

    local function BB_UpdateButton(btn, aura)
        if not aura then
            if btn.buffIndex and GameTooltip:IsOwned(btn) then GameTooltip:Hide() end
            if not btn.buffIndex and not btn:IsShown() then return end
            btn.buffIndex, btn.cdTotalDur = nil, nil
            if DFUI.Motion then DFUI.Motion.stop(btn,"expiry") end
            btn:Hide()
            return
        end
        local changed = btn.buffIndex ~= aura.index or btn.texture ~= aura.texture
        btn.aura = aura
        btn.buffIndex, btn.texture, btn.isPermanent = aura.index, aura.texture, aura.permanent
        if changed then btn.icon:SetTexture(aura.texture) end
        if not btn:IsShown() then btn:Show() end
        if changed then
            btn.duration.timerText=nil
            btn.cdTotalDur = nil
            if GameTooltip:IsOwned(btn) then
                GameTooltip:SetPlayerBuff(btn.buffIndex)
                GameTooltip:Show()
                ApplyTooltipTalentFix()
            end
        end
        BB_UpdateBorder(btn)
        BB_UpdateCount(btn)
        BB_UpdateDuration(btn, aura.timeLeft)
        if DFUI.Motion then DFUI.Motion.expiry(btn,not aura.permanent and aura.timeLeft or nil,nil,true) end
        BB_UpdateTimerPosition(btn)
    end

    local function BB_UpdateWeaponButton(btn)
        local mh, mhtime, mhcharge, oh, ohtime, ohcharge = GetWeaponEnchantInfo()
        local id = btn:GetID()
        -- Icon
        local hasEnchant = (id == 1 and mh) or (id == 2 and oh)
        if hasEnchant then
            local slot = id == 1 and 16 or 17
            btn.icon:SetTexture(GetInventoryItemTexture("player", slot))
            btn:Show()
        else
            btn:Hide()
            btn.duration:Hide()
            btn.count:Hide()
            return
        end
        -- Count
        local count = (id == 1 and mhcharge) or (id == 2 and ohcharge) or 0
        if count > 1 then
            btn.count:SetText(count)
            btn.count:Show()
        else
            btn.count:Hide()
        end
        -- Duration
        local timeLeft = 0
        if id == 1 and mhtime then timeLeft = mhtime / 1000
        elseif id == 2 and ohtime then timeLeft = ohtime / 1000 end
        if timeLeft > 0 then
            local style = BB_GetSetting("buffBarTimerStyle") or "White + Red"
            local fontSize = BB_GetSetting("buffBarTimerFontSize") or 10
            BB_DrawDuration(btn.duration,timeLeft,style,fontSize)
        else
            btn.duration:Hide()
        end
        BB_UpdateTimerPosition(btn)
    end

    -- 同图标的增益靠到期时刻区分。容许 1 秒误差，避免把正常倒计时当成换了增益。
    local function BB_SameExpiry(expires, timeLeft)
        if not expires then return false end
        if expires == 0 or timeLeft <= 0 then return expires == 0 and timeLeft <= 0 end
        return math.abs(expires - GetTime() - timeLeft) <= 1
    end

    -- 增益栏每 0.1 秒才重画，点击时编号可能已指向后面的增益。
    -- 图标、到期时刻和名称都与画面一致才取消，否则等下次重画后由玩家再点。
    local function BB_CancelShown(btn,mouse)
        local pick=mouse=="LeftButton"
        if pick and (not IsAltKeyDown() or not BB_GetSetting("watchBars")) then return end
        local index, aura = btn.buffIndex, btn.aura
        if not index or index < 0 or not aura then return end
        if GetPlayerBuffTexture(index) == btn.texture and aura.index == index
            and BB_SameExpiry(aura.expires, GetPlayerBuffTimeLeft(index) or 0) then
            local _, name = IsPermanentPlayerBuff(index)
            if name and name ~= "" and name == aura.name then
                if pick then
                    if aura.timeLeft>0 then watch:Choose(name) end
                else CancelPlayerBuff(index) end
                return
            end
        end
        aura.expires = nil -- 下次重画时重新读取这一格
    end

    local function BB_CollectAuras(frame)
        -- 按原始槽位缓存永久状态，显示列表只存引用。过滤后仍用真实索引查看和取消增益。
        local visible, count, hideable = frame.visibleAuras, 0, 0
        frame.liveCount=0
        for slot = 0, 31 do
            local index, untilCancelled = GetPlayerBuff(slot, frame.buffFilter)
            if not index or index < 0 then break end
            frame.liveCount=slot+1
            local aura = frame.cache[slot]
            if not aura then
                aura = {slot = slot}
                frame.cache[slot] = aura
            end
            local texture = GetPlayerBuffTexture(index)
            local timeLeft = GetPlayerBuffTimeLeft(index) or 0
            if aura.index ~= index or aura.texture ~= texture or not BB_SameExpiry(aura.expires, timeLeft) then
                aura.index, aura.texture = index, texture
                aura.expires = timeLeft > 0 and GetTime() + timeLeft or 0
                aura.knownPermanent, aura.name = IsPermanentPlayerBuff(index)
            end
            aura.permanent = untilCancelled == 1 or aura.knownPermanent
            aura.timeLeft, aura.applications = timeLeft, nil
            local long = frame.buffFilter == "HELPFUL" and
                (aura.permanent or aura.timeLeft <= 0 or aura.timeLeft > BB_WARNING_TIME)
            if long then hideable = hideable + 1 end
            if not (long and frame.collapsed) then
                count = count + 1
                visible[count] = aura
            end
        end
        for i = table.getn(visible), count + 1, -1 do visible[i] = nil end
        local order = BB_GetSetting("buffBarSortOrder") or "Default"
        if order ~= "Default" then
            table.sort(visible, function(a, b)
                if a.timeLeft == b.timeLeft then return a.slot < b.slot end
                if order == "Duration ascending" then return a.timeLeft < b.timeLeft end
                return a.timeLeft > b.timeLeft
            end)
        end
        return count, hideable
    end

    local function BB_UpdateLayout(frame, buttons, perRow)
        local total = table.getn(buttons)
        local cols = perRow
        local rows = math.ceil(total / cols)
        local size = frame.hudIcon or BB_GetSetting("buffBarSize") or 25
        local gap = frame.hudGap or BB_GetSetting("buffBarSpacing") or 5

        local slotIndex = 1
        for row = 0, rows - 1 do
            for col = 0, cols - 1 do
                if slotIndex <= total then
                    local btn = buttons[slotIndex]
                    btn:ClearAllPoints()
                    btn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -(col * (size + gap)), -(row * (size + gap)))
                    btn:SetWidth(size)
                    btn:SetHeight(size)
                    slotIndex = slotIndex + 1
                end
            end
        end

        frame:SetWidth(cols * size + (cols - 1) * gap)
        -- 按本次需要的槽位计算高度，已回收的额外按钮不占行。
        if frame.layoutSlots then rows = math.ceil(frame.layoutSlots / cols) end
        frame:SetHeight(rows * size + (rows - 1) * gap)
        if frame.toggle then
            frame.toggle:ClearAllPoints()
            frame.toggle:SetPoint("LEFT", frame, "TOPRIGHT", 0, -size / 2)
            frame.toggle:SetHeight(size)
            frame.toggle:SetWidth(size / 2)
            frame.toggle.arrow:SetWidth(size * 10 / 30)
            frame.toggle.arrow:SetHeight(size * 16 / 30)
        end
    end

    local function BB_EnsureButtons(frame, count)
        for i = table.getn(frame.buttons) + 1, count do
            local btn = BB_CreateButton(frame, frame:GetName() .. i, i - 1, frame.buffFilter)
            btn:RegisterForClicks("RightButtonUp")
            if frame.buffFilter=="HELPFUL" and BB_GetSetting("watchBars") then
                btn:RegisterForClicks("LeftButtonUp","RightButtonUp")
            end
            btn:SetScript("OnClick", function() BB_CancelShown(this,arg1) end)
            DFUI.GuardPanelPress(btn, function(b)
                local aura = b.buffIndex and b.aura
                if aura then return b.buffIndex, b.texture, aura.name, aura.expires end
            end)
            btn:SetScript("OnEnter", function()
                if this.buffIndex and this.buffIndex >= 0 then
                    GameTooltip:SetOwner(this, "ANCHOR_BOTTOMRIGHT")
                    GameTooltip:SetPlayerBuff(this.buffIndex)
                    if frame.buffFilter=="HELPFUL" and BB_GetSetting("watchBars") then
                        GameTooltip:AddLine(DFUI.L("Alt 左键切换追踪"),1,.82,0)
                    end
                    GameTooltip:Show()
                    ApplyTooltipTalentFix()
                end
            end)
            btn:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)
            frame.buttons[i] = btn
        end
    end

    local function BB_UpdateBuffFrame(frame, perRow)
        local count, hideable = BB_CollectAuras(frame)
        local slots = math.max(frame.baseSlots, count)
        if frame.hudLimit then slots=math.min(slots,frame.hudLimit) end
        if perRow or slots ~= frame.layoutSlots then
            BB_EnsureButtons(frame, slots)
            frame.layoutSlots = slots
            BB_UpdateLayout(frame, frame.buttons, frame.hudPer or perRow or BB_GetSetting("buffBarPerRow") or 8)
        end
        for i, btn in ipairs(frame.buttons) do BB_UpdateButton(btn, i<=slots and frame.visibleAuras[i] or nil) end
        if frame.toggle and BB_GetSetting("watchBars") then watch:Update(frame) end
        if frame.toggle then
            if hideable > 0 or frame.collapsed then
                if not frame.toggle:IsShown() then frame.toggle:Show() end
            elseif frame.toggle:IsShown() then frame.toggle:Hide() end
        end
    end

    local function BB_CreateToggle(frame)
        local toggle = CreateFrame("Button", "DFUI_BuffBar_Toggle", frame)
        frame.toggle = toggle
        toggle:RegisterForClicks("LeftButtonUp")
        -- 10.1 BuffFrame.xml: bag-arrow (2x), 10x16 inside a 15x30 button.
        local atlas = DFUI:GetInfoOrCons("tex").."bags\\bagslots2x.blp"
        local arrow = toggle:CreateTexture(nil, "ARTWORK")
        toggle.arrow = arrow
        arrow:SetTexture(atlas)
        arrow:SetPoint("CENTER", toggle, "CENTER", 0, 0)
        local highlight = toggle:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetTexture(atlas)
        highlight:SetAllPoints(arrow)
        highlight:SetBlendMode("ADD")
        highlight:SetAlpha(.4)
        local function updateArrow()
            local l, r, t, b = 484/512, 504/512, 1/128, 33/128
            if not frame.collapsed then l, r, t, b = r, l, b, t end
            arrow:SetTexCoord(l, r, t, b)
            highlight:SetTexCoord(l, r, t, b)
        end
        local function tooltip()
            GameTooltip:SetOwner(toggle, "ANCHOR_BOTTOMLEFT")
            GameTooltip:SetText(frame.collapsed and DFUI.L("展开全部增益") or DFUI.L("收起长期增益"))
            GameTooltip:AddLine(string.format(DFUI.L("收起后保留剩余 %d 秒以内的增益和所有减益。"),BB_WARNING_TIME), 1, 1, 1)
            GameTooltip:Show()
        end
        toggle:SetScript("OnEnter", tooltip)
        toggle:SetScript("OnLeave", function() GameTooltip:Hide() end)
        toggle:SetScript("OnClick", function()
            frame.collapsed = not frame.collapsed
            updateArrow()
            BB_UpdateBuffFrame(frame)
            if GameTooltip:IsOwned(toggle) then tooltip() end
        end)
        updateArrow()
    end

    local function BB_CreateBuffFrame(name, count, buffFilter, perRow)
        local frame = createRoot(name,UIParent)
        frame.buttons, frame.cache, frame.visibleAuras = {}, {}, {}
        frame.buffFilter, frame.baseSlots = buffFilter, count
        frame:SetFrameStrata("LOW")
        if buffFilter == "HELPFUL" then BB_CreateToggle(frame) end

        frame.tick = 0
        frame:SetScript("OnUpdate", function()
            if not frame:IsShown() then return end
            if frame.tick > GetTime() then return else frame.tick = GetTime() + 0.1 end
            BB_UpdateBuffFrame(frame)
        end)

        BB_UpdateBuffFrame(frame, perRow)

        return frame
    end

    local function BB_CreateWeaponFrame(name, perRow)
        local frame = createRoot(name,UIParent)
        frame.buttons = {}
        frame:SetFrameStrata("LOW")

        for i = 1, 2 do
            local btn = BB_CreateButton(frame, name .. i, i, nil)
            btn:RegisterForClicks("RightButtonUp")
            btn:SetScript("OnClick", function()
                if CancelItemTempEnchantment then
                    CancelItemTempEnchantment(this:GetID())
                end
            end)
            btn:SetScript("OnEnter", function()
                local slot = this:GetID() == 1 and 16 or 17
                GameTooltip:SetOwner(this, "ANCHOR_BOTTOMRIGHT")
                GameTooltip:SetInventoryItem("player", slot)
            end)
            btn:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)
            BB_UpdateWeaponButton(btn)
            frame.buttons[i] = btn
        end

        frame.tick = 0
        frame:SetScript("OnUpdate", function()
            if not frame:IsShown() then return end
            if frame.tick > GetTime() then return else frame.tick = GetTime() + 0.1 end
            for _, btn in pairs(frame.buttons) do
                BB_UpdateWeaponButton(btn)
            end
        end)

        BB_UpdateLayout(frame, frame.buttons, perRow)

        return frame
    end

    -- Buff bar frames use DFUI's Ctrl+Alt+Shift drag system via frames.lua
    -- (added to framesToMakeMovable list there)

    local function BB_Init()
        if buffBar.active then return end

        local mode = BB_GetSetting("buffBarMode") or "Buff Bar"
        if mode == "Default" then
            -- Restore default BuffFrame
            if BuffFrame then
                BuffFrame:Show()
                BuffFrame:SetAlpha(1)
            end
            if TemporaryEnchantFrame then
                TemporaryEnchantFrame:Show()
                TemporaryEnchantFrame:SetAlpha(1)
            end
            return
        elseif mode == "Disabled" then
            -- Kill Blizzard's and don't create ours
            if BuffFrame then
                BuffFrame:Hide()
                BuffFrame:UnregisterAllEvents()
            end
            if TemporaryEnchantFrame then
                TemporaryEnchantFrame:Hide()
                TemporaryEnchantFrame:UnregisterAllEvents()
            end
            return
        end

        local perRow = BB_GetSetting("buffBarPerRow") or 8
        local frameSpacing = BB_GetSetting("buffBarFrameSpacing") or 15

        buffBar.buffFrame = BB_CreateBuffFrame("DFUI_BuffBar_Buffs", 16, "HELPFUL", perRow)
        buffBar.buffFrame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -255, -20)

        buffBar.debuffFrame = BB_CreateBuffFrame("DFUI_BuffBar_Debuffs", 16, "HARMFUL", perRow)
        buffBar.debuffFrame:SetPoint("TOPRIGHT", buffBar.buffFrame, "BOTTOMRIGHT", 0, -frameSpacing)

        buffBar.weaponFrame = BB_CreateWeaponFrame("DFUI_BuffBar_Weapons", 2)
        buffBar.weaponFrame:SetPoint("TOPRIGHT", buffBar.debuffFrame, "BOTTOMRIGHT", 0, -frameSpacing)

        if not (BB_GetSetting("buffBarShowBuffs") == true or BB_GetSetting("buffBarShowBuffs") == nil) then
            buffBar.buffFrame:Hide()
        end
        if not BB_GetSetting("buffBarShowDebuffs") then
            buffBar.debuffFrame:Hide()
        end
        if not BB_GetSetting("buffBarShowWeapons") then
            buffBar.weaponFrame:Hide()
        end

        buffBar.active = true
    end

    local function placeDebuffs(spacing)
        local f=buffBar.debuffFrame
        local k=DFUI:UIParentToFrameScale(f)
        spacing=spacing or BB_GetSetting("buffBarFrameSpacing") or 15
        f:ClearAllPoints()
        f:SetPoint("TOPRIGHT",buffBar.buffFrame,"BOTTOMRIGHT",(f.hudX or 0)*k,(f.hudY or 0)*k-spacing/(f.hudScale or 1))
    end
    local function placeWeapons(spacing)
        local f=buffBar.weaponFrame
        local k=DFUI:UIParentToFrameScale(f)
        spacing=spacing or BB_GetSetting("buffBarFrameSpacing") or 15
        f:ClearAllPoints()
        f:SetPoint("TOPRIGHT",buffBar.debuffFrame,"BOTTOMRIGHT",(f.hudX or 0)*k,(f.hudY or 0)*k-spacing/(f.hudScale or 1))
    end
    local function BB_Refresh()
        if not buffBar.active then return end
        local perRow = BB_GetSetting("buffBarPerRow") or 8

        if buffBar.buffFrame then
            BB_UpdateBuffFrame(buffBar.buffFrame, perRow)
        end
        if buffBar.debuffFrame then
            BB_UpdateBuffFrame(buffBar.debuffFrame, perRow)
        end
        if buffBar.weaponFrame then
            BB_UpdateLayout(buffBar.weaponFrame, buffBar.weaponFrame.buttons, 2)
            for _, btn in pairs(buffBar.weaponFrame.buttons) do BB_UpdateWeaponButton(btn) end
        end

        -- Update section spacing
        local spacing=BB_GetSetting("buffBarFrameSpacing") or 15
        if buffBar.debuffFrame then placeDebuffs(spacing) end
        if buffBar.weaponFrame then placeWeapons(spacing) end
    end

    -------------------------------------------------------------------
    -- Callbacks for config changes
    -------------------------------------------------------------------

    local callbacks = {}

    -- NewCallbacks immediately replays every setting. The settings table is
    -- already complete, so paint each group once after positioning its anchors.
    local registering = true
    local function bindUnit(prefix, refresh)
        local function redraw()
            if not registering then refresh() end
        end
        local function timers()
            if registering then return end
            RefreshTimerSettings()
            refresh()
        end
        callbacks[prefix.."Buffs"] = timers
        callbacks[prefix.."Debuffs"] = timers
        callbacks[prefix.."ShowBuffTimer"] = timers
        callbacks[prefix.."ShowDebuffTimer"] = timers
        callbacks[prefix.."AuraSize"] = redraw
        callbacks[prefix.."AuraSpacing"] = redraw
        callbacks[prefix.."AurasPerRow"] = redraw
        callbacks[prefix.."GrowRight"] = redraw
        callbacks[prefix.."TimerFontSize"] = redraw
        callbacks[prefix.."TimerStyle"] = redraw
        callbacks[prefix.."ShowSpiral"] = redraw
    end
    bindUnit("player", UpdatePlayerAuras)
    bindUnit("target", UpdateTargetAuras)
    bindUnit("pet", UpdatePetAuras)
    bindUnit("party", UpdatePartyAuras)
    callbacks.partyEnhanced=function() if not registering then UpdatePartyAuras() end end
    -- Buff Bar callbacks
    callbacks.watchBars=function(on)
        watch.nextCheck=nil
        if watch.frame then watch.frame:Hide() end
        if not buffBar.buffFrame then return end
        for _,b in ipairs(buffBar.buffFrame.buttons) do
            if on then b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            else b:RegisterForClicks("RightButtonUp") end
        end
    end
    callbacks.buffBarShowBuffs = function(val)
        if buffBar.buffFrame then
            if val then buffBar.buffFrame:Show() else buffBar.buffFrame:Hide() end
        end
    end
    callbacks.buffBarShowDebuffs = function(val)
        if buffBar.debuffFrame then
            if val then buffBar.debuffFrame:Show() else buffBar.debuffFrame:Hide() end
        end
    end
    callbacks.buffBarShowWeapons = function(val)
        if buffBar.weaponFrame then
            if val then buffBar.weaponFrame:Show() else buffBar.weaponFrame:Hide() end
        end
    end
    local function refreshBar()
        if not registering then BB_Refresh() end
    end
    callbacks.buffBarSize = refreshBar
    callbacks.buffBarPerRow = refreshBar
    callbacks.buffBarSpacing = refreshBar
    callbacks.buffBarFrameSpacing = refreshBar
    callbacks.buffBarTimerInside = refreshBar
    callbacks.buffBarTimerFontSize = refreshBar
    callbacks.buffBarTimerStyle = refreshBar
    callbacks.buffBarSortOrder = refreshBar
    callbacks.buffBarShowSpiral = refreshBar

    -- 光环位置偏移 callbacks
    local function positionUnit(prefix)
        local x,y=layout(prefix.."AuraX"),layout(prefix.."AuraY")
        if prefix=="player" then RepositionAnchor(playerAnchor,PlayerFrame,"TOPLEFT","TOPLEFT",x,y)
        elseif prefix=="target" then RepositionAnchor(targetAnchor,TargetFrame,"TOPRIGHT","TOPRIGHT",x,y)
        elseif prefix=="pet" then RepositionAnchor(petAnchor,PetFrame,"TOPLEFT","BOTTOMLEFT",x,y)
        else PositionPartyAnchors() end
    end
    local refreshUnit={player=UpdatePlayerAuras,target=UpdateTargetAuras,pet=UpdatePetAuras,party=UpdatePartyAuras}
    for _,unit in ipairs({"player","target","pet"}) do
        local prefix=unit
        callbacks[prefix.."AuraX"]=function() positionUnit(prefix) end
        callbacks[prefix.."AuraY"]=callbacks[prefix.."AuraX"]
    end
    callbacks.partyAuraX = function() if not registering then PositionPartyAnchors() end end
    callbacks.partyAuraY = callbacks.partyAuraX

    -- Anchors already use the saved offsets. A failed first scan must not
    -- leave callbacks, CastSpell hooks or an active collector behind.
    UpdatePlayerAuras()
    UpdateTargetAuras()
    UpdatePetAuras()
    UpdatePartyAuras()
    DFUI:NewCallbacks("Auras", callbacks)
    registering = false
    libdebuff:Start()
    takeUnitAuras()
    DFUI_Libs.libcast:Listen(onCast)
    libdebuff.onAuraUpdate=onAuraEvent
    libdebuff.onCastReverted=onCastReverted
    libdebuff.onExactAura=trackExact
    DFUI.RefreshTargetAuras=UpdateTargetAuras
    DFUI.RefreshPartyAuras=UpdatePartyAuras
    if DFUI.hudParts then
        local function bind(prefix,parent,title,harmful)
            local party=prefix=="party"
            local data=party and partyData[1] or unitData[prefix]
            local group=harmful and "debuff" or "buff"
            local buttons=data[group.."s"]
            local point=prefix=="target" and "TOPRIGHT" or "TOPLEFT"
            local label=harmful and "减益" or "增益"
            local function gap() return GetAuraSpacing(prefix) end
            local function per() return GetAurasPerRow(prefix) end
            local function count()
                local n=0
                for _,b in ipairs(buttons) do if b:IsVisible() then n=n+1 end end
                return n
            end
            local function grid(v)
                local n=count()
                local reverse=layout(prefix.."GrowRight")==false
                return n>0 and n or math.min(6,v.limit or 16),v.per or per(),GetAuraSize(prefix)*v.scale,v.gap or gap(),reverse
            end
            local function offset(v)
                if not harmful or v.x~=0 or v.y~=0 then return 0 end
                local rows=CountVisibleBuffRows(data,per())
                if rows==0 and count()==0 then
                    local b=data.buffHUD
                    rows=math.ceil(math.min(6,b and b.limit or 16)/(b and b.per or per()))
                end
                return -DebuffOffset(rows,GetAuraSize(prefix),gap(),data)
            end
            local key="Auras."..prefix
            local visible=key..(harmful and "Debuffs" or "Buffs")
            local timer=key..(harmful and "ShowDebuffTimer" or "ShowBuffTimer")
            DFUI.hudParts:Bind({
                id=prefix..(harmful and "Debuffs" or "Buffs"),category=4,parent=parent,
                title=DFUI.L(title).." · "..DFUI.L(label),short=label,page=visible,enhanced=party,
                settings=(party and "Auras.partyEnhanced " or "")..visible.." "..timer.." "..key.."TimerStyle "..key.."TimerFontSize "..key.."ShowSpiral",
                fields={{"gap","图标间距",gap,0,24},{"per","每行图标数",per,1,16},{"limit","显示上限",16,1,16}},
                live=function() return count()>0 end,grid=grid,baseline=offset,
                timer=function(get)
                    if get(timer) then return get(key.."TimerStyle"),get(key.."TimerFontSize") end
                end,
                texture=harmful and "Interface\\Icons\\Spell_Shadow_ShadowWordPain" or "Interface\\Icons\\Spell_Holy_WordFortitude",
                icons=function(a,get,z) return get("limit"),get("per"),GetAuraSize(prefix)*z,get("gap") end,
                apply=function(x,y,s,v)
                    if party then
                        for i=1,4 do partyData[i][group.."HUD"]=v end
                    else data[group.."HUD"]=v end
                    refreshUnit[prefix]()
                end,
                rect=function(v,selected,a)
                    local anchor=party and partyAnchors[1] or prefix=="target" and targetAnchor or prefix=="pet" and petAnchor or playerAnchor
                    local y=v.y+offset(v)-(prefix=="target" and DFUI.targetCastSpace or 0)
                    return DFUI.hudParts:GridRect(a,v,anchor,point,point,v.x,y)
                end})
        end
        for _,harmful in ipairs({false,true}) do
            bind("player","PlayerFrame","玩家框体",harmful)
            bind("target","TargetFrame","目标框体",harmful)
            bind("pet","PetFrame","宠物框体",harmful)
            if partyAnchors[1] then bind("party","PartyMemberFrame1","小队框体",harmful) end
        end
    end
    function DFUI:PreviewAuraLayout(values)
        local previous=draft
        draft=values
        if not draft and not previous then return end
        for prefix,refresh in pairs(refreshUnit) do
            local function changed(field)
                local key=prefix..field
                local a,b
                if previous then a=previous[key] end
                if draft then b=draft[key] end
                return a~=b
            end
            if changed("AuraX") or changed("AuraY") then positionUnit(prefix) end
            if changed("AuraSize") or changed("AuraSpacing") or changed("AurasPerRow") or changed("GrowRight")
                or changed("Buffs") or changed("Debuffs") or changed("ShowBuffTimer") or changed("ShowDebuffTimer")
                or changed("ShowSpiral") or changed("TimerFontSize") or changed("TimerStyle") or changed("Enhanced") then
                refresh()
            end
        end
    end

    -- The independent top-right rows must finish their first paint before
    -- taking either stock bar away. Failure here must not disable unit auras.
    roots={}
    local ok,err=pcall(function()
        BB_Init()
        BB_Refresh()
    end)
    if not ok then
        discard(roots)
        buffBar={}
        DFUI:ReportError("Auras/BuffBar",err)
    elseif buffBar.active then
        HookScript(buffBar.buffFrame,"OnHide",function()
            if watch.frame then watch.frame:Hide() watch.nextCheck=nil end
        end)
        DFUI.Tweaks:RegisterCommand("/dfbuff","DFUIWATCHBUFF",function(msg)
            if msg=="clear" then watch:Choose(nil) return end
            watch:Read(DFUI.tempDB.Auras)
            local names={}
            for _,item in ipairs(watch.entries) do table.insert(names,item.name) end
            DEFAULT_CHAT_FRAME:AddMessage(DFUI.L("重要增益条").."  "..table.concat(names," / ").."  "..DFUI.L("Alt 左键切换追踪"))
        end,true)
        if DFUI.hudParts then
            local f=buffBar.weaponFrame
            local function per() return BB_GetSetting("buffBarPerRow") or 8 end
            local function icon() return BB_GetSetting("buffBarSize") or 25 end
            local function gap() return BB_GetSetting("buffBarSpacing") or 5 end
            local deb=buffBar.debuffFrame
            DFUI.hudParts:Bind({id="DFUI_BuffBar_Buffs",root=true,label="独立增益栏",
                fields={{"limit","显示上限",32,1,32}},
                apply=function(x,y,z,v)
                    buffBar.buffFrame.hudLimit=v.limit
                    BB_UpdateBuffFrame(buffBar.buffFrame,per())
                end})
            DFUI.hudParts:Bind({id="BuffBarDebuffs",short="减益",title=DFUI.L("独立增益栏").." · "..DFUI.L("减益"),
                category=6,parent="DFUI_BuffBar_Buffs",page="Auras.buffBarShowDebuffs",
                settings="Auras.buffBarShowDebuffs Auras.buffBarTimerFontSize Auras.buffBarShowSpiral",
                fields={{"gap","图标间距",gap,0,24},{"per","每行图标数",per,1,16},{"limit","显示上限",32,1,32}},
                texture="Interface\\Icons\\Spell_Shadow_ShadowWordPain",
                icons=function(a,get,z) return get("limit"),get("per"),icon()*z,get("gap") end,
                live=function() return deb.buttons[1]:IsVisible() end,
                grid=function(v)
                    local k=DFUI:UIParentToFrameScale(deb)
                    local count=table.getn(deb.visibleAuras)
                    return math.min(v.limit or 32,count>0 and count or 6),v.per or per(),icon()/k,(v.gap or gap())/k,true
                end,
                apply=function(x,y,z,v)
                    deb.hudX,deb.hudY,deb.hudScale=x,y,z
                    deb.hudLimit,deb.hudPer,deb.hudGap=v.limit,v.per,v.gap
                    deb.hudDetached=x~=0 or y~=0 or z~=1 or v.gap or v.per or v.limit
                    deb:SetScale(buffBar.buffFrame:GetScale()*z)
                    BB_UpdateBuffFrame(deb,per())
                    placeDebuffs()
                end,
                rect=function(v,selected,a)
                    return DFUI.hudParts:GridRect(a,v,deb,"TOPRIGHT","TOPRIGHT",0,0)
                end})
            DFUI.hudParts:Bind({id="WeaponEnchants",label="临时附魔",category=4,parent="DFUI_BuffBar_Buffs",
                page="Auras.buffBarShowWeapons",settings="Auras.buffBarShowWeapons",
                fields={{"icon","图标大小",icon,8,64},{"gap","图标间距",gap,0,24}},
                texture="Interface\\Icons\\INV_Weapon_ShortBlade_05",
                icons=function(a,get,z) return 2,2,get("icon")*z,get("gap")*z end,
                live=function() return f.buttons[1]:IsVisible() or f.buttons[2]:IsVisible() end,
                grid=function(v)
                    local k=DFUI:UIParentToFrameScale(f)
                    return 2,2,(v.icon or icon())/k,(v.gap or gap())/k,true
                end,
                apply=function(x,y,z,v)
                    f.hudX,f.hudY,f.hudScale,f.hudGap,f.hudIcon=x,y,z,v.gap,v.icon
                    f.hudDetached=x~=0 or y~=0 or z~=1 or v.gap or v.icon
                    f:SetScale(buffBar.buffFrame:GetScale()*z)
                    BB_UpdateLayout(f,f.buttons,2)
                    placeWeapons()
                end,
                rect=function(v,selected,a)
                    return DFUI.hudParts:GridRect(a,v,f,"TOPRIGHT","TOPRIGHT",0,0)
                end})
        end
        if BuffFrame then
            BuffFrame:Hide()
            BuffFrame:UnregisterAllEvents()
            BuffFrame:SetScript("OnUpdate", nil)
            BuffFrame:SetScript("OnEvent", nil)
            BuffFrame:SetScript("OnShow", function() this:Hide() end)
        end
        if TemporaryEnchantFrame then
            TemporaryEnchantFrame:Hide()
            TemporaryEnchantFrame:UnregisterAllEvents()
            TemporaryEnchantFrame:SetScript("OnUpdate", nil)
            TemporaryEnchantFrame:SetScript("OnShow", function() this:Hide() end)
        end
    end
    roots=nil
end

DFUI:NewMod("Auras", 2, function()
    local roots={}
    setfenv(buildAuras,DFUI:GetEnv())
    local ok,err=pcall(buildAuras,roots)
    if not ok then
        discard(roots)
        error(err,0)
    end
end)

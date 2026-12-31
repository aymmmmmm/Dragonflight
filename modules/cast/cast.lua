DFUI:NewDefaults("Cast", {
    enabled = {true},
    showPushback = {false,"checkbox",nil,nil,"施法条基础",16,"受击延迟","施法时累计显示受击增加的秒数，空间不足时隐藏。"},
    castDarkMode = {0, "slider", {0, 1, 0.1}, nil, "外观", 1, "调整深色模式强度", "读条填充颜色不变。攻击计时条使用相同的边框与底色。"},
    castColor = {{0.9, 0.9, 0.9}, "colour", nil, nil, "外观", 2, "更改施法条颜色", "读条填充颜色不变。攻击计时条使用相同的边框与底色。"},
    setFillDirection = {"left", "dropdown", {"left", "right", "center"}, nil, "施法条基础", 3, "设置填充方向", nil, nil},
    showShadow = {true, "checkbox", nil, nil, "施法条基础", 4, "显示施法条下方的阴影", nil, nil},
    barWidth = {200, "slider", {120, 350, 1}, nil, "施法条基础", 5, "更改施法条宽度", nil, nil},
    barHeight = {16, "slider", {10, 30, 1}, nil, "施法条基础", 6, "更改施法条高度", nil, nil},
    castFont = {"BigNoodleTitling", "dropdown", {
        "FRIZQT__.TTF",
        "Expressway",
        "Homespun",
        "Hooge",
        "Myriad-Pro",
        "Prototype",
        "PT-Sans-Narrow-Bold",
        "PT-Sans-Narrow-Regular",
        "RobotoMono",
        "BigNoodleTitling",
        "Continuum",
        "DieDieDie"
    }, nil, "文字设置", 7, "更改施法条使用的字体", nil, nil},
    showTime = {true, "checkbox", nil, nil, "文字设置", 8, "显示施法时间", nil, nil},
    showSpell = {true, "checkbox", nil, nil, "文字设置", 9, "显示法术名称文字", nil, nil},
    showIcon = {true, "checkbox", nil, nil, "文字设置", 10, "显示施法法术图标", "从法术书或最近使用的同名动作获取图标", nil},
    fontSize = {12, "slider", {5, 25, 1}, nil, "文字设置", 11, "更改施法条字体大小", nil, nil},
    textAlign = {"LEFT", "dropdown", {"LEFT", "CENTER", "RIGHT"}, nil, "文字设置", 12, "更改法术文字对齐方式", nil, nil},
    spellX = {5, "slider", {-100, 300, 1}, nil, "文字设置", 13, "更改法术名称X偏移", nil, nil},
    timeX = {-5, "slider", {-300, 100, 1}, nil, "文字设置", 14, "更改施法时间X偏移", nil, nil},
    fontY = {-16, "slider", {-40, 40, 1}, nil, "文字设置", 15, "更改施法条字体Y偏移", nil, nil},
})

function DFUI.CastTextBounds(db,font,last)
    local w = db.barWidth
    local reserve = math.ceil(math.max(DFUI.MeasureWidth("888", font),
        DFUI.MeasureWidth("8.8", font), DFUI.MeasureWidth(last, font))) + 2
    local right = w + db.timeX
    -- 偏移相互冲突时保留最小可读宽度，保留用户的原始配置。
    local minWidth = db.fontSize + 2
    if db.showSpell then right = math.max(right, reserve + 6 + minWidth) end
    local stop = db.showTime and math.min(w - 5, right - reserve - 6) or (w - 5)
    local start = math.min(db.spellX, stop - minWidth)
    return w,reserve,right,start,stop
end

local function newCastBar(sample)
    local string = string
    local FAILED = FAILED
    local GetTime = GetTime
    local INTERRUPTED = INTERRUPTED

    local Setup = {
        frame       = nil,
        barTexture  = nil,
        spark       = nil,
        spark2      = nil,  -- for the center mode
        flashTex    = nil,
        backdrop    = nil,
        borderframe = nil,
        dropshadow  = nil,
        text        = nil,
        timeText    = nil,

        config = {
            width            = 200,
            height           = 16,
            bgTexture        = DFUI:GetInfoOrCons("tex").."castbar\\CastingBarBackground.blp",
            barTexture       = DFUI:GetInfoOrCons("tex").."castbar\\CastingBarStandard3.tga",
            dropshadow       = DFUI:GetInfoOrCons("tex").."castbar\\CastingBarFrameDropShadow.blp",
            flashTex         = DFUI:GetInfoOrCons("tex").."castbar\\CastingBarFrameFlash.tga",
            borderframe      = DFUI:GetInfoOrCons("tex").."castbar\\CastingBarFrame.blp",
            spark            = "Interface\\CastingBar\\UI-CastingBar-Spark",
            barColor         = { r = 1, g = 0.82, b = 0 },
            alphaSpeed       = 3.0,
            flashSpeed       = 5.0,
            holdTimeDuration = 1,
            font             = DFUI.Typography.face,
            fontSizeName     = 12,
            fontSizeTime     = 12,
            textColorName    = { r = 1, g = 1, b = 1 },
            textColorTime    = { r = 1, g = 1, b = 1 },
            fillDirection    = "left",
            animations = {
            useSpark = true,
            useFlash = true,
            },
        },

        state = {
            casting    = false,
            channeling = false,
            fadeOut    = false,
            flash      = false,
            holdTime   = 0,
            startTime  = 0,
            maxValue   = 0,
            endTime    = 0,
            duration   = 0,
            mode       = nil,
            flashAlpha = 0,
            currentProgress = 0, -- 0 to 1
        },
    }

    function Setup:CreateArt(f)
        local bd = f:CreateTexture(nil, "BACKGROUND", 7)
        bd:SetAllPoints(f)
        bd:SetTexture(self.config.bgTexture)
        self.backdrop = bd

        local bar = f:CreateTexture(nil, "BORDER")
        bar:SetPoint("LEFT", f, "LEFT", 0, 0)
        bar:SetHeight(self.config.height)
        bar:SetWidth(0)
        bar:SetTexture(self.config.barTexture)
        bar:SetVertexColor(self.config.barColor.r, self.config.barColor.g, self.config.barColor.b)
        self.barTexture = bar

        f.bar = bar

        local borderFrame = f:CreateTexture(nil, "ARTWORK")
        borderFrame:SetAllPoints(f)
        borderFrame:SetTexture(self.config.borderframe)
        self.borderframe = borderFrame

        local dropshadow = f:CreateTexture(nil, "BACKGROUND", 1)
        dropshadow:SetWidth(self.config.width + 1)
        dropshadow:SetHeight(self.config.height + 9)
        dropshadow:SetPoint("TOP", f, "BOTTOM", 0, 5)
        dropshadow:SetTexture(self.config.dropshadow)
        self.dropshadow = dropshadow

        -- spark
        if self.config.animations.useSpark then
            local spark = f:CreateTexture(nil, "OVERLAY")
            spark:SetHeight(self.config.height + 15)
            spark:SetWidth(25)
            spark:SetTexture(self.config.spark)
            spark:SetBlendMode("ADD")
            spark:Hide()
            self.spark = spark

            local spark2 = f:CreateTexture(nil, "OVERLAY")
            spark2:SetHeight(self.config.height + 15)
            spark2:SetWidth(25)
            spark2:SetTexture(self.config.spark)
            spark2:SetBlendMode("ADD")
            spark2:Hide()
            self.spark2 = spark2
        end

        -- flash
        if self.config.animations.useFlash then
            local flash = f:CreateTexture(nil, "OVERLAY")
            flash:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 5)
            flash:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, -5)
            flash:SetTexture(self.config.flashTex)
            self.flashTex = flash
        end

        -- spellname
        local ts = f:CreateFontString(nil, "OVERLAY")
        ts:SetFont(self.config.font, self.config.fontSizeName, "OUTLINE")
        ts:SetTextColor(self.config.textColorName.r, self.config.textColorName.g, self.config.textColorName.b)
        self.text = ts

        -- time
        local tt = f:CreateFontString(nil, "OVERLAY")
        tt:SetFont(self.config.font, self.config.fontSizeTime, "OUTLINE")
        tt:SetJustifyH("RIGHT")
        tt:SetTextColor(self.config.textColorTime.r, self.config.textColorTime.g, self.config.textColorTime.b)
        self.timeText = tt
        local extra=f:CreateFontString(nil,"OVERLAY")
        extra:SetJustifyH("RIGHT")
        extra:SetTextColor(unpack(DFUI.Typography.red))
        extra:Hide()
        f.pushback=extra

    end

    function Setup:Castbar(parent)
        local f = CreateFrame("Frame", "DFUICastbar", parent or UIParent)
        f:Hide()
        self.frame = f
        f:SetPoint("CENTER", UIParent, "CENTER", 0, -200)
        f:SetHeight(self.config.height)
        f:SetWidth(self.config.width)
        self:CreateArt(f)
    end

    function Setup:Activate()
        local f = self.frame
        local native = CastingBarFrame
        local originalEvent, originalUpdate = native:GetScript("OnEvent"), native:GetScript("OnUpdate")
        local function restore(reason, replay)
            f:Hide()
            f:UnregisterAllEvents()
            f:SetScript("OnEvent", nil)
            f:SetScript("OnUpdate", nil)
            DFUI.activeScripts["CastbarScript"] = false
            DFUI.castbar = nil
            -- Never replace a later owner's scripts. An event failed before
            -- the native bar could see it, so deliver it with its own owner.
            if not native:GetScript("OnEvent") and not native:GetScript("OnUpdate") then
                native:SetScript("OnEvent", originalEvent)
                native:SetScript("OnUpdate", originalUpdate)
                if replay and originalEvent then
                    local owner = _G.this
                    _G.this = native
                    local ok, err = pcall(originalEvent)
                    _G.this = owner
                    if not ok then DFUI:ReportError("CastingBarFrame", err) end
                end
            end
            DFUI:ReportError("Cast", reason)
        end
        f:RegisterEvent("SPELLCAST_STOP")
        f:RegisterEvent("SPELLCAST_START")
        f:RegisterEvent("SPELLCAST_FAILED")
        f:RegisterEvent("SPELLCAST_DELAYED")
        f:RegisterEvent("SPELLCAST_INTERRUPTED")
        f:RegisterEvent("SPELLCAST_CHANNEL_STOP")
        f:RegisterEvent("SPELLCAST_CHANNEL_START")
        f:RegisterEvent("SPELLCAST_CHANNEL_UPDATE")
        f:RegisterEvent("PLAYER_DEAD")
        f:RegisterEvent("PLAYER_ALIVE")
        f:RegisterEvent("PLAYER_UNGHOST")
        f:RegisterEvent("PLAYER_LEAVING_WORLD")
        f:RegisterEvent("PLAYER_ENTERING_WORLD")

        f:SetScript("OnEvent", function()
            local ok, err = pcall(Setup.HandleEvent, Setup, event, arg1, arg2)
            if not ok then restore(err, true) end
        end)

        f:SetScript("OnUpdate", function()
            local ok, err = pcall(Setup.OnUpdate, Setup, arg1)
            if not ok then restore(err) return end
            if Setup.state.casting or Setup.state.channeling or Setup.state.fadeOut or Setup.state.flash then
                DFUI.activeScripts["CastbarScript"] = true
            else
                DFUI.activeScripts["CastbarScript"] = false
            end
        end)

        native:Hide()
        native:SetScript("OnEvent", nil)
        native:SetScript("OnUpdate", nil)
        DFUI.castbar = f
    end

    -- 时间栏预留一个完整的倒计时，不随每一帧的数字宽度移动法术名。
    function Setup:LayoutText()
        local db = DFUI.tempDB.Cast
        local w,reserve,right,start,stop=DFUI.CastTextBounds(db,self.timeText,self._lastTimeStr)
        local extra=self.frame.pushback
        extra:Hide()
        -- 先保留原倒计时及至少两个字的法术名，偏移过大时仅舍弃附加值。
        if db.showPushback and db.showTime and self.delay and self.delay>=.05 then
            local label=string.format("+%.1f",self.delay)
            extra:SetFont(self.timeText:GetFont())
            local width=math.ceil(DFUI.MeasureWidth(label,extra))+3
            local limit=db.showSpell and math.max(start,0)+2*db.fontSize+6 or 3
            if right<=w and right-reserve-width-6>=limit then
                extra:ClearAllPoints()
                extra:SetPoint("RIGHT",self.frame,"RIGHT",right-w,db.fontY)
                extra:SetWidth(width)
                extra:SetText(label)
                extra:Show()
                right=right-width-5
                stop=right-reserve-6
            end
        end
        self.timeText:ClearAllPoints()
        self.timeText:SetPoint("RIGHT", self.frame, "RIGHT", right - w, db.fontY)
        self.timeText:SetWidth(reserve)
        self.text:ClearAllPoints()
        self.text:SetPoint("LEFT", self.frame, "LEFT", start, db.fontY)
        self.text:SetWidth(stop - start)
        self.text:SetText(DFUI.TruncateToWidth(self.label, stop - start - 2, self.text))
    end

    function Setup:SetLabel(label)
        self.label = label
        self:LayoutText()
    end

    function Setup:UpdateBarVisual(progress)

        if progress < 0 then progress = 0 end
        if progress > 1 then progress = 1 end

        local totalWidth = self.config.width
        local newWidth = progress * totalWidth
        if newWidth < 0.1 then newWidth = 0.1 end -- putting this to 0 bugs out center mode so keep 0.1

        -- handle fill
        if self.config.fillDirection == "left" then
            -- left to right
            self.barTexture:SetPoint("LEFT", self.frame, "LEFT", 0, 0)
            self.barTexture:SetWidth(newWidth)
            self.barTexture:SetTexCoord(0, progress, 0, 1)

        elseif self.config.fillDirection == "right" then
            -- right to left
            local xOffset = totalWidth - newWidth
            self.barTexture:SetPoint("LEFT", self.frame, "LEFT", xOffset, 0)
            self.barTexture:SetWidth(newWidth)
            self.barTexture:SetTexCoord(1-progress, 1, 0, 1)

        elseif self.config.fillDirection == "center" then
            local halfWidth = newWidth / 2
            local xOffset = (totalWidth / 2) - halfWidth
            self.barTexture:SetPoint("LEFT", self.frame, "LEFT", xOffset, 0)
            self.barTexture:SetWidth(newWidth)

            local halfProgress = progress / 2
            self.barTexture:SetTexCoord(0.5-halfProgress, 0.5+halfProgress, 0, 1)
        end

        -- update spark position
        if self.spark and progress > 0 and progress < 1 then
            if self.config.fillDirection == "left" then
                local sparkPos = newWidth
                self.spark:SetPoint("CENTER", self.frame, "LEFT", sparkPos, 0)
                self.spark:Show()
                if self.spark2 then self.spark2:Hide() end
            elseif self.config.fillDirection == "right" then
                local sparkPos = totalWidth - newWidth
                self.spark:SetPoint("CENTER", self.frame, "LEFT", sparkPos, 0)
                self.spark:Show()
                if self.spark2 then self.spark2:Hide() end
            elseif self.config.fillDirection == "center" then
                -- two sparks at both edges
                local halfWidth = newWidth / 2
                local centerPoint = totalWidth / 2
                local leftSparkPos = centerPoint - halfWidth
                local rightSparkPos = centerPoint + halfWidth

                self.spark:SetPoint("CENTER", self.frame, "LEFT", leftSparkPos, 0)
                self.spark:Show()

                if self.spark2 then
                    self.spark2:SetPoint("CENTER", self.frame, "LEFT", rightSparkPos, 0)
                    self.spark2:Show()
                end
            end
        elseif self.spark then
            self.spark:Hide()
            if self.spark2 then self.spark2:Hide() end
        end
    end

    function Setup:ClearTime()
        if self.delay then
            self.delay=nil
            self:LayoutText()
        end
        if self._lastTimeStr then
            self.timeText:SetText("")
            self._lastTimeStr=nil
        end
    end

    function Setup:OnUpdate(elapsed)
        local s = self.state
        local c = self.config
        local now = GetTime()

        if s.casting then
            -- Progress and the countdown use the same clock. Interpolating
            -- a second time makes short casts and pushback trail the timer.
            local progress = (now - s.startTime) / (s.maxValue - s.startTime)
            s.currentProgress = math.max(0,math.min(1,progress))
            self:UpdateBarVisual(s.currentProgress)
            if self.flashTex then self.flashTex:Hide() end

        elseif s.channeling then
            local timeLeft = s.endTime - now
            if timeLeft <= 0 then
                s.channeling = false
                s.fadeOut = true
                s.currentProgress = 0
                self:ClearTime()
                self:UpdateBarVisual(0)
                return
            end

            s.currentProgress = math.min(1, timeLeft / s.duration)
            self:UpdateBarVisual(s.currentProgress)
            if self.flashTex then self.flashTex:Hide() end

        elseif now < s.holdTime then
            -- hold state - no fade yet
            return

        elseif s.flash and self.flashTex then
            s.flashAlpha = s.flashAlpha + (c.flashSpeed * elapsed)
            if s.flashAlpha > 1 then s.flashAlpha = 1 end

            self.flashTex:SetAlpha(s.flashAlpha)
            self.flashTex:Show()

            if s.flashAlpha >= 1 then
                s.flash = false
                s.fadeOut = true
            end


        elseif s.fadeOut then
            local currentAlpha = self.frame:GetAlpha()
            local newAlpha = currentAlpha - (c.alphaSpeed * elapsed)

            if newAlpha <= 0 then
            s.fadeOut = false
            self.frame:Hide()
            self.frame:SetAlpha(1)
            if self.flashTex then
                self.flashTex:SetAlpha(0)
                self.flashTex:Hide()
            end
            DFUI.activeScripts["CastbarScript"] = false
            else
            self.frame:SetAlpha(newAlpha)
            end
        end

        -- update time during cast/channel
        if s.casting or s.channeling then
            local remaining
            if s.casting then
            remaining = s.maxValue - now
            else
            remaining = s.endTime - now
            end

            if remaining < 0 then remaining = 0 end

            -- time formatting
            local timeStr
            if remaining >= 10 then
                timeStr = string.format('%.0f', remaining)
            else
                timeStr = string.format('%.1f', remaining)
            end

            if timeStr ~= self._lastTimeStr then
                self.timeText:SetText(timeStr)
                self._lastTimeStr = timeStr
                if DFUI.MeasureWidth(timeStr, self.timeText) > self.timeText:GetWidth() then
                    self:LayoutText()
                end
            end
        end
    end

    function Setup:HandleEvent(event, arg1, arg2)

        local s = self.state
        local c = self.config

        if event=="PLAYER_ENTERING_WORLD" then
            s.away,s.deathHP=nil,nil
            return
        elseif event=="PLAYER_LEAVING_WORLD" then
            s.away=true
        elseif s.away then return
        elseif event=="PLAYER_DEAD" then
            DFUI_Libs.libunitscan.PlayerLife(s,event)
        elseif event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then
            s.deathHP=nil
            return
        elseif not sample and (event=="SPELLCAST_START" or event=="SPELLCAST_CHANNEL_START") then
            if DFUI_Libs.libunitscan.PendingDeath(s,"player") or UnitIsDeadOrGhost("player") then return end
        end

        if not sample and DFUI.Motion and (event=="SPELLCAST_START" or event=="SPELLCAST_CHANNEL_START"
            or event=="PLAYER_DEAD" or (event=="SPELLCAST_CHANNEL_UPDATE" and s.interruptedChannel)) then
            DFUI.Motion.stop(self.frame,"interrupt")
            DFUI.Motion.stop(self.frame,"finish")
            s.finishAt=nil
        end
        if event=="SPELLCAST_DELAYED" and not s.casting then return end
        if event ~= "SPELLCAST_CHANNEL_UPDATE" then s.interruptedChannel = nil end
        if event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_DEAD" then
            s.casting,s.channeling,s.flash,s.fadeOut=false,false,false,false
            s.mode,s.holdTime=nil,0
            self:ClearTime()
            self:UpdateIcon(nil)
            self.flashTex:Hide()
            self.frame:Hide()
            DFUI.activeScripts["CastbarScript"]=false
            return
        elseif event == "SPELLCAST_START" then
            arg2=tonumber(arg2)
            if not arg2 or arg2<=0 then return end
            self:ClearTime()
            self:UpdateIcon(arg1)
            s.startTime = GetTime()
            s.maxValue = s.startTime + (arg2 / 1000)
            s.finishAt=s.maxValue
            s.castStart=s.startTime
            s.currentProgress = 0

            self.barTexture:SetVertexColor(c.barColor.r, c.barColor.g, c.barColor.b)
            self:UpdateBarVisual(0)

            self:SetLabel(arg1)
            s.holdTime = 0
            s.casting = true
            s.channeling = false
            s.fadeOut = false
            s.flash = false
            s.flashAlpha = 0
            s.mode = "casting"
            self.flashTex:Hide()
            self.frame:SetAlpha(1)
            self.frame:Show()

        elseif event == "SPELLCAST_STOP" or event == "SPELLCAST_CHANNEL_STOP" then
            -- A trailing stop must not repaint a failed or interrupted cast as a success.
            if s.mode == "hold" or s.mode == "flash" then return end
            if (s.channeling and event=="SPELLCAST_STOP") or (s.casting and event=="SPELLCAST_CHANNEL_STOP") then return end
            local castName=self.spellName
            self:ClearTime()
            self:UpdateIcon(nil)
            if self.frame:IsShown() then
            if not sample and DFUI.Motion and s.finishAt then
                local channel=event=="SPELLCAST_CHANNEL_STOP"
                local craft=not channel and castName and DFUI.Motion.craftName==castName
                    and DFUI.Motion.craftStart==s.castStart
                DFUI.Motion.finish(self.frame,channel and "channel" or craft and "craft" or "standard",s.finishAt)
            end
            s.finishAt=nil
            -- complete the bar instantly like blizz
            s.currentProgress = 1
            self:UpdateBarVisual(1)
            self.barTexture:SetVertexColor(0, 1, 0)

            if event == "SPELLCAST_STOP" then
                s.casting = false
            else
                s.channeling = false
            end

            s.flash = true
            s.flashAlpha = 0

            self.flashTex:SetVertexColor(0, 1, 0)
            self.flashTex:SetAlpha(0)
            self.flashTex:Show()

            s.fadeOut = true
            s.mode = "flash"
            end

        elseif event == "SPELLCAST_FAILED" or event == "SPELLCAST_INTERRUPTED" then
            local predictor=not sample and DFUI_Libs.libpredict
            if event=="SPELLCAST_FAILED" and s.casting and predictor and predictor.IsRejectedRepeat
                and predictor:IsRejectedRepeat() then return end
            local location=(s.currentProgress or 0)-.5
            if c.fillDirection=="right" then location=-location
            elseif c.fillDirection=="center" then location=(s.currentProgress or 0)/2 end
            -- 另一次尝试失败不结束引导。明确打断则立即提示，后续停止不能显示成功。
            if s.channeling then
                if event == "SPELLCAST_FAILED" then return end
                s.interruptedChannel = self.spellName
                s.channeling = false
            end
            self:ClearTime()
            self:UpdateIcon(nil)
            if self.frame:IsShown() then
            s.currentProgress = 1
            self:UpdateBarVisual(1)
            self.barTexture:SetVertexColor(1, 0, 0)

            s.flash = false
            s.flashAlpha = 0
            s.finishAt=nil
            if not sample and DFUI.Motion then DFUI.Motion.stop(self.frame,"finish") end
            self.flashTex:Hide()

            if event == "SPELLCAST_FAILED" then
                self:SetLabel(FAILED)
            else
                self:SetLabel(INTERRUPTED)
                if not sample and DFUI.Motion then DFUI.Motion.interrupt(self.frame,location*self.frame:GetWidth()) end
            end

            s.casting = false
            s.fadeOut = true
            s.holdTime = GetTime() + c.holdTimeDuration
            s.mode = "hold"
            end

        elseif event == "SPELLCAST_DELAYED" then
            local delay=tonumber(arg1)
            if not delay or delay<=0 then return end
            s.startTime = s.startTime + delay / 1000
            s.maxValue = s.maxValue + delay / 1000
            s.finishAt=s.maxValue
            s.mode = "delayed"
            if not sample and DFUI.tempDB.Cast.showPushback then
                self.delay=(self.delay or 0)+delay/1000
                self:LayoutText()
            end

        elseif event == "SPELLCAST_CHANNEL_START" then
            arg1=tonumber(arg1)
            if not arg1 or arg1<=0 then return end
            self:ClearTime()
            self:UpdateIcon(arg2)
            s.startTime = GetTime()
            s.duration = arg1 / 1000
            s.endTime = s.startTime + s.duration
            s.finishAt=s.endTime
            s.currentProgress = 1 -- channeling starts full

            self.barTexture:SetVertexColor(c.barColor.r, c.barColor.g, c.barColor.b)
            self:UpdateBarVisual(1)

            self:SetLabel(arg2)
            s.holdTime = 0
            s.casting = false
            s.channeling = true
            s.fadeOut = false
            s.flash = false
            s.flashAlpha = 0
            s.mode = "channeling"
            self.flashTex:Hide()
            self.frame:SetAlpha(1)
            self.frame:Show()

        elseif event == "SPELLCAST_CHANNEL_UPDATE" then
            arg1=tonumber(arg1)
            if not arg1 or arg1<0 then return end
            if self.frame:IsShown() then
            -- 客户端仍报告正剩余时间时，恢复原引导及图标。
            if s.interruptedChannel and arg1>0 and s.mode=="hold" then
                self:UpdateIcon(s.interruptedChannel)
                self:SetLabel(s.interruptedChannel)
                self.barTexture:SetVertexColor(c.barColor.r, c.barColor.g, c.barColor.b)
                self.frame:SetAlpha(1)
                s.channeling, s.fadeOut, s.holdTime = true, false, 0
            end
            s.interruptedChannel = nil
            if not s.channeling then return end
            if arg1==0 then self:ClearTime() self:UpdateIcon(nil) end
            s.endTime = GetTime() + (arg1 / 1000)
            -- Zero may signal early cancellation. Keep the last positive deadline.
            if arg1>0 then s.finishAt=s.endTime end
            s.startTime = s.endTime - s.duration
            s.mode = "channel_update"
            end
        end
    end

    function Setup:UpdateIcon(name)
        self.spellName=name
        local texture = name and DFUI_Libs.libcast:PlayerTexture(name)
        if texture and self.showIcon then
            self.targetIcon.texture:SetTexture(texture)
            DFUI.ItemArt.Icon(self.targetIcon.texture)
            self.targetIcon:Show()
        else
            self.targetIcon:Hide()
        end
    end

    return Setup
end

-- Share the event state machine and art without installing native hooks.
function DFUI.CreateCastSample(parent)
    local bar = newCastBar(true)
    local f = CreateFrame("Frame", nil, parent)
    f:SetWidth(bar.config.width)
    f:SetHeight(bar.config.height)
    bar.frame = f
    bar:CreateArt(f)
    bar.flashTex:Hide()
    -- The demo supplies its own labels and never queries real spells.
    function bar:UpdateIcon() end
    function bar:SetLabel() end
    return bar
end

DFUI:NewMod("Cast", 1, function()
    local Setup = newCastBar()
    Setup:Castbar()

    --=================
    -- CALLBACKS
    --=================
    local callbacks = {}

    callbacks.castDarkMode = function(value)
        local intensity = DFUI:GetTempDB("Cast", "castDarkMode")
        local castColor = DFUI:GetTempDB("Cast", "castColor")
        local r, g, b = castColor[1] * (1 - intensity), castColor[2] * (1 - intensity), castColor[3] * (1 - intensity)
        local color = value and {r, g, b} or {1, 1, 1}

        Setup.backdrop:SetVertexColor(color[1], color[2], color[3])
        Setup.borderframe:SetVertexColor(color[1], color[2], color[3])
    end

    callbacks.castColor = function(value)
        local intensity = DFUI:GetTempDB("Cast", "castDarkMode")
        local r, g, b = value[1] * (1 - intensity), value[2] * (1 - intensity), value[3] * (1 - intensity)

        Setup.backdrop:SetVertexColor(r, g, b)
        Setup.borderframe:SetVertexColor(r, g, b)
    end

    callbacks.setFillDirection = function(value)
        if value == "left" or value == "right" or value == "center" then
            Setup.config.fillDirection = value
            if Setup.frame and Setup.frame:IsShown() then
                Setup:UpdateBarVisual(Setup.state.currentProgress)
            end
        end
    end

    callbacks.showPushback = function(value)
        if not value then Setup.delay=nil end
        Setup:LayoutText()
    end
    callbacks.showTime = function(value)
        if value then
            Setup.timeText:Show()
        else
            Setup.timeText:Hide()
        end
        Setup:LayoutText()
    end

    callbacks.showSpell = function(value)
        if value then
            Setup.text:Show()
        else
            Setup.text:Hide()
        end
        Setup:LayoutText()
    end

    callbacks.showShadow = function(value)
        if value then
            Setup.dropshadow:Show()
        else
            Setup.dropshadow:Hide()
        end
    end

    callbacks.barWidth = function(value)
        Setup.config.width = value
        Setup.frame:SetWidth(value)
        Setup.dropshadow:SetWidth(value + 1)
        Setup:UpdateBarVisual(Setup.state.currentProgress)
        Setup:LayoutText()
    end

    callbacks.barHeight = function(value)
        Setup.config.height = value
        Setup.frame:SetHeight(value)
        Setup.barTexture:SetHeight(value)
        Setup.spark:SetHeight(value + 15)
        Setup.spark2:SetHeight(value + 15)
        Setup.dropshadow:SetHeight(value + 9)
    end

    callbacks.fontSize = function(value)
        Setup.config.fontSizeName = value
        Setup.config.fontSizeTime = value
        local fontValue = DFUI:GetTempDB("Cast", "castFont")
        local fontPath = GetFontPath(fontValue, Setup.config.font)
        Setup.text:SetFont(fontPath, value, "OUTLINE")
        Setup.timeText:SetFont(fontPath, value, "OUTLINE")
        Setup:LayoutText()
    end

    callbacks.spellX = function() Setup:LayoutText() end
    callbacks.timeX = callbacks.spellX
    callbacks.fontY = callbacks.spellX

    -- Spell icon
    Setup.targetIcon = CreateFrame("Frame", nil, Setup.frame)
    Setup.targetIcon:SetPoint("RIGHT", Setup.frame, "LEFT", -2, 0)
    Setup.targetIcon:SetHeight(20)
    Setup.targetIcon:SetWidth(20)
    local rim = Setup.targetIcon:CreateTexture(nil, "OVERLAY")
    rim:SetAllPoints(Setup.targetIcon)
    rim:SetTexture(DFUI:GetInfoOrCons("tex").."actionbars\\border.blp")

    Setup.targetIcon.texture = Setup.targetIcon:CreateTexture(nil, "BACKGROUND")
    Setup.targetIcon.texture:SetPoint("CENTER", 0, 0)
    -- 20 的外框内孔约 17，图标向内沿下方延伸，避免露出背景。
    Setup.targetIcon.texture:SetWidth(18)
    Setup.targetIcon.texture:SetHeight(18)
    Setup.targetIcon:Hide()

    callbacks.showIcon = function(value)
        Setup.showIcon=value
        Setup:UpdateIcon(Setup.spellName)
    end

    callbacks.castFont = function(value)
        local fontPath = GetFontPath(value)
        Setup.config.font = fontPath
        Setup.text:SetFont(fontPath, DFUI:GetTempDB("Cast", "fontSize"), "OUTLINE")
        Setup.timeText:SetFont(fontPath, DFUI:GetTempDB("Cast", "fontSize"), "OUTLINE")
        Setup:LayoutText()
    end

    callbacks.textAlign = function(value)
        Setup.text:SetJustifyH(value)
    end

    DFUI.activeScripts["CastbarScript"] = false

    -- execute  callbacks
    DFUI:NewCallbacks("Cast", callbacks)
    Setup:Activate()
end)

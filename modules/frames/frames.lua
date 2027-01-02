-- 在 Frames 关闭时，配置窗口、地图及标记菜单仍需同一套屏幕坐标。
-- CVar 给出登录后 UIParent 的终态大小，缩放比换算到目标框体自身坐标系。
local function GetFinalScreenSize()
    local scale = 1
    if GetCVar("useUiScale") == "1" then
        scale = math.max(0.64, math.min(1, tonumber(GetCVar("uiScale")) or 1))
    end
    local _, _, rw, rh = string.find(GetCVar("gxResolution") or "", "(%d+)[xX](%d+)")
    rw, rh = tonumber(rw), tonumber(rh)
    local aspect = 4 / 3
    if rw and rw > 0 and rh and rh > 0 then aspect = rw / rh end
    return 768 * aspect / scale, 768 / scale
end

function DFUI:GetScreenSizeFor(frame)
    local w, h = GetFinalScreenSize()
    if not frame or frame == UIParent then return w, h end
    local ratio = self:UIParentToFrameScale(frame)
    return w * ratio, h * ratio
end

DFUI:NewDefaults("Frames", {
    enabled = {true},
})

DFUI:NewMod("Frames", 2, function()
    -- Turtle 的头像菜单按左上角锚点解锁和重置位置，与本模块保存的锚点冲突，由布局编辑代替。
    -- 本模块关闭并重载后不再挂接，菜单项恢复。其他客户端没有这两项，不受影响。
    hooksecurefunc("UnitPopup_HideButtons", function()
        local dropdown = UIDROPDOWNMENU_INIT_MENU and _G[UIDROPDOWNMENU_INIT_MENU]
        local menu = dropdown and dropdown.which and UnitPopupMenus and UnitPopupMenus[dropdown.which]
        local shown = UnitPopupShown and UnitPopupShown[UIDROPDOWNMENU_MENU_LEVEL]
        if type(shown) ~= "table" then shown = UnitPopupShown end
        if not menu or not shown then return end
        for index, value in ipairs(menu) do
            if value == "MOVE" or value == "MOVE_RESET" then shown[index] = 0 end
        end
    end, true)

    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function()
        f:UnregisterEvent("PLAYER_ENTERING_WORLD")

        -- Lua 5.0 的 table.getn 在首个 nil 停止，禁用任一模块都不能截断后续框体。
        local function Collect(includeHiddenWatch)
            local frames,labels={},{}
            local function add(f,text)
                if f and not labels[f] then
                    table.insert(frames,f)
                    labels[f]=text
                end
            end
            add(PlayerFrame,"玩家框体") add(TargetFrame,"目标框体") add(TargetofTargetFrame,"目标的目标")
            for i=1,4 do add(_G["PartyMemberFrame"..i],"小队成员 "..i) end
            add(DFUI.mainBar,"主动作条") add(MultiBarBottomLeft,"左下动作条") add(MultiBarBottomRight,"右下动作条")
            add(MultiBarLeft,"右侧动作条 2") add(MultiBarRight,"右侧动作条")
            add(PetFrame,"宠物框体") add(DFUI.newPetBar,"宠物条") add(DFUI.newShapeshiftBar,"姿态条")
            add(DFUI.xpBar,"经验条") add(DFUI.repBar,"声望条") add(DFUI.castbar,"施法条")
            add(MainMenuBarBackpackButton,"背包栏") add(DFUI.microMenuContainer,"微型菜单")
            add(DFUI.netStatsFrame,"网络状态") add(Minimap,"小地图") add(DFUI.topPanel,"小地图信息栏")
            add(MiniMapMailFrame,"小地图邮件")
            add(DFUI.questframe,"目标追踪栏") add(QuestTimerFrame,"任务计时")
            -- Debuffs and weapon enchants already follow this root in Auras.
            if DFUI_BuffBar_Buffs then
                add(DFUI_BuffBar_Buffs,"增益效果和负面效果")
            elseif not (DFUI.tempDB.Auras and DFUI.tempDB.Auras.buffBarMode=="Disabled") then
                add(TempEnchant1,"临时附魔")
                for i,n in ipairs({0,8,16,32}) do add(_G["BuffButton"..n],DFUI.L("光环栏").." "..i) end
            end
            add(DFUI.PWB_Panel,"世界增益")
            add(DFUI.lootFrame,"拾取窗口") add(DFUIRollAnchor,"投骰窗口")
            add(DFUITooltipAnchor,"鼠标提示")
            add(DFUI_TrackBtn,"小地图追踪")
            if DFUI.Dispel then
                add(DFUI.Dispel.entry,"驱散助手")
                add(DFUI.Dispel.queue,"团队驱散条")
            end
            local alerts=DFUI.SkillAlerts
            if alerts and alerts.shortcut and (includeHiddenWatch or alerts.shortcut:IsShown()) then
                add(alerts.shortcut,alerts.L.shortcutName)
            end
            if DFUI.tempDB.Auras and DFUI.tempDB.Auras.watchBars then add(DFUIWatchBars,"重要增益条") end
            if DFUI.tempDB.Map.showWear then add(DFUIWear,"最低装备耐久") end
            add(DFUIAssistAttackBar,"攻击计时条")
            add(DFUIPersonalResource,"个人战斗资源条")
            add(DFUIFocusFrame,"焦点框体") add(DFUIRaidFrame,"团队框体") add(DFUIPartyGrid,"小队框体（团队样式）")
            return frames,labels
        end

        -- 把 frame 四边从"自身坐标系"换算到 UIParent 坐标系。
        -- frame:GetLeft() 等返回的是 frame 自身坐标系的值（已除以 frame:GetEffectiveScale()），
        -- 凡是 SetScale 过的 frame（PlayerFrame/动作条/宠物条…几乎全都有）必须乘
        -- fs/us 换算。屏幕尺寸一律用 GetFinalScreenSize()——UIParent:GetWidth/
        -- GetHeight 在本客户端恒返回未缩放基准值(1365x768)，是说谎 API，禁止使用。
        local function GetBoundsInUIParent(frame)
            local l, r = frame:GetLeft(), frame:GetRight()
            local t, b = frame:GetTop(), frame:GetBottom()
            -- 布局还没算出来就别存，免得把 nil 写进档案
            if not l or not r or not t or not b then return nil end

            local fs = frame:GetEffectiveScale()
            local us = UIParent:GetEffectiveScale()
            local s = 1
            if fs and us and us > 0 then s = fs / us end

            return l * s, r * s, t * s, b * s
        end

        -- 屏幕横竖各分三段，按 frame 中心落点选九宫格里最贴切的那个锚点：
        -- 贴边的存边距（换屏幕尺寸后仍贴同一条边，不会被顶出去），
        -- 居中的存"相对屏幕中心的偏移"（动作条这类东西换分辨率后仍然居中）。
        -- 入参必须全是 UIParent 坐标系的量，换算由调用方负责。
        local function ComputeAnchor(l, r, t, b, sw, sh)
            local cx, cy = (l + r) / 2, (t + b) / 2

            local hSide, vSide
            if cx < sw / 3 then hSide = "LEFT"
            elseif cx > sw * 2 / 3 then hSide = "RIGHT"
            else hSide = "" end

            if cy < sh / 3 then vSide = "BOTTOM"
            elseif cy > sh * 2 / 3 then vSide = "TOP"
            else vSide = "" end

            local point = vSide .. hSide
            if point == "" then point = "CENTER" end

            local ox, oy
            if hSide == "LEFT" then ox = l
            elseif hSide == "RIGHT" then ox = r - sw
            else ox = cx - sw / 2 end

            if vSide == "BOTTOM" then oy = b
            elseif vSide == "TOP" then oy = t - sh
            else oy = cy - sh / 2 end

            return point, ox, oy
        end

        -- 角色级取证日志只记 TrackBtn 和被拒的保存，独立于会被复制、分享的布局。
        local function LogPosEvent(tag, name, l, t)
            local log = DFUI_CUR_PROFILE.__poslog
            if type(log) ~= "table" then log = {}; DFUI_CUR_PROFILE.__poslog = log end
            table.insert(log, string.format("%s %s gt=%.1f sw=%.1f sh=%.1f l=%.2f t=%.2f | %s",
                tag, name, GetTime(), UIParent:GetWidth(), UIParent:GetHeight(),
                l or -1, t or -1, debugstack and debugstack(3, 5, 0) or "?"))
            while table.getn(log) > 15 do table.remove(log, 1) end
        end

        local function SaveFramePosition(frame, draft, pin)
            local name = frame:GetName()
            if not name then return end

            local l, r, t, b = GetBoundsInUIParent(frame)
            if not l then return end

            local sw, sh = GetFinalScreenSize()

            -- ⭐ UIParent:GetWidth/GetHeight 在本客户端恒返回未缩放基准值
            -- （1365x768，取证日志实测），与真实坐标广度 base/uiScale=1569x883
            -- 永远差一个 uiScale——绝不能参与锚点计算或用作校验基准
            -- （历次"整体偏移"与"拖动保存被拒"的总根源）。
            -- 写入闸门只做结果自检：玩家不可能把 frame 拖到完全屏幕外，
            -- 算出整盒在屏外 = 读到了脏矩形（历史毒值 t=923.9 正是这形状），弃存。
            if b >= sh or t <= 0 or l >= sw or r <= 0 then
                LogPosEvent("save-REJECT", name, l, t)
                return
            end

            local point, ox, oy = ComputeAnchor(l, r, t, b, sw, sh)
            -- 旧锚点优先。即使跨过三分区，也不改变下次换分辨率时的参照边。
            if pin then
                point=pin
                ox=string.find(pin,"LEFT") and l or string.find(pin,"RIGHT") and r-sw or (l+r-sw)/2
                oy=string.find(pin,"TOP") and t-sh or string.find(pin,"BOTTOM") and b or (t+b-sh)/2
            end
            draft[name] = { point = point, ox = ox, oy = oy }
            return true
        end

        -- 旧格式 → 新格式迁移。
        -- ⭐ 根治思路（前两版教训）：登录期 uiScale 生效晚于 PEW 且非原子——scale
        -- 属性、UIParent 矩形、GetScreenWidth 各自何时更新无从验证，任何"检测已
        -- settle 再迁移"的窗口方案都是在猜引擎内部时序（第一版直接读→写坏 17 条；
        -- 第二版恒等式检测→settle 后永不通过→静默放弃）。
        -- 所以彻底不读引擎当下状态：屏幕终态尺寸直接由 CVar 推导——
        --   sh = 768/uiScale，sw = 768*(gxResolution 宽高比)/uiScale
        -- CVar 是引擎最终要应用的权威值（sh=882.76 已与游戏内实测吻合），何时应用
        -- 与我们无关；ApplyFramePos 的偏移换算 us/fs=1/c 同样与 uiScale 无关，
        -- 锚点数据在引擎 rescale 后自动重算落位。于是迁移是纯代数，登录时同步
        -- 执行即可，不存在时序窗口。
        local function MeasureFrameUI(frame)
            -- c = frame 相对 UIParent 的缩放比。fs/us 里 uiScale 被约掉，
            -- 只剩自身 SetScale 链，所以任何时刻读都正确
            local fs = frame:GetEffectiveScale()
            local us = UIParent:GetEffectiveScale()
            local c = 1
            if fs and us and us > 0 then c = fs / us end

            -- 尺寸与位置无关，优先用已解算边距（GetHeight 在双锚 frame 上不可靠）
            local w, h
            local gl, gr = frame:GetLeft(), frame:GetRight()
            local gt, gb = frame:GetTop(), frame:GetBottom()
            if gl and gr then w = gr - gl else w = frame:GetWidth() end
            if gt and gb then h = gt - gb else h = frame:GetHeight() end
            if not w or w <= 0 then w = 20 end
            if not h or h <= 0 then h = 20 end

            return c, w * c, h * c
        end

        -- 完全出屏时临时移回画面。仅旧格式迁移需要写表，保留已保存的屏幕边距。
        -- 入参全部为 UIParent 终态坐标系（l=左边缘，t=上边缘）。
        local function ClampAndStore(frame, name, l, t, w, h, tag)
            local sw, sh = GetFinalScreenSize()

            -- 只救"整个 frame 都在屏幕外"的：还露着一部分的一律不动，
            -- 免得把特意贴边摆的东西挪走
            if t - h >= sh then t = sh                 -- 整个在屏幕上方
            elseif t <= 0 then t = h end               -- 整个在屏幕下方
            if l >= sw then l = sw - w                 -- 整个在屏幕右侧
            elseif l + w <= 0 then l = 0 end           -- 整个在屏幕左侧

            local point, ox, oy = ComputeAnchor(l, l + w, t, t - h, sw, sh)
            local newPos = { point = point, ox = ox, oy = oy }
            if name == "DFUI_TrackBtn" then LogPosEvent(tag, name, l, t) end
            if tag=="migrate" then DFUI_FRAMEPOS[name] = newPos end
            DFUI:ApplyFramePos(frame, newPos)
        end

        local function MigrateLegacyPos(frame, name, pos)
            local c, w, h = MeasureFrameUI(frame)
            -- 旧格式 x=左边缘 y=上边缘（frame 坐标系）→ 乘 c 到 UIParent 坐标系
            ClampAndStore(frame, name, pos.x * c, pos.y * c, w, h, "migrate")
        end

        -- 读取自愈：新格式条目若整个盒子都在屏幕外（历史毒值/换分辨率极端情况），
        -- 用同一套 CVar 代数钳回屏内；正常条目原样应用、不改写数据。
        local function ApplyModernPos(frame, name, pos)
            local c, w, h = MeasureFrameUI(frame)
            local sw, sh = GetFinalScreenSize()
            local p = pos.point

            local l, t
            if string.find(p, "LEFT") then l = pos.ox
            elseif string.find(p, "RIGHT") then l = sw + pos.ox - w
            else l = sw / 2 + pos.ox - w / 2 end

            if string.find(p, "TOP") then t = sh + pos.oy
            elseif string.find(p, "BOTTOM") then t = pos.oy + h
            else t = sh / 2 + pos.oy + h / 2 end

            if t - h >= sh or t <= 0 or l >= sw or l + w <= 0 then
                ClampAndStore(frame, name, l, t, w, h, "sanitize")
            else
                DFUI:ApplyFramePos(frame, pos)
            end
        end

        local function RestoreFramePositions()
            if not DFUI_FRAMEPOS then return end

            for name, rawPos in pairs(DFUI_FRAMEPOS) do
                -- 旧版存档没有经过导入校验，跳过无效记录和同名非框体全局。
                local pos = DFUI:CopyFramePos(rawPos)
                if not pos or not DFUI:IsFramePositionTarget(name)
                    or string.find(name, "DFUI_AuraAnchor_") then
                    DFUI_FRAMEPOS[name] = nil
                elseif name~="ChatFrame1" then
                    local frame = _G[name]
                    if frame then
                        if pos.point then
                            -- 新格式：锚到就近的屏幕角，屏幕尺寸变了也自动跟着走；
                            -- 内含"整盒在屏幕外→钳回"自愈
                            ApplyModernPos(frame, name, pos)
                        elseif pos.x and pos.y then
                            -- 旧格式绝对像素：纯代数换算成新格式（终态尺寸来自
                            -- CVar，不读引擎当下状态，任何时刻执行结果相同）
                            MigrateLegacyPos(frame, name, pos)
                        end
                    end
                end
            end
            if DFUI.PositionMapQuestWatch then DFUI:PositionMapQuestWatch() end
            if DFUI.PositionWear then DFUI.PositionWear(true) end
        end

        -- 暴露给外部调用（档案切换时恢复位置）
        function DFUI:RestoreFramePositions()
            RestoreFramePositions()
            if self.AnchorMapMail and not DFUI_FRAMEPOS.MiniMapMailFrame then self:AnchorMapMail() end
            local alerts=DFUI.SkillAlerts
            if alerts and alerts.shortcut and not DFUI_FRAMEPOS.DFUISkillAlertButton then
                alerts:RefreshShortcut()
            end
            local editor=DFUI.Interaction and DFUI.Interaction.editor
            if editor and editor.collect and editor.ReplayLayout then editor:ReplayLayout() end
            -- Replay first removes any shortcut scale from the previous profile.
            if self.Dispel and self.Dispel.entry and not DFUI_FRAMEPOS.DFUIDispelButton then
                self.Dispel:AnchorEntry()
            end
        end

        -- 登录必须先恢复档案。编辑器缺失或注册失败也不能阻断头像和动作条落位。
        RestoreFramePositions()

        -- 登出兜底清扫：PLAYER_LOGOUT 先于引擎重写 layout-cache.txt，此刻清掉
        -- 全部受管框体的 UserPlaced 标记，引擎重写时就会把它们从缓存剔除。
        -- 这是不依赖"引擎何时重放缓存"任何假设的拦截点。
        local logoutSweep = CreateFrame("Frame")
        logoutSweep:RegisterEvent("PLAYER_LOGOUT")
        logoutSweep:SetScript("OnEvent", function()
            local framesToMakeMovable = Collect()
            for i = 1, table.getn(framesToMakeMovable) do
                local fr = framesToMakeMovable[i]
                if fr and fr.SetUserPlaced then fr:SetUserPlaced(false) end
            end
        end)

        local interaction=DFUI.Interaction
        local editor=type(interaction)=="table" and interaction.editor
        if type(editor)=="table" and type(editor.Register)=="function" then
            editor:Register(Collect, GetBoundsInUIParent, SaveFramePosition)
        end
    end)

    DFUI.activeScripts["FrameControlScript"] = false
end)

-- 交互入口放在原有加载单元中，兼容客户端尚未识别新文件时的 /reload。
do
-- All input belonging to an edit session lives on this temporary layer.
local I={editor={},binding={},gold=DFUI.Typography.gold,blue=DFUI.Typography.blue,
    -- 选框和按钮底色，不用于文字。
    goldTint={1,.82,.32},blueTint={.51,.89,1}}
DFUI.Interaction=I
function I:Busy()
    return UnitAffectingCombat("player") or (CursorHasSpell and CursorHasSpell())
        or (CursorHasItem and CursorHasItem())
end
function I:Say(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffffcf54DFUI |r"..DFUI.L(text)) end
end
function I:Panel(parent,title,w,h,point,x,y)
    local p=DFUI.CreatePaperDollFrame(nil,parent,w,h,2)
    p:EnableMouse(true)
    p:SetFrameStrata("DIALOG")
    p:SetFrameLevel(150)
    p:SetPoint(point,parent,point,x,y)
    p:SetClampedToScreen(true)
    p:SetMovable(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart",function() this:StartMoving() end)
    p:SetScript("OnDragStop",function() this:StopMovingOrSizing() end)
    local heading=self:Text(p,title,0,11,w,"windowTitle",nil,"CENTER")
    DFUI.StylePanelTitle(p,heading)
    p.dfHeading=heading
    return p
end
function I:PanelClose(panel,fn)
    local button=DFUI.CreateRedButton(panel,"close",fn)
    button:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-3,-2)
    button:SetHitRectInsets(-2,-2,-2,-2)
    return button
end
-- role 取角色表的键，此时不需要 color。也接受字号加颜色的写法。
function I:Text(p,t,x,y,w,role,color,align)
    local l
    if type(role)=="number" then l=DFUI.tools.CreateFont(p,role,t,color)
    else l=DFUI.tools.CreateText(p,role or "body",t) end
    l:SetWidth(w)
    l:SetJustifyH(align or "LEFT")
    l:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    return l
end
function I:Button(p,t,x,y,w,fn,primary)
    local b
    if primary then b=DFUI.CreateActionButton(p,w,DFUI.L(t),fn,26)
    else
        b=DFUI.tools.CreateButton(p,t,w,26)
        b:SetScript("OnClick",fn)
    end
    b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    return b
end
function I:Input(p,x,y,w,numeric)
    local b=DFUI.tools.CreateEditBox(p,w,24,nil,numeric)
    b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    b:SetScript("OnEditFocusGained",function() I.editing=b I.root:EnableKeyboard(false) end)
    b:SetScript("OnEditFocusLost",function()
        if I.editing==b then I.editing=nil I.root:EnableKeyboard(I.mode~=nil) end
    end)
    b:SetScript("OnEscapePressed",function() b:ClearFocus() end)
    return b
end
function I:Blur()
    if self.editing then self.editing:ClearFocus() self.editing=nil end
end
function I:Box(p)
    local b=CreateFrame("Frame",nil,p)
    b:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    b:SetFrameStrata("DIALOG")
    b:SetFrameLevel(80)
    b:EnableMouse(true)
    return b
end
function I:Tint(b,c,a)
    b:SetBackdropBorderColor(c[1],c[2],c[3],.95)
    b:SetBackdropColor(c[1],c[2],c[3],a or .09)
end
function I:Init()
    if self.root then return end
    local f=CreateFrame("Frame","DFUIInteractionLayer",UIParent)
    self.root=f
    f:Hide()
    f:SetAllPoints(UIParent)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(40)
    f:EnableMouse(false)
    f:SetScript("OnMouseDown",function()
        I:Blur()
        if I.mode==I.editor then I.editor:ClearSelection() end
    end)
    f:SetScript("OnKeyDown",function()
        if I.mode and not I.editing and not (ChatFrameEditBox and ChatFrameEditBox:IsVisible()) then
            I.mode:Key(arg1)
        end
    end)
    f:SetScript("OnHide",function() if I.mode then I:Close() end end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_LEAVING_WORLD")
    f:RegisterEvent("PLAYER_LOGOUT")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:SetScript("OnEvent",function()
        local m=I.editor
        if event=="PLAYER_REGEN_ENABLED" then
            if m.paused then I:Say("编辑已暂停。输入 /dfedit，选择继续或放弃战斗前的调整。") end
            return
        end
        if event=="PLAYER_REGEN_DISABLED" and (I.mode==m or I.bindingFromEditor) and m.items then
            -- Never let a failed draft snapshot keep keyboard/mouse capture.
            local ok,err=pcall(m.Pause,m)
            I:Close(nil,true)
            if not ok then error(err,0) end
            return
        elseif event~="PLAYER_REGEN_DISABLED" then m.paused=nil end
        if I.mode then I:Close(nil,true) end
    end)
end
-- The title and the scroll area are independent UIParent children.
local function settingsOrigin()
    local base=DFUI.gui and DFUI.gui.Base
    local main=DFUIMainFrame
    if main and main:IsShown() and base and base.OpenConfig and
        not (main.fadeInfo and main.fadeInfo.finishedFunc==main.Hide) then
        local w,s=base.workspace,DFUI.gui.Settings
        local origin={base=base,query=w and w.searching and s.edit:GetText(),
            recent=s.recent,changed=s.changed,pendingOnly=s.pendingOnly}
        if w and w.v2 then w:CaptureEditorOrigin(origin) end
        return origin
    end
end
local function leaveSettings()
    local function release(frame)
        if not frame then return end
        if frame.fadeInfo then
            frame.fadeInfo.finishedFunc=nil
            if UIFrameFadeRemoveFrame then UIFrameFadeRemoveFrame(frame) end
            frame.fadeInfo=nil
        end
        frame:StopMovingOrSizing()
        frame:Hide()
    end
    release(DFUITitleFrame)
    release(DFUIMainFrame)
end
function I:ReturnSettings(interrupted)
    local origin=self.settingsOrigin
    self.settingsOrigin=nil
    if not origin or interrupted or self:Busy() then return end
    origin.base:OpenConfig()
    local w=origin.base.workspace
    if origin.panelPage and w and w.v2 then
        local r=DFUI.gui.Settings.entries[origin.panelPage]
        -- Returning to settings must not launch the same inspector again.
        if w.HUDTarget and w:HUDTarget(r.id) then
            w:Open(w.routes[r.id].object.name)
        else w:Locate(r) end
        if origin.panelReview and w.draft then w:Review("draft") end
    elseif w and w.v2 then
        w:RestoreEditorOrigin(origin)
    elseif origin.query then
        local s=DFUI.gui.Settings
        s.recent,s.changed,s.pendingOnly=origin.recent,origin.changed,origin.pendingOnly
        w:Search(origin.query)
        s.edit:ClearFocus()
    end
end
local function openUIScale()
    if not OptionsFrame or not ShowUIPanel then
        I:Say("该功能未加载，请检查客户端加载日志。")
        return
    end
    leaveSettings()
    ShowUIPanel(OptionsFrame)
    -- Older clients expose the scale slider directly. The category-based
    -- options panel uses the same (category, option) pair as its own search.
    if not (OptionsFrame:IsShown() and GameOptions and OptionsListButton_OnClick) then return end
    for category,group in ipairs(GameOptions) do
        for index,option in ipairs(group.options or {}) do
            if option.name=="UI_SCALE" then
                if OptionsFrameCategoryListScrollFrame then
                    OptionsFrameCategoryListScrollFrame:SetVerticalScroll(0)
                    if OptionsFrame_UpdateCategories then OptionsFrame_UpdateCategories() end
                end
                if OptionsFrameContentScrollFrame then OptionsFrameContentScrollFrame:SetVerticalScroll(0) end
                OptionsListButton_OnClick(category,index)
                return
            end
        end
    end
end
function I:Open(kind,button,choices)
    if DFUI.SkillAlerts and DFUI.SkillAlerts.moving and not self.mode then self:Say("请先保存或取消当前更改。") return end
    local e=self.editor
    local fromEditor=kind=="binding" and self.mode==e and e.quickBind and e.quickBind:IsVisible()
        and not e.slide and not e.drag and not e.rangePreview
    if self.mode and not fromEditor then self:Say("请先保存或取消当前更改。") return end
    if self:Busy() then self:Say("请在非战斗状态下放下鼠标上的物品或技能后再试。") return end
    if kind=="book" then
        if not DFUI_SpellBookFrame then self:Say("请先启用法术书模块并重载界面。") return end
        leaveSettings()
        if not DFUI_SpellBookFrame:IsVisible() then ToggleSpellBook(BOOKTYPE_SPELL) end
        self:Say("法术书底部可以锁定或解锁动作条。")
        return
    end
    if kind=="uiScale" then return openUIScale() end
    if kind=="native" then
        leaveSettings()
        KeyBindingFrame_LoadUI()
        ShowUIPanel(KeyBindingFrame)
        return
    end
    if KeyBindingFrame and KeyBindingFrame:IsVisible() then
        self:Say("请先保存或取消按键设置中的更改。") return
    end
    local m=self[kind]
    if not m or not m.Ready then
        self:Say("该功能未加载，请检查客户端加载日志。")
        return
    end
    if not m:Ready() then return end
    self:Init()
    if not fromEditor then self.settingsOrigin=settingsOrigin() end
    -- Hiding either settings frame can itself run addon callbacks. Include
    -- that step in the rollback boundary, before the editor captures input.
    local built=m.view
    local ok,why=pcall(function()
        if not fromEditor then leaveSettings() end
        if DFUI.menuframe then DFUI.menuframe:Hide() end
        if SpellBookFrame and SpellBookFrame:IsVisible() then HideUIPanel(SpellBookFrame) end
        if ChatFrameEditBox and ChatFrameEditBox:IsVisible() then ChatFrameEditBox:ClearFocus() end
        GameTooltip:Hide()
        if not m.view then
            m.view=CreateFrame("Frame",nil,self.root)
            m.view:Hide()
            m.view:SetAllPoints(self.root)
            m:Build()
        end
        -- Like QuickKeybindFrame in 10.1, hide the editor without finishing
        -- its layout transaction. Keep its selection, history and origin.
        if fromEditor then
            self:Blur()
            DFUI.tools.CloseDropDown()
            e.view:Hide()
            self.bindingFromEditor=true
        end
        self.mode=m
        self.root:EnableMouse(false)
        m.view:Show()
        self.root:Show()
        m:Start(button,choices)
        if self.mode==m then
            if m==self.editor then m.saveButton:SetLabel(self.settingsOrigin and DFUI.L("保存并退出") or DFUI.L("保存")) end
            self.root:EnableMouse(true)
            self.root:EnableKeyboard(not self.editing)
        end
    end)
    if not ok then
        if self.mode~=m and not built and m.view then m.view:Hide() m.view=nil end
        if self.mode==m then self:Close() elseif not fromEditor then self:ReturnSettings() end
        error(why)
    end
end
-- Open the editor with one frame selected, for a settings page that sends
-- its size and position rows here. Closing returns to that page as usual.
function I:OpenAt(frame)
    if self.mode then self:Say("请先保存或取消当前更改。") return end
    self:Open("editor")
    local e=self.editor
    if self.mode~=e or not frame or not e.items then return end
    for _,sample in ipairs(e.panelSamples or {}) do
        if sample.f==frame then
            if self.settingsOrigin then self.settingsOrigin.frameID=sample.id end
            e:Select(sample)
            return sample
        end
    end
    for _,a in ipairs(e.items) do
        if a.f==frame then
            if self.settingsOrigin then self.settingsOrigin.frameID=a.id end
            e:Select(a)
            return a
        end
    end
end
function I:Close(saved,interrupted)
    local m=self.mode
    if not m then return end
    local resume=self.bindingFromEditor
    self.bindingFromEditor=nil
    self.mode=nil
    self.root:EnableKeyboard(false)
    self.root:EnableMouse(false)
    if not resume then self.root:Hide() end
    m.view:Hide()
    local ok,why=pcall(m.Finish,m,saved)
    self:Blur()
    if resume then
        self.mode=self.editor
        if interrupted or not self.root:IsShown() then
            -- A binding save never commits a layout, even during shutdown.
            self:Close(nil,true)
        else
            self.editor.view:Show()
            self.root:EnableMouse(true)
            self.root:EnableKeyboard(true)
        end
    else
        self:ReturnSettings(interrupted)
    end
    if not ok then error(why,0) end
end
SLASH_DFUIEDIT1="/dfedit"
SLASH_DFUIBIND1="/dfbind"
SlashCmdList.DFUIEDIT=function() I:Open("editor") end
SlashCmdList.DFUIBIND=function() I:Open("binding") end
end

-- 布局编辑器仅在主动打开时创建控件。
do
local I=DFUI.Interaction
local E=I.editor
local scales={
    DFUIMicroMenuContainer={"Micro","microScale"}, MainMenuBarBackpackButton={"Bags","bagScale"},
    DFUILootFrame={"Loot","scale"},
    DFUIDispelQueue={"Dispel","scale"},
    PlayerFrame={"Player","frameScale"}, TargetFrame={"Target","frameScale"},
    TargetofTargetFrame={"Mini","totFrameScale"}, PetFrame={"Mini","petFrameScale"},
    DFUI_MainBar={"Bars","mainBarScale"}, MultiBarBottomLeft={"Bars","multiBarOneScale"},
    MultiBarBottomRight={"Bars","multiBarTwoScale"},MultiBarLeft={"Bars","multiBarThreeScale"},
    MultiBarRight={"Bars","multiBarFourScale"}, DFUI_PetBar={"Bars","petbarScale"},
    DFUI_ShapeshiftBar={"Bars","shapeshiftScale"},DFUIFocusFrame={"Focus","focusFrameScale"},
    DFUIRaidFrame={"Raid","scale"},DFUICastbar={"Cast","barWidth"},Minimap={"Map","mapSize"}
}
local bottomBars={DFUI_MainBar=true,MultiBarBottomLeft=true,MultiBarBottomRight=true,
    DFUI_PetBar=true,DFUI_ShapeshiftBar=true,DFUI_XPBar=true,DFUI_RepBar=true}
local function bottom(a) return bottomBars[a.f:GetName()] end
local function round(n) return math.floor(n+.5) end
local function clamp(n,a,b) return math.max(a,math.min(b,n)) end
-- Screen guides use UIParent. Context rows and their artwork use local offsets.
local function point(f,x,y,relative)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",relative or UIParent,"TOPLEFT",x,-y)
end
-- 布局草稿只含几何与关联。原有坐标与真实按钮由各模块继续持有。
local pins={"TOPLEFT","TOP","TOPRIGHT","LEFT","CENTER","RIGHT","BOTTOMLEFT","BOTTOM","BOTTOMRIGHT"}
local pinNames={"左上","上方","右上","左侧","中心","右侧","左下","下方","右下"}
local function factors(p)
    return string.find(p,"LEFT") and 0 or string.find(p,"RIGHT") and 1 or .5,
        string.find(p,"TOP") and 0 or string.find(p,"BOTTOM") and 1 or .5
end
local function copy(t)
    if type(t)~="table" then return t end
    local r={}
    for k,v in pairs(t) do r[k]=copy(v) end
    return r
end
local function same(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function profile()
    local p=DFUI_CUR_PROFILE or {}
    local name=p[UnitName("player")] or "Default"
    local all=type(p.__layouts)=="table" and p.__layouts or {}
    local lib=type(all[name])=="table" and all[name] or {}
    return lib,name
end
function E:CurrentLibrary() return profile() end
local function bounded(v,lo,hi)
    return type(v)=="number" and v>=lo and v<=hi
end
local function columnCount(n)
    return bounded(n,1,10) and n==math.floor(n)
end
-- 档案导入、重置位置后仅沿用仍与上次保存相符的关系。不要在读取时改写存档。
local function validMeta(m,positions)
    local t=type(m)=="table" and copy(m) or {}
    local function matches(id)
        return not positions or same(positions[id],DFUI_FRAMEPOS[id])
    end
    t.parts=DFUI.hudParts:Validate(t.parts)
    if type(t.partyGrid)~="table" then t.partyGrid=nil end
    for _,key in ipairs({"links","locks","cols","group"}) do
        if type(t[key])~="table" then t[key]={} end
    end
    for id,n in pairs(t.cols) do
        if not columnCount(n) or not matches(id) then t.cols[id]=nil end
    end
    for id in pairs(t.locks) do if not matches(id) then t.locks[id]=nil end end
    if not matches("PlayerFrame") or not matches("TargetFrame") then t.mirror=nil end
    for id in pairs(t.group) do
        if not matches(id) then t.group={} break end
    end
    if not t.group.DFUI_MainBar then t.group={} t.stack=nil end
    if not bounded(t.space,0,40) then t.space=nil end
    if not t.stack or not bounded(t.percent,50,160) then t.percent=nil t.scaleBase=nil end
    if type(t.scaleBase)~="table" then t.scaleBase=nil end
    for id,b in pairs(t.scaleBase or {}) do
        if type(b)~="table" or not bounded(b.last,0,2) or not bounded(b.lastGap,0,20)
            or not bounded(b.value,0,4) or not bounded(b.spacing,0,40) then t.scaleBase[id]=nil end
    end
    for id,l in pairs(t.links) do
        if id=="ChatFrame1" or type(l)~="table" or l.parent=="ChatFrame1" or type(l.parent)~="string" or not bounded(l.side,1,4)
            or l.side~=math.floor(l.side) or not bounded(l.gap,-32768,32768)
            or not bounded(l.offset or 0,-32768,32768) or not matches(id) or not matches(l.parent)
            or t.group[id] or t.mirror and (id=="PlayerFrame" or id=="TargetFrame") then
            t.links[id]=nil
        end
    end
    for id in pairs(t.links) do
        local seen,node={},id
        while t.links[node] do
            if seen[node] then t.links[id]=nil break end
            seen[node]=true node=t.links[node].parent
        end
    end
    return t
end
local function outside(a)
    return math.max(0,-a.x,-a.y,a.x+a.w-E.sw,a.y+a.h-E.sh)
end
local function overlaps(a,b)
    return a.x<b.x+b.w and b.x<a.x+a.w and a.y<b.y+b.h and b.y<a.y+a.h
end
local function factor(a) return 1/DFUI:UIParentToFrameScale(a.f) end
local function shortBar(a)
    if a.id=="DFUI_ShapeshiftBar" then return "ShapeshiftButton",math.min(10,GetNumShapeshiftForms and GetNumShapeshiftForms() or 0) end
    if a.id=="DFUI_PetBar" then return "PetActionButton",10 end
end
local function content(a)
    -- The first roll clears the action bars and the screen edges. Start dragging
    -- at that visible position, without writing the automatic nudge to the profile.
    if a.f==DFUIRollAnchor and type(a.f.RollOffset)=="function" then
        local l,r,t,b=E.bounds(a.f)
        if not l then return end
        local x,y=a.f:RollOffset()
        local z=factor(a)
        return l+x*z,r+x*z,t+y*z,b+y*z
    end
    -- The closed loot frame only retains its last drop's dimensions. Project
    -- the four example rows around the same anchor, leaving live slots alone.
    if a.lootPreview and not a.f:IsVisible() then
        local l,r,t,b=E.bounds(a.f)
        if not l then return end
        local fx,fy=factors(a.f:GetPoint(1) or "TOPLEFT")
        local scale=factor(a)
        local w,h=a.lootPreview:GetWidth()*scale,a.lootPreview:GetHeight()*scale
        l,t=l+(r-l-w)*fx,t-(t-b-h)*fy
        return l,l+w,t,t-h
    end
    if a.f==DFUI_BuffBar_Buffs then
        local l,r,t,b=E.bounds(a.f)
        if not l then return end
        -- Reserve the collapse control even when a short buff hides the arrow.
        local arrow=a.f.toggle
        if arrow then r=r+arrow:GetWidth()*factor(a) end
        for _,row in pairs({DFUI_BuffBar_Debuffs,DFUI_BuffBar_Weapons}) do
            if row:IsVisible() and not row.hudDetached then
                local x,x2,y,y2=E.bounds(row)
                if x and x2>x and y>y2 then l,r,b=math.min(l,x),math.max(r,x2),math.min(b,y2) end
            end
        end
        return l,r,t,b
    end
    -- 旧姿态/宠物条宽 360，首按钮有内缩。选框用子按钮并集，写回仍用父容器。
    local prefix,n=shortBar(a)
    if not prefix or n<1 then return end
    local l,r,t,b
    for i=1,n do
        local f=_G[prefix..i]
        if not f then return end
        local x,x2,y,y2=E.bounds(f)
        if not x or x2<=x or y<=y2 then return end
        l,r,t,b=math.min(l or x,x),math.max(r or x2,x2),math.max(t or y,y),math.min(b or y2,y2)
    end
    return l,r,t,b
end
local function snapshot(a)
    return {a=a,x=a.x,y=a.y,w=a.w,h=a.h,pin=a.pin,value=a.value,gap=a.gap,grid=a.grid,height=a.height,cols=a.cols,dirty=a.dirty,detached=a.detached,raised=a.raised}
end
local function restoreAnchors(a)
    if a.chat then DFUI.ChatDock:FinishHUD(false) return end
    a.f:ClearAllPoints()
    for _,pt in ipairs(a.anchors) do a.f:SetPoint(pt[1],pt[2],pt[3],pt[4],pt[5]) end
end
local function group(a)
    return E.linked and (E.meta.group[a.id] or (not next(E.meta.group) and bottom(a) and a.f:IsVisible()))
end
local function locked(a) return E.meta.locks[a.id] end
local function capture(a)
    local s={a=a or E.selected,sample=E.panelSample,meta=copy(E.meta),linked=E.linked,items={},prefs=E:CloneOptions(E.prefs),single=E.single,party=E.party,raid=E.raid}
    s.skillDraft=copy(E.skillDraft)
    s.roster=s.a and (s.a.virtual or s.a.party) and true or false
    for _,b in ipairs(E.items) do table.insert(s.items,snapshot(b)) end
    return s
end
function E:Checkpoint(a) return capture(a) end
function E:RememberGesture(s)
    if table.getn(self.history)>=60 then table.remove(self.history,1) end
    table.insert(self.history,s)
    self.redo={}
end
local function remember(s)
    E:RememberGesture(s)
end
local function config(a,field)
    if field=="value" then return a.scale[1],a.scale[2] end
    if field=="height" then return "Cast","barHeight" end
    return "Bars",a.prefix..(field=="gap" and "Spacing" or "Grid")
end
local function applyScale(f,value)
    f:SetScale(value)
    if f==DFUI_BuffBar_Buffs then
        for _,row in pairs({DFUI_BuffBar_Debuffs,DFUI_BuffBar_Weapons}) do row:SetScale(value*(row.hudScale or 1)) end
    end
end
local function resize(a,v,editor)
    if a.skill then
        if v.value and v.value~=a.value then
            local owner=editor or E
            local g=owner:SkillGroup(a)
            local slide=owner.slide
            if a.skill==4 and slide and slide.grip then
                -- Wheel and grip use one bar-width step per icon-size step.
                -- Measure one bar at gesture start, even in a multi-column group.
                slide.barWidth=slide.barWidth or DFUI.SkillAlerts:BarWidth(g)
                local steps=(v.value-slide.def[5])/slide.def[8]
                g.width=clamp(slide.barWidth+steps*10,120,440)
            end
            g.size=v.value
            DFUI.SkillAlerts:Render(GetTime())
        end
        return
    end
    if a.chat then
        local m=a.chat
        if v.chatWidth then
            a.w,a.h=v.chatWidth*m.scale+m.extraW,v.chatHeight*m.scale+m.extraH
        else a.w,a.h=v.w,v.h end
        return
    end
    if not a.scale or (a.localScale and v.value==nil) or (v.value==a.value and v.gap==a.gap and v.grid==a.grid and v.height==a.height and v.cols==a.cols) then return end
    local f=a.f
    if a.prefix and type(DFUI.PreviewBarLayout)=="table" and DFUI.PreviewBarLayout[f] then
        DFUI.PreviewBarLayout[f](v.value,v.gap,v.grid,v.cols)
    elseif a.id=="DFUICastbar" then
        f:SetWidth(v.value) f:SetHeight(v.height)
    elseif a.id=="Minimap" then
        f:SetWidth(v.value) f:SetHeight(v.value)
    else applyScale(f,v.value) end
    a.value,a.gap,a.grid,a.height,a.cols=v.value,v.gap,v.grid,v.height,v.cols
    E:Read(a)
end
function E:Place(a,x,y)
    a.x,a.y=x,y
    a.raised=nil
    a.dirty=true
    if a.skill then
        local g=self:SkillGroup(a)
        g.x,g.y,g.moved=x+(a.w-self.sw)/2,self.sh-y-a.h,true
        a.f.hudBottom=g.y
        a.f:ClearAllPoints()
        a.f:SetPoint("BOTTOM",UIParent,"BOTTOM",g.x,g.y)
        return
    end
    if a.chat then DFUI.ChatDock:PreviewHUD(a,self.sh) return end
    if a.virtual then a.keep=nil return end
    local ratio=DFUI:UIParentToFrameScale(a.f)
    point(a.f,(x-(a.dx or 0))*ratio,(y-(a.dy or 0))*ratio)
    if a.f==DFUIRollAnchor then self:Read(a) end
end
function E:Apply(s)
    self.meta,self.linked=copy(s.meta),s.linked
    self.skillDraft=copy(s.skillDraft)
    self.single=s.single
    self:ApplyOptions(s.prefs)
    for _,v in ipairs(s.items) do
        local a=v.a
        if a.skill then
            a.pin,a.dirty=v.pin,v.dirty
        elseif a.virtual then
            a.x,a.y,a.w,a.h,a.pin,a.dirty=v.x,v.y,v.w,v.h,v.pin,v.dirty
            self:UpdateTeam(a)
        elseif a.dirty or v.dirty then
            resize(a,v)
            a.pin=v.pin a.detached=v.detached
            if v.dirty then self:Place(a,v.x,v.y)
            else restoreAnchors(a) a.dirty=nil end
            a.raised=v.raised
        end
    end
    if self.skillRows then DFUI.SkillAlerts:Render(GetTime()) end
    for _,a in ipairs(self.items) do self:Read(a) self:Draw(a) end
end
function E:Undo(again)
    local from,to=self.history,self.redo
    if again then from,to=to,from end
    local s=table.remove(from)
    if s then
        -- Keep the gesture's roster context even if a preview switch cleared selection.
        local reverse=capture()
        reverse.roster=s.roster
        table.insert(to,reverse)
        if s.roster then
            self.party,self.raid=s.party,s.raid
        end
        self:Apply(s)
        if s.a then self:Select(s.a)
        elseif s.sample then self:Select(s.sample)
        else self:ClearSelection() end
    end
end
local function changed(a)
    local v=a.initial
    if a.chat and (math.abs(a.w-v.w)>.001 or math.abs(a.h-v.h)>.001) then return true end
    if a.virtual then
        local x,y=factors(a.pin)
        return a.pin~=v.pin or math.abs(a.x-v.x+(a.w-v.w)*x)>.001 or math.abs(a.y-v.y+(a.h-v.h)*y)>.001
    end
    local chain=a.detached and E.byId[a.detached]
    local detached=chain and chain.dirty and (math.abs(chain.x-chain.initial.x)>.001 or math.abs(chain.y-chain.initial.y)>.001)
    return detached or a.party and E.prefs.Mini.partyFrameScale~=E.basePrefs.Mini.partyFrameScale or a.pin~=v.pin or a.value~=v.value or a.grid~=v.grid or a.gap~=v.gap or a.cols~=v.cols or a.height~=v.height
        or math.abs(a.x-v.x)>.001 or math.abs(a.y-v.y)>.001
end
function E:Check()
    local count,bad=0,nil
    for _,a in ipairs(self.items) do
        if a.dirty and changed(a) then
            if not a.skill then count=count+1 end
            if outside(a)>.01 then bad=bad or a end
        end
    end
    for _,a in ipairs(self.items) do
        if a.virtual and self:HasOptions(a) and outside(a)>.01 and outside(a)>outside(a.initial)+.01 then bad=bad or a end
    end
    return count,bad,not same(self.meta,self.original) or not same(self.prefs,self.basePrefs)
end
local function parent(a)
    local link=E.meta.links[a.id]
    return link and E.byId[link.parent],link
end
local function attach(a,p,l)
    local x,y=p.x,p.y
    local d=l.gap*E.pixel
    if l.side==1 then y=y-a.h-d
    elseif l.side==2 then y=y+p.h+d
    elseif l.side==3 then x=x-a.w-d
    else x=x+p.w+d end
    if l.side<=2 then x=x+(l.offset or 0)*E.pixel else y=y+(l.offset or 0)*E.pixel end
    return x,y
end
local function depends(a,root)
    local seen={}
    while a and not seen[a] do
        if a==root then return true end
        seen[a]=true
        a=parent(a)
    end
end
local function related(a,b)
    return a==b or a.party and b.party and not E.single and not E.multi or E.multi and E.multi[a] and E.multi[b] or group(a) and group(b) or E.meta.mirror and
        (a.id=="PlayerFrame" or a.id=="TargetFrame") and (b.id=="PlayerFrame" or b.id=="TargetFrame")
end
local stack={"DFUI_MainBar","MultiBarBottomLeft","MultiBarBottomRight","DFUI_PetBar","DFUI_ShapeshiftBar","DFUICastbar","DFUI_XPBar","DFUI_RepBar"}
local function reflow()
    local m=E.byId.DFUI_MainBar
    if not m or not E.meta.stack then return end
    local cx,base=m.x+m.w/2,m.y+m.h
    for _,id in ipairs(stack) do
        local a=E.byId[id]
        if a and group(a) and (not E.meta.collapse or a.f:IsVisible() or a==m) then
            E:Place(a,cx-a.w/2,base-a.h)
            base=a.y-(E.meta.space or 8)*E.pixel
        end
    end
end
local function reflect()
    local p,t=E.byId.PlayerFrame,E.byId.TargetFrame
    if p and t then E:Place(t,E.sw-p.x-p.w,p.y+(p.h-t.h)/2) end
end
local function solve(a,seen)
    if seen[a] then return end
    seen[a]=true
    local p,l=parent(a)
    if p then
        solve(p,seen)
        if p.dirty or a.dirty then E:Place(a,attach(a,p,l)) end
    end
end
function E:Resolve()
    local seen={}
    for _,a in ipairs(self.items) do solve(a,seen) end
end
function E:Complete(s)
    self:Resolve()
    for _,v in ipairs(s.items) do
        local a=v.a
        if locked(a) and s.meta.locks[a.id] and not same(v,snapshot(a)) then
            self:Apply(s) self:Refresh() I:Say(string.format(DFUI.L("请先解锁「%s」。"),DFUI.L(a.name))) return
        end
    end
    local diff=not same(self.meta,s.meta) or not same(self.prefs,s.prefs) or self.linked~=s.linked or not same(self.skillDraft,s.skillDraft)
    if not diff then
        for _,v in ipairs(s.items) do if not same(v,snapshot(v.a)) then diff=true break end end
    end
    if diff then remember(s) end
    for _,a in ipairs(self.items) do self:Draw(a) end
    self:Refresh()
end
function E:Restore(a)
    if locked(a) then return end
    if a.skill then
        if not self.skillDraft then return end
        local before=capture(a)
        self.skillDraft[a.skill]=copy(DFUI.SkillAlerts.db.groups[a.skill])
        a.dirty=nil
        DFUI.SkillAlerts:Render(GetTime())
        self:Complete(before)
        return
    end
    if a.virtual or a.party and (not self.single or self:ChangedPanel(a)) or not a.party and self:HasOptions(a) then
        self:ResetOptions(a) return
    end
    if not a.dirty then return end
    local s=capture(a)
    if group(a) or parent(a) or self.meta.mirror and (a.id=="PlayerFrame" or a.id=="TargetFrame") then
        I:Say("请先解除联动，或使用撤销。") return
    end
    resize(a,a.initial) restoreAnchors(a) a.pin=a.initial.pin a.dirty=true
    self:Read(a)
    self.meta.cols[a.id]=self.original.cols[a.id]
    if a.party then
        for _,b in ipairs(self.items) do
            if b.detached==a.id and not changed(b) then
                restoreAnchors(b) self:Read(b)
                b.detached,b.dirty=nil,nil
            end
        end
    elseif a.prefix then self:RaiseStack(s,a) end
    self:Complete(s)
    if not changed(a) then a.dirty=nil self:Refresh() end
end
function E:RestoreMembers(a,party)
    for _,b in ipairs(self.items) do
        if b==a or party and (b.party or b.id=="DFUIPartyGrid") then
            local v=b.initial
            b.pin=v.pin
            if b.virtual then
                b.x,b.y,b.w,b.h=v.x,v.y,v.w,v.h
                self:UpdateTeam(b)
            else
                resize(b,v) restoreAnchors(b) self:Read(b)
            end
            b.dirty,b.detached,b.raised=nil,nil,nil
        end
    end
end
function E:GestureOrigin(a)
    local s=snapshot(a)
    s.before=self:Checkpoint(a)
    s.geometry=self
    s.members={} s.moving={}
    s.minX,s.maxX=-a.x,self.sw-a.x-a.w
    s.minY,s.maxY=-a.y,self.sh-a.y-a.h
    return s
end
function E:MoveStart(a)
    local s=self:GestureOrigin(a)
    if a.party and not self.single and not self.multi then s.bounds=self:PartyBounds() end
    for _,b in ipairs(self.items) do
        local root=b
        local n=0
        while not related(a,root) and parent(root) and n<table.getn(self.items) do root=parent(root) n=n+1 end
        if related(a,root) then
            if locked(b) then s.block=b end
            s.moving[b]=true
            local v=snapshot(b)
            if root~=a and self.meta.mirror and (a.id=="PlayerFrame" or a.id=="TargetFrame") then v.flip=true end
            if b~=a then table.insert(s.members,v) end
            local l,r=-b.x,self.sw-b.x-b.w
            if v.flip then l,r=-r,-l end
            s.minX,s.maxX=math.max(s.minX,l),math.min(s.maxX,r)
            s.minY,s.maxY=math.max(s.minY,-b.y),math.min(s.maxY,self.sh-b.y-b.h)
        end
    end
    -- The stock party slots may be chained to each other. Freeze the child at
    -- its original position when editing just its parent, without touching peers.
    if a.party and self.single then
        s.freeze={}
        for _,b in ipairs(self.items) do
            if b.party and not s.moving[b] and not b.dirty then
                for _,pt in ipairs(b.anchors) do
                    if pt[2]==a.f or pt[2]==a.id then
                        if locked(b) then s.block=b end
                        table.insert(s.freeze,snapshot(b)) break
                    end
                end
            end
        end
    end
    if self.meta.mirror and a.id=="PlayerFrame" then s.maxX=math.min(s.maxX,self.sw/2-a.w-a.x)
    elseif self.meta.mirror and a.id=="TargetFrame" then s.minX=math.max(s.minX,self.sw/2-a.x) end
    return s
end
function E:Move(s,x,y)
    local dx,dy=clamp(x-s.x,s.minX,s.maxX),clamp(y-s.y,s.minY,s.maxY)
    for _,v in ipairs(s.freeze or {}) do
        v.a.detached=s.a.id
        self:Place(v.a,v.x,v.y)
    end
    self:Place(s.a,s.x+dx,s.y+dy)
    for _,v in ipairs(s.members) do
        self:Place(v.a,v.x+(v.flip and -dx or dx),v.y+dy)
        self:Draw(v.a)
    end
    if s.a.skill then return end
    local p,l=parent(s.a)
    if p and not s.moving[p] then
        local a=s.a
        local gap=({p.y-a.y-a.h,a.y-p.y-p.h,p.x-a.x-a.w,a.x-p.x-p.w})[l.side]
        l.gap=gap/self.pixel
        l.offset=(l.side<=2 and a.x-p.x or a.y-p.y)/self.pixel
    end
end
local function unchanged(s,x,y)
    return math.abs(x-s.x)<.001 and math.abs(y-s.y)<.001
end
function E:Change(x,y)
    if not self.selected then return end
    local s=self:MoveStart(self.selected)
    if s.block then I:Say(string.format(DFUI.L("请先解锁「%s」。"),DFUI.L(s.block.name))) return end
    if s.minX>s.maxX or s.minY>s.maxY then I:Say("当前尺寸放不下，请先缩小或换列。") return end
    x,y=s.x+clamp(x-s.x,s.minX,s.maxX),s.y+clamp(y-s.y,s.minY,s.maxY)
    if not unchanged(s,x,y) then self:Move(s,x,y) self:RememberGesture(s.before) end
    self:Refresh()
end
local function scaleBy(a,key,value,keepGap,editor)
    editor=editor or E
    local v=snapshot(a)
    v[key]=value
    if keepGap and a.gap then v.gap=clamp(a.gap*a.value/value,0,20) end
    local fx,fy=factors(a.pin)
    if a.id=="DFUI_MainBar" or a.id=="MultiBarBottomLeft" or a.id=="MultiBarBottomRight" then fx,fy=.5,1
    elseif a.id=="DFUICastbar" then fx=.5 end
    a.dirty=true
    resize(a,v,editor)
    local old=v
    editor:Place(a,old.x+(old.w-a.w)*fx,old.y+(old.h-a.h)*fy)
end
function E:Adjust(key,value)
    local a=self.selected
    if not a or locked(a) or not a.scale or value==a[key] then return end
    local s=capture(a)
    if key=="cols" then self.meta.cols[a.id]=value end
    scaleBy(a,key,value)
    if group(a) then reflow() end
    if self.meta.mirror and (a.id=="PlayerFrame" or a.id=="TargetFrame") then reflect() end
    self:Complete(s)
end
function E:Zoom(dir)
    local a=self.selected
    if not a or locked(a) then return end
    if a.virtual then
        self:TeamStep("scale",clamp(round(self:TeamDB(a).scale*100)+dir*5,50,200))
        return
    elseif a.party and self.prefs.Mini.partyFrameScale then
        self:TeamStep("partyScale",clamp(round(self.prefs.Mini.partyFrameScale*100)+dir*5,70,130))
        return
    end
    if not a.scale then return end
    local r=a.range
    self:Adjust("value",clamp(round((a.value+dir*r[3])*100)/100,r[1],r[2]))
end
function E:Grid()
    local step=self.cell*self.pixel
    local n=0
    for axis=1,2 do
        local count=math.min(256,math.floor((axis==1 and self.sw or self.sh)/step/2))
        for i=-count,count do
            n=n+1
            local l=self.lines[n] or self.grid:CreateTexture(nil,"BACKGROUND")
            self.lines[n]=l
            l:SetTexture(.59,.85,1,i==0 and .32 or .075)
            l:SetWidth(axis==1 and self.pixel or self.sw)
            l:SetHeight(axis==1 and self.sh or self.pixel)
            point(l,axis==1 and self.sw/2+i*step or 0,axis==2 and self.sh/2+i*step or 0)
            l:Show()
        end
    end
    for j=n+1,table.getn(self.lines) do self.lines[j]:Hide() end
end
-- Reuse the frame list's dark buttons. Keep the editor's action contract
-- for dynamic captions, disabled clicks and switching between toolbar widths.
function E:Action(p,t,x,y,w,fn,h)
    local b
    b=I:Button(p,t,x,y,w,function()
        if not b.dfDisabled then fn() end
    end)
    if h then b:SetHeight(h) end
    b.label=b.text
    function b:SetLabel(value)
        self.text:SetText(value)
        local style=DFUI.tools
        style.FitCaption(self.text,self:GetWidth()-12,style.GUIFont(),style.ScaledSize(DFUI.Typography.body),"")
    end
    function b:SetEnabledDF(on)
        local disabled=not on or on==0
        if self.dfDisabled==disabled then return end
        self.dfDisabled=disabled
        if disabled then self:Disable() else self:Enable() end
    end
    b:SetLabel(DFUI.L(t))
    return b
end
function E:BuildExtra()
    local p=I:Panel(self.view,"布局工具",260,430,"RIGHT",-12,0)
    self.extra=p
    self.extraClose=I:PanelClose(p,function() E:Panel(nil) E:Refresh() end)
    self.caption=I:Text(p,"",15,42,232,"groupTitle",nil,"CENTER")
    self.actions={}
    for i=1,10 do
        local y=66+(i-1)*31
        local r={}
        r.btn=I:Button(p,"",14,y,232,function() r.fn(1) end)
        r.dec=I:Button(p,"-",14,y,32,function() r.fn(-1) end)
        r.val=I:Button(p,"",50,y,160,function() r.fn(1) end)
        r.inc=I:Button(p,"+",214,y,32,function() r.fn(1) end)
        self.actions[i]=r
    end
    self.info=I:Text(p,"",15,378,231,"note")
    self.returnBtn=self:Action(self.view,"返回编辑",0,0,128,function() E:Preview(false) end)
    self.returnBtn:ClearAllPoints() self.returnBtn:SetPoint("TOP",UIParent,"TOP",0,-22)
    self.returnBtn:SetFrameStrata("DIALOG") self.returnBtn:SetFrameLevel(170) self.returnBtn:Hide()
    self.marks=CreateFrame("Frame",nil,self.view)
    self.marks:SetAllPoints(self.view)
    self.marks:SetFrameStrata("DIALOG") self.marks:SetFrameLevel(120)
    self.marks:EnableMouse(false)
    self.dot=self.marks:CreateTexture(nil,"OVERLAY")
    self.dot:SetTexture(1,.84,.2,1) self.dot:SetWidth(6) self.dot:SetHeight(6)
    self.dot:Hide()
    self.markX=self.marks:CreateTexture(nil,"OVERLAY")
    self.markY=self.marks:CreateTexture(nil,"OVERLAY")
    for _,line in ipairs({self.markX,self.markY}) do line:SetTexture(.48,.92,1,.9) line:Hide() end
    self.measure=I:Text(self.marks,"",0,0,190,"alert",nil,"CENTER")
    self.measure:Hide()
end
function E:Marks()
    self.markX:Hide() self.markY:Hide() self.measure:Hide()
    if self.clean or self.drag or self.slide or not self.selected then return end
    local a=self.selected
    local x,y,w,h,label
    if self.page=="mirror" and self.byId.PlayerFrame and self.byId.TargetFrame then
        local p,t=self.byId.PlayerFrame,self.byId.TargetFrame
        x,y=p.x+p.w,p.y+p.h/2
        w,h=t.x-x,0
        label="间距 "..round(w/self.pixel)
        self.markY:SetWidth(1) self.markY:SetHeight(self.sh) point(self.markY,self.sw/2,0) self.markY:Show()
        self:Draw(t)
    elseif self.page=="group" and self.meta.stack and self.byId.DFUI_MainBar then
        local b=self.byId.DFUI_MainBar
        x,y,w,h=b.x+b.w+8,b.y-(self.meta.space or 8)*self.pixel,0,(self.meta.space or 8)*self.pixel
        label="间距 "..(self.meta.space or 8)
    elseif self.inspector and self.inspector:IsVisible() and self.inspector.tab=="锚点" and a and parent(a) then
        local p,l=parent(a)
        x,y=a.x+a.w/2,a.y+a.h/2 w,h=p.x+p.w/2-x,p.y+p.h/2-y
        label="间距 "..round(l.gap)
    elseif self.inspector and self.inspector:IsVisible() and self.inspector.tab=="锚点" and a then
        x,y,w,h=a.x,a.y-6,a.w,0 label=round(a.w/self.pixel).." × "..round(a.h/self.pixel)
    end
    if x then
        if w~=0 then self.markX:SetWidth(math.abs(w)) self.markX:SetHeight(1) point(self.markX,math.min(x,x+w),y) self.markX:Show() end
        if h~=0 then self.markY:SetWidth(1) self.markY:SetHeight(math.abs(h)) point(self.markY,x+w,math.min(y,y+h)) self.markY:Show() end
        self.measure:SetText(label)
        point(self.measure,clamp(x+w/2-95,0,self.sw-190),clamp(y+h/2-22,0,self.sh-20))
        self.measure:Show()
    end
end
function E:Page(k)
    self:Panel(nil)
    if (k=="anchor" or k=="pins") and self.inspector then
        self:SetEditTab("锚点")
        return
    end
    self.page=k
    if k=="exit" then
        if not self.exitShade then
            local shade=CreateFrame("Frame",nil,self.view)
            shade:SetAllPoints(self.view)
            shade:SetFrameStrata("FULLSCREEN_DIALOG")
            shade:EnableMouse(true)
            local dim=shade:CreateTexture(nil,"BACKGROUND")
            dim:SetAllPoints(shade) dim:SetTexture(0,0,0,.55)
            local dialog=I:Panel(shade,"你有未保存的改动",480,180,"CENTER",0,0)
            dialog:SetFrameStrata("FULLSCREEN_DIALOG")
            dialog:SetFrameLevel(shade:GetFrameLevel()+5)
            dialog:SetMovable(false)
            dialog:SetScript("OnDragStart",nil)
            dialog:SetScript("OnDragStop",nil)
            self.exitShade,self.exitDialog=shade,dialog
            self.exitHint=I:Text(dialog,"",30,60,420,"body",nil,"CENTER")
            self.continueEdit=self:Action(dialog,"取消",22,126,140,function() E:Panel(nil) E:Refresh() end)
            self.discardEdit=self:Action(dialog,"放弃更改",170,126,140,function() I:Close() end)
            DFUI.tools.ButtonRole(self.discardEdit,"danger")
            self.saveEdit=self:Action(dialog,"保存并退出",318,126,140,function()
                E:Panel(nil)
                E:Commit()
                if I.mode==E then E:Refresh() end
            end)
        end
        local n,bad=self:Check()
        self.exitHint:SetText(bad and DFUI.L("有框体超出屏幕，请先调整位置或放弃更改。") or
            (n>0 and string.format(DFUI.L("已调整 %d 个框体。保存布局还是放弃这次更改？"),n) or DFUI.L("布局有未保存的更改，是否保存？")))
        self.saveEdit:SetEnabledDF(not bad)
        self.exitShade:Show()
        return
    end
    self:Panel("extra")
    self:Refresh()
end
function E:Preview(on)
    self.clean=on
    self:DrawPlateSample()
    self:DrawGryphons()
    DFUI.hudParts:Draw()
    if on then self.shade:Hide() else self.shade:Show() end
    self:OutlineParty()
    if on then
        self:Panel(nil) self.tools:Hide() self.returnBtn:Show()
        self:Sample(false)
        self.gridWasVisible=self.grid:IsShown() self.grid:Hide() self.dot:Hide()
        for _,a in ipairs(self.items) do
            a.box:Hide()
            if a.skill then a.f.caption:Hide() end
        end
    else
        self.tools:Show() self.returnBtn:Hide() self:Sample(true)
        if self.gridWasVisible then self.grid:Show() end
        -- Party changes can arrive while all editor overlays are hidden.
        self:RosterChanged(true)
    end
end
function E:Exit()
    if self.trial or self.drag or self.slide then return end
    if DFUI.SkillAlerts and DFUI.SkillAlerts.owner==self then DFUI.SkillAlerts:Move(false,true) end
    local n,_,meta=self:Check()
    if n>0 or meta or self.pending or self.skillDraft then self:Page("exit") else I:Close() end
end
local function toggle(v) return v and DFUI.L("开") or DFUI.L("关") end
local function cycle(v,n) return math.mod(v-1+n,n)+1 end
function E:Pin(i)
    local a=self.selected
    if a.meter or a.chat or a.skill then return end
    if locked(a) or parent(a) or group(a) or (self.meta.mirror and a.id=="TargetFrame") then I:Say("请先解锁或解除联动。") return end
    if a.pin==pins[i] then return end
    remember(capture(a))
    a.pin=pins[i] a.dirty=true
    self:Refresh()
end
function E:Link(a,p,side,gap)
    if not p or depends(p,a) then I:Say("不能相互跟随，请换一个框体。") return end
    if a.skill or p.skill then return end
    if a.chat or p.chat then I:Say("聊天窗口按角色保存位置，可用多选一起移动。") return end
    if a.meter or p.meter then I:Say("战斗统计按角色保存位置，可用多选一起移动。") return end
    if locked(a) or group(a) or self.meta.mirror and (a.id=="TargetFrame" or a.id=="PlayerFrame") then
        I:Say("请先解锁或解除联动。") return
    end
    local s=capture(a)
    self.meta.links[a.id]={parent=p.id,side=side,gap=gap}
    a.dirty=true self:Complete(s)
end
function E:Unlink(a)
    if not self.meta.links[a.id] then return end
    local s=capture(a) self.meta.links[a.id]=nil
    self:Place(a,a.x,a.y) self:Complete(s)
end
function E:Group(mode)
    local s=capture()
    if mode then
        local selected={}
        for _,id in ipairs(stack) do
            local a=self.byId[id]
            if a and (self.members[id] or id=="DFUI_MainBar") then
                if parent(a) or locked(a) then I:Say(string.format(DFUI.L("请先解除「%s」的跟随或锁定。"),DFUI.L(a.name))) return end
                selected[id]=true
            end
        end
        if not selected.DFUI_MainBar then I:Say("请先启用主动作条。") return end
        self.meta.group=selected
    else self.meta.group={} end
    self.linked=mode and true or false
    if mode~="stack" or not same(self.meta.group,s.meta.group) then
        self.meta.percent,self.meta.scaleBase=nil,nil
    end
    self.meta.stack=mode=="stack" or nil
    if self.meta.stack then reflow() end
    self:Complete(s)
end
function E:GroupScale(step)
    if not self.meta.stack then I:Say("请先选择等距排列。") return end
    local s=capture()
    local percent=clamp((self.meta.percent or 100)+step*5,50,160)
    local old=self.meta.percent or 100
    if percent==old then return end
    -- 不能用上一次被限幅的数值当新基准，否则放大后缩回会越变越小。
    local bases=self.meta.scaleBase or {}
    for i=1,3 do
        local a=self.byId[stack[i]]
        if a and group(a) and a.scale then
            local base=bases[a.id]
            if not base or math.abs(base.last-a.value)>.00001 or math.abs(base.lastGap-(a.gap or 0))>.00001 then
                base={value=a.value*100/old,spacing=(a.gap or 0)*a.value}
                bases[a.id]=base
            end
            local v=clamp(base.value*percent/100,a.range[1],a.range[2])
            scaleBy(a,"value",v)
            if a.gap then scaleBy(a,"gap",clamp(base.spacing/v,0,20)) end
            base.last,base.lastGap=a.value,a.gap or 0
        end
    end
    self.meta.scaleBase=percent~=100 and bases or nil
    self.meta.percent=percent~=100 and percent or nil
    reflow() self:Complete(s)
end
function E:Mirror(on,distance)
    local p,t=self.byId.PlayerFrame,self.byId.TargetFrame
    if not p or not t then I:Say("需要启用玩家和目标框体。") return end
    if on~=false and (parent(p) or parent(t) or locked(t) or locked(p)) then I:Say("请先解除框体的跟随或锁定。") return end
    if on~=false and not distance and p.x+p.w>self.sw/2 then I:Say("请先将玩家框体放在屏幕左侧。") return end
    local s=capture(p)
    if on~=nil then self.meta.mirror=on or nil end
    if on~=false then
        if distance then self:Place(p,clamp((self.sw-distance*self.pixel)/2-p.w,0,self.sw/2-p.w),p.y) end
        if p.x+p.w>self.sw/2 then I:Say("请先将玩家框体放在屏幕左侧。") return end
        reflect()
    end
    self:Complete(s)
end
function E:Repair()
    local a=self.selected
    local s=self:MoveStart(a)
    if s.minX>s.maxX or s.minY>s.maxY then I:Say("当前尺寸放不下，请先缩小或换列。") return end
    local function fix(lo,hi)
        local k=math.min(12*self.pixel,(hi-lo)/2)
        return clamp(0,lo+k,hi-k)
    end
    self:Change(a.x+fix(s.minX,s.maxX),a.y+fix(s.minY,s.maxY))
end
function E:OptionText(button,text)
    local fs=button.text
    fs:SetText(DFUI.L(text))
    local path,size,flags=fs:GetFont()
    if path and size then
        fs.dfEditSize=fs.dfEditSize or size
        DFUI.tools.FitCaption(fs,button:GetWidth()-8,path,fs.dfEditSize,flags or "")
    end
end
function E:FollowRows(a,row)
    local p,l=parent(a)
    local pick=self.byId[self.followId] or p or self.byId.PlayerFrame or self.items[1]
    local candidates,index={},1
    for _,other in ipairs(self.items) do
        if other~=a and not other.meter and not other.chat and not depends(other,a) then
            table.insert(candidates,other)
            if other==pick then index=table.getn(candidates) end
        end
    end
    pick=candidates[index]
    if not pick and not l then return end
    if pick then
        row(DFUI.L("参照").." · "..DFUI.L(pick.name),function(d)
            E.followId=candidates[cycle(index+d,table.getn(candidates))].id
            E:Refresh()
        end,true)
        local side=self.side or l and l.side or 1
        local gap=self.followGap or l and l.gap or 14
        row(({"上方靠左","下方靠左","左侧靠上","右侧靠上"})[side],function(d) E.side=cycle(side+d,4) E:Refresh() end,true)
        row(DFUI.L("间距").." "..round(gap),function(d) E.followGap=clamp(gap+d,-100,300) E:Refresh() end,true)
        row(not l and pick==self.byId.PlayerFrame and "跟着玩家框体移动" or "应用跟随",function() E:Link(a,pick,side,gap) end)
    end
    if l then row(DFUI.L("解除跟随").." · "..(p and DFUI.L(p.name) or DFUI.L("未加载")),function() E:Unlink(a) end) end
end
function E:Options()
    if not self.extra:IsShown() or self.drag or not self.items then return end
    local a,k,m=self.selected,self.page,self.meta
    local count=0
    local function row(label,fn,step)
        count=count+1
        local r=E.actions[count] r.fn=fn
        if step then
            r.btn:Hide() r.dec:Show() r.inc:Show() r.val:Show() E:OptionText(r.val,label)
        else
            r.dec:Hide() r.inc:Hide() r.val:Hide() r.btn:Show() E:OptionText(r.btn,label)
        end
    end
    local function go(text,key) row(text,function() E:Page(key) end) end
    local function hint(title,line) E.caption:SetText(DFUI.L(title)) E.info:SetText(DFUI.L(line) or "") end
    local function set(key,v) local s=capture() m[key]=v reflow() E:Complete(s) end
    if k=="more" then
        hint("更多工具",a and "仅在主动选择后建立关联。" or "先选中框体，可调整跟随和组合。")
        if a and not a.meter and not a.chat and not a.skill then go("指定跟随框体","anchor") end
        if a then go("底部组合","group") go("对称布局","mirror") end
        go("网格与对齐","grid")
        if self.redo[1] then row("重做",function() E:Undo(true) end) end
        go("越界检查","limit") go("团队预览","raid") go("我的布局","library")
    elseif k=="grid" then
        local usable=self.grid:IsShown() and self.snap
        hint("网格与对齐",usable and "按住 Alt 自由移动。方向键微调时不会自动对齐。"
            or "对齐网格需要先显示网格并开启贴附。")
        row(DFUI.L("显示网格").." · "..toggle(self.grid:IsShown()),function()
            E:SetGrid(not E.grid:IsShown())
        end)
        row(DFUI.L("网格间距").." "..self.cell,function(d)
            E.cell=({16,32,64})[cycle(({[16]=1,[32]=2,[64]=3})[E.cell]+d,3)]
            E:RememberPreview("cell",E.cell) E:SetGrid(true)
        end,true)
        row(DFUI.L("贴附到界面元素上").." · "..toggle(self.snap),function() E:ToggleSnap() end)
        row(DFUI.L("框体中心对齐网格").." · "..(self.gridSnap and not usable and DFUI.L("未生效") or toggle(self.gridSnap)),function() E.gridSnap=not E.gridSnap E:RememberPreview("gridSnap",E.gridSnap) E:Refresh() end)
        row(DFUI.L("对齐距离").." "..self.dist,function(d) E.dist=clamp(E.dist+d,1,12) E:RememberPreview("distance",E.dist) E:Refresh() end,true)
        go("返回更多工具","more")
    elseif k=="group" then
        hint("底部组合","主动作条下沿固定，其他成员向上排列。解散后保留当前位置。")
        go("选择组合成员","members")
        row("一起移动 · 保留相对位置",function() E:Group("move") end)
        row("等距排列 · 水平居中",function() E:Group("stack") end)
        row(DFUI.L("框体间距").." "..(m.space or 8),function(d) set("space",clamp((m.space or 8)+d,0,40)) end,true)
        row(DFUI.L("三排按钮").." "..(m.percent or 100).."%",function(d) E:GroupScale(d) end,true)
        row(m.collapse and "隐藏时收起空位" or "隐藏时保留空位",function() set("collapse",not m.collapse) end)
        row("解散组合",function() E:Group(nil) end) go("返回更多工具","more")
    elseif k=="members" then
        hint("选择组合成员","主动作条作为基准。返回后选择移动或等距排列。")
        for i,id in ipairs(stack) do
            local b=self.byId[id]
            if b and i>1 then row(b.name.." · "..toggle(self.members[b.id]),function() E.members[b.id]=not E.members[b.id] E:Refresh() end) end
        end
        go("返回底部组合","group")
    elseif k=="mirror" then
        local p,t=self.byId.PlayerFrame,self.byId.TargetFrame
        hint("玩家框体与目标框体","以玩家框体为基准，沿屏幕中线左右对称。")
        row(DFUI.L("保持对称").." · "..toggle(m.mirror),function() E:Mirror(not m.mirror) end)
        if p and t then
            local d=round((t.x-p.x-p.w)/self.pixel)
            row(DFUI.L("中间留空").." "..d,function(dir) E:Mirror(true,math.max(0,d+10*dir)) end,true)
        end
        row("按玩家框体对齐一次",function() E:Mirror(nil) end) go("返回更多工具","more")
    elseif k=="limit" then
        local n=0
        local page=self.limitPage or 0
        for _,b in ipairs(self.items) do
            if outside(b)>.01 then n=n+1 local item=b
                if n>page*5 and n<=page*5+5 then row(DFUI.L(b.name).." · "..DFUI.L("越界").." "..math.ceil(outside(b)/self.pixel),function() E:Select(item) end) end
            end
        end
        if n>5 or page>0 then row("下一页",function() E.limitPage=(page+1)*5<n and page+1 or 0 E:Refresh() end) end
        hint(string.format(DFUI.L("%d 个越界"),n).." · "..(a and DFUI.L(a.name) or DFUI.L("选择框体")),"先选中问题项。原有贴边布局只有修改后才需要修正。")
        if a then row("将所选框体移回屏幕",function() E:Repair() end) end
        if a and (a.id=="MultiBarRight" or a.id=="MultiBarLeft") then row("按侧栏可用高度适配",function() E:TrySide() end) end
        row("撤销上次调整",function() E:Undo() end) go("返回更多工具","more")
    elseif k=="raid" then
        local t=self.byId.DFUIRaidFrame
        local warn=""
        if t and self.raid~=0 then
            for _,b in ipairs(self.items) do if b~=t and b.f:IsVisible() and overlaps(t,b) then warn=string.format(DFUI.L("与%s重叠"),DFUI.L(b.name)) break end end
        end
        hint(DFUI.L("团队预览")..(t and self.raid~=0 and " · "..round(t.w/self.pixel).." × "..round(t.h/self.pixel) or ""),warn~="" and warn.." · "..DFUI.L("可以移动框体或保留重叠。") or "预览人数不会改变实际队伍。")
        for _,n in ipairs({0,10,20,25,40}) do local num=n row((self.raid==n and DFUI.L("当前").." · " or "")..(n==0 and "关闭预览" or n..DFUI.L(" 人")),function() E:ChooseRaid(num) E:Refresh() end) end
        go("返回更多工具","more")
    elseif k=="library" then
        hint("我的布局","副本按角色和配置保存。先预览，点击「保存」后生效。")
        if self.paused then
            row(self.paused.settings and DFUI.gui.EditPanelText("继续编辑") or "继续战斗前的调整",function() E:ResumeMoves() end)
            row(self.paused.settings and "放弃调整" or "放弃战斗前的调整",function() E.paused=nil E:Page("library") end)
        end
        row("另存为副本",function() E:Duplicate() end)
        if self.lib.previous then row("恢复上一版",function() E:TryLayout(E.lib.previous,"恢复上一版") end) end
        for i,v in ipairs(self.lib.slots or {}) do local slot=v row(DFUI.L("预览").." · "..slot.name,function() E:TryLayout(slot,slot.name) end) end
        if self.lib.slots and self.lib.slots[1] then go("管理副本","remove") end
        go("更多工具","more")
    elseif k=="remove" then
        hint("移除布局副本","移除只影响草稿。放弃更改可找回副本。")
        for i,v in ipairs(self.lib.slots or {}) do local idx=i
            row(DFUI.L("移除").." · "..v.name,function() table.remove(E.lib.slots,idx) E.pending=true E:Page("library") end)
        end
        go("返回我的布局","library")
    elseif k=="save" then
        local n,bad=self:Check()
        hint("确认保存布局",bad and "请先处理越界框体。" or "仅保存本次调整，可在我的布局恢复上一版。")
        local shown=0
        for _,b in ipairs(self.items) do
            if b.dirty and changed(b) and shown<5 then local target=b
                row(b.name.." · "..round(b.w/self.pixel).." × "..round(b.h/self.pixel),function() E:Select(target) E:SetEditTab("基础") end)
                shown=shown+1
            end
        end
        row(n>0 and DFUI.L("保存布局").." · "..string.format(DFUI.L("%d 个框体"),n) or "保存布局",function() E:Commit() end)
        row("继续编辑",function() E:Panel(nil) end)
    end
    for i=count+1,10 do local r=self.actions[i] r.btn:Hide() r.dec:Hide() r.inc:Hide() r.val:Hide() end
end
-- 仅重放玩家明确保存的关联。原档或外部载入的不同位置始终优先。
-- 不依赖登录瞬间 UIParent 的矩形，也不把换分辨率后的结果写回存档。
function E:SavedColumns(id)
    local lib=profile()
    if type(lib.meta)~="table" or type(lib.meta.cols)~="table" or type(lib.positions)~="table" then return end
    local n=lib.meta.cols[id]
    if columnCount(n) and DFUI_FRAMEPOS and DFUI_FRAMEPOS[id]
        and same(lib.positions[id],DFUI_FRAMEPOS[id]) then return n end
end
function E:ReplayLayout()
    local lib=profile()
    if I.mode then return end
    DFUI.hudParts:Replay(lib)
    local sizes=type(lib.hudScales)=="table" and lib.hudScales or {}
    -- Drop only scales we applied ourselves. A profile switch or a reset
    -- must not carry an old frame size into an unrelated position.
    for f,entry in pairs(self.appliedSizes or {}) do
        local id=entry.id
        if not sizes[id] or type(lib.positions)~="table" or not DFUI_FRAMEPOS[id]
            or not same(lib.positions[id],DFUI_FRAMEPOS[id]) then
            if math.abs(f:GetScale()-entry.value)<.0001 then
                applyScale(f,entry.base)
                local p=DFUI:CopyFramePos(DFUI_FRAMEPOS[id])
                if p and p.point then DFUI:ApplyFramePos(f,p) end
            end
            self.appliedSizes[f]=nil
        end
    end
    if type(lib.meta)~="table" or type(lib.positions)~="table" then return end
    local m=validMeta(lib.meta,lib.positions)
    if not (next(sizes) or next(m.cols) or m.stack or next(m.links) or m.mirror) then return end
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    local _,_,rh=string.find(GetCVar("gxResolution") or "","[xX](%d+)")
    local px=tonumber(rh) and tonumber(rh)>0 and sh/tonumber(rh) or 1/UIParent:GetEffectiveScale()
    -- Restore the hidden watch here too, without replaying all frames on combat exit.
    local frames=self.collect(true)
    local model={}
    for _,f in ipairs(frames) do
        local id=f:GetName()
        local p=id and DFUI:CopyFramePos(DFUI_FRAMEPOS[id])
        if p and p.point and same(p,lib.positions[id]) then
            local a={f=f,id=id}
            if not scales[id] and bounded(sizes[id],.01,10) and f.SetScale then
                self.appliedSizes=self.appliedSizes or {}
                local prev=self.appliedSizes[f]
                self.appliedSizes[f]={id=id,base=prev and prev.base or f:GetScale(),value=sizes[id]}
                applyScale(f,sizes[id])
                DFUI:ApplyFramePos(f,p)
            end
            local cols=m.cols[id]
            if type(cols)=="number" and cols>=1 and cols<=10 and shortBar(a)
                and type(DFUI.PreviewBarLayout)=="table" and DFUI.PreviewBarLayout[f] then
                local key=id=="DFUI_PetBar" and "petbar" or "shapeshift"
                DFUI.PreviewBarLayout[f](DFUI:GetTempDB("Bars",key.."Scale"),DFUI:GetTempDB("Bars",key.."Spacing"),nil,cols)
            end
            local l,r,t,b=self.bounds(f)
            if l and r>l and t>b then
                local x1,x2,y1,y2=content(a)
                local fx,fy=factors(p.point)
                a.dx,a.dy=(x1 or l)-l,t-(y1 or t)
                a.w,a.h=(x2 or r)-(x1 or l),(y1 or t)-(y2 or b)
                a.x,a.y=(sw-r+l)*fx+p.ox+a.dx,(sh-t+b)*fy-p.oy+a.dy
                model[id]=a
            end
        end
    end
    local function at(a,x,y)
        if m.locks[a.id] then return end
        a.x,a.y=x,y a.apply=true
    end
    if m.stack and model.DFUI_MainBar then
        local root=model.DFUI_MainBar
        local y=root.y+root.h
        for _,id in ipairs(stack) do
            local a=model[id]
            if a and m.group[id] and (not m.collapse or a.f:IsVisible() or a==root) then
                if a~=root then at(a,root.x+(root.w-a.w)/2,y-a.h) end
                y=a.y-(m.space or 8)*px
            end
        end
    end
    if m.mirror and model.PlayerFrame and model.TargetFrame then
        local p,t=model.PlayerFrame,model.TargetFrame
        at(t,sw-p.x-p.w,p.y+(p.h-t.h)/2)
    end
    local function visit(a)
        if a.seen then return a.done end
        a.seen=true
        local l=m.links[a.id]
        local p=type(l)=="table" and model[l.parent]
        if p then
            if not visit(p) then return end
            local gap,off=(l.gap or 0)*px,(l.offset or 0)*px
            if l.side==1 then at(a,p.x+off,p.y-gap-a.h)
            elseif l.side==2 then at(a,p.x+off,p.y+p.h+gap)
            elseif l.side==3 then at(a,p.x-gap-a.w,p.y+off)
            elseif l.side==4 then at(a,p.x+p.w+gap,p.y+off) end
        end
        a.done=true return true
    end
    for _,a in pairs(model) do
        visit(a)
        if a.apply and (a.x<-.01 or a.y<-.01 or a.x+a.w>sw+.01 or a.y+a.h>sh+.01) then return end
    end
    for _,a in pairs(model) do
        if a.apply then
            local saved=lib.positions[a.id]
            local fx,fy=factors(saved.point)
            local l,r,t,b=self.bounds(a.f)
            DFUI:ApplyFramePos(a.f,{point=saved.point,ox=a.x-a.dx-(sw-r+l)*fx,oy=(sh-t+b)*fy-a.y+a.dy})
        end
    end
end
function E:Register(collect,bounds,save)
    self.collect,self.bounds,self.save=collect,bounds,save
    self:ReplayLayout()
    local frames=collect()
    for _,f in ipairs(frames) do
        f._dfMovableInit=true
        if f.SetMovable then f:SetMovable(true) end
        if f.SetUserPlaced then f:SetUserPlaced(false) end
    end
    local key=CreateFrame("Frame")
    local settle=1
    key:SetScript("OnUpdate",function()
        if settle and arg1 then
            settle=settle-arg1
            if settle<=0 then settle=nil E:FitDefaultSide() end
        end
        -- 短按也要能进入。只在组合键刚按下时检查是否能打开编辑器。
        local down=IsControlKeyDown() and IsShiftKeyDown() and IsAltKeyDown()
        local pressed=down and not key.down
        key.down=down
        if pressed and not I.mode and not (ChatFrameEditBox and ChatFrameEditBox:IsVisible())
            and not I:Busy() then I:Open("editor") end
    end)
end
function E:Ready()
    if DFUI.Meter and (DFUI.Meter.editing or DFUI.Meter.resizing) then
        I:Say("请先结束战斗统计窗口的调整。") return
    end
    if self.collect then return true end
    I:Say("请先启用框体布局并重载界面。")
end
local function guide(root,vertical)
    local t=root:CreateTexture(nil,"OVERLAY")
    t:SetTexture(.25,.84,1,.95)
    if vertical then t:SetWidth(1) else t:SetHeight(1) end
    t:Hide()
    return t
end
-- The editor owns only the temporary panel. No settings callbacks while dragging.
function E:CheckBox(p,label,x,y,w,fn)
    local manager=p==self.tools
    local b=DFUI.env.CreatePanelCheckbox(p,DFUI.L(label),DFUI.Typography.style.check.size)
    if manager then
        -- EditModeCheckButtonTemplate uses the native 32px checkbox.
        b:SetWidth(32) b:SetHeight(32)
    end
    b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    DFUI.tools.CheckboxArea(b,0,w-b:GetWidth(),manager and 0 or 2)
    b:SetScript("OnClick",fn)
    return b
end
function E:Sample(on)
    local a=self.selected
    self:MuteRoster(not on)
    if self.raid~=0 and DFUI.ShowRaidPreview and not DFUI.Raid.raidRoot then
        if on then DFUI.ShowRaidPreview(self.raid) else DFUI.HideRaidPreview() end
    end
    if a and a.f==DFUIFocusFrame and DFUI.ShowFocusPreview then
        if on then DFUI.ShowFocusPreview() else DFUI.HideFocusPreview() end
    elseif a and a.f==DFUIRollAnchor and DFUI.ShowRollPreview then
        if on then DFUI.ShowRollPreview() else DFUI.HideRollPreview() end
    end
end
function E:ToggleLock()
    local a=self.selected
    if not a or self.trial or self.multi or self.slide or self.drag or I:Busy() then return end
    remember(capture(a))
    self.meta.locks[a.id]=not locked(a) or nil
    self:Refresh()
end
function E:ClearSelection()
    if self.trial or self.drag or self.slide or self.clean then return end
    if self.selected and self.selected.f==DFUIRollAnchor and DFUI.HideRollPreview then DFUI.HideRollPreview() end
    if self.selected and self.selected.f==DFUIFocusFrame and DFUI.HideFocusPreview then DFUI.HideFocusPreview() end
    self.panelSample,self.panelOwner,self.childOrigin=nil,nil,nil
    self.dot:Hide()
    self.selected,self.hovered,self.multi,self.single,self.expanded=nil,nil,nil,false,false
    self:Panel(nil)
    for _,a in ipairs(self.items) do self:Draw(a) end
    self:Filter() self:Refresh()
end
function E:ToggleMulti(a)
    local first=self.selected
    if self.multi then
        for other in pairs(self.multi) do
            if depends(a,other) or depends(other,a) then
                if not self.multi[a] then I:Say("跟随的框体会自动一起移动。") return end
            end
        end
    end
    if first==a and not self.multi then return end
    local set=self.multi or {[first]=true}
    if not set[a] and (group(a) or parent(a) or locked(a) or group(first) or parent(first) or locked(first)
        or self.meta.mirror and (a.f==PlayerFrame or a.f==TargetFrame or first.f==PlayerFrame or first.f==TargetFrame)) then
        I:Say("请先解除锁定或联动，再一起选择。") return
    end
    set[a]=not set[a] or nil
    local one=next(set)
    if not next(set,one) then self:Select(one) return end
    self.multi=set
    if not set[first] then self.selected=one end
    self:Panel(nil)
    for _,b in ipairs(self.items) do self:Draw(b) end
    self:Refresh()
end
function E:AlignMulti(even)
    local list,total={},0
    for a in pairs(self.multi) do table.insert(list,a) total=total+a.h end
    table.sort(list,function(a,b) return a.y<b.y or a.y==b.y and a.x<b.x end)
    local n=table.getn(list)
    local base,last=list[1],list[n]
    local gap=(last.y+last.h-base.y-total)/(n-1)
    if even and gap<0 then I:Say("请先拉开最上面和最下面的框体。") return end
    local s,y=capture(),base.y
    local cx=self.selected.x+self.selected.w/2
    for _,a in ipairs(list) do
        if even then self:Place(a,a.x,y) y=y+a.h+gap
        else self:Place(a,cx-a.w/2,a.y) end
    end
    self:Complete(s)
end
local function barInfo(a)
    local _,n=shortBar(a)
    local cols=a.grid and DFUI.BarLayouts[a.grid].cols or math.min(n or 1,a.cols or 1)
    local space=a.gap*factor(a)
    return (a.w-(cols-1)*space)/math.max(1,cols),space,cols,n
end
-- FloatingChatFrameTemplate limits apply to the text area. Preserve existing
-- custom dimensions outside those limits, including fractional UI units.
local function chatParams(a)
    local m=a.chat
    local function axis(key,label,size,base,pad,lo,hi,room)
        local v=(size-pad)/m.scale
        local start=(base-pad)/m.scale
        local limit=math.floor((room-pad)/m.scale+.001)
        return {key,label,math.min(lo,start),math.max(v,math.min(math.max(hi,start),limit)),v,round(v)}
    end
    return {axis("chatWidth","正文宽度",a.w,a.initial.w,m.extraW,296,608,E.sw-a.x),
        axis("chatHeight","正文高度",a.h,a.initial.h,m.extraH,75,400,E.sh-a.y)}
end
function E:DefaultChat(a)
    if locked(a) then return end
    local s,m=capture(a),a.chat
    local w,h=430*m.scale+m.extraW,120*m.scale+m.extraH
    if w>self.sw or h>self.sh then I:Say("当前屏幕放不下默认聊天窗口。") return end
    a.w,a.h=w,h
    self:Place(a,clamp(32*m.scale-m.left,0,self.sw-w),clamp(self.sh-h-95*m.scale+m.bottom,0,self.sh-h))
    self:Complete(s)
end
local function params(a)
    if a.chat then return chatParams(a) end
    local r=a.range
    if a.skill then return {{"value",DFUI.SkillAlerts.L.size,r[1],r[2],a.value,nil,nil,r[3]}} end
    if not r then return {} end
    if a.gap then
        local size,space,cols,n=barInfo(a)
        if size<=0 or cols<1 then return {} end
        local per=size/E.pixel/a.value
        local list={{"icon","按钮大小",math.max(1,math.ceil(per*r[1])),math.floor(per*r[2]),round(size/E.pixel)},
            {"gap","按钮间隔",0,math.floor(20*factor(a)/E.pixel),round(space/E.pixel)}}
        if a.grid then list[3]={"grid","每行数量",1,6,7-a.grid,cols}
        elseif n and n>1 then list[3]={"cols","每行数量",1,n,cols} end
        return list
    end
    if a.height or a.id=="Minimap" then
        local list={{"value",a.height and "宽度" or "地图大小",r[1],r[2],round(a.value)}}
        if a.height then list[2]={"height","高度",10,30,round(a.height)} end
        return list
    end
    return {{"zoom",a.category==4 and a.f~=DFUIRaidFrame and "框体尺寸" or "整体大小",round(r[1]*100),round(r[2]*100),round(a.value*100),round(a.value*100).."%"}}
end
local function stripe(p,w,h,c)
    local t=p:CreateTexture(nil,"ARTWORK")
    t:SetTexture(c[1],c[2],c[3],1)
    t:SetWidth(w) t:SetHeight(h)
    return t
end
function E:ResumeMoves()
    local p=self.paused
    if p and p.panelBase then
        for id in pairs(p.layout.items) do
            if not self.byId[id] then I:Say("配置已变化，请取消后重新打开编辑器。") return end
        end
        for id,v in pairs(p.panelBase) do
            local _,_,mod,key=string.find(id,"^([^.]+)%.(.+)$")
            local now=self.panelBase[id]
            if mod~="full" and mod~="HUD" then now=DFUI:GetTempDB(mod,key) end
            if now~=v then I:Say("配置已变化，请取消后重新打开编辑器。") return end
        end
    end
    if p and self:Load(p.layout,nil,p.panel,true) then
        if p.skillDraft then
            self:AddSkillRows(DFUI.SkillAlerts)
            self.skillDraft=p.skillDraft
            DFUI.SkillAlerts:Render(GetTime())
        end
        self.lib,self.pending,self.paused=p.lib,p.pending,nil
        self:Refresh()
    end
end

function E:ManagerScale(value)
    local t=self.tools
    local limit=math.min((self.sw-20)/t:GetWidth(),(self.sh-20)/t:GetHeight())
    t:SetScale(math.min(limit,clamp(value,.7,1.5)))
    self.quick.owner=nil
end

-- Score only the editor chrome. Never relocate a game frame to make room.
function E:PlaceManager()
    local t=self.tools
    self:ManagerScale(self.managerZoom or 1)
    if self.manualManager then return end
    local scale=t:GetScale()
    local w,h=t:GetWidth()*scale,t:GetHeight()*scale
    local x=(self.sw-w)/2
    local y=self.selected and not self.expanded and 18 or 100
    local best,bx,by
    local function consider(l,u)
        l,u=clamp(l,8,E.sw-w-8),clamp(u,8,E.sh-h-8)
        local cost=math.abs(l-x)+math.abs(u-y)
        for _,a in ipairs(E.items) do
            if a.box:IsShown() then
                local dx=math.min(l+w,a.x+a.w)-math.max(l,a.x)
                local dy=math.min(u+h,a.y+a.h)-math.max(u,a.y)
                if dx>0 and dy>0 then cost=cost+10000+dx*dy*(E.selected==a and 100 or 1) end
            end
        end
        local sample=E.plateSample
        if sample and E.platePreview and E.platePreview.panel:IsShown() then
            local dx=math.min(l+w,sample.x+sample.w)-math.max(l,sample.x)
            local dy=math.min(u+h,sample.y+sample.h+20)-math.max(u,sample.y-60)
            if dx>0 and dy>0 then cost=cost+10000+dx*dy*100 end
        end
        if not best or cost<best then best,bx,by=cost,l,u end
    end
    consider(x,y)
    if self.autoDock and best>=10000 then
        for _,l in ipairs({x,10,self.sw-w-10,x-w/2,x+w/2}) do
            consider(l,12) consider(l,y) consider(l,self.sh-h-12)
        end
    end
    self.toolRect={x=bx,y=by,w=w,h=h}
    point(t,bx/scale,by/scale)
end

function E:RevertMoves()
    if self.trial or self.drag or self.slide then return end
    local before=capture()
    self.skillDraft=nil
    local alerts=DFUI.SkillAlerts
    if alerts and alerts.owner==self then alerts:Move(false)
    elseif alerts and alerts.hudOwner==self then alerts:HUDPreview(self) end
    local base={meta=self.original,linked=next(self.original.group)~=nil,items={},prefs=self.basePrefs,single=false}
    for _,a in ipairs(self.items) do table.insert(base.items,a.initial) end
    self:Apply(base)
    remember(before)
    self:ClearSelection()
end

-- Quick edits share the same pixel conversion and undo path as the property sheet.
-- All precise controls share the HUD glyph and the same hit area.
local function arrows(row,input,left,right,y,fn)
    local skin=DFUI.gui.SettingsSkin
    if skin and skin.Steppers then
        local less,more=skin.Steppers(row,input,true)
        for _,b in ipairs({less,more}) do
            local dir=b==less and -1 or 1
            b:SetWidth(24)
            point(b,dir<0 and left or right,y,row)
            b:SetScript("OnClick",function() fn(dir) end)
        end
        return less,more
    end
    return I:Button(row,"-",left,y,24,function() fn(-1) end),I:Button(row,"+",right,y,24,function() fn(1) end)
end
function E:BuildAnchorTools(p)
    local box=CreateFrame("Frame",nil,p)
    p.anchors=box
    p.team=CreateFrame("Frame",nil,p)
    p.team:SetWidth(304) p.team.rows={}
    box:SetWidth(304) box:SetHeight(320)
    box.pins,box.rows={},{}
    for i,name in ipairs(pinNames) do
        local idx=i
        local b=I:Button(box,name,math.mod(i-1,3)*103,math.floor((i-1)/3)*30,98,function() E:Pin(idx) end)
        self:OptionText(b,name)
        box.pins[i]=b
    end
    I:Button(box,"水平居中",0,94,150,function()
        local a=E.selected
        if a then E:Change((E.sw-a.w)/2,a.y) end
    end)
    I:Button(box,DFUI.gui.EditPanelText("垂直居中"),154,94,150,function()
        local a=E.selected
        if a then E:Change(a.x,(E.sh-a.h)/2) end
    end)
end
function E:ShowTools(a,y,anchor)
    local box=anchor and self.inspector.anchors or self.inspector.team
    local pad=anchor and 130 or 0
    point(box,16,y,self.inspector)
    for i,b in ipairs(box.pins or {}) do DFUI.tools.ButtonRole(b,"subTab",pins[i]==a.pin) end
    for _,b in ipairs(box.rows) do b:Hide() end
    local n=0
    local function row(label,fn,step)
        n=n+1
        local b=box.rows[n]
        if not b then
            b=CreateFrame("Frame",nil,box)
            b:SetWidth(304) b:SetHeight(26)
            point(b,0,pad+30*(n-1),box)
            b.btn=I:Button(b,"",0,0,304,function() b.fn(1) end)
            box.rows[n]=b
        end
        if step then
            if not b.less then b.less,b.more=arrows(b,b.btn,0,280,0,function(d) b.fn(d) end) end
            b.less:Show() b.more:Show()
        elseif b.less then b.less:Hide() b.more:Hide() end
        b.btn:SetWidth(step and 244 or 304)
        point(b.btn,step and 30 or 0,0,b)
        b.fn=fn
        E:OptionText(b.btn,label)
        b:Show()
    end
    if anchor then
        self:FollowRows(a,row)
        if bottom(a) then row("底部组合",function() E:Page("group") end) end
        if a.f==PlayerFrame or a.f==TargetFrame then row("对称布局",function() E:Page("mirror") end) end
    else self:TeamTools(a,row) end
    box:SetHeight(pad+30*n)
    box:Show()
    return y+box:GetHeight()
end
function E:BuildPosition(p)
    local row=CreateFrame("Frame",nil,p)
    self.position=row
    row:SetWidth(304) row:SetHeight(60)
    local function axis(k,title,y)
        I:Text(row,title,3,y+5,103)
        local input=I:Input(row,138,y,138,true)
        DFUI.gui.SettingsSkin.Inset(input,.06)
        input:SetJustifyH("CENTER")
        input:SetTextInsets(5,5,0,0)
        row[k.."Input"]=input
        input:SetScript("OnEnterPressed",function()
            local a=E.selected
            local v=tonumber(input:GetText())
            I:Blur()
            if not a or locked(a) or not v or v-v~=0 then E:Refresh() return end
            if v~=round(a[k]/E.pixel) then
                E:Change(k=="x" and v*E.pixel or a.x,k=="y" and v*E.pixel or a.y)
            end
        end)
        row[k.."Less"],row[k.."More"]=arrows(row,input,110,280,y,function(step)
            local a=E.selected
            if not a then return end
            local delta=step*E.pixel*(IsShiftKeyDown() and 10 or 1)
            E:Change(a.x+(k=="x" and delta or 0),a.y+(k=="y" and delta or 0))
        end)
    end
    axis("x","水平位置",0)
    axis("y","垂直位置",30)
    self.done=self:Action(p,"完成",170,0,148,function() E:ClearSelection() end)
    self.keepHere=I:Button(p,"保留位置",16,0,140,function()
        local a=E.selected
        E.kept={a=a,x=a.x,y=a.y,other=E.obstacle,ox=E.obstacle.x,oy=E.obstacle.y}
        E:Refresh()
    end)
    self.suggest=I:Button(p,"采用建议位置",170,0,148,function()
        local a=E.selected
        local _,x,y=E:Suggestion(a)
        if x then E:Change(x,y) end
    end)
end

-- Only suggest a single independent move. Group, mirror and bottom-bar
-- constraints keep their existing specialized resolution paths.
function E:Suggestion(a)
    if not a or not a.dirty or a.party or a.virtual or locked(a) or self.multi or self.trial then return end
    local hit
    for _,b in ipairs(self.items) do
        if b~=a and b.box:IsShown() and overlaps(a,b) then hit=b break end
    end
    if not hit then return end
    local k=self.kept
    if k and k.a==a and k.x==a.x and k.y==a.y and k.other==hit and k.ox==hit.x and k.oy==hit.y then return end
    local move=self:MoveStart(a)
    if move.block or move.members[1] then return end
    local best,bx,by
    local function test(x,y)
        local rect={x=x,y=y,w=a.w,h=a.h}
        local d=(x-a.x)^2+(y-a.y)^2
        if best and d>=best or outside(rect)>0 then return end
        for _,b in ipairs(E.items) do
            if b~=a and b.box:IsShown() and overlaps(rect,b) then return end
        end
        best,bx,by=d,x,y
    end
    for _,b in ipairs(self.items) do
        if b~=a and b.box:IsShown() then
            test(b.x-a.w-8,a.y) test(b.x+b.w+8,a.y)
            test(a.x,b.y-a.h-8) test(a.x,b.y+b.h+8)
        end
    end
    return hit,bx,by
end

local trackWidth=84 -- 92 UI units with four units of inset at either end
function E:BuildGrip()
    self.grip=I:Box(self.view) self.grip:SetFrameLevel(130)
    self.grip:EnableMouseWheel(true)
    self.grip:SetScript("OnMouseWheel",function() self:Wheel(self.selected,arg1) end)
    self.grip:SetWidth(14) self.grip:SetHeight(14) I:Tint(self.grip,I.goldTint,.94)
    for i=1,3 do
        local line=stripe(self.grip,3*i,1,{.27,.17,.03}) point(line,12-3*i,3*i,self.grip)
    end
    self.grip:SetScript("OnMouseDown",function() if arg1=="LeftButton" then self:BeginSlide(self:SizeRow(),true) end end)
    self.grip:SetScript("OnMouseUp",function() if arg1=="LeftButton" and self.slide then self:Slide() self:EndSlide(false) end end)
    self.grip:Hide()
end
function E:BuildContext()
    local p=I:Panel(self.view,"",336,256,"RIGHT",-16,0)
    self.shield=CreateFrame("Frame",nil,self.view)
    self.shield:SetAllPoints(self.view) self.shield:SetFrameStrata("DIALOG")
    self.shield:SetFrameLevel(180) self.shield:EnableMouse(true) self.shield:Hide()
    p:SetFrameLevel(190)
    self.quick=p p:Hide()
    self:BuildPosition(p)
    self:BuildEditPanel(p)
    self:BuildChoices(p)
    self.closeQuick=I:PanelClose(p,function()
        if E.trial then E:EndTrial(false) else E:ClearSelection() end
    end)
    self.sliders={}
    for i=1,4 do
        local r=CreateFrame("Frame",nil,p)
        r:SetWidth(trackWidth+8) r:SetHeight(26) r:EnableMouse(true)
        r.label=I:Text(r,"",-131,5,103)
        r.less,r.more=arrows(r,r,-24,146,0,function(d) E:Step(r,d) end)
        r.number=I:Text(r,"",92,5,52,"value",nil,"RIGHT")
        local rail=stripe(r,trackWidth+4,6,{.06,.06,.06})
        point(rail,2,10,r)
        r.fill=stripe(r,1,4,{.74,.55,.22}) point(r.fill,2,11,r)
        r.thumb=r:CreateTexture(nil,"OVERLAY")
        r.thumb:SetTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
        r.thumb:SetWidth(19) r.thumb:SetHeight(23) point(r.thumb,-5,1,r)
        r:SetScript("OnMouseDown",function() if arg1=="LeftButton" then E:BeginSlide(r) end end)
        r:SetScript("OnMouseUp",function() if arg1=="LeftButton" and E.slide then E:Slide() E:EndSlide(false) end end)
        r:EnableMouseWheel(true)
        r:SetScript("OnMouseWheel",function() E:Wheel(E.selected,arg1,r) end)
        self.sliders[i]=r
    end
    self:BuildGrip()
    self.note=I:Text(p,"",17,43,302,"note")
    self.option=self:CheckBox(p,"",16,0,184,function() E.option.fn() end)
    self.minor=I:Button(p,"",16,0,140,function() E.minor.fn() end)
    self.major=I:Button(p,"",170,0,148,function() E.major.fn() end)
    self.quickBind=self:Action(p,"快捷绑定",16,0,304,function() I:Open("binding") end)
    self.accept=self:Action(p,"采用调整",170,0,148,function() E:EndTrial(true) end)
    self.decline=I:Button(p,"保持原样",16,0,140,function() E:EndTrial(false) end)
    self.resetOne=I:Button(p,"撤销变更",124,0,94,function() E:Restore(E.selected) end)
    self.room=I:Button(p,"预览调整",16,0,304,function() E:FitBottom() end)
    self.freeze=I:Button(p,"锁定",228,0,91,function() E:ToggleLock() end)

    self.teamButtons={}
    for i,n in ipairs({10,20,25,40}) do
        local num=n
        self.teamButtons[i]=I:Button(p,n.." 人",0,0,71,function() E:ChooseRaid(num) end)
    end
end
function E:Dock(p,target)
    local w,h=p:GetWidth(),p:GetHeight()
    local a=target.id=="DFUI_GryphonContainer" and self.byId.DFUI_MainBar or target
    if a.party and not self.single then a=self:PartyBounds()
    elseif a.f==PlayerFrame and PlayerFrame and DFUI_PlayerAuras then
        local x,y,width,height=self:PlayerRect(a)
        a={x=x,y=y,w=width,h=height}
    elseif a.id=="DFUI_MainBar" and self.prefs.Bars.showGryphoon and DFUI_LeftGryphon then
        local pad=math.max(0,(DFUI_LeftGryphon:GetWidth() or 0)+(self.prefs.panel and self.prefs.panel["Bars.gryphoonX"] or DFUI:GetTempDB("Bars","gryphoonX") or 0))
        a={x=a.x-pad,y=a.y,w=a.w+2*pad,h=a.h}
    end
    local sw,sh=self.sw,self.sh
    local scale=1
    if target==self.panelOwner and not self.trial and not self.multi then
        local side=math.max(a.x,sw-a.x-a.w)-16
        local above=math.max(a.y,sh-a.y-a.h)-16
        scale=math.min(1,(sw-8)/w,(sh-8)/h,math.max(side/w,above/h))
        if scale<=0 then scale=math.min(1,(sh-8)/h) end
        p:SetScale(scale)
        w,h=w*scale,h*scale
    end
    local l,r,up,down
    if self.tools:GetLeft() then l,r,up,down=self.bounds(self.tools) end
    local tool=l and r>l and {x=l,y=sh-up,w=r-l,h=up-down} or self.toolRect or
        {x=(sw-510)/2,y=100,w=510,h=self.tools:GetHeight()}
    -- Protect the character and the ground immediately below it, even on mounts.
    local center={x=sw*.43,y=sh*.39,w=sw*.14,h=sh*.33}
    local best,bx,by
    local function cover(rect,b)
        local dx=math.min(rect.x+w,b.x+b.w)-math.max(rect.x,b.x)
        local dy=math.min(rect.y+h,b.y+b.h)-math.max(rect.y,b.y)
        if dx<=0 or dy<=0 then return 0 end
        return 1+dx*dy/(w*h)
    end
    local function try(x,y)
        x=clamp(x,10,sw-w-10) y=clamp(y,10,sh-h-10)
        local rect={x=x,y=y,w=w,h=h}
        local score=cover(rect,a)*1e8+cover(rect,tool)*1e6+cover(rect,center)*1e5
        score=score+math.abs(x+w/2-a.x-a.w/2)+math.abs(y+h/2-a.y-a.h/2)
        if best and score>=best then return end
        for _,b in ipairs(E.items) do
            if b~=target and b.box:IsShown() then
                score=score+cover(rect,b)*(locked(b) and 8000 or 1200)
            end
        end
        if not best or score<best then best,bx,by=score,x,y end
    end
    local midX,midY=a.x+(a.w-w)/2,a.y+(a.h-h)/2
    for _,y in ipairs({midY,a.y,a.y+a.h-h,tool.y+tool.h+12,a.y-h-20,a.y+a.h+20}) do
        try(a.x+a.w+24,y) try(a.x-w-24,y)
        try(10,y) try(sw-w-10,y)
    end
    for _,x in ipairs({midX,a.x,a.x+a.w-w,center.x-w-16,center.x+center.w+16}) do
        try(x,a.y-h-24) try(x,a.y+a.h+24) try(x,tool.y+tool.h+12)
    end
    point(p,bx/scale,by/scale)
end
local function isSide(a) return a.id=="MultiBarLeft" or a.id=="MultiBarRight" end
-- Only newly seeded, still untouched defaults can move implicitly. Old positions,
-- even if numerically identical to the defaults, are never adopted on entry.
local function nativeBottom(a)
    if not a or not a.f:IsVisible() or locked(a) or parent(a) or group(a) then return end
    if a.prefix and (a.initial.grid and a.initial.grid~=DFUI.defaults.Bars[a.prefix.."Grid"][1]
        or a.gap and a.initial.gap~=DFUI.defaults.Bars[a.prefix.."Spacing"][1] or a.cols and a.cols~=10) then return end
    local p=DFUI.defaultFramePos and DFUI.defaultFramePos[a.id]
    if not p or not same(DFUI_FRAMEPOS[a.id],p) then return end
    if DFUI.freshLayout~=DFUI_FRAMEPOS then return end
    if a.scale and not a.localScale then
        local defaults=DFUI.defaults[a.scale[1]]
        if a.initial.value~=defaults[a.scale[2]][1] then return end
    end
    local pt=a.anchors[1]
    return table.getn(a.anchors)==1 and pt and (pt[2]==UIParent or pt[2]=="UIParent")
        and pt[1]==p.point and pt[3]==p.point and math.abs(pt[4]*factor(a)-p.ox)<.01
        and math.abs(pt[5]*factor(a)-p.oy)<.01
end
function E:RaiseStack(s,a)
    if not a.prefix or not bottom(a) or group(a) then return end
    local origin
    for _,v in ipairs(s.items) do if v.a==a then origin=v end end
    if not origin or not a.nativeBottom then return end
    local shift=origin.h-a.h
    if math.abs(shift)<.001 then return end
    for _,v in ipairs(s.items) do
        local b=v.a
        if b~=a and b.nativeBottom and (not v.dirty or v.raised) and b.f:IsVisible() and not locked(b)
            and not group(b) and not parent(b) and v.y+v.h<=origin.y+1 and v.y+shift>=0 then
            local dest={x=v.x,y=v.y+shift,w=v.w,h=v.h}
            local ok=true
            for _,other in ipairs(s.items) do
                local c=other.a
                if c~=a and c~=b and c.f:IsVisible() and (locked(c) or not c.nativeBottom or other.dirty and not other.raised)
                    and overlaps(dest,other) and not overlaps(v,other) then ok=false break end
            end
            if ok then
                E:Place(b,dest.x,dest.y)
                b.raised=true
            end
        end
    end
end
-- A user-positioned stack may only move after the player accepts a proposal.
-- Compare actual footprints with the entry snapshot, ignoring pre-existing overlap.
local function inStack(a)
    -- An idle timer can reappear in combat even with its preview unchecked.
    if a.id=="DFUICastbar" or a.id=="DFUIAssistAttackBar" then return a.w>1 and a.h>1 end
    return a.prefix and bottom(a) and (a.f:IsVisible() or E:SampleVisible(a) or locked(a))
end
local function intersects(a,b)
    return math.min(a.x+a.w,b.x+b.w)-math.max(a.x,b.x)>.01 and
        math.min(a.y+a.h,b.y+b.h)-math.max(a.y,b.y)>.01
end
function E:BarConflict()
    for _,a in ipairs(self.items) do
        if a.dirty and a.prefix and bottom(a) and
            (a.h>a.initial.h+.01 or a.w>a.initial.w+.01) then
            for _,b in ipairs(self.items) do
                if b~=a and inStack(b) and intersects(a,b) and not intersects(a.initial,b.initial) then
                    return a,b
                end
            end
        end
    end
end
function E:FitBottom()
    local a,b=self:BarConflict()
    if not a or self.trial or self.slide or self.drag then return end
    if self.selected~=a then self:Select(a) end
    local before=capture(a)
    local candidates,plan,names={},{},{}
    -- Only push higher rows. Work on detached rectangles until all moves are safe.
    for _,v in ipairs(before.items) do
        if v.a~=a and inStack(v.a) and v.y+v.h<=a.y+a.h+.01 then
            table.insert(candidates,v)
        end
    end
    table.sort(candidates,function(u,v) return u.y+u.h>v.y+v.h end)
    local rows={a}
    local function stop(c)
        I:Say(string.format(DFUI.L("请先移开或解锁「%s」，其他框体的位置已保留。"),DFUI.L(c.name)))
    end
    for _,v in ipairs(candidates) do
        local c=v.a
        local dest={x=v.x,y=v.y,w=v.w,h=v.h,initial=c.initial}
        -- Cast text extends below the bar. Off-hand and ranged timers extend
        -- below the main swing frame. Keep their original clearance in a cascade.
        local reserve=c.id=="DFUICastbar" and 20 or c.id=="DFUIAssistAttackBar" and 38 or 8
        for _,lower in ipairs(rows) do
            if dest.x<lower.x+lower.w and lower.x<dest.x+dest.w then
                local gap=clamp(lower.initial.y-c.initial.y-c.initial.h,2*self.pixel,reserve)
                dest.y=math.min(dest.y,lower.y-gap-dest.h)
            end
        end
        if dest.y<v.y-.01 then
            if locked(c) or parent(c) or group(c) or outside(dest)>.01 then return stop(c) end
            plan[c]=dest
            table.insert(rows,dest) table.insert(names,DFUI.L(c.name))
        end
    end
    if not plan[b] then return stop(b) end
    for c,r in pairs(plan) do
        for _,other in ipairs(self.items) do
            if other~=c and (other.f:IsVisible() or self:SampleVisible(other) or locked(other) or inStack(other)) then
                if depends(other,c) or intersects(r,plan[other] or other) and
                    (other==a or plan[other] or not intersects(c,other)) then return stop(other) end
            end
        end
    end
    for c,r in pairs(plan) do self:Place(c,r.x,r.y) end
    self:StartTrial({kind="clearance",name="为动作条留出空间",before=before,
        text=string.format(DFUI.L("上移%s，保留原来的水平位置。"),table.concat(names,"、"))})
end
function E:BarGrid(k)
    local a=self.selected
    if not a or not a.grid or locked(a) or a.grid==k or self.trial then return end
    local s=capture(a)
    scaleBy(a,"grid",k)
    if group(a) then reflow() else self:RaiseStack(s,a) end
    if isSide(a) and self:SideOverflow(a) then self:TrySide(s) return end
    local _,bad=self:Check()
    if bad then self:Apply(s) self:Refresh() I:Say(string.format(DFUI.L("这里放不下，请先移动%s。"),DFUI.L(a.name))) return end
    self:Complete(s)
end
function E:SizeRow()
    for _,r in ipairs(self.sliders) do
        if r.def and r.def[1]=="scale" then return r end
    end
    return self.sliders[1]
end
function E:Wheel(a,delta,row)
    if not a or self.selected~=a or not delta or delta==0 or self.drag or self.slide or self.trial or self.multi
        or self.clean or self.meta.locks[a.id] or I.editing or I:Busy() then return end
    if not self.quick:IsVisible() then return end
    local r=row or self:SizeRow()
    if not r or not r.def or (row and not r:IsVisible()) or (not row and r.def[1]=="partyGap") then return end
    local key=r.def[1]
    local step=(key=="zoom" or key=="scale" or key=="partyScale") and 5 or 1
    self:Step(r,delta>0 and step or -step)
end
function E:Step(row,direction)
    local d=row.def
    if not d or self.slide or self.drag or self.clean then return end
    local n=d[5]+direction
    if d[8] then n=round((d[5]+(direction>0 and d[8] or -d[8]))/d[8])*d[8] end
    n=clamp(n,d[3],d[4])
    if n==d[5] then return end
    self:BeginSlide(row,true)
    if self.slide then self:Slide(n) self:EndSlide(false) end
end
function E:PlaceGrip(a)
    point(self.grip,clamp((a.overlayRight or a.x+a.w)-7,0,self.sw-14),clamp((a.overlayBottom or a.y+a.h)-7,0,self.sh-14))
end
function E:Context()
    local p,a,t=self.quick,self.selected or self.panelSample,self.trial
    self.quickBind:Hide()
    if self.inspector then
        self.inspector:Hide()
        if not self.slide and p:GetScale()~=1 then p:SetScale(1) p.owner=nil end
    end
    if not a or self.drag or self.clean or self.list:IsShown() or self.extra:IsShown() then
        p:Hide() self.grip:Hide() return
    end
    local y=46
    self.position:Hide() self.done:Hide() self.keepHere:Hide() self.suggest:Hide()
    local function show(b,x,fn,text)
        point(b,x,y,p)
        if text then b.text:SetText(DFUI.L(text)) end
        b.fn=fn b:Show()
    end
    local function option(label,on,fn)
        E.option.label:SetText(DFUI.L(label)) E.option:SetChecked(on and true or false)
        show(E.option,16,fn)
    end
    local function note(text)
        point(E.note,17,y,p)
        E.note:SetText(DFUI.L(text)) E.note:Show()
        local h=E.note.GetStringHeight and E.note:GetStringHeight()
        y=y+math.max(43,(h or 0)+10)
    end
    for _,b in ipairs({self.note,self.room,self.option,self.minor,self.major,self.accept,self.decline,self.resetOne,self.freeze}) do b:Hide() end
    for _,b in ipairs(self.teamButtons) do b:Hide() end
    for i,row in ipairs(self.pick) do
        self.labels[i]:Hide()
        for _,b in ipairs(row) do b:Hide() end
    end
    self.summary:Hide() self.decor:Hide()
    local unified=self.inspector and self.panelSpecs and not t and not self.multi and not locked(a)
    local spec=unified and self.panelSpecs[a.id]
    if unified then y=self:PrepareTabs(a,spec) end
    local basic=not unified or self.inspector.tab=="基础"
    if unified and a.panelOnly then
        for _,r in ipairs(self.sliders) do r:Hide() r.def=nil end
        self.grip:Hide()
        self:ShowEditPanel(a,y,spec)
        return
    end
    local def={}
    local title=a.party and not self.single and "小队框体" or a.name
    if t then
        title=t.name
        note(t.text)
        if t.kind=="stack" then def={{"space","上下间隔",0,40,self.meta.space}} end
    elseif self.multi then
        local names={}
        for _,b in ipairs(self.items) do if self.multi[b] then table.insert(names,DFUI.L(b.name)) end end
        title=DFUI.L("已选 ")..string.format(DFUI.L("%d 个框体"),table.getn(names))
        note(table.getn(names)>4 and "拖动任意选中的框体即可一起移动。" or table.concat(names,"、"))
        show(self.minor,16,function() E:AlignMulti(false) end,"左右居中对齐")
        if table.getn(names)>=3 then show(self.major,170,function() E:AlignMulti(true) end,"上下等距") end
        y=y+34
    elseif locked(a) then note("已锁定。解锁后可以移动和调整大小。")
    else
        if a.virtual or a.party or a.grid then y,def=self:Controls(a,y,not basic,spec) end
        if not a.virtual and not a.party then def=params(a) end
    end
    if unified and a.party then title=DFUI.L(title).." · "..a.party end
    if not t and not self.multi and (a.virtual or a.party) and self:SampleVisible(a) then
        title=DFUI.L(title).." · "..DFUI.L("模拟成员")
    end
    p.dfHeading:SetText(DFUI.L(title))
    DFUI.tools.FitCaption(p.dfHeading,260,DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(15),"")
    if basic and not t and not self.multi and not locked(a) then
        point(self.position,16,y,p)
        for _,key in ipairs({"x","y"}) do
            local input=self.position[key.."Input"]
            if input~=I.editing then input:SetText(round(a[key]/self.pixel)) end
        end
        self.position:Show()
        y=y+62
    end
    for i,r in ipairs(self.sliders) do
        local v=def[i] r.def=v
        -- Keep the geometry descriptor for wheel/grip input even when a
        -- registered setting supplies the single visible size control.
        if v and basic and (not spec or a.chat or a.localScale or v[1]=="cols" or v[1]=="partyGap") then
            point(r,150,y,p)
            r.label:SetText(DFUI.L(v[2])) r.number:SetText(v[6] or v[5])
            DFUI.tools.FitCaption(r.label,103,DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(12),"")
            DFUI.tools.FitCaption(r.number,52,DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(12),"")
            local u=clamp((v[5]-v[3])/math.max(1,v[4]-v[3]),0,1)
            r.fill:SetWidth(math.max(1,u*trackWidth)) point(r.thumb,trackWidth*u-5,1,r)
            if v[1]=="grid" then r:Hide() else r:Show() y=y+34 end
        else r:Hide() end
    end
    if t then
        if t.kind=="stack" then
            option("以后一起移动",t.link,function() t.link=not t.link E:Context() end) y=y+34
        elseif t.kind=="side" then
            show(self.minor,16,function() E:SideChoice(false) end,t.pair and "改成三列" or "增加列数")
            show(self.major,170,function() E:SideChoice(true) end,"缩小按钮")
            y=y+36
        end
        show(self.decline,16,nil,t.kind=="load" and "返回当前" or "保持原样")
        show(self.accept,170)
        self.accept:SetLabel(DFUI.L(t.kind=="load" and "放入草稿" or "采用调整"))
        self.accept:SetEnabledDF(not t.invalid)
        y=y+34
    elseif not self.multi and basic then
        if not locked(a) then
            if a.skill then
                show(self.minor,16,function() E:SkillOptions(a.skill) end,DFUI.SkillAlerts.L.moreDisplay)
                y=y+34
            elseif a.chat then
                show(self.minor,16,function() E:DefaultChat(a) end,"恢复默认布局")
                y=y+34
            elseif a.party then
                show(self.minor,16,function() E.single=not E.single E:Select(a) end,self.single and "返回整队" or "单独微调…")
                y=y+34
            elseif a.virtual then
                local party=a.id=="DFUIPartyGrid"
                if not unified then
                    local db=self:TeamDB(a)
                    local k=party and "pets" or db.combineGroups and "combineGroups" or "headers"
                    option(party and "显示小队宠物" or db.combineGroups and "合并小队" or "显示小队标题",db[k],function()
                        E:TeamStep(k,not db[k])
                    end)
                end
                show(self.major,201,function() if party then E:ChooseParty(false) else E:ChooseRaid(0) end end,"关闭预览")
                y=y+34
            elseif (bottom(a) and a.id~="DFUI_XPBar" and a.id~="DFUI_RepBar") or a.id=="DFUICastbar" then
                if a.id=="DFUI_MainBar" and self.gryphons then
                    show(self.minor,16,function() E:OpenChild(E.gryphons) end,DFUI.gui.EditPanelText("狮鹫"))
                elseif a.id=="DFUI_MainBar" then
                    self.decor:SetChecked(self.prefs.Bars.showGryphoon and true or false)
                    show(self.decor,16)
                else
                    option("底栏一起移动",group(a),function()
                        if group(a) then E:Group(nil) else E.members[a.id]=true E:Group("move") end
                    end)
                end
                if shortBar(a) then
                    show(self.major,201,function() E:Change((E.sw-a.w)/2,a.y) end,"按钮居中")
                    y=y+34
                    show(self.minor,16,function() E:Arrange() end,"整理底栏…")
                else show(self.major,201,function() E:Arrange() end,"整理底栏…") end
                y=y+36
            elseif a.f==PlayerFrame or a.f==TargetFrame then
                option("移动时保持对称",self.meta.mirror,function() E:Mirror(not E.meta.mirror) end)
                show(self.major,201,function() E:Mirror(nil) end,"立即对齐")
                y=y+40
            elseif not unified and a.f==DFUIFocusFrame and self.byId.PlayerFrame then
                option("跟着玩家框体移动",parent(a)==self.byId.PlayerFrame,function()
                    if parent(a)==E.byId.PlayerFrame then E:Unlink(a) else E:Link(a,E.byId.PlayerFrame,1,14) end
                end) y=y+36
            elseif a.f==DFUIRaidFrame then
                for i,b in ipairs(self.teamButtons) do show(b,16+77*(i-1)) end
                y=y+34
                if self.raid~=0 then
                    for _,b in ipairs(self.items) do
                        if b~=a and b.f:IsVisible() and overlaps(a,b) then note(string.format(DFUI.L("挡住了%s。可试排或保留原位置。"),DFUI.L(b.name))) break end
                    end
                    show(self.minor,16,function() E:ChooseRaid(0) end,"关闭团队预览") y=y+34
                end
            elseif isSide(a) and a.grid then
                show(self.minor,16,function() E:TrySide() end,"适应侧栏空间") y=y+35
            end
        end
        -- Locking a bar only protects its layout. Only action bars have
        -- a Bars scale prefix, unlike XP, reputation and cast bars.
        if a.prefix then
            show(self.quickBind,16)
            y=y+32
        end
        local source,blocked=self:BarConflict()
        if source==a then
            show(self.room,16,nil,string.format(DFUI.L("与%s重叠"),DFUI.L(blocked.name)).." · "..DFUI.L("预览调整"))
            y=y+34
        elseif self.warnOverlap and y+164<self.sh then
            local hit,x=self:Suggestion(a)
            self.obstacle=hit
            if hit then
                note(string.format(DFUI.L("与%s重叠"),DFUI.L(hit.name)))
                show(self.keepHere,16)
                if x then show(self.suggest,170) end
                y=y+34
            elseif a.f==DFUIWear and a.dirty then
                -- The native doll, mail and the expanding quest list have no
                -- editor handles. Warn without constraining a manual choice.
                local function hits(frame)
                    local l,b,r,t=DFUI.HUDBounds(frame)
                    return l and overlaps(a,{x=l,y=self.sh-t,w=r-l,h=t-b})
                end
                local tracker=QuestWatchFrame and QuestWatchFrame.dfTracker
                if hits(DurabilityFrame) or hits(MiniMapMailFrame) or hits(tracker)
                    or hits(tracker and tracker.view) or hits(DFUIProfiler) then
                    note(DFUI.L("可以移动框体或保留重叠。"))
                end
            end
        end
        if locked(a) then
            show(self.freeze,16,nil,"解锁")
        elseif not unified then
            show(self.resetOne,16) show(self.freeze,124,nil,"锁定")
            if a.dirty or self:HasOptions(a) then self.resetOne:Enable() else self.resetOne:Disable() end
            y=y+34
        end
    end
    self.major:SetWidth((t or self.multi) and 148 or 118)
    if def[1] and not t and def[1][1]~="partyGap" then
        self:PlaceGrip(a) self.grip:Show()
    else self.grip:Hide() end
    if unified then
        self:ShowEditPanel(a,y,spec)
        return
    end
    if not t then
        show(self.done,170) y=y+32
    end
    p:SetHeight(y+10)
    if not self.slide and (not p:IsShown() or p.owner~=a or p.state~=t or p.oldHeight~=y
        or p.toolsHeight~=self.tools:GetHeight()
        or p.oldX~=a.x or p.oldY~=a.y or p.oldW~=a.w or p.oldH~=a.h) then
        p.oldX,p.oldY,p.oldW,p.oldH=a.x,a.y,a.w,a.h
        p.toolsHeight=self.tools:GetHeight()
        self:Dock(p,a) p.owner=a p.state=t p.oldHeight=y
    end
    p:Show()
end
-- A gesture has one immutable origin, even if it crosses multiple grid sizes.
function E:BeginSlide(row,grip)
    if self.drag or self.slide or not row.def or not self.selected or self.clean or self.meta.locks[self.selected.id] then return end
    local a=self.selected
    local s={before=self:Checkpoint(),a=a,def=row.def,grip=grip,start=GetCursorPosition(),width=a.w}
    if a.chat then
        s.axes=chatParams(a)
        s.start,s.startY=GetCursorPosition()
    end
    if not grip then
        local left=row:GetLeft()
        if not left then return end
        s.left=left+4
        s.scale=row:GetEffectiveScale()
    end
    if row.def[1]=="icon" then
        s.spacing=a.gap*a.value
        s.unit=barInfo(a)/a.value
    end
    self.slide=s
    self:Slide()
end
function E:Slide(forced)
    local s=self.slide
    local d,a=s.def,s.a
    local x,y=GetCursorPosition()
    local n
    if s.axes then
        local w,h=s.axes[1],s.axes[2]
        local u,v=w[5],h[5]
        if forced or not s.grip then
            n=forced or round(d[3]+(x/s.scale-s.left)*(d[4]-d[3])/trackWidth)
            if d[1]=="chatWidth" then u=n else v=n end
        else
            u=u+round((x-s.start)*self.cursor/a.chat.scale)
            v=v+round((s.startY-y)*self.cursor/a.chat.scale)
        end
        u,v=clamp(u,w[3],w[4]),clamp(v,h[3],h[4])
        if u==(s.u or w[5]) and v==(s.v or h[5]) then return end
        s.u,s.v=u,v
        s.last=u~=w[5] or v~=h[5]
        if not s.last then self:Apply(s.before)
        else
            resize(a,{chatWidth=u,chatHeight=v})
            self:Place(a,a.x,a.y)
            self:Draw(a)
        end
        self:Context() self:Status()
        return
    end
    if s.grip then
        local dx=(x-s.start)*self.cursor
        if d[1]=="icon" then
            local _,_,cols=barInfo(a)
            n=d[5]+dx/self.pixel/cols
        else n=d[5]*(1+dx/math.max(1,s.width)) end
    else n=d[3]+(x/s.scale-s.left)*(d[4]-d[3])/trackWidth end
    -- d[8] 为该项的档位，与设置校验一致，否则保存会被拒绝。
    if d[8] then n=round(n/d[8])*d[8] end
    n=forced or clamp(round(n),d[3],d[4])
    if n==(s.last or d[5]) then return end
    s.last=n
    if self==I.skills then
        if n==d[5] then self:Apply(s.before) else self:ResizeSkill(a,n) end
        return
    end
    if d[7] then
        if n==d[5] then self:Apply(s.before) else self:UseTeamField(d[1],n) end
    elseif d[1]=="space" then
        self.meta.space=n reflow()
    else
        local key,v=d[1],n
        if n==d[5] then
            self:Apply(s.before)
        else
            if key=="icon" then
                v=clamp(n*self.pixel/s.unit,math.max(a.range[1],s.spacing/20),a.range[2])
                key="value"
            elseif key=="gap" then v=clamp(n*self.pixel/factor(a),0,20)
            elseif key=="zoom" then key="value" v=n/100
            elseif key=="grid" then v=7-n
            elseif key=="cols" then self.meta.cols[a.id]=n end
            scaleBy(a,key,v,d[1]=="icon")
            if group(a) then reflow() else self:RaiseStack(s.before,a) end
            if self.meta.mirror and (a.f==PlayerFrame or a.f==TargetFrame) then reflect() end
        end
    end
    self:Resolve()
    for _,b in ipairs(self.items) do if b.dirty or b==a then self:Draw(b) end end
    self:Context() self:Status()
end
function E:EndSlide(cancel)
    local s=self.slide
    if not s then return end
    self.slide=nil
    local a=s.a
    if cancel or not s.last or s.last==s.def[5] then
        if s.last then self:Apply(s.before) end
    elseif self.trial then
        local _,bad=self:Check()
        self.trial.invalid=bad
        self.trial.text=bad and "框体超出画面，请减小上下间隔。" or self.trial.normal
    elseif isSide(a) and a.grid and self:SideOverflow(a) then
        self:TrySide(s.before) return
    else
        local _,bad=self:Check()
        if bad then
            self:Apply(s.before) I:Say("空间不足，已恢复本次调整前的大小。")
        else self:Complete(s.before) end
    end
    self.quick.owner=nil
    self:Refresh()
end
-- A preview has its own snapshot. Rejected proposals never enter history.
function E:StartTrial(t)
    t.normal=t.text
    if t.invalid then t.text="框体超出画面，请减小上下间隔。" end
    self.trial=t
    -- Show every affected bar during the proposal, without changing preview preferences.
    if t.kind=="stack" or t.kind=="clearance" then
        t.reveal={}
        for _,v in ipairs(t.before.items) do
            local a=v.a
            if a.x~=v.x or a.y~=v.y or t.kind=="stack" and group(a) and not self.meta.collapse then
                t.reveal[a]=true
                self:Draw(a)
            end
        end
    end
    self:TrialMarks(t)
    self:Panel(nil)
    self.shield:Show()
    self:Refresh()
end
function E:EndTrial(accept)
    local t=self.trial
    if not t or self.slide or accept and t.invalid then return end
    self.trial=nil self.shield:Hide() self:TrialMarks()
    if not accept then
        self:Apply(t.before)
    else
        if t.kind=="stack" and not t.link then
            self.linked=false
            self.meta.group={} self.meta.stack=nil
            self.meta.percent,self.meta.scaleBase=nil,nil
            self.meta.space=t.before.meta.space
        end
        self:Complete(t.before)
    end
    self.quick.owner=nil
    self:Refresh()
end
function E:Arrange()
    local before=capture()
    local selected,n={},0
    for _,id in ipairs(stack) do
        local a=self.byId[id]
        if a and (self.members[id] or a==self.selected or id=="DFUI_MainBar") then
            if locked(a) or parent(a) then I:Say(string.format(DFUI.L("请先解除「%s」的锁定或跟随。"),DFUI.L(a.name))) return end
            selected[id]=true n=n+1
        end
    end
    if not selected.DFUI_MainBar or n<2 then I:Say("请先启用主动作条和其他底栏。") return end
    self.meta.group=selected self.meta.stack=true self.linked=true
    self.meta.space=self.meta.space or 6
    if not same(before.meta.group,selected) then self.meta.percent=nil self.meta.scaleBase=nil end
    reflow() self:Resolve()
    local _,bad=self:Check()
    self:StartTrial({kind="stack",name="底栏整理预览",before=before,invalid=bad,link=before.linked,
        text=string.format(DFUI.L("已按主动作条居中排列 %d 个框体，主动作条底边保持原位。"),n)})
end
function E:TryLayout(d,label)
    local before=capture()
    if not self:Load(d,true) then return end
    for _,v in ipairs(before.items) do
        if before.meta.locks[v.a.id] then
            if changed(v.a) or self:HasOptions(v.a) then
                self:Apply(before) self:Refresh() I:Say(string.format(DFUI.L("请先解锁「%s」。"),DFUI.L(v.a.name))) return
            end
            self.meta.locks[v.a.id]=true
        end
    end
    local _,bad=self:Check()
    if bad then self:Apply(before) self:Refresh() I:Say(DFUI.L(bad.name).." · "..DFUI.L("超出屏幕，已保留原布局。")) return end
    if not self.selected then self.selected=self.byId.DFUI_MainBar or self.items[1] end
    self:StartTrial({kind="load",name=label,before=before,text="正在预览位置和大小。放入草稿后，点击保存才会生效。"})
end
local function sideLimits(a)
    local top,bot=0,E.sh
    for _,b in ipairs(E.items) do
        if b~=a and (b.f:IsVisible() or locked(b)) and a.x<b.x+b.w and a.x+a.w>b.x then
            if b.id=="Minimap" then top=math.max(top,b.y+b.h)
            elseif b.f==MainMenuBarBackpackButton or b.f==DFUI.microMenuContainer then bot=math.min(bot,b.y)
            elseif b.f==DFUI.questframe or locked(b) then
                if b.y+b.h/2<E.sh/2 then top=math.max(top,b.y+b.h) else bot=math.min(bot,b.y) end
            end
        end
    end
    return top+12*E.pixel,bot-12*E.pixel
end
function E:SideOverflow(a)
    local top,bot=sideLimits(a)
    return a.y<top or a.y+a.h>bot or outside(a)>.01
end
function E:TrySide(origin)
    local a=self.selected
    if not a or not a.grid or locked(a) or parent(a) then
        if origin then self:Apply(origin) self:Refresh() end
        I:Say("请先解除侧栏的锁定或跟随。") return
    end
    if origin and a.nativeSide then
        local top,bot=sideLimits(a)
        local test={x=a.x,y=clamp(a.y,top,bot-a.h),w=a.w,h=a.h}
        local clear=bot-top>=a.h and outside(test)<=.01
        for _,b in ipairs(self.items) do
            if b~=a and b.f:IsVisible() and overlaps(test,b) then clear=false end
        end
        if clear then self:Place(a,test.x,test.y) self:Complete(origin) return end
    end
    local b=self.byId[a.id=="MultiBarLeft" and "MultiBarRight" or "MultiBarLeft"]
    local dependent
    for _,v in pairs(self.meta.links) do if v.parent==a.id or b and v.parent==b.id then dependent=true end end
    if dependent or not a.f:IsVisible() then b=nil end
    -- Only combine adjacent single columns. Preserve the two native 12-slot owners.
    if not b or not b.f:IsVisible() or not b.grid or b.grid~=6 or a.grid~=6 or locked(b) or parent(b)
        or math.abs(a.y-b.y)>math.max(24,a.h*.35) or math.max(a.x-b.x-b.w,b.x-a.x-a.w)>32 then b=nil end
    local t={kind="side",name=b and "两条侧栏 · 24 个按钮" or a.name,before=origin or capture(),
        source=capture(),pair=b,text="请选择摆放方式。"}
    self:StartTrial(t)
    self:SideChoice(false)
    if t.invalid then self:SideChoice(true) end
end
function E:SideChoice(small)
    local t=self.trial
    self:Apply(t.source)
    local a,b=self.selected,t.pair
    local first,second=a,b
    if b and b.x<a.x then first,second=b,a end
    local right=math.min(self.sw-6*self.pixel,math.max(a.x+a.w,b and b.x+b.w or 0))
    local y=math.min(a.y,b and b.y or self.sh)
    local gap=math.max(0,a.gap*factor(a))
    local rows=not small
    local list={first}
    if second then table.insert(list,second) end
    t.invalid,t.obstacle=nil,nil
    local beforeSize=round(barInfo(a)/self.pixel)
    for _,v in ipairs(list) do
        if rows then
            scaleBy(v,"grid",b and 4 or math.max(1,v.grid-1))
        end
    end
    local function place()
        local x=right
        local h=0
        for i=table.getn(list),1,-1 do
            local v=list[i]
            if small or not b then x=x-v.w end
            self:Place(v,rows and b and right-v.w or x,y+h)
            if rows and b then h=h+v.h+gap else x=x-gap end
        end
    end
    place()
    local top,bot=0,self.sh
    for _,v in ipairs(list) do
        local l,r=sideLimits(v)
        top=math.max(top,l) bot=math.min(bot,r)
    end
    if small then
        for _,v in ipairs(list) do
            local size,space,cols=barInfo(v)
            local n=12/cols
            local px=math.floor(math.min(size-self.pixel,((bot-top)-(n-1)*space)/n)/self.pixel)
            local value=v.value*px*self.pixel/size
            if value<v.range[1] or px*self.pixel<24 or v.gap*v.value>20*value then
                t.invalid=true break
            end
            scaleBy(v,"value",value,true)
        end
    end
    local h=first.h
    if second then h=small and math.max(h,second.h) or h+second.h+gap end
    y=clamp(y,top,bot-h) place()
    self:Resolve()
    for _,v in ipairs(list) do
        if self:SideOverflow(v) then t.invalid=true end
        for _,other in ipairs(self.items) do
            if other~=a and other~=b and (other.f:IsVisible() or locked(other)) and overlaps(v,other) then
                t.invalid=true t.obstacle=other.name
            end
        end
    end
    local _,bad=self:Check()
    t.invalid=t.invalid or bad
    if t.invalid then
        self:Apply(t.source)
        if t.obstacle then t.text=string.format(DFUI.L("这里放不下，请先移开%s或换一种排列。"),DFUI.L(t.obstacle))
        elseif small then t.text="空间不足，继续缩小会让按钮难以辨认。"
        else t.text="当前空间放不下，请换一种排列。" end
    elseif small then
        t.text=string.format(DFUI.L("保留原列数，按钮从 %d 缩小到 %d。"),beforeSize,round(barInfo(a)/self.pixel))
    else
        t.text=b and "保留按钮大小。两条侧栏排成 3 列，每列 8 个按钮。" or string.format(DFUI.L("保留按钮大小，每行 %d 个按钮。"),DFUI.BarLayouts[a.grid].cols)
    end
    for _,v in ipairs(self.items) do self:Draw(v) end
    self:TrialMarks(t)
    self.quick.owner=nil self:Refresh()
end
-- Only a known, untouched native side bar may be fitted at login. Never use
-- the layout editor as a migration step. A layout with unknown ownership wins.
function E:FitDefaultSide()
    local f=MultiBarRight
    if I.mode or not f or not f:IsVisible() or not self.bounds or not DFUI_FRAMEPOS or next(DFUI_FRAMEPOS)
        or next((profile())) or I:Busy() or not DFUI.PreviewBarLayout or not DFUI.PreviewBarLayout[f]
        or f:GetNumPoints()~=1 or not DFUI.defaults.Bars then return end
    for _,key in ipairs({"multiBarFourGrid","multiBarFourSpacing","multiBarFourScale"}) do
        if DFUI:GetTempDB("Bars",key)~=DFUI.defaults.Bars[key][1] then return end
    end
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    local l,r,t,b=self.bounds(f)
    if not l or t<=b or r<=l or math.abs(r-sw)>60 then return end
    -- Compare the resolved right edge and vertical midpoint with PositionMultiBars.
    local mult=DFUI:UIParentToFrameScale(f)
    local x=(r-sw)*mult
    if math.abs(x+15)>.01 or math.abs((t+b-sh)*mult/2+50)>.01 then return end
    local top,bot=8,sh-8
    local map=Minimap
    if map and map:IsVisible() then
        local ml,mr,mt,mb=self.bounds(map)
        if ml and ml<r and mr>l then top=math.max(top,sh-mb+8) end
    end
    for _,other in pairs({MainMenuBarBackpackButton,DFUI.microMenuContainer}) do
        if other:IsVisible() then
            local bl,br,bt=self.bounds(other)
            if bl and bl<r and br>l then bot=math.min(bot,sh-bt-8) end
        end
    end
    local h=t-b
    if sh-t>=top and sh-b<=bot then return end
    if h>bot-top then
        -- Never force a custom or independently positioned neighbour to move.
        if MultiBarLeft and MultiBarLeft:IsVisible() then return end
        local gap=DFUI:GetTempDB("Bars","multiBarFourSpacing")
        local cols=2
        while cols<=4 and (h+gap/mult)/cols-gap/mult>bot-top do cols=cols+1 end
        if cols>4 then return end
        local grid=7-cols
        local w=(r-l)*cols+(cols-1)*gap/mult
        local candidate={x=r-w,y=top,w=w,h=(h+gap/mult)/cols-gap/mult}
        local frames=self.collect()
        for _,other in ipairs(frames) do
            if other~=f and other:IsVisible() then
                local p,q,u,v=self.bounds(other)
                if p and overlaps(candidate,{x=p,y=sh-u,w=q-p,h=u-v}) then return end
            end
        end
        DFUI.PreviewBarLayout[f](DFUI:GetTempDB("Bars","multiBarFourScale"),gap,grid)
        self.defaultShape={frame=f,grid=grid,width=f:GetWidth(),height=f:GetHeight()}
        h=candidate.h
    end
    local newTop=clamp(sh-t,top,bot-h)
    f:ClearAllPoints()
    f:SetPoint("RIGHT",UIParent,"RIGHT",x,((sh-h)/2-newTop)*mult)
end

-- Rebase drafts and history in memory. Neither a resize nor a UI scale
-- change is a request to migrate stored anchors.
function E:Viewport()
    local w,h=DFUI:GetScreenSizeFor(UIParent)
    local _,_,rh=string.find(GetCVar("gxResolution") or "","[xX](%d+)")
    local cursor=1/UIParent:GetEffectiveScale()
    local pixel=tonumber(rh) and tonumber(rh)>0 and h/tonumber(rh) or cursor
    if w==self.sw and h==self.sh and cursor==self.cursor and pixel==self.pixel then return end
    if self.drag then self:EndDrag(true) end
    if self.slide then self:EndSlide(true) end
    if self.trial then self:EndTrial(false) end
    local function rebase(v)
        local fx,fy=factors(v.pin)
        v.x=v.x+(w-E.sw)*fx
        v.y=v.y+(h-E.sh)*fy
    end
    for _,list in ipairs({self.history,self.redo}) do
        for _,s in ipairs(list) do for _,v in ipairs(s.items) do rebase(v) end end
    end
    for _,a in ipairs(self.items) do rebase(a.initial) rebase(a) end
    self.sw,self.sh,self.pixel,self.cursor=w,h,pixel,cursor
    for _,a in ipairs(self.items) do
        if a.dirty then self:Place(a,a.x,a.y)
        elseif not a.virtual then
            self:Read(a)
            a.initial.x,a.initial.y=a.x,a.y
        end
    end
    if self.grid:IsShown() or self.gridWasVisible then self:Grid() end
    self.quick.owner=nil
    self:Resolve()
    for _,a in ipairs(self.items) do self:Draw(a) end
    self:Refresh()
end
function E:Build()
    local v=self.view
    self.shade=v:CreateTexture(nil,"BACKGROUND")
    self.shade:SetAllPoints(v) self.shade:SetTexture(.015,.028,.045,.21)
    self.grid=CreateFrame("Frame",nil,v)
    self.grid:SetAllPoints(v)
    self.lines={} self.grid:Hide()
    self.gx,self.gy=guide(v,true),guide(v,false)
    local t=I:Panel(v,"HUD编辑模式",510,294,"TOP",0,-100)
    self.tools=t
    self.tip=CreateFrame("Frame",nil,v)
    self.tip:SetFrameLevel(135) self.tip:SetWidth(300) self.tip:SetHeight(25)
    self.status=I:Text(self.tip,"",0,4,300,"alert",nil,"CENTER")
    self:BuildManager()
    self:BuildContext()
    self:BuildExtra()
    local l=I:Panel(v,"所有框体",202,483,"LEFT",12,0)
    self.list=l
    self.listClose=I:PanelClose(l,function() E:Panel(nil) E:Refresh() end)
    local find=I:Text(l,"查找",15,41,40)
    DFUI.tools.FitCaption(find,38,DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(DFUI.Typography.body),"")
    self.search=I:Input(l,60,36,119)
    self.search:SetScript("OnTextChanged",function() E.offset=0 E:Filter() end)
    self.rows={}
    for i=1,8 do
        local row=I:Button(l,"",13,66+(i-1)*28,176,function()
            local a=this.item
            E:Panel(nil)
            E:Select(a)
        end)
        DFUI.tools.ButtonRole(row,"rowMain")
        row:SetScript("OnEnter",function() E:Hover(row.item) end)
        local function leave() if E.hovered==row.item then E:Hover(nil) end end
        row:SetScript("OnLeave",leave)
        row:SetScript("OnHide",leave)
        self.rows[i]=row
    end
    local function page(delta)
        if E.offset+delta>=0 and E.offset+delta<E.total then E.offset=E.offset+delta E:Filter() end
    end
    self.prevPage=I:Button(l,"上一页",13,292,60,function() page(-8) end)
    self.nextPage=I:Button(l,"下一页",129,292,60,function() page(8) end)
    self.count=I:Text(l,"",73,298,56,"note",nil,"CENTER")
    l:EnableMouseWheel(true)
    l:SetScript("OnMouseWheel",function() page(arg1>0 and -8 or 8) end)
    I:Text(l,"团队预览人数",14,329,170,"groupTitle")
    self.sizes={}
    for i,n in ipairs({0,10,20,25,40}) do
        local b=I:Button(l,n==0 and "关" or n,13+(i-1)*36,353,34,function() local count=this.n E:Panel(nil) E:ChooseRaid(count) end)
        b.n=n self.sizes[i]=b
    end
    self.hint=I:Text(l,"编辑帮助",14,386,80,"note")
    self.editHelp=DFUI.tools.HelpButton(l,DFUI.L("编辑帮助"),self.managerHelp.body)
    self.editHelp:SetPoint("LEFT",self.hint,"RIGHT",0,0)
    self.category=I:Button(l,"全部框体",12,409,178,function()
        E.categoryIndex=cycle(E.categoryIndex+1,7) E.offset=0 E:Filter()
    end)
    self.only=I:Button(l,"全部状态",12,440,178,function()
        E.onlyIndex=cycle(E.onlyIndex+1,3) E.offset=0 E:Filter()
    end)
    self.boxes={}
    local timer=0
    v:SetScript("OnUpdate",function()
        if not E.items then return end
        if E.drag then E:Drag() elseif E.slide then E:Slide() end
        if type(arg1)=="number" then
            timer=timer+arg1
            if timer>=.5 then
                timer=0 E:Viewport()
                if not E.drag and not E.slide and not E.rangePreview then
                    DFUI.hudParts:Draw()
                    -- The real window can open or close while its HUD inspector stays up.
                    local roll=E.byId and E.byId.DFUIRollAnchor
                    if roll and E.selected==roll and not E.clean and not E.trial and DFUI.ShowRollPreview then
                        if not DFUIRollPreview or not DFUIRollPreview:IsShown() then DFUI.ShowRollPreview() end
                        local x,y=roll.x,roll.y
                        if E:Read(roll) and (x~=roll.x or y~=roll.y) then E:Draw(roll) end
                    end
                    local loot=E.byId and E.byId.DFUILootFrame
                    if loot and loot.lootPreview and loot.lootLive~=loot.f:IsVisible() then
                        E:Read(loot)
                        E:Draw(loot)
                    end
                    local mail=E.byId and E.byId.MiniMapMailFrame
                    if mail and mail.live~=mail.f:IsVisible() then
                        E:Draw(mail)
                        if E.list:IsShown() then E:Filter() end
                    end
                end
                local p=E.byId and E.byId.PlayerFrame
                if p and DFUI_PlayerAuras and p.box:IsShown() and not E.drag and not E.slide then
                    local x,y,w,h=E:PlayerRect(p)
                    if x+w~=p.overlayRight or y+h~=p.overlayBottom or w~=p.box:GetWidth() or h~=p.box:GetHeight() then E:Draw(p) end
                end
            end
        end
    end)
end
-- 工具面板按需展开。只移动工具面板，不改玩家的框体锚点。
function E:Panel(kind)
    I:Blur()
    if self.exitShade then self.exitShade:Hide() end
    if kind and self[kind]:IsShown() then kind=nil end
    self.list:Hide() self.extra:Hide() self.quick:Hide() self.grip:Hide() self.tip:Hide()
    if kind~="extra" then self.page=nil end
    if self.dot then self.dot:Hide() end
    if kind then
        local panel=self[kind]
        local a=self.selected
        local left=not a or a.x+a.w/2>self.sw/2
        local side=left and "LEFT" or "RIGHT"
        panel:ClearAllPoints()
        panel:SetPoint(side,UIParent,side,left and 12 or -12,0)
        panel:Show()
    end
    for _,b in ipairs(self.items or {}) do
        if b.f==TargetFrame or group(b) then self:Draw(b) end
    end
    if kind=="list" then self.offset=0 self:Filter() end
    if not kind and self.items then self:Context() end
    self:Marks()
    self.listToggle:SetLabel(DFUI.L(kind=="list" and "收起" or "所有框体"))
end
function E:Hover(a)
    if a and a.panelOnly then return end
    if self.drag or self.slide or self.trial or not self.items or self.hovered==a then return end
    local old=self.hovered
    self.hovered=a
    if old then self:Draw(old) end
    if a then self:Draw(a) end
    self:Status()
end
function E:Status()
    local n,bad,meta=self:Check()
    local conflict=self:BarConflict()
    -- In compact mode this is a single undo. The full manager resets the
    -- layout, so a retained undo record alone must not enable it.
    local compact=self.selected and not self.expanded
    local skillEdit=self.skillDraft or (DFUI.SkillAlerts and DFUI.SkillAlerts.owner==self)
    local canRevert=(compact and self.history[1]~=nil) or (not compact and (n>0 or meta or skillEdit))
    self.back:SetEnabledDF(canRevert and not self.drag and not self.slide and not self.trial)
    self.saveButton:SetEnabledDF((n>0 or meta or self.pending or skillEdit) and not bad and not conflict and not self.drag and not self.slide and not self.trial)
    self.tip:Hide()
    local a=self.hovered
    local msg
    if self.drag and self.drag.moved then
        msg=(self.gx:IsShown() or self.gy:IsShown()) and "已对齐  ·  Esc 取消拖动" or "Esc 取消拖动"
    elseif bad and not self.trial then msg=DFUI.L(bad.name).." · "..DFUI.L("超出屏幕，请移回画面或缩小。")
    elseif conflict and not self.trial and self.selected~=conflict then
        msg=string.format(DFUI.L("选中%s，处理动作条重叠。"),DFUI.L(conflict.name))
    elseif a and a~=self.selected then
        -- The empty meter already has a caption. Keep lock and error feedback.
        if locked(a) then msg=DFUI.L(a.name).." · "..DFUI.L("已锁定")
        elseif not (a.meter and a.box.placeholder and a.box.placeholder:IsVisible()) then msg=a.name end
    end
    if not msg and not self.clean and not self.trial and not self.drag and not self.slide and not self.list:IsShown() and self.selected then
        a=self.selected
        local label=a.party and not self.single and "小队框体" or a.name
        if a.virtual and self.raid>0 then label=DFUI.L(label).." · "..self.raid..DFUI.L(" 人预览") end
        for _,y in ipairs({a.y-28,a.y+a.h+3}) do
            local rect={x=a.x+(a.w-134)/2,y=y,w=134,h=24}
            local safe=outside(rect)==0
            for _,b in ipairs(self.items) do
                if b~=a and b.box:IsShown() and overlaps(rect,b) then safe=false break end
            end
            if safe then
                point(self.tip,clamp(a.x+(a.w-300)/2,0,self.sw-300),y)
                self.status:SetText(DFUI.L(label)) self.tip:Show() return
            end
        end
    end
    self.status:SetText(DFUI.L(msg) or "")
    if msg and not self.clean then
        local x,y=(self.sw-300)/2,105
        if a and not bad and not self.drag then
            x=clamp(a.x+(a.w-300)/2,0,self.sw-300)
            y=a.y>32 and a.y-29 or a.y+a.h+4
        end
        point(self.tip,x,y) self.tip:Show()
    end
end
function E:Raid(n,quiet)
    if n~=0 then self.party=false self.single=false end
    if DFUI.ShowRaidPreview and not DFUI.Raid.raidRoot then
        if n~=0 then DFUI.ShowRaidPreview(n)
        elseif self.raid and self.raid~=0 then DFUI.HideRaidPreview() end
    end
    self.raid=n
    self:MuteRoster()
    for _,b in ipairs(self.sizes) do
        if DFUI.ShowRaidPreview then b:Enable() else b:Disable() end
        DFUI.tools.ButtonRole(b,"subTab",b.n==n)
    end
    if self.items then
        for _,a in ipairs(self.items) do
            if a.f==DFUIRaidFrame then
                if a.virtual then self:UpdateTeam(a) else self:Read(a) end
                if n~=0 and not quiet then self:Select(a)
                elseif self.selected==a and n==0 or quiet and self.selected and (self.selected.party or self.selected.id=="DFUIPartyGrid") then self:ClearSelection() end
                for _,b in ipairs(self.items) do self:Draw(b) end
                self:Refresh()
            end
        end
    end
end
function E:Read(a)
    if a.skill then
        local alerts=DFUI.SkillAlerts
        local g=(alerts.preview or self.skillDraft or alerts.db.groups)[a.skill]
        a.value=g.size
        a.w,a.h=a.f:GetWidth(),a.f:GetHeight()
        a.x,a.y=(self.sw-a.w)/2+g.x,self.sh-(a.f.hudBottom or g.y)-a.h
        return true
    end
    if a.virtual and a.plan then return true end
    local x,r,t,b=self.bounds(a.f)
    if a.chat then
        if not bounded(x,-32768,32768) or not bounded(r,-32768,32768) or not bounded(t,-32768,32768)
            or not bounded(b,-32768,32768) or r<=x or t<=b then return end
        local m=a.chat
        a.x,a.y=x-m.left,self.sh-t-m.top
        a.w,a.h=r-x+m.extraW,t-b+m.extraH
        return true
    end
    if not x then return end
    if a.lootPreview then a.lootLive=a.f:IsVisible() end
    local l,right,top,bot=content(a)
    a.dx,a.dy=0,0
    if l then
        if not a.lootPreview and a.f~=DFUIRollAnchor then a.dx,a.dy=l-x,t-top end
        x,r,t,b=l,right,top,bot
    end
    a.x,a.y,a.w,a.h=x,self.sh-t,math.max(1,r-x),math.max(1,t-b)
    return true
end
-- EditModeSystemSelectionBaseTemplate. Keep the art independent of hit
-- rectangles, including for very thin cast bars and small buttons.
do
local files
local function assets(parent)
    if files~=nil then return files end
    local path=DFUI:GetInfoOrCons("tex").."gui\\editmode\\editmodeui"
    local probe=parent:CreateTexture(nil,"BACKGROUND")
    probe:Hide()
    files={path..".tga",path.."vertical.tga",path.."highlightbackground.tga",path.."selectedbackground.tga"}
    for _,file in ipairs(files) do
        -- The 1.12 client may need a full restart to index new files.
        if not DFUI.TrySetTexture(probe,file) then files=false break end
    end
    probe:SetTexture(nil)
    return files
end
local function selection(b)
    local frame=CreateFrame("Frame",nil,b)
    -- The 16-unit atlas strips carry six transparent units before the
    -- bright edge. Align that edge with the hit box, not inside the fill.
    frame:SetPoint("TOPLEFT",b,"TOPLEFT",-6,6)
    frame:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",6,-6)
    frame:EnableMouse(false)
    local function piece(file)
        local t=frame:CreateTexture(nil,"OVERLAY")
        if file then t:SetTexture(files[file]) end
        return t
    end
    local center=piece()
    center:SetAllPoints(b)
    local corners={}
    for i,p in ipairs({"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}) do
        local t=piece(1)
        t:SetPoint(p,frame,p,0,0)
        corners[i]=t
    end
    local top,bottom,left,right=piece(1),piece(1),piece(2),piece(2)
    local last,dx,dy
    function frame:UpdateStyle(on,w,h)
        if last~=on then
            last=on
            center:SetTexture(files[on and 4 or 3])
            local y=on and 91 or 73
            for i,t in ipairs(corners) do
                local flip=i==2 or i==4
                t:SetTexCoord((flip and 17 or 1)/32,(flip and 1 or 17)/32,
                    (i>2 and y+16 or y)/256,(i>2 and y or y+16)/256)
            end
            local x=on and 37 or 1
            left:SetTexCoord(x/128,(x+16)/128,0,1)
            right:SetTexCoord((x+18)/128,(x+34)/128,0,1)
            top:SetTexCoord(0,.5,(x+18)/256,(x+34)/256)
            bottom:SetTexCoord(0,.5,x/256,(x+16)/256)
        end
        local x,y=math.min(16,(w-1)/2),math.min(16,(h-1)/2)
        if dx==x and dy==y then return end
        dx,dy=x,y
        for _,t in ipairs(corners) do t:SetWidth(x) t:SetHeight(y) end
        local function edge(t,p,q,l,u,r,d)
            t:ClearAllPoints()
            t:SetPoint(p,frame,p,l,u)
            t:SetPoint(q,frame,q,r,d)
        end
        top:SetHeight(y) bottom:SetHeight(y) left:SetWidth(x) right:SetWidth(x)
        edge(top,"TOPLEFT","TOPRIGHT",x,0,-x,0)
        edge(bottom,"BOTTOMLEFT","BOTTOMRIGHT",x,0,-x,0)
        edge(left,"TOPLEFT","BOTTOMLEFT",0,-y,0,y)
        edge(right,"TOPRIGHT","BOTTOMRIGHT",0,-y,0,y)
    end
    return frame
end
function E:SelectionArt(b,on,highlight)
    if not assets(b) then return false end
    if not b.selection then b.selection=selection(b) end
    local frame=b.selection
    frame:SetFrameLevel(b:GetFrameLevel()+2)
    frame:UpdateStyle(on and true or false,b:GetWidth()+12,b:GetHeight()+12)
    frame:SetAlpha(highlight and 1 or self.faint and .26 or 1)
    frame:Show()
    b:SetBackdropColor(0,0,0,0)
    b:SetBackdropBorderColor(0,0,0,0)
    return true
end
end
-- Aura buttons use UIParent coordinates. Expand only the editor overlay,
-- never the dimensions used by mirroring, snapping or saved anchors.
function E:PlayerRect(a)
    local l,r,t,b=self.bounds(a.f)
    if not l then return a.x,a.y,a.w,a.h end
    local left,right,top,bottom=l,r,t,b
    for _,icon in ipairs({DFUI_PlayerAuras:GetChildren()}) do
        if icon:IsVisible() and not icon.hudDetached then
            local x,x2,y,y2=self.bounds(icon)
            if x and x2>x and y>y2 then
                local pad=2/DFUI:UIParentToFrameScale(icon)
                left,right=math.min(left,x-pad),math.max(right,x2+pad)
                top,bottom=math.max(top,y+pad),math.min(bottom,y2-pad)
            end
        end
    end
    return a.x+(left-l),a.y+(t-top),a.w+(right-r)+(l-left),a.h+(top-t)+(b-bottom)
end
function E:Draw(a)
    local b=a.box
    if a.skill then
        if self.clean or DFUI.SkillAlerts.simCombat or not a.f:IsShown() then
            a.f.caption:Hide() b:Hide() return
        end
        a.f.caption:Show()
    end
    if a.f==MiniMapMailFrame then a.live=a.f:IsVisible() end
    local active=a==self.selected or self.multi and self.multi[a]
    local hover=a==self.hovered
    local sim=self:SampleVisible(a)
    if a.f==DFUIRollAnchor and DFUI.ShowRollPreview then
        if (active or hover) and not self.clean and not self.trial then
            DFUI.ShowRollPreview()
            self:Read(a)
        else DFUI.HideRollPreview() end
    end
    if self.clean or a.party and (self.raid>0 or self.party and self.byId.DFUIPartyGrid and self.prefs.Raid.partyMode)
        or a.virtual and not sim and (self.raid>0 or self.party or not a.f:IsVisible())
        or a.f==DFUIRaidFrame and not sim and not a.virtual and not hover and not (GetNumRaidMembers and GetNumRaidMembers()>0) then
        b:Hide() return
    end
    if not a.chat and not sim and not active and not hover and not (group(a) and self.page=="group" and self.meta.stack) and not (self.page=="mirror" and a.f==TargetFrame) and not (a.dirty and outside(a)>.01) and not (E.meta.links[a.id] and E.selected and depends(a,E.selected)) and (not a.f:IsVisible() or a.f==DFUIRollAnchor) then b:Hide() return end
    self:PaintSample(a)
    if a.f==DFUI.castbar and not a.f:IsVisible() then
        if not b.fill then
            b.fill=b:CreateTexture(nil,"BACKGROUND")
            b.fill:SetTexture(.73,.39,.08,.85)
            b.fill:SetPoint("LEFT",b,"LEFT",0,0)
        end
        b.fill:SetHeight(a.h) b.fill:SetWidth(a.w*.68) b.fill:Show()
    elseif b.fill then b.fill:Hide() end
    local quest=sim and a.f==DFUI.questframe and a.y+58<=self.sh
    local height=math.max(a.h,quest and 52 or 12)
    -- The empty timer reserves several rows. Only the idle sample uses one.
    if sim and a.f==QuestTimerFrame and not active and b.example and b.example:IsShown() and b.example.timerSample then
        height=18
    end
    local x,y,width=a.x,a.y,a.w
    if a.f==DFUIRollAnchor then
        -- The 286 × 76 trim is centered inside the 256 × 100 anchor slot.
        local z=factor(a)
        x,y,width,height=x-15*z,y+12*z,286*z,76*z
    end
    if a.f==PlayerFrame and DFUI_PlayerAuras then
        x,y,width,height=self:PlayerRect(a)
        a.overlayRight,a.overlayBottom=x+width,y+height
    end
    b:SetWidth(math.max(width,12)) b:SetHeight(math.max(height,12))
    point(b,x,y)
    if active and self.selected==a and a.f==PlayerFrame and self.grip:IsShown() then self:PlaceGrip(a) end
    -- 即使小地图已选中，信封也要能单独接收拖动。
    b:SetFrameLevel((a.f==MiniMapMailFrame or a.id=="DFUISkillAlertButton" or a.id=="DFUIDispelButton") and 103 or active and 100 or 80)
    local selected=active or self.selected and related(a,self.selected)
    local warning=outside(a)>.01
    -- Keep the outline, but let the player see the actual icons and text
    -- through the selection while dragging an inspector slider.
    if self.rangePreview and self.rangePreview.owner==a then
        if b.selection then b.selection:Hide() end
        I:Tint(b,warning and {1,.42,.21} or I.goldTint,0)
    elseif warning or locked(a) or not self:SelectionArt(b,selected,hover or selected) then
        if b.selection then b.selection:Hide() end
        I:Tint(b,warning and {1,.42,.21} or selected and I.goldTint or locked(a) and {.6,.6,.6} or I.blueTint,
            hover and .19 or selected and .15 or .055)
    end
    if locked(a) then
        if not b.lock then
            b.lock=I:Text(b,"锁",0,1,18,"alert",nil,"CENTER")
        end
        b.lock:Show()
    elseif b.lock then b.lock:Hide() end
    b:Show()
end
function E:Filter()
    if not self.items then return end
    local q=self.search:GetText() or ""
    local groups={"全部框体","常用","动作条","单位框体","地图与任务","战斗提示","其他"}
    self:OptionText(self.category,groups[self.categoryIndex])
    self:OptionText(self.only,({"全部状态","只看已调整","只看越界"})[self.onlyIndex])
    local count=0
    for _,b in ipairs(self.rows) do b:Hide() end
    for _,a in ipairs(self.items) do
        local match=self.categoryIndex==1 or self.categoryIndex==a.category or self.categoryIndex==2 and a.common
        local status=self.onlyIndex==1 or self.onlyIndex==2 and (a.dirty or DFUI_FRAMEPOS[a.id]) or self.onlyIndex==3 and outside(a)>.01
        if a.party and a.party>1 and not string.find(q,"队友",1,true) and not string.find(q,"成员",1,true) and not self.single then match=false end
        local grid=self.prefs.Raid.partyMode and self.byId.DFUIPartyGrid
        if a.party and grid or a.id=="DFUIPartyGrid" and not grid then match=false end
        local names=a.name..a.alias..(a==grid and "队友" or "")
        if match and status and string.find(names,q,1,true) then
            count=count+1
            local b=self.rows[count-self.offset]
            if b then
                b.item=a
                self:OptionText(b,(self.selected==a and "|cffffd46b" or "|cffffffff")..(a.party==1 and DFUI.L("小队框体") or DFUI.L(a.name)).."|r"..(locked(a) and " · "..DFUI.L("已锁") or not a.chat and not a.f:IsVisible() and " · "..DFUI.L("预览") or ""))
                b:Show()
            end
        end
    end
    -- These samples have no persistent HUD anchor. Keep them out of E.items.
    for _,a in ipairs(self.panelSamples or {}) do
        if (self.categoryIndex==1 or self.categoryIndex==(a.category or 7) or self.categoryIndex==6 and a.icons)
            and (self.onlyIndex==1 or self.onlyIndex==2 and a.part and self.meta.parts[a.id])
            and string.find(string.lower(a.name..(a.alias or "")),string.lower(q),1,true) then
            count=count+1
            local b=self.rows[count-self.offset]
            if b then b.item=a self:OptionText(b,a.name) b:Show() end
        end
    end
    if self.offset>0 and self.offset>=count then self.offset=0 return self:Filter() end
    self.total=count
    self.count:SetText(count==0 and DFUI.L("无结果") or (1+self.offset/8).."/"..math.ceil(count/8))
end
function E:RaidPreviewSize(n)
    return n>25 and 40 or n>20 and 25 or n>10 and 20 or 10
end
function E:Select(a)
    if not a or self.trial then return end
    if a.skill then
        local alerts=DFUI.SkillAlerts
        if alerts.owner==self then alerts:Move(false,true) end
        alerts.lastHUDGroup=a.skill
    end
    if a.panelOnly then
        if self.panelSample==a then self:Refresh() return end
        -- A marker picked on a live target keeps that target as its anchor.
        local fromPlate=self.plateSample and self.panelSample==self.plateSample and a.parent=="PlateSample"
        self:ClearSelection()
        self.fromPlate=fromPlate
        self.panelSample=a
        self:Inspect(a)
        return
    end
    self.panelSample,self.childOrigin=nil,nil
    if self.panelOwner~=a then self.panelOwner=nil end
    I:Blur()
    if a.f==DFUIRaidFrame and self.raid==0 and DFUI.ShowRaidPreview then
        local n=GetNumRaidMembers and GetNumRaidMembers() or 0
        if n==0 or a.virtual then
            self:Raid(n==0 and self.lastRaidSize or self:RaidPreviewSize(n))
            return
        end
    end
    if not a.party then self.single=false end
    if a.party then
        if not self.party then self:Party(true) end
        if self.prefs.Raid.partyMode and self.byId.DFUIPartyGrid then a=self.byId.DFUIPartyGrid end
    end
    if a.id=="DFUIPartyGrid" and not self.party then
        if not self.prefs.Raid.partyMode then self:Party(true,true) return end
        self:Party(true)
    end
    self.expanded=false
    local prev=self.selected
    self.selected=a self.multi=nil
    self:Manager()
    self:Panel(nil)
    if prev~=a then
        self.followId,self.followGap,self.side=nil,nil,nil
        if prev and prev.f==DFUIRollAnchor and DFUI.HideRollPreview then DFUI.HideRollPreview() end
        if prev and prev.f==DFUIFocusFrame and DFUI.HideFocusPreview then DFUI.HideFocusPreview() end
        if a.f==DFUIFocusFrame and DFUI.ShowFocusPreview then DFUI.ShowFocusPreview() self:Read(a) end
    end
    for _,b in ipairs(self.items) do self:Draw(b) end
    self:Filter() self:Refresh()
end
local function followMinimap(editor,a)
    if not a or a.dirty or DFUI_FRAMEPOS[a.id] then return end
    local x,y=a.x,a.y
    if editor:Read(a) and (a.x~=x or a.y~=y) then editor:Draw(a) end
end
function E:Refresh()
    if self.rangePreview then self.rangePreview.cancelRange() end
    self:PreviewLayout()
    -- 未移过的信封随信息栏移动，只同步选框，不写独立位置。
    local mail=self.byId and self.byId.MiniMapMailFrame
    if mail and not mail.dirty and mail~=self.selected and not DFUI_FRAMEPOS[mail.id] then
        local x,y=mail.x,mail.y
        if self:Read(mail) and (mail.x~=x or mail.y~=y) then self:Draw(mail) end
    end
    -- Unmoved shortcuts follow the minimap during preview.
    if self.byId then
        followMinimap(self,self.byId.DFUISkillAlertButton)
        followMinimap(self,self.byId.DFUIDispelButton)
    end
    self:OutlineParty()
    local a=self.selected
    self.gridCheck:SetChecked(self.grid:IsShown())
    self.snapCheck:SetChecked(self.snap)
    self:Manager()
    self:Context()
    if not a then self:Options() self:Marks() self:Status() return end
    self:Draw(a)
    if self.inspector and self.inspector:IsVisible() and self.inspector.tab=="锚点" and not self.drag then
        local x,y=factors(a.pin)
        point(self.dot,a.x+x*a.w-3,a.y+y*a.h-3) self.dot:Show()
    else self.dot:Hide() end
    self:Options() self:Marks()
    self:Status()
end
-- 每次从原始鼠标位移求解。每轴独立保留上一吸附，拉开 4 像素再释放。
local function magnet(s,x,y,vertical,near)
    local space=s.geometry or E
    local rect=s.bounds or s
    local dx,dy=rect.x-s.x,rect.y-s.y
    x,y=x+dx,y+dy
    local start,len,limit,axis=x,rect.w,space.sw,"mxLock"
    if vertical then start,len,limit,axis=y,rect.h,space.sh,"myLock" end
    local hold=s[axis]
    local dist=space.dist*space.pixel
    local best,score
    local function test(ref,frac,rank,b)
        local delta=ref-start-len*frac
        local d=math.abs(delta)
        local sticky=hold and hold.ref==ref and hold.frac==frac and hold.item==b
        if d>dist+(sticky and 4*space.pixel or 0) then return end
        local weight=sticky and -1 or d+rank*.000001
        if score and weight>=score then return end
        local u,v=x,y
        if vertical then v=v+delta else u=u+delta end
        if b and math.abs(u-b.x)<.01 and math.abs(v-b.y)<.01 and math.abs(rect.w-b.w)<.01 and math.abs(rect.h-b.h)<.01 then return end
        best={ref=ref,frac=frac,item=b,pos=start+delta} score=weight
    end
    test(0,0,0) test(limit,1,0) test(limit/2,.5,0)
    for _,b in ipairs(s.targets) do
        local far,u,w=math.max(y-b.y-b.h,b.y-y-rect.h),b.x,b.w
        if vertical then far,u,w=math.max(x-b.x-b.w,b.x-x-rect.w),b.y,b.h end
        if far<=56*space.pixel then
            local rank=near==b and .5 or 1
            test(u-6*space.pixel,1,rank,b) test(u+w+6*space.pixel,0,rank,b)
            if far>=-dist then
                test(u,0,rank,b) test(u+w,1,rank,b) test(u+w/2,.5,rank,b)
            end
        end
    end
    if space.gridSnap and space.grid and space.grid:IsShown() then
        local cell=space.cell*space.pixel
        test(limit/2+round((start+len/2-limit/2)/cell)*cell,.5,2)
    end
    s[axis]=best
    local offset=vertical and dy or dx
    if best then return best.pos-offset,best.ref,best.item end
    return start-offset
end
-- All movable HUD frames, including cooldown groups, use the same magnets.
function E:SnapRect(s,x,y)
    local gx,gy,near
    x,gx,near=magnet(s,x,y,false)
    y,gy=magnet(s,x,y,true,near)
    return x,y,gx,gy
end
function E:BeginDrag(a)
    if self.clean or self.drag or self.slide or self.trial then return end
    if a.skill and (I:Busy() or I.mode~=self or self.page=="exit" or DFUI.SkillAlerts.simCombat) then return end
    self:Hover(nil)
    -- Legacy party mode uses the same live parent as the raid. Route only the
    -- live hit to the party controls. Explicit raid previews still edit raids.
    if a.id=="DFUIRaidFrame" and self.raid==0 and self.byId.DFUIPartyGrid and
        self.prefs.Raid.partyMode and GetNumRaidMembers and GetNumRaidMembers()==0
        and GetNumPartyMembers and GetNumPartyMembers()>0 then
        a=self.byId.DFUIPartyGrid
    end
    if IsShiftKeyDown() and self.selected then self:ToggleMulti(a) return end
    if self.multi and self.multi[a] then self.selected=a else self:Select(a) end
    if self.selected~=a then return end
    local s=self:MoveStart(a)
    if s.block then I:Say(string.format(DFUI.L("请先解锁「%s」。"),DFUI.L(s.block.name))) return end
    if s.minX>s.maxX or s.minY>s.maxY then I:Say("当前尺寸放不下，请先缩小或换列。") return end
    s.mx,s.my=GetCursorPosition()
    s.targets={}
    if self==I.skills then self:AddSnapTargets(s.targets) end
    for _,b in ipairs(self.items) do
        if not s.moving[b] and b.box:IsShown() and (b.chat or b.f:IsVisible()) then table.insert(s.targets,b) end
    end
    self.drag=s
end
function E:Drag()
    local s=self.drag
    if s.part then DFUI.hudParts:Drag(s) return end
    if s.wing then self:DragGryphons(s) return end
    if s.plate then self:DragPlate(s) return end
    local mx,my=GetCursorPosition()
    local alt=IsAltKeyDown()
    if mx==s.lastX and my==s.lastY and alt==s.alt then return end
    s.lastX,s.lastY,s.alt=mx,my,alt
    if not s.moved and ((mx-s.mx)^2+(my-s.my)^2)*self.cursor^2<9*self.pixel^2 then return end
    s.moved=true
    self.grip:Hide()
    if self.tools then self.quick:Hide() self.tools:Hide() end
    local x,y=s.x+(mx-s.mx)*self.cursor,s.y+(s.my-my)*self.cursor
    self.gx:Hide() self.gy:Hide()
    local gx,gy
    if self.snap and not alt and (mx~=s.mx or my~=s.my) then
        x,y,gx,gy=self:SnapRect(s,x,y)
    else s.mxLock=nil s.myLock=nil end
    if self.tools then self.tools:SetAlpha(.55) end
    self:Move(s,x,y)
    if gx and math.abs(x-s.a.x)<.001 then self.gx:SetHeight(self.sh) point(self.gx,gx,0) self.gx:Show() end
    if gy and math.abs(y-s.a.y)<.001 then self.gy:SetWidth(self.sw) point(self.gy,0,gy) self.gy:Show() end
    self:Refresh()
end
function E:EndDrag(cancel)
    local s=self.drag
    if not s then return end
    self.drag=nil self.gx:Hide() self.gy:Hide()
    if s.wing or s.part or s.plate then
        if cancel then self:Apply(s.before) end
        self:Complete(s.before)
        return
    end
    if self.tools then self.tools:SetAlpha(1) self.tools:Show() end
    if s.moved then
        if cancel or unchanged(s,s.a.x,s.a.y) then self:Apply(s.before)
        elseif isSide(s.a) and s.a.grid and self:SideOverflow(s.a) and not self.multi then
            self:TrySide(s.before) return
        else self:RememberGesture(s.before) end
        self:Refresh()
    end
end
function E:Key(key)
    if key=="ESCAPE" and self.rangePreview then
        self.rangePreview.cancelRange()
        self:Refresh()
        return
    end
    if key=="ESCAPE" and self.raidSize.popup:IsShown() then DFUI.tools.CloseDropDown() return end
    if self.page=="exit" then
        if key=="ESCAPE" then self:Panel(nil) self:Refresh() end
        return
    end
    if key=="ESCAPE" then
        if DFUI.tools.CloseHelp(self.managerHelp) or DFUI.tools.CloseHelp(self.editHelp) then return end
        if self.drag then self:EndDrag(true)
        elseif self.slide then self:EndSlide(true)
        elseif self.trial then self:EndTrial(false)
        elseif self.clean then self:Preview(false)
        elseif self.extra:IsShown() or self.list:IsShown() then self:Panel(nil) self:Refresh()
        elseif self.selected or self.panelSample then self:FinishSelection()
        else self:Exit() end
        return
    end
    if self.drag or self.slide or self.clean or self.trial or I.editing then return end
    if IsControlKeyDown() and (key=="Z" or key=="Y") then self:Undo(key=="Y" or IsShiftKeyDown()) return end
    if self.page=="exit" or self.list:IsShown() then return end
    self:NudgeKey(key)
end
function E:NudgeKey(key)
    local dir=({LEFT={-1,0},RIGHT={1,0},UP={0,-1},DOWN={0,1}})[key]
    if dir then
        local d=(IsShiftKeyDown() and 10 or 1)*self.pixel
        if self.panelSample and self.panelSample.part then
            DFUI.hudParts:Nudge(self.panelSample,d*dir[1],-d*dir[2])
        elseif self.selected then self:Change(self.selected.x+d*dir[1],self.selected.y+d*dir[2]) end
    end
end
-- 编辑器撤销必须保留完整的多点关系。只在进入编辑时读取已纳入的框体。
local function readAnchors(f)
    local n=f:GetNumPoints()
    if not bounded(n,1,9) or n~=math.floor(n) then return end
    local points={}
    for i=1,n do
        local point,owner,relative,x,y=f:GetPoint(i)
        if type(point)~="string" or point=="" or owner==f
            or relative and type(relative)~="string"
            or x and not bounded(x,-32768,32768) or y and not bounded(y,-32768,32768) then return end
        points[i]={point,owner,relative,x,y}
    end
    return points
end
function E:Add(f,label,meter)
    -- The meter pools anonymous frames. Slot IDs are only used inside the editor.
    local name=meter and "DFUI_MeterWindow"..meter.id or f:GetName()
    if not name or not DFUI:IsFramePositionTarget(name) then return end
    local a={f=f,id=name,name=label,anchors={},meter=meter}
    if f==DFUI.lootFrame and type(f.PrepareHUD)=="function" then
        a.lootPreview=f:PrepareHUD(self.view)
    end
    if f==ChatFrame1 or name=="ChatFrame1" then
        -- Native #132 may occur before GetPoint even returns. Do not enter
        -- the normal anchor, scale, login or profile position paths.
        if f~=ChatFrame1 or name~="ChatFrame1" then return end
        a.chat=DFUI.ChatDock:HUDMetrics()
        if not a.chat then return end
    elseif not f.GetNumPoints or not f.GetPoint then return end
    if meter then
        a.meterConfig=meter.cfg
        a.meterX,a.meterY=meter.cfg.x,meter.cfg.y
    end
    local _,_,num=string.find(name,"^PartyMemberFrame([1-4])$")
    a.party=tonumber(num)
    if a.party then a.originalScale=f:GetScale() end
    if not self:Read(a) then
        -- 尚未组队的团队框体可能没有尺寸。请求预览后再读取实际尺寸。
        if f~=DFUIRaidFrame and f~=DFUIPartyGrid then return end
        a.x,a.y,a.w,a.h=0,0,1,1
    end
    if not a.chat then
        local ok,points=pcall(readAnchors,f)
        if not ok or not points then return end
        a.anchors=points
    end
    local spec=scales[name]
    if spec and DFUI.defaults[spec[1]] then
        local def=DFUI.defaults[spec[1]][spec[2]]
        local value=DFUI:GetTempDB(spec[1],spec[2])
        if def and def[3] and type(value)=="number" then a.scale,a.range,a.value=spec,def[3],value end
    end
    self.byId[name]=a
    local pos=not a.chat and DFUI:CopyFramePos(DFUI_FRAMEPOS[name])
    a.pin=pos and pos.point
    if not a.pin then
        local p=a.anchors[1]
        if p and (p[2]==UIParent or p[2]=="UIParent") and p[1]==p[3] then a.pin=p[1] end
        if not a.pin then
            local x,y=a.x+a.w/2,a.y+a.h/2
            a.pin=pins[(x<self.sw/3 and 1 or x>2*self.sw/3 and 3 or 2)+(y<self.sh/3 and 0 or y>2*self.sh/3 and 6 or 3)]
        end
    end
    if f==DFUI.Raid.raidRoot or f==DFUI.Raid.partyRoot then
        a.virtual=true a.scale=nil a.value=nil a.range=nil
    end
    a.category=7 a.alias=""
    if not a.chat and not a.scale and not a.virtual and not a.party and f.SetScale and f.GetScale then
        local scale=f:GetScale()
        if bounded(scale,.01,10) then
            a.localScale=true
            a.scale,a.range,a.value={}, {math.min(.5,scale),math.max(2,scale),.05},scale
        end
    end
    if a.scale and a.scale[1]=="Bars" then
        a.prefix=string.gsub(a.scale[2],"Scale$","")
        if type(DFUI.PreviewBarLayout)=="table" and DFUI.PreviewBarLayout[f] then
            a.gap=DFUI:GetTempDB("Bars",a.prefix.."Spacing")
            if shortBar(a) then a.cols=self.meta.cols[name] or 10
            else
                a.grid=round(DFUI:GetTempDB("Bars",a.prefix.."Grid"))
                local shape=self.defaultShape
                if shape and shape.frame==f and a.grid==6 and f:GetWidth()==shape.width and f:GetHeight()==shape.height then
                    a.configGrid=a.grid a.grid=shape.grid
                end
            end
        end
    elseif a.scale and name=="DFUICastbar" then a.height=DFUI:GetTempDB("Cast","barHeight") end
    a.common=f==PlayerFrame or f==TargetFrame or f==Minimap or f==DFUI.castbar or bottom(a)
    if a.prefix or bottom(a) then a.category=3 a.alias="技能栏快捷栏动作栏"..(f==DFUI.newShapeshiftBar and "变形形态" or "")
    elseif string.find(label,"框体") or string.find(label,"队") or f==TargetofTargetFrame then a.category=4 a.alias="血条单位框架头像"..string.gsub(label,"框体","头像")
    elseif string.find(label,"地图") or string.find(label,"任务") or f==DFUI.questframe then a.category=5 a.alias="任务追踪"
    elseif string.find(label,"计时") or f==DFUI.castbar or string.find(label,"光环") then a.category=6 a.alias="读条增益" end
    if f==DFUI_BuffBar_Buffs then a.category=6 a.alias="光环增益减益附魔buff debuff" end
    if name=="DFUIPersonalResource" then
        a.category=4 a.common=true
        a.alias=DFUI.L(label).." 脚下血条 法力 怒气 能量 连击点"
    end
    if name=="DFUISkillAlertButton" then
        a.category=5
        a.common=true
        a.alias=" 技能提醒 怀表 冷却 小地图 快捷按钮 冷卻 懷錶 cooldown watch "..DFUI.SkillAlerts.L.manager
    elseif name=="DFUIDispelButton" then
        a.category=5
        a.common=true
        a.alias=" 驱散 驅散 小地图 快捷按钮 dispel "..DFUI.L(label)
    elseif name=="DFUIDispelQueue" then
        a.category=4
        a.common=true
        a.alias=" 驱散助手 团队 驅散 團隊 raid dispel queue "..DFUI.L(label).." "..DFUI.L("驱散助手")
        if not pos then a.pin="TOPLEFT" end
    end
    if f==MiniMapMailFrame then a.alias=DFUI.L(label).." 新邮件 邮箱 信封 mail Mail" end
    if f==DFUIRollAnchor then
        a.alias=" 掷骰窗口 骰子 需求 贪婪 拾取 Roll roll ROLL "..DFUI.L(label)
    elseif f==DFUI.lootFrame then
        a.alias=" 拾取 战利品 loot Loot "..DFUI.L(label)
    end
    if f==DFUITooltipAnchor then
        a.common=true
        a.alias=DFUI.L(label).." 提示框 鼠标指向 悬停信息 tooltip Tooltip"
    end
    if meter then
        a.pin="TOPRIGHT"
        a.alias="伤害治疗仇恨统计dps meter"
    end
    if a.party then a.alias=a.alias.."小队队伍队友 "..a.party end
    if a.chat then a.pin="BOTTOMLEFT" a.common=true a.alias="聊天框频道综合战斗记录chat" end
    if a.virtual then a.alias=a.alias.."团框团队" end
    a.initial=snapshot(a)
    if bottom(a) or a.id=="DFUICastbar" or a.id=="DFUIAssistAttackBar" then a.nativeBottom=nativeBottom(a) end
    if isSide(a) and a.prefix and not DFUI_FRAMEPOS[name] and not self.meta.links[name] then
        local pt=a.anchors[1]
        a.nativeSide=pt and pt[1]=="RIGHT" and pt[2]==UIParent and pt[3]=="RIGHT" and pt[4]==-15 and pt[5]==-50
            and a.initial.value==DFUI.defaults.Bars[a.scale[2]][1] and a.grid==6
    end
    self:AttachBox(a)
end
function E:SkillTip(a)
    local L=DFUI.SkillAlerts.L
    DFUI.tools.ShowPanelTip(this,"ANCHOR_RIGHT",a.name,L.size.."  "..a.value,L.hudHint)
end
function E:AttachBox(a)
    local f=a.f
    local b=self.boxes[f]
    if not b then
        b=I:Box(self.view)
        self.boxes[f]=b
        b:SetScript("OnMouseDown",function()
            if arg1=="LeftButton" then
                if b.item.skill then DFUI.tools.LeavePanelTip() end
                self:BeginDrag(b.item)
            end
        end)
        b:SetScript("OnMouseUp",function()
            if arg1=="LeftButton" and self.drag then self:Drag() self:EndDrag(false) end
        end)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel",function()
            self:Wheel(b.item,arg1)
            if b.item.skill and GameTooltip:IsOwned(this) then self:SkillTip(b.item) end
        end)
        b:SetScript("OnEnter",function()
            self:Hover(b.item)
            if b.item.skill and self.hovered==b.item then self:SkillTip(b.item) end
        end)
        b:SetScript("OnLeave",function()
            if b.item.skill then DFUI.tools.LeavePanelTip() end
            if self.hovered==b.item then self:Hover(nil) end
        end)
        if a.skill then
            local caption=CreateFrame("Frame",nil,b)
            caption:SetAllPoints(f.caption)
            caption:EnableMouse(true)
            caption:EnableMouseWheel(true)
            b:SetScript("OnHide",DFUI.tools.LeavePanelTip)
            for _,key in ipairs({"OnEnter","OnLeave","OnMouseDown","OnMouseUp","OnMouseWheel","OnHide"}) do
                caption:SetScript(key,b:GetScript(key))
            end
            b.caption=caption
        end
    end
    a.box,b.item=b,a
    if a.lootPreview then
        a.lootPreview:SetParent(b)
        a.lootPreview:ClearAllPoints()
        a.lootPreview:SetPoint("TOPLEFT",b,"TOPLEFT",0,0)
    end
    table.insert(self.items,a)
    self:Draw(a)
end
-- Use the normal HUD rectangles, gestures and history. Only persistence is
-- different: group geometry belongs to the character's cooldown manager.
function E:SkillGroup(a)
    if not self.skillDraft then self.skillDraft=copy(DFUI.SkillAlerts.db.groups) end
    return self.skillDraft[a.skill]
end
function E:AddSkillRows(alerts)
    if self.skillRows then return end
    alerts:HUDPreview(self)
    self.skillRows={}
    for i=1,4 do
        local a={id="DFUISkillGroup"..i,f=alerts.groups[i],skill=i,name=alerts.L.groups[i],
            alias=alerts.L.manager.." cooldown",category=6,common=true,pin="BOTTOM",anchors={},
            localScale=true,scale={},range={22,72,2}}
        self:Read(a)
        a.initial=snapshot(a)
        self.byId[a.id],self.skillRows[i]=a,a
        self:AttachBox(a)
    end
end
function E:SyncSkillRows(alerts)
    if not self.skillRows then return end
    for _,a in ipairs(self.skillRows) do
        self:Read(a)
        self:Draw(a)
    end
end
function E:SkillOptions(group)
    local alerts=DFUI.SkillAlerts
    if not alerts.db or self.drag or self.slide or self.trial or I:Busy() then return end
    if alerts.owner==self then alerts:Move(false,true) return end
    self:AddSkillRows(alerts)
    self.skillBefore=capture()
    self:ClearSelection()
    alerts:Move(true,nil,self,group or alerts.lastHUDGroup or 1)
    self:Refresh()
end
function E:PanelFrames()
    local frames,labels=self.collect()
    local _,class=UnitClass("player")
    if class~="HUNTER" and class~="WARLOCK" and not UnitExists("pet") then
        if PetFrame then labels[PetFrame]=nil end
        if DFUI.newPetBar then labels[DFUI.newPetBar]=nil end
    end
    if DFUI.newShapeshiftBar and GetNumShapeshiftForms and GetNumShapeshiftForms()==0 then
        labels[DFUI.newShapeshiftBar]=nil
    end
    return frames,labels
end
function E:MeasureScreen()
    self.sw,self.sh=DFUI:GetScreenSizeFor(UIParent)
    self.cursor=1/UIParent:GetEffectiveScale()
    local _,_,rh=string.find(GetCVar("gxResolution") or "","[xX](%d+)")
    self.pixel=tonumber(rh) and tonumber(rh)>0 and self.sh/tonumber(rh) or self.cursor
end
function E:Start()
    DFUI.activeScripts.FrameControlScript=true
    self.kept,self.obstacle=nil,nil
    self.history,self.offset,self.selected,self.linked,self.hovered={},0,nil,false,nil
    self.multi,self.trial,self.slide,self.expanded=nil,nil,nil,false
    self:BeginOptions()
    self:BeginEditPanels()
    self:MeasureScreen()
    self.redo,self.members,self.byId={},{},{}
    self.lib,self.profileName=profile()
    self.character=UnitName("player")
    self.libOrigin=copy(self.lib)
    self.lib=copy(self.lib)
    local label=self.profileName=="Default" and DFUI.L("默认") or self.profileName
    local face=DFUI.tools.GUIFont()
    local size=DFUI.Typography.Fit(label,132,face,DFUI.tools.ScaledSize(DFUI.Typography.style.value.size),"",10)
    self.layoutButton.text:SetFont(face,size,"")
    self.layoutButton.text:SetText(DFUI.TruncateToWidth(label,132,self.layoutButton.text))
    self.positions,self.oldPos=DFUI_FRAMEPOS,copy(DFUI_FRAMEPOS)
    if self.paused and (self.paused.profile~=self.profileName or not same(self.paused.positions,self.oldPos) or not same(self.paused.origin,self.libOrigin)) then self.paused=nil end
    local saved=type(self.lib.positions)=="table" and self.lib.positions or {}
    self.meta=validMeta(self.lib.meta,saved) self.original=copy(self.meta)
    self.linked=next(self.meta.group)~=nil
    self.pending,self.clean=false,false
    self.followId,self.followGap,self.side=nil,nil,nil
    self.shade:Show() self.tools:Show() self.returnBtn:Hide() self.grid:Hide()
    self.categoryIndex,self.onlyIndex,self.limitPage=1,1,0
    self.gx:Hide() self.gy:Hide()
    self.search:SetText("")
    self:Panel(nil)
    self:Raid(0)
    self.items={}
    if DFUITooltipAnchor then DFUITooltipAnchor:PrepareHUD() end
    if DFUI.Dispel and DFUI.Dispel.EditQueue then DFUI.Dispel:EditQueue(true) end
    local frames,labels=self:PanelFrames()
    for _,f in ipairs(frames) do
        if labels[f] and (f~=DFUIRaidFrame or DFUI.ShowRaidPreview) then
            self:Add(f,labels[f])
        end
    end
    if ChatFrame1 and DFUI.ChatDock then self:Add(ChatFrame1,"聊天窗口") end
    if DFUI.Meter and DFUI.Meter.windows[1] then
        DFUI.Meter:Dismiss()
        for _,w in ipairs(DFUI.Meter.windows) do
            self:Add(w.frame,"战斗统计 "..w.id.." · "..DFUI.Meter.labels[w.cfg.mode],w)
        end
    end
    if not self.items[1] then I:Close() I:Say("当前没有可移动的框体。") return end
    for _,a in ipairs(self.items) do
        if next(self.meta.group) then self.members[a.id]=self.meta.group[a.id]
        elseif a.id=="DFUICastbar" or a.id~="DFUI_XPBar" and a.id~="DFUI_RepBar" and bottom(a) and a.f:IsVisible() then self.members[a.id]=true end
    end
    DFUI.hudParts:Begin(frames,labels)
    self:RestorePreviews()
    local alerts=DFUI.SkillAlerts
    if alerts and alerts.db and (alerts.db.enabled or alerts.db.items[1]) then self:AddSkillRows(alerts) end
    self:Filter() self:Refresh()
    if self.paused and self.paused.settings then self:ResumeMoves() end
end
-- The four-group editor has its own view and draft. Share gestures, not
-- the HUD's frame collection, profile transaction, previews or tool windows.
do
local S={}
I.skills=S
for _,name in ipairs({"MeasureScreen","Grid","BuildGrip","PlaceGrip","AttachBox","SkillTip",
    "AddSkillRows","Read","SelectionArt","BeginDrag","Drag","EndDrag","Move","Place",
    "GestureOrigin","SnapRect","Wheel","Step","BeginSlide","Slide","Change","NudgeKey",
    "RememberGesture"}) do S[name]=E[name] end
function S:Ready()
    local a=DFUI.SkillAlerts
    return a and a.db and not a.moving
end
function S:Build()
    self.boxes,self.lines={},{}
    self.grid=CreateFrame("Frame",nil,self.view)
    self.grid:SetAllPoints(self.view)
    self.gx,self.gy=guide(self.view,true),guide(self.view,false)
    self:BuildGrip()
    self.view:SetScript("OnUpdate",function()
        if S.drag then S:Drag() elseif S.slide then S:Slide() end
    end)
end
function S:Start(group)
    local alerts=DFUI.SkillAlerts
    self.items,self.byId,self.history,self.redo={},{},{},{}
    self.meta={locks={}}
    self:MeasureScreen()
    self.grid:Hide()
    E.RestoreSnap(self)
    alerts:EditDisplay(true,nil,nil,group)
    if not alerts.moving then I:Close() return end
    self.quick=alerts.done
    self:AddSkillRows(alerts)
    self:Select(self.skillRows[self.quick.id])
end
function S:Finish(saved)
    local alerts=DFUI.SkillAlerts
    self.gx:Hide() self.gy:Hide() self.grip:Hide()
    self.slide,self.drag,self.selected,self.hovered,self.multi=nil,nil,nil,nil,nil
    self.skillRows,self.items,self.byId,self.quick=nil,nil,nil,nil
    self.history,self.redo=nil,nil
    if alerts.hudOwner==self then alerts:HUDPreview(nil) end
    if alerts.moving then alerts:EditDisplay(false,saved and not UnitAffectingCombat("player")) end
end
function S:SkillGroup(a) return DFUI.SkillAlerts.preview[a.skill] end
-- Visible HUD frames are magnets only. Never move them or create their
-- previews in the cooldown editor. Measure once at the start of the drag.
function S:AddSnapTargets(targets)
    if not E.collect then return end
    local frames,labels=E:PanelFrames()
    self.bounds=E.bounds
    for _,f in ipairs(frames) do
        if labels[f] and f~=ChatFrame1 and f:IsVisible() then
            local target={f=f,id=f:GetName()}
            if target.id and self:Read(target) then table.insert(targets,target) end
        end
    end
end
function S:Draw(a)
    local b=a.box
    if DFUI.SkillAlerts.simCombat or not a.f:IsShown() then b:Hide() return end
    local active=a==self.selected or self.multi and self.multi[a]
    local hover=a==self.hovered
    b:SetWidth(a.w) b:SetHeight(a.h) point(b,a.x,a.y)
    b:SetFrameLevel(active and 100 or 80)
    if not self:SelectionArt(b,active,active or hover) then
        I:Tint(b,active and I.goldTint or I.blueTint,hover and .19 or active and .15 or .055)
    end
    b:Show()
end
function S:Refresh()
    for _,a in ipairs(self.items) do self:Draw(a) end
    local a=self.selected
    if a and not self.drag and not self.multi and a.box:IsShown() then
        self:PlaceGrip(a) self.grip:Show()
    else self.grip:Hide() end
end
function S:SyncSkillRows(alerts)
    if not self.skillRows then return end
    local current=self.skillRows[self.quick.id]
    if self.selected~=current then self.selected,self.multi=current,nil end
    alerts.lastHUDGroup=current.skill
    for _,a in ipairs(self.items) do self:Read(a) end
    self:Refresh()
end
function S:Select(a)
    self.multi=nil
    self.quick.id=a.skill
    self.quick:Refresh()
end
function S:Hover(a)
    if self.drag or self.slide then return end
    local old=self.hovered
    self.hovered=a
    if old then self:Draw(old) end
    if a then self:Draw(a) end
end
function S:ToggleMulti(a)
    if a==self.selected and not self.multi then return end
    local set=self.multi or {[self.selected]=true}
    set[a]=not set[a] or nil
    local one=next(set)
    if not next(set,one) then self:Select(one) return end
    self.multi=set
    if not set[self.selected] then
        self.selected,self.quick.id=one,one.skill
        self.quick:Refresh()
    end
    self:Refresh()
end
function S:MoveStart(a)
    if self.quick.id~=a.skill then self.quick.id=a.skill self.quick:Refresh() end
    local s=self:GestureOrigin(a)
    s.moving[a]=true
    for b in pairs(self.multi or {}) do
        if b~=a then
            s.moving[b]=true
            table.insert(s.members,snapshot(b))
            s.minX,s.maxX=math.max(s.minX,-b.x),math.min(s.maxX,self.sw-b.x-b.w)
            s.minY,s.maxY=math.max(s.minY,-b.y),math.min(s.maxY,self.sh-b.y-b.h)
        end
    end
    return s
end
function S:SizeRow() return {def=params(self.selected)[1]} end
function S:ResizeSkill(a,n)
    scaleBy(a,"value",n,nil,self)
    self.quick:Refresh()
end
function S:EndSlide(cancel)
    local s=self.slide
    self.slide=nil
    local a=s.a
    if cancel or a.x<-.01 or a.y<-.01 or a.x+a.w>self.sw+.01 or a.y+a.h>self.sh+.01 then
        self:Apply(s.before)
    elseif s.last and s.last~=s.def[5] then self:RememberGesture(s.before) end
end
function S:Checkpoint()
    return {groups=copy(DFUI.SkillAlerts.preview),id=self.quick.id}
end
function S:Apply(s)
    DFUI.SkillAlerts.preview=copy(s.groups)
    self.quick.id=s.id
    self.quick:Refresh()
end
function S:Key(key)
    if key=="ESCAPE" then
        if self.drag then self:EndDrag(true)
        elseif self.slide then self:EndSlide(true)
        elseif self.quick.menu and self.quick.menu.cover:IsShown() then self.quick.menu.cover:Hide()
        else I:Close() end
    elseif not self.drag and not self.slide and not I.editing and not DFUI.SkillAlerts.simCombat then
        if IsControlKeyDown() and (key=="Z" or key=="Y") then
            local from,to=self.history,self.redo
            if key=="Y" or IsShiftKeyDown() then from,to=to,from end
            local s=table.remove(from)
            if s then table.insert(to,self:Checkpoint()) self:Apply(s) end
        else self:NudgeKey(key) end
    end
end
end
-- 副本只收集当前注册的几何字段，不复制技能、按键或其他设置。
local function portable(a,v)
    local fx,fy=factors(v.pin)
    if a.chat then
        local m=a.chat
        return {pin="BOTTOMLEFT",x=v.x+m.left,y=v.y+v.h-E.sh-m.bottom,
            chatWidth=(v.w-m.extraW)/m.scale,chatHeight=(v.h-m.extraH)/m.scale}
    end
    return {pin=v.pin,x=v.x-(E.sw-v.w)*fx,y=v.y-(E.sh-v.h)*fy,
        value=v.value,height=v.height,grid=v.grid,gap=v.gap,cols=v.cols}
end
function E:CopyLayout(initial,onlyChanged)
    -- Only the in-memory combat pause carries explicit, unfinished setting edits.
    local meta=copy(initial and self.original or self.meta)
    if not onlyChanged then self:LayoutGeometry(meta) end
    local d={items={},meta=meta,options=self:OptionCopy(initial,initial or onlyChanged,not onlyChanged)}
    for _,a in ipairs(self.items) do
        if not a.skill and (((initial or onlyChanged) and a.dirty and changed(a)) or (not initial and not onlyChanged and a.w>1 and a.h>1 and
            (a.dirty or a.chat or a.f:IsVisible() or DFUI_FRAMEPOS[a.id]) and (a.f~=DFUIRaidFrame or a.dirty or self.raid==0))) then
            d.items[a.id]=portable(a,initial and a.initial or a)
        end
    end
    return d
end
function E:Duplicate()
    local _,bad=self:Check()
    if bad then I:Say("请先处理越界框体。") return end
    local slots=self.lib.slots or {}
    if table.getn(slots)>=5 then I:Say("最多保存五个副本，请先移除不用的副本。") return end
    local d=self:CopyLayout()
    self.lib.serial=(self.lib.serial or 0)+1
    d.name="布局 "..self.lib.serial
    table.insert(slots,d) self.lib.slots=slots self.pending=true
    self:Refresh() I:Say("副本已加入草稿，点击「保存」后保留。")
end
local function validate(a,v)
    if type(v)~="table" or not DFUI:CopyFramePos({point=v.pin,ox=v.x,oy=v.y}) then return end
    if a.chat then
        return v.pin=="BOTTOMLEFT" and bounded(v.chatWidth,1,32768) and bounded(v.chatHeight,1,32768)
            and bounded(v.x,-32768,32768) and bounded(v.y,-32768,32768)
            and v.chatWidth*a.chat.scale+a.chat.extraW<=E.sw+.01
            and v.chatHeight*a.chat.scale+a.chat.extraH<=E.sh+.01
    end
    for _,field in ipairs({"value","height","grid","gap","cols"}) do
        if not (a.localScale and field=="value" and v.value==nil) and (a[field]~=nil or v[field]~=nil) then
            local r={0,20}
            if field=="value" then r=a.range elseif field=="height" then r={10,30}
            elseif field=="grid" then r={1,6} elseif field=="cols" then r={1,10} end
            local n=v[field]
            if not r or not bounded(n,r[1],r[2]) or not a[field] then return end
            if (field=="grid" or field=="cols") and n~=math.floor(n) then return end
        end
    end
    return true
end
function E:Load(d,preview,panel,resuming)
    if type(d)~="table" or type(d.items)~="table" then return end
    local count=self:Check()
    if not self:MergeOptions(d.options,false,resuming) then I:Say("布局参数已失效。") return end
    if count>0 or not same(self.meta,self.original) or not same(self.prefs,self.basePrefs) then I:Say("请先保存或撤销当前调整。") return end
    for id,v in pairs(d.items) do
        local a=self.byId[id]
        if a and not validate(a,v) then I:Say(string.format(DFUI.L("「%s」的尺寸与当前设置不兼容，未载入。"),DFUI.L(a.name))) return end
    end
    local s=capture()
    self.meta=validMeta(d.meta) self.linked=next(self.meta.group)~=nil
    if not resuming then self:LayoutGeometry(self.meta,self.original) end
    self:MergeOptions(d.options,true,resuming)
    if panel then self.prefs.panel=copy(panel) end
    local loaded=self.prefs self.prefs=s.prefs
    self:ApplyOptions(loaded)
    for _,a in ipairs(self.items) do
        local v=d.items[a.id]
        if v then
            a.pin=v.pin a.dirty=true resize(a,v)
            local fx,fy=factors(v.pin)
            if a.chat then
                self:Place(a,clamp(v.x-a.chat.left,0,self.sw-a.w),clamp(v.y+self.sh-a.h+a.chat.bottom,0,self.sh-a.h))
            else self:Place(a,v.x+(self.sw-a.w)*fx,v.y+(self.sh-a.h)*fy) end
        end
    end
    -- 副本与登录走相同的几何顺序，使用当前屏幕宽度和像素间距。
    if self.meta.stack then reflow() end
    if self.meta.mirror then reflect() end
    self:Resolve()
    if not preview then remember(s) end
    for _,a in ipairs(self.items) do self:Draw(a) end
    self:Refresh()
    return true
end
local function changes()
    local edits={}
    for _,a in ipairs(E.items) do
        for _,key in ipairs({"value","height","gap","grid"}) do
            local original=key=="grid" and a.configGrid or a.initial[key]
            if not a.localScale and a[key]~=original and a.dirty and changed(a) then
                local mod,field=config(a,key)
                if DFUI:GetTempDB(mod,field)~=original then return nil end
                table.insert(edits,{mod,field,a[key],original})
            end
        end
    end
    if not E:PanelEdits(edits) then return end
    return E:OptionEdits(edits)
end
-- These callbacks resize the root as well as its contents. If a simultaneous
-- move saves an anchor, compare the final rectangle against that same anchor
-- at the requested dimensions. Do not accept an arbitrary callback rectangle.
local function commitRect(a)
    local panel=E.prefs.panel
    if not panel then return a end
    local w,h
    if a.id=="DFUIMicroMenuContainer" and panel["Micro.microSpacing"] then
        local count=0
        for i=1,DFUI.MicroButtonCount do if DFUI.MicroButtonAvailable(i) then count=count+1 end end
        w=(20+panel["Micro.microSpacing"])*count
    elseif a.id=="DFUI_XPBar" or a.id=="DFUI_RepBar" then
        local prefix=a.id=="DFUI_XPBar" and "Xprep.xpBar" or "Xprep.repBar"
        w,h=panel[prefix.."Width"],panel[prefix.."Height"]
    elseif a.id=="MinimapTopPanel" then
        w,h=panel["Map.topPanelWidth"],panel["Map.topPanelHeight"]
    end
    if not w and not h then return a end
    local fx,fy=factors(a.pin)
    w,h=w and w*factor(a) or a.w,h and h*factor(a) or a.h
    return {x=a.x+(a.w-w)*fx,y=a.y+(a.h-h)*fy,w=w,h=h}
end
function E:Commit()
    if self.drag or self.slide or self.rangePreview or self.trial or self.clean or I:Busy() then return end
    local n,bad,meta=self:Check()
    if bad then self:Select(bad) self:Page("limit") return end
    local conflict=self:BarConflict()
    if conflict then
        if self.selected~=conflict then self:Select(conflict) end
        I:Say("动作条有重叠，请预览调整或手动移开。") return
    end
    if DFUI.SkillAlerts and DFUI.SkillAlerts.owner==self then DFUI.SkillAlerts:Move(false,true) end
    if n==0 and not meta and not self.pending then
        -- Character-only changes must not replace the profile's previous frame layout.
        if self.skillDraft and self.character==UnitName("player") then I:Close(true) end
        return
    end
    local lib,name=profile()
    local edits=changes()
    if not same(lib,self.libOrigin) or not same(DFUI_FRAMEPOS,self.oldPos) then
        I:Say("布局已在其他位置修改，请取消后重新打开编辑器。") return
    end
    if not edits or UnitName("player")~=self.character or name~=self.profileName or self.positions~=DFUI_FRAMEPOS then I:Say("配置已变化，请取消后重新打开编辑器。") return end
    local plate,okPlate=self:PanelPlateDraft()
    if not okPlate then I:Say("配置已变化，请取消后重新打开编辑器。") return end
    local draft,old,meters,chat={},{},{}
    for _,a in ipairs(self.items) do
        if a.chat and a.dirty and changed(a) then
            chat=a
        elseif a.meter and a.dirty and changed(a) then
            local w=a.meter
            if DFUI.Meter.windows[w.id]~=w or w.cfg~=a.meterConfig or a.id~="DFUI_MeterWindow"..w.id
                or w.cfg.x~=a.meterX or w.cfg.y~=a.meterY then
                I:Say("战斗统计窗口已变化，请取消后重新打开编辑器。") return
            end
            -- Validate before writing either store. Meter offsets are from screen top right.
            local l,r,t,b=self.bounds(w.frame)
            if not l or r<=l or t<=b or math.abs(l-a.x)>self.pixel+.01 or math.abs(self.sh-t-a.y)>self.pixel+.01 then
                I:Say(string.format(DFUI.L("无法保存「%s」的位置，请先还原该框体。"),DFUI.L(a.name))) return
            end
            table.insert(meters,{cfg=w.cfg,x=r-self.sw,y=t-self.sh,scale=a.value})
        elseif not a.skill and a.dirty and changed(a) then
            if a.virtual or a.lootPreview and not a.f:IsVisible() then
                local v=portable(a,a)
                draft[a.id]={point=v.pin,ox=v.x,oy=-v.y}
            else self.save(a.f,draft,a.pin) end
            if not DFUI:CopyFramePos(draft[a.id]) then
                I:Say(string.format(DFUI.L("无法保存「%s」的位置，请先还原该框体。"),DFUI.L(a.name))) return
            end
            old[a.id]=DFUI_FRAMEPOS[a.id]
        end
    end
    -- Older party grids inherited the raid anchor. Split that anchor only on
    -- an explicit raid move, leaving the existing party at the old location.
    local party=self.byId.DFUIPartyGrid
    if party and self.prefs.Raid.partyMode and draft.DFUIRaidFrame and
        not draft.DFUIPartyGrid and not self.oldPos.DFUIPartyGrid then
        local v=portable(party,party.initial)
        local oldRaid=DFUI:CopyFramePos(self.oldPos.DFUIRaidFrame)
        draft.DFUIPartyGrid=oldRaid and oldRaid.point and oldRaid or {point=v.pin,ox=v.x,oy=-v.y}
    end
    local backup=self:CopyLayout(true)
    local art
    for _,v in ipairs(edits) do
        if v[1]=="Bars" and v[2]=="showGryphoon" then
            art=DFUI.Presets:BarPreference()
        end
    end
    -- A failed attempt must not count as an explicit preference during a
    -- pending legacy migration. Snapshot just the keys in this transaction.
    local migration=DFUI.Tweaks.state
    local previous
    if migration and migration.pending then
        previous={}
        for _,v in ipairs(edits) do
            local id=v[1].."."..v[2]
            if migration.edits then previous[id]=migration.edits[id] end
        end
    end
    local ok,reason=pcall(function()
        for _,v in ipairs(edits) do DFUI:SetTempDBNoCallback(v[1],v[2],v[3]) end
        for _,v in ipairs(edits) do
            if DFUI:TriggerCallback(v[1].."_"..v[2].."_changed",v[3])==false then
                error(v[1].."."..v[2],0)
            end
        end
        for id,pos in pairs(draft) do
            local a=E.byId[id]
            if a.cols and type(DFUI.PreviewBarLayout)=="table" and DFUI.PreviewBarLayout[a.f] then
                DFUI.PreviewBarLayout[a.f](a.value,a.gap,nil,a.cols)
            end
            if not DFUI:ApplyFramePos(a.f,pos) then error(id) end
            if not a.virtual then
                local l,r,t,b=E.bounds(a.f)
                if not l or r<=l or t<=b then error(id) end
                local x1,x2,y1,y2=content(a)
                local rect=commitRect(a)
                local delta=math.max(outside(rect),math.abs((x1 or l)-rect.x),math.abs(E.sh-(y1 or t)-rect.y),
                    math.abs((x2 or r)-(x1 or l)-rect.w),math.abs((y1 or t)-(y2 or b)-rect.h))
                if delta>E.pixel+0.01 then error(DFUI.L("位置校验失败").." · "..DFUI.L(a.name)) end
            end
            DFUI_FRAMEPOS[id]=pos
        end
        if chat then
            local dock=DFUI.ChatDock
            local actual={f=chat.f,chat=dock:HUDMetrics()}
            if not dock.hud or dock.hud.f~=chat.f or not same(actual.chat,chat.chat) or not E:Read(actual)
                or math.max(math.abs(actual.x-chat.x),math.abs(actual.y-chat.y),
                    math.abs(actual.w-chat.w),math.abs(actual.h-chat.h))>E.pixel+.01 then
                error("聊天窗口位置或尺寸已变化")
            end
            -- Native character layout owns ChatFrame1. Mark it only after all
            -- geometry checks and callbacks have succeeded.
            if FCF_DockUpdate then FCF_DockUpdate() end
            chat.f:SetUserPlaced(true)
        end
    end)
    if not ok then
        for id in pairs(draft) do DFUI_FRAMEPOS[id]=old[id] end
        for _,v in ipairs(edits) do DFUI:SetTempDBNoCallback(v[1],v[2],v[4]) end
        if art then DFUI.Presets:RestoreBarPreference(art) end
        local retry
        for _,v in ipairs(edits) do
            local called,applied=pcall(DFUI.TriggerCallback,DFUI,v[1].."_"..v[2].."_changed",v[4])
            if not called or applied==false then retry=true end
        end
        if previous and DFUI.Tweaks.state==migration and migration.pending and migration.edits then
            for _,v in ipairs(edits) do
                local id=v[1].."."..v[2]
                migration.edits[id]=previous[id]
            end
        end
        I:Close()
        local translate=DFUI.gui.EditPanelText or DFUI.L
        I:Say(translate(retry and "保存失败，配置已还原，界面未完全恢复，请重载。" or "保存失败，已撤销本次调整。").." "..tostring(reason))
        return
    end
    self:SavePanelDraft(plate,edits)
    -- Meter settings are character-local. Commit only after all ordinary
    -- callbacks have succeeded, then resolve size at its saved top-right pin.
    for _,v in ipairs(meters) do v.cfg.x,v.cfg.y,v.cfg.hudScale=v.x,v.y,v.scale end
    DFUI.hudParts:SaveMeters()
    if self.prefs.panel and self.prefs.panel["Assist.targetArrowStyle"] then DFUI.Assist.ApplyTargetArrowStyle() end
    -- Appearance-only edits must not replace the previous movable layout.
    if n==0 and not self.pending and same(self.meta,self.original) and self.prefs.panel
        and next(self.prefs.panel) and not next(self:OptionCopy(false,true)) then
        self.paused=nil
        I:Close(true)
        return
    end
    if n>0 or meta then self.lib.previous=backup end
    self.lib.meta=copy(self.meta)
    if party and (draft.DFUIPartyGrid or not same(self.original.partyGrid,self.meta.partyGrid)
        or self.prefs.Raid.pets~=self.basePrefs.Raid.pets or self.prefs.Raid.partyMode~=self.basePrefs.Raid.partyMode) then
        self.lib.meta.partyPetLane=self:PartyLane()
    end
    -- Preserve entries for modules not loaded in this session.
    if type(self.lib.positions)~="table" then self.lib.positions={} end
    for _,a in ipairs(self.items) do
        local p=DFUI:CopyFramePos(DFUI_FRAMEPOS[a.id])
        if a.localScale and type(self.lib.hudScales)=="table" and not same(self.lib.positions[a.id],self.oldPos[a.id]) then
            self.lib.hudScales[a.id]=nil
        end
        if not a.chat then self.lib.positions[a.id]=p end
        if a.localScale and not a.meter and not a.skill and a.dirty and a.value~=a.initial.value then
            self.appliedSizes=self.appliedSizes or {}
            local prev=self.appliedSizes[a.f]
            self.appliedSizes[a.f]={id=a.id,base=prev and prev.base or a.initial.value,value=a.value}
            if type(self.lib.hudScales)~="table" then self.lib.hudScales={} end
            self.lib.hudScales[a.id]=a.value
        end
    end
    if type(DFUI_CUR_PROFILE.__layouts)~="table" then DFUI_CUR_PROFILE.__layouts={} end
    DFUI_CUR_PROFILE.__layouts[name]=self.lib
    self.paused=nil
    I:Close(true)
end
-- Paused edits are transient. Never serialize sample or appearance keys
-- into the portable geometry copied to the player's layout slots.
function E:PauseEditPanels(p)
    if not self.inspector then return end
    p.panelBase,p.panel={},{}
    for id,v in pairs(self.prefs.panel) do p.panelBase[id],p.panel[id]=self.panelBase[id],v end
    for mod,values in pairs(p.layout.options) do
        for key in pairs(values) do p.panelBase[mod.."."..key]=self.basePrefs[mod][key] end
    end
    for id,item in pairs(p.layout.items) do
        local a=self.byId[id]
        if a and not a.localScale then
            for _,key in ipairs({"value","height","gap","grid"}) do
                if item[key]~=nil then
                    local m,k=config(a,key)
                    local initial=key=="grid" and a.configGrid or a.initial[key]
                    p.panelBase[m.."."..k]=initial
                end
            end
        end
    end
end
function E:Pause()
    if self.rangePreview then self.rangePreview.cancelRange() end
    if self.drag then self:EndDrag(true) end
    if self.slide then self:EndSlide(true) end
    if self.trial then self:EndTrial(false) end
    local n,_,meta=self:Check()
    if n>0 or meta or self.pending or self.skillDraft then
        self.paused={layout=self:CopyLayout(false,true),profile=self.profileName,positions=self.oldPos,
            lib=self.lib,origin=self.libOrigin,pending=self.pending,skillDraft=copy(self.skillDraft)}
        self:PauseEditPanels(self.paused)
    end
end
function E:Finish(saved)
    self:EndDrag(true)
    local alerts=DFUI.SkillAlerts
    if alerts and alerts.owner==self then alerts:Move(false) end
    self.skillRows,self.skillBefore=nil,nil
    if alerts and alerts.hudOwner==self then alerts:HUDPreview(nil) end
    if alerts and saved and self.skillDraft then alerts.db.groups=self.skillDraft alerts:SaveDisplay() end
    self.skillDraft=nil
    if self.rangePreview then self.rangePreview.cancelRange() end
    DFUI.tools.CloseDropDown()
    DFUI.activeScripts.FrameControlScript=false
    if self.exitShade then self.exitShade:Hide() end
    self.tools:StopMovingOrSizing()
    local chat=self.byId and self.byId.ChatFrame1
    if chat then DFUI.ChatDock:FinishHUD(saved and chat.dirty and changed(chat)) end
    if saved and DFUI.Raid.RequestLayout then DFUI.Raid.RequestLayout() end
    local restored,reason=pcall(self.MuteRoster,self,true)
    if self.items and self.prefs and not saved then
        self:Decoration(true)
        if self.prefs.Mini.partyFrameScale~=self.basePrefs.Mini.partyFrameScale then
            for _,a in ipairs(self.items) do if a.party then a.f:SetScale(a.originalScale) end end
        end
    end
    self.artState=nil
    self:TrialMarks()
    self.slide,self.trial,self.multi=nil,nil,nil
    if self.quick then self.shield:Hide() self.quick:Hide() self.grip:Hide() self.tip:Hide() end
    for _,a in ipairs(self.items or {}) do
        if not a.skill and not a.chat and a.dirty and (not saved or not changed(a)) then resize(a,a.initial) restoreAnchors(a) end
        if a.lootPreview then a.lootPreview:Hide() end
        a.box:Hide()
    end
    if self.selected and self.selected.f==DFUIFocusFrame and DFUI.HideFocusPreview then DFUI.HideFocusPreview() end
    if DFUI.HideRollPreview then DFUI.HideRollPreview() end
    if DFUI.Dispel and DFUI.Dispel.EditQueue then DFUI.Dispel:EditQueue(false) end
    self:FinishEditPanels()
    if DFUI.PositionWear then DFUI.PositionWear(true) end
    DFUI.hudParts:Finish()
    if alerts and alerts.running then alerts:Render(GetTime()) end
    self.items,self.selected,self.hovered=nil,nil,nil
    if self.raid~=0 and DFUI.HideRaidPreview and not DFUI.Raid.raidRoot then DFUI.HideRaidPreview() end
    self.raid=0 self.clean=false self.history={} self.redo={}
    if not restored then error(reason,0) end
end

-- Use the same checkpoint for a grouped step as for a drag. Values already
-- owned by geometry or team controls must never have a second draft writer.
local function geometryKey(a,r)
    if not a.scale or a.localScale then return end
    for _,key in ipairs({"value","height","gap","grid"}) do
        if a[key]~=nil then
            local mod,field=config(a,key)
            if mod==r.m and field==r.k then return key end
        end
    end
end
function E:PanelEntry(id)
    return self.hudFields and self.hudFields[id] or DFUI.gui.Settings.entries[id]
end
function E:PanelValue(a,id)
    local range=self.rangePreview
    if range and range.owner==a and range.id==id then return range.current end
    local r=E:PanelEntry(id)
    if r.colorID then
        local color=self.prefs.panel[r.colorID] or self.panelBase[r.colorID]
        return math.floor(color[r.channel]*255+.5)
    end
    if r.hud and not r.meter then
        if r.switch and self:PanelValue(a,r.switch)==false then return 4 end
        local v=self.meta.parts[a.id]
        return v and v[r.k] or r.default()
    end
    local key=geometryKey(a,r)
    if key then return a[key] end
    if self.prefs[r.m] and self.prefs[r.m][r.k]~=nil then return self.prefs[r.m][r.k] end
    if self.prefs.panel[id]~=nil then return self.prefs.panel[id] end
    return self.panelBase[id]
end
-- Scale live unit frames while the inspector owns the thumb. Release
-- restores the checkpoint before StepPanel applies and validates one edit.
function E:PreviewUnitScale(slider)
    local a=slider.owner
    local party=slider.id=="Mini.partyFrameScale"
    if not party and slider.id~="Player.frameScale" and slider.id~="Target.frameScale"
        and slider.id~="Mini.petFrameScale" and slider.id~="Loot.scale" then return end
    if not party and geometryKey(a,slider.entry)~="value" then return end
    if not slider.before then slider.before=capture() end
    if party then self:PartyChange("partyScale",round(slider.current*100))
    else
        scaleBy(a,"value",slider.current)
        if self.meta.mirror and (a.f==PlayerFrame or a.f==TargetFrame) then reflect() end
    end
    self:Resolve()
    for _,item in ipairs(self.items) do self:Draw(item) end
end
function E:StepPanel(a,keys,direction)
    if I.mode~=self or a~=self.panelOwner or self.trial or self.multi or self.clean
        or self.drag or self.slide or locked(a) or I:Busy() then return end
    local before=capture()
    local resized
    for _,id in ipairs(keys) do
        local r=E:PanelEntry(id)
        local v=self:NextPanelValue(r,self:PanelValue(a,id),direction)
        if v~=nil then
            local key=geometryKey(a,r)
            if r.colorID then
                local base=self.panelBase[r.colorID]
                local c={unpack(self.prefs.panel[r.colorID] or base)}
                c[r.channel]=v==self.panelBase[id] and base[r.channel] or v/255
                if c[1]==base[1] and c[2]==base[2] and c[3]==base[3] then c=nil end
                self.prefs.panel[r.colorID]=c
            elseif r.hud and not r.meter then
                DFUI.hudParts:Set(a,r,v)
            elseif key then
                if key=="grid" then self:BarGrid(v) return end
                scaleBy(a,key,v)
                resized=true
            elseif id=="Mini.partyFrameScale" then
                self:PartyChange("partyScale",round(v*100))
            elseif r.m=="Raid" and self.prefs.Raid[r.k]~=nil then
                self:SetTeamField(a,r.k,v)
            else
                if v==self.panelBase[id] then self.prefs.panel[id]=nil
                else self.prefs.panel[id]=v end
            end
            self.panelKey=r.field and r.field.def.key or r.k
        end
    end
    if a.virtual then self:UpdateTeam(a) end
    if resized then
        if group(a) then reflow() else self:RaiseStack(before,a) end
        if self.meta.mirror and (a.f==PlayerFrame or a.f==TargetFrame) then reflect() end
        if isSide(a) and a.grid and self:SideOverflow(a) then self:TrySide(before) return end
    end
    self:Resolve()
    local _,bad=self:Check()
    if bad and (resized or a.party or a.virtual) then
        self:Apply(before) self:Refresh() I:Say("空间不足，已恢复本次调整前的大小。") return
    end
    self:Complete(before)
end
end

-- Keep the editor in the existing TOC entry. Older clients can reuse a cached
-- addon file list on ReloadUI. The separate scope also limits Lua 5.0 locals.
do
-- Detached edit-mode samples. Neither the unit registry nor click bindings are
-- populated with simulated players. All option writes go through editor Commit.
local I=DFUI.Interaction
local E=I.editor
local flows=DFUI.Tweaks.raidFlows
local fields={Raid={"width","height","gap","rows","flow","headers","smartCenter","compact","scale","partyMode","pets","hideParty","combineGroups","sortBy","groupSortBy"},
    Bars={"showGryphoon"},Mini={"partyFrameScale"}}
local geometry={"width","height","gap","rows","flow","headers","smartCenter","compact","scale"}
local function clone(t)
    local v={}
    for k,n in pairs(t) do v[k]=n end
    return v
end
local function valid(mod,k,v)
    if mod=="Mini" then return type(v)=="number" and v>=.7 and v<=1.3 end
    if mod=="Bars" then return type(v)=="boolean" end
    return DFUI.Tweaks:CheckValue(mod,k,v)
end
local function partyOptions(t)
    if type(t)~="table" then return end
    local out={}
    for _,k in ipairs(geometry) do
        if t[k]~=nil and valid("Raid",k,t[k]) then out[k]=t[k] end
    end
    if next(out) then return out end
end
function E:PartyBounds()
    local rect
    for _,a in ipairs(self.items) do
        if a.party then
            if not rect then rect={x=a.x,y=a.y,w=a.w,h=a.h}
            else
                local right,base=math.max(rect.x+rect.w,a.x+a.w),math.max(rect.y+rect.h,a.y+a.h)
                rect.x,rect.y=math.min(rect.x,a.x),math.min(rect.y,a.y)
                rect.w,rect.h=right-rect.x,base-rect.y
            end
        end
    end
    return rect
end
function E:OutlineParty()
    if self.partyBorder then self.partyBorder:Hide() end
    if not self.selected or not self.selected.party or self.single or self.multi or self.clean then return end
    local r=self:PartyBounds()
    if not r then return end
    if not self.partyBorder then
        self.partyBorder=I:Box(self.view)
        self.partyBorder:SetFrameLevel(102)
        self.partyBorder:EnableMouse(false)
        I:Tint(self.partyBorder,I.goldTint,0)
    end
    local b=self.partyBorder
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT",self.view,"TOPLEFT",r.x-2,2-r.y)
    b:SetWidth(r.w+4) b:SetHeight(r.h+4) b:Show()
end
function E:PartyOptions()
    local lib=self:CurrentLibrary()
    local meta=type(lib.meta)=="table" and lib.meta or {}
    local opts=partyOptions(meta.partyGrid)
    if opts or meta.partyPetLane==true or DFUI_FRAMEPOS.DFUIPartyGrid then
        opts=opts or {}
        opts.petLane=meta.partyPetLane~=false
        return opts
    end
end
function E:PartyLane()
    -- Existing pets used the next five-member block. Keep that layout until
    -- the player explicitly enables the new party style or its pet lane.
    local old=self.basePrefs.Raid
    local now=self.prefs.Raid
    if now.partyMode and now.pets and (not old.partyMode or not old.pets) then return true end
    if type(self.meta.partyPetLane)=="boolean" then return self.meta.partyPetLane end
    return (self.oldPos.DFUIPartyGrid or self.original.partyGrid) and true or false
end
function E:BeginOptions()
    self.prefs={}
    for mod,keys in pairs(fields) do
        self.prefs[mod]={}
        for _,k in ipairs(keys) do self.prefs[mod][k]=DFUI:ControlValue(mod,k) end
    end
    self.basePrefs=self:CloneOptions(self.prefs)
    self.party,self.single,self.samples,self.muted=false,false,{},{}
    self.artState=nil
end
function E:CloneOptions(src)
    local t={}
    for mod,v in pairs(src) do t[mod]=clone(v) end
    return t
end
-- Older slots include switches such as pets, partyMode and showGryphoon.
-- A portable layout may supply dimensions and arrangement only. Project both
-- directions so a legacy slot cannot replace a current preference by omission.
local portableFields={Raid={"width","height","gap","rows","flow","scale"},Mini={"partyFrameScale"}}
function E:LayoutGeometry(meta,current)
    meta.parts=DFUI.hudParts:LayoutGeometry(meta.parts,current and current.parts)
    local grid={}
    for _,key in ipairs(portableFields.Raid) do
        grid[key]=meta.partyGrid and meta.partyGrid[key]
    end
    for _,key in ipairs({"compact","headers","smartCenter"}) do
        if current and current.partyGrid then grid[key]=current.partyGrid[key] end
    end
    meta.partyGrid=next(grid) and grid or nil
end
function E:MergeOptions(src,apply,resuming)
    if src==nil then return true end
    if type(src)~="table" then return end
    for mod,keys in pairs((not apply or resuming) and fields or portableFields) do
        local v=src[mod]
        if v~=nil then
            if type(v)~="table" then return end
            for _,k in ipairs(keys) do
                if v[k]~=nil then
                    if not valid(mod,k,v[k]) then return end
                    if apply then self.prefs[mod][k]=v[k] end
                end
            end
        end
    end
    return true
end
function E:OptionEdits(edits)
    for mod,keys in pairs(fields) do
        for _,k in ipairs(keys) do
            local old,v=self.basePrefs[mod][k],self.prefs[mod][k]
            if v~=old then
                if not valid(mod,k,v) or DFUI:ControlValue(mod,k)~=old then return end
                table.insert(edits,{mod,k,v,old})
            end
        end
    end
    return edits
end
function E:OptionCopy(initial,delta,portable)
    local out={}
    for mod,keys in pairs(portable and portableFields or fields) do
        local v={}
        for _,k in ipairs(keys) do
            if not delta or self.basePrefs[mod][k]~=self.prefs[mod][k] then
                if initial then v[k]=self.basePrefs[mod][k] else v[k]=self.prefs[mod][k] end
            end
        end
        if next(v) then out[mod]=v end
    end
    return out
end
function E:Decoration(restore)
    local on=self.prefs.Bars.showGryphoon
    if not self.artState and self.basePrefs.Bars.showGryphoon==on then return end
    self.artState=self.artState or {}
    for _,id in ipairs({"DFUI_LeftGryphon","DFUI_RightGryphon"}) do
        local t=_G[id]
        if t then
            if self.artState[id]==nil then self.artState[id]=t:IsShown() and true or false end
            local show=on
            if restore or self.basePrefs.Bars.showGryphoon==on then show=self.artState[id] end
            if show then t:Show() else t:Hide() end
        end
    end
end
function E:TeamDB(a)
    local t=clone(self.prefs.Raid)
    if a.id=="DFUIPartyGrid" then
        for k,v in pairs(partyOptions(self.meta.partyGrid) or {}) do t[k]=v end
        t.petLane=self:PartyLane()
    end
    return setmetatable(t,{__index=DFUI.tempDB.Raid})
end
-- Store only effective differences. Fields inherited from the raid must stay
-- inherited after a round trip, including explicit false values.
local function partyValue(meta,raid,key)
    local t=meta.partyGrid
    if t and t[key]~=nil and valid("Raid",key,t[key]) then return t[key] end
    return raid[key]
end
local function override(self,key,party,raid)
    local t=partyOptions(self.meta.partyGrid) or {}
    local original=self.original.partyGrid
    if party~=raid or original and original[key]==party then t[key]=party
    else t[key]=nil end
    self.meta.partyGrid=next(t) and t or nil
end
function E:SetTeamField(a,key,v)
    if self:TeamDB(a)[key]==v then return end
    local raid=self.prefs.Raid
    if key=="combineGroups" or key=="sortBy" or key=="groupSortBy" then
        if a.id=="DFUIRaidFrame" then raid[key]=v end
    elseif key=="pets" then raid.pets=v
    elseif a.id=="DFUIPartyGrid" then override(self,key,v,raid[key])
    else
        if self.byId.DFUIPartyGrid then
            override(self,key,partyValue(self.meta,raid,key),v)
        end
        raid[key]=v
    end
end
local function plan(a,db)
    local n=a.id=="DFUIPartyGrid" and 5 or E.raid
    if n==0 and a.plan then n=a.plan.previewCount end
    if n==0 then n=math.max(10,GetNumRaidMembers and GetNumRaidMembers() or 0) end
    local groups=DFUI.Raid:SampleGroups(n,db.pets)
    local p=DFUI.Raid:Plan(db,groups,db.compact,db.headers,a.id=="DFUIPartyGrid")
    p.scale=db.scale p.previewCount=n
    return p
end
local function pin(p)
    return string.find(p,"LEFT") and 0 or string.find(p,"RIGHT") and 1 or .5,
        string.find(p,"TOP") and 0 or string.find(p,"BOTTOM") and 1 or .5
end
function E:TeamRect(a,p)
    local fx,fy=pin(a.pin)
    local w,h=p.width*p.scale,p.height*p.scale
    return {x=a.x+(a.w-w)*fx,y=a.y+(a.h-h)*fy,w=w,h=h}
end
function E:UpdateTeam(a)
    if not a or not a.virtual then return end
    if not self:SampleVisible(a) and not a.dirty and a.f:IsVisible() then
        a.plan=nil
        self:Read(a)
        return
    end
    a.keep=nil
    local p=plan(a,self:TeamDB(a))
    local rect=self:TeamRect(a,p)
    a.x,a.y,a.w,a.h=rect.x,rect.y,rect.w,rect.h
    a.plan=p
end
function E:TeamConflict(a,rect)
    if rect.x<-.01 or rect.x+rect.w>self.sw+.01 or rect.y<-.01 or rect.y+rect.h>self.sh+.01 then return "屏幕边缘" end
    for _,b in ipairs(self.items) do
        if b~=a and not b.party and not b.virtual and (b.f:IsVisible() or self.meta.locks[b.id] or b.f==TargetFrame or b.f==DFUI.castbar or b.id=="DFUIAssistAttackBar")
            and rect.x<b.x+b.w and rect.y<b.y+b.h and b.x<rect.x+rect.w and b.y<rect.y+rect.h then return b.name end
    end
end
function E:FitTeam()
    local a=self.selected
    local db=self:TeamDB(a)
    local why=self:TeamConflict(a,a)
    if not why or self.meta.locks[a.id] then return end
    local before=self:Checkpoint()
    local rows={db.rows}
    if not db.compact then
        for i=5,40,5 do if i~=db.rows then table.insert(rows,i) end end
    end
    -- Try rewrapping before tightening gaps or reducing the member width.
    local function try(width,gap)
        for _,n in ipairs(rows) do
            db.width,db.rows,db.gap=width,n,gap
            local p=plan(a,db)
            local rect=E:TeamRect(a,p)
            if not E:TeamConflict(a,rect) then
                local orig=E:TeamDB(a)
                for _,k in ipairs({"width","gap","rows"}) do
                    if orig[k]~=db[k] then E:SetTeamField(a,k,db[k]) end
                end
                E:UpdateTeam(a)
                E:Draw(a)
                local message=string.format(p.across and DFUI.L("避开%s。每行%d 人，宽 %d，间距 %d。") or DFUI.L("避开%s。每列%d 人，宽 %d，间距 %d。"),DFUI.L(why),p.rows,width,gap)
                E:StartTrial({kind="team",before=before,name="团队排列预览",text=message})
                return true
            end
        end
    end
    local w,g=db.width,db.gap
    for gap=g,0,-1 do if try(w,gap) then return end end
    for width=w-1,48,-1 do
        if try(width,g) or g>0 and try(width,0) then return end
    end
    I:Say(string.format(DFUI.L("空间不足，请先移开%s或缩小框体。"),DFUI.L(a.name)))
end
local function at(f,x,y)
    f:ClearAllPoints() f:SetPoint("TOPLEFT",f:GetParent(),"TOPLEFT",x,-y)
end
local colors={{.28,.55,.79},{.26,.62,.43},{.60,.40,.72},{.72,.44,.24},{.61,.57,.33}}
local function paint(b,p)
    if b.displayed==p then return end
    b.displayed=p
    if not b.sample then
        b.sample=CreateFrame("Frame",nil,b)
        b.sample:EnableMouse(false)
        b.sample:SetPoint("TOPLEFT",b,"TOPLEFT",0,0)
        b.cells={} b.headers={}
    end
    local f=b.sample
    f:SetScale(p.scale) f:SetWidth(p.width) f:SetHeight(p.height) f:Show()
    for _,c in ipairs(b.cells) do c:Hide() end
    for _,l in pairs(b.headers) do l:Hide() end
    for g,h in pairs(p.titles) do
        local l=b.headers[g] or I:Text(f,"",0,0,h.w,"note",nil,"CENTER")
        l:SetTextColor(unpack(I.gold))
        b.headers[g]=l
        l:ClearAllPoints() l:SetPoint("TOPLEFT",f,"TOPLEFT",h.x,-h.y)
        l:SetFont(DFUI.Typography.face,(E.prefs or DFUI.tempDB).Raid.compact and 10 or DFUI.Typography.dense,"")
        DFUI.Typography.Shadow(l)
        l:SetWidth(h.w) l:SetHeight(h.h) l:SetText(DFUI.L(h.text)) l:Show()
    end
    for i,m in ipairs(p.cells) do
        local c=b.cells[i]
        if not c then
            c=CreateFrame("Frame",nil,f) c:EnableMouse(false)
            c.bg=c:CreateTexture(nil,"BACKGROUND") c.bg:SetAllPoints(c) c.bg:SetTexture(.04,.07,.1,.96)
            c.hp=c:CreateTexture(nil,"ARTWORK")
            c.mp=c:CreateTexture(nil,"ARTWORK") c.mp:SetTexture(.16,.4,.8,1)
            c.name=I:Text(c,"",0,0,60,11,nil,"CENTER")
            c.name:ClearAllPoints() c.name:SetPoint("CENTER",c,"CENTER",0,0)
            b.cells[i]=c
        end
        at(c,m.x,m.y) c:SetWidth(p.w) c:SetHeight(p.h)
        local name=table.getn(p.cells)<10 and i==1 and "自己" or m.member.name
        c.name:ClearAllPoints()
        if p.dragon then
            local raid,db=DFUI.Raid,DFUI.tempDB.Raid
            local a=raid:DragonPlan(p,m.member.role,false,0,0,0,db)
            c.bg:SetTexture(raid.art.."raid-bar-hp-bg.tga")
            c.bg:SetTexCoord(0,1,0,.53125)
            c.hp:SetTexture(raid.art.."raid-bar-hp-fill.tga")
            if db.greenHealth then c.hp:SetVertexColor(0,1,0)
            else c.hp:SetVertexColor(unpack(colors[m.slot])) end
            c.mp:SetTexture(raid.art.."raid-bar-resource-fill.tga")
            c.mp:SetVertexColor(0,0,1)
            if a.role then
                c.role=c.role or c:CreateTexture(nil,"OVERLAY")
                c.role:ClearAllPoints()
                c.role:SetPoint("TOPLEFT",c,"TOPLEFT",a.roleX,-a.top)
                c.role:SetWidth(12) c.role:SetHeight(12)
                raid:RoleArt(c.role,a.role) c.role:Show()
            elseif c.role then c.role:Hide() end
            c.name:SetPoint("TOPLEFT",c,"TOPLEFT",a.x,-a.top-1)
            c.name:SetWidth(a.width) c.name:SetHeight(a.display)
            c.name:SetFont(DFUI.Typography.face,a.display,"")
            c.name:SetJustifyH("LEFT") DFUI.Typography.Shadow(c.name)
            DFUI.Typography.RaidName(c.name,name,nil,a.width)
        else
            if c.role then c.role:Hide() end
            c.bg:SetTexture(.04,.07,.1,.96)
            c.hp:SetVertexColor(1,1,1)
            c.hp:SetTexture(unpack(colors[m.slot]))
            c.mp:SetVertexColor(1,1,1)
            c.mp:SetTexture(.16,.4,.8,1)
            c.name:SetPoint("CENTER",c,"CENTER",0,0)
            c.name:SetWidth(p.w-2) c.name:SetHeight(p.h)
            c.name:SetFont(DFUI.Typography.face,math.min(p.font,13),"OUTLINE")
            c.name:SetJustifyH("CENTER") c.name:SetShadowOffset(0,0)
            c.name:SetText(name)
        end
        c.hp:ClearAllPoints() c.hp:SetPoint("TOPLEFT",c,"TOPLEFT",p.hx,-p.hy)
        c.hp:SetWidth(p.hw) c.hp:SetHeight(p.hp)
        c.mp:Hide()
        if p.power then
            c.mp:ClearAllPoints() c.mp:SetPoint("TOPLEFT",c,"TOPLEFT",p.mx,-p.my)
            c.mp:SetWidth(p.mw) c.mp:SetHeight(p.mh) c.mp:Show()
        end
        c:Show()
    end
end
function E:SampleVisible(a)
    if a.id=="DFUIPersonalResource" then return true end
    if a.id=="DFUITooltipAnchor" or a.id=="MiniMapMailFrame" then return true end
    if self.trial and self.trial.reveal and self.trial.reveal[a] then return true end
    if a.virtual then
        if a.id=="DFUIPartyGrid" then return self.party and self.prefs.Raid.partyMode end
        return self.raid>0
    end
    if a.party then return self.party and not (self.byId.DFUIPartyGrid and self.prefs.Raid.partyMode) end
    return self.samples[a.id]
end
-- Artwork belongs to the editor box, never to a live unit or action button.
-- Reuse the regions when a slider moves. No unit events, timers or click handlers.
do
local icons={"Spell_Holy_PowerWordShield","Spell_Holy_Renew","Spell_Nature_Lightning","Spell_Arcane_Blink",
    "Spell_Frost_FrostBolt02","Spell_Fire_FlameBolt","Spell_Shadow_ShadowBolt","Spell_Frost_FrostNova"}
local classes={"WARRIOR","MAGE","PRIEST","ROGUE"}
local names={"队友1","队友2","队友3","队友4"}
local function region(pool,kind,x,y,w,h)
    local n=pool.used+1
    local r=pool[n]
    if not r then
        if kind=="text" then r=I:Text(pool.frame,"",0,0,10,"barName")
        else r=pool.frame:CreateTexture(nil,kind) end
        pool[n]=r
    end
    pool.used=n
    r:ClearAllPoints() r:SetPoint("TOPLEFT",pool.frame,"TOPLEFT",x,-y)
    r:SetWidth(math.max(1,w)) r:SetHeight(math.max(1,h)) r:Show()
    return r
end
local function tile(s,x,y,w,h,r,g,b,a)
    local t=region(s.art,"ARTWORK",x,y,w,h)
    t:SetTexture(r,g,b,a or 1)
    t:SetTexCoord(0,1,0,1)
    return t
end
local function icon(s,i,x,y,size)
    local t=region(s.art,"ARTWORK",x,y,size,size)
    if not DFUI.TrySetTexture(t,"Interface\\Icons\\"..icons[i]) then
        t:SetTexture("Interface\\Icons\\Spell_Frost_FrostBolt02")
    end
    t:SetTexCoord(.07,.93,.07,.93)
    return t
end
local function caption(s,text,x,y,w,h,size,align)
    local l=region(s.labels,"text",x,y,w,h)
    l:SetFont(DFUI.Typography.face,math.max(7,math.min(h,size)),"OUTLINE")
    l:SetShadowOffset(0,0)
    l:SetTextColor(unpack(I.gold))
    l:SetJustifyH(align or "LEFT") l:SetText(DFUI.L(text))
    return l
end
local function samplePortrait(t,i)
    local coords=DFUI.PortraitCoords and DFUI.PortraitCoords[classes[i]]
    if coords then
        t:SetTexture(DFUI:GetInfoOrCons("tex").."ui\\UI-Classes-Circles.tga")
        t:SetTexCoord(unpack(coords))
    elseif SetPortraitTexture then SetPortraitTexture(t,"player") end
end
local function partySample(s,i,w,pct)
    local art,d=DFUI.PartyArt,DFUI.tempDB.Mini
    if not art.Ready() then
        caption(s,names[i],0,0,w,22,12,"CENTER")
        return
    end
    local k=w/120
    local function tex(x,y,width,height,path,r,g,b)
        local t=region(s.art,"ARTWORK",x*k,y*k,width*k,height*k)
        if path then t:SetTexture(path) end
        t:SetVertexColor(r or 1,g or 1,b or 1)
        t:SetTexCoord(0,1,0,1)
        return t
    end
    local portrait=tex(7,6,37,37,"Interface\\Icons\\"..icons[i])
    samplePortrait(portrait,i)
    local c=d.miniColor
    local light=1-d.miniDarkMode
    local border=tex(1,2,120,49,nil,c[1]*light,c[2]*light,c[3]*light)
    art.Border(border)
    if type(UnitGroupRolesAssigned)=="function" then
        art.Role(tex(103,5,12,12),({"TANK","DAMAGER","HEALER","DAMAGER"})[i])
    end
    local color=DFUI:GetClassColor(classes[i])
    local hp=tex(45,19,70*pct/100,10,art.Health(d.colorClass and color))
    art.HealthUV(hp,0,pct/100)
    local mp=tex(41,30,74*.84,7,art.Power(i==1 and 1 or i==4 and 3 or 0))
    art.PowerUV(mp,0,.84)
    local font=DFUI.env.GetFontPath(d.frameFont)
    local name=region(s.labels,"text",46*k,art.nameY*k,57*k,12*k)
    name:SetFont(font,art.nameSize*k,"")
    DFUI.Typography.Shadow(name)
    name:SetJustifyH("LEFT") name:SetText(names[i])
    if DFUI.Tweaks:On(8) and color then name:SetTextColor(color.r,color.g,color.b)
    else name:SetTextColor(unpack(DFUI.Typography.gold)) end
    if d.miniTextShow then
        local label=region(s.labels,"text",46*k,(18-art.textY)*k,68*k,12*k)
        label:SetFont(font,art.textSize*k,"OUTLINE")
        label:SetShadowOffset(0,0)
        label:SetTextColor(1, 1, 1) label:SetJustifyH("CENTER")
        label:SetText(d.noPartyPercent and (pct*10)..(d.miniPartyTextMaxShow and "/1000" or "") or pct.."%")
    end
end
local function unit(s,a,w,h)
    local i=a.party or (a.f==TargetFrame and 4 or 2)
    local pct=({98,74,91,100})[i]
    if a.party and DFUI.tempDB.Mini.enabled then return partySample(s,i,w,pct) end
    -- Match the Target and Mini samples in gui/samples.lua. Only the
    -- editor's texture pool is touched, even if a real unit appears.
    local target,tot=a.f==TargetFrame,a.f==TargetofTargetFrame
    local media=DFUI:GetInfoOrCons("tex").."unitframes\\"
    local fw,fh=target and 256 or 128,target and 86 or 64
    local k=math.min(w/fw,h/fh)
    local x,y=(w-fw*k)/2,(h-fh*k)/2
    local function art(dx,dy,width,height,file)
        local t=region(s.art,"ARTWORK",x+dx*k,y+dy*k,width*k,height*k)
        t:SetVertexColor(1,1,1)
        t:SetTexCoord(0,1,0,1)
        if file then t:SetTexture(media..file) end
        return t
    end
    local bx,by,bw=27,29,129
    local ox,oy,scale=tot and 8 or 0,tot and 4 or 0,tot and DFUI.MiniArt.totScale or 1
    local function miniFill(p,pct)
        local t=art(ox+p.x*scale,oy+p.y*scale,p.w*scale*pct,p.h*scale,p.file)
        p.uv(t,0,pct)
        return t
    end
    local layout=(target or tot) and DFUI.UnitFrameArt(target and "Target" or "ToT")
    if target then
        art(0,0,fw,fh,layout.inset):SetTexCoord(0,1,0,86/128)
    else
        local life,power=DFUI.MiniArt.Fills()
        bx,by,bw=ox+life.x*scale,oy+(life.y+life.h/2)*scale-8.5,life.w*scale
        if tot and layout.inset then art(8,4,112,56,layout.inset)
        else
            miniFill(life,1):SetVertexColor(.04,.05,.08)
            miniFill(power,1):SetVertexColor(.04,.05,.08)
        end
    end
    local size=layout and layout.size or 36
    local portrait=art(target and layout.x-size/2 or tot and 13.5 or 6.5,target and layout.y-size/2 or tot and 10 or 6,size,size)
    if a.f==PetFrame then portrait:SetTexture("Interface\\Icons\\Ability_Hunter_Pet_Wolf")
    else samplePortrait(portrait,i) end
    local hp,mp
    if target then
        local life,power=DFUI.TargetArt.health,DFUI.TargetArt.Power()
        hp=art(life.x,life.y,life.w*pct/100,life.h,"healthDF2.tga")
        DFUI.PlayerArt.HealthUV(hp,0,pct/100)
        mp=art(power.x,power.y,power.w*.84,power.h,power.file)
        power.uv(mp,0,.84)
    else
        if tot then art(8,4,112,56,layout.frame)
        else art(0,0,fw,fh,"pet.blp") end
        local life,power=DFUI.MiniArt.Fills()
        hp=miniFill(life,pct/100)
        mp=miniFill(power,.84)
    end
    hp:SetVertexColor(0,.9,.2)
    mp:SetVertexColor(.14,.39,.82)
    if target then art(0,0,fw,fh,layout.frame):SetTexCoord(0,1,0,86/128) end
    local title=a.party and names[i] or a.f==TargetFrame and "目标" or a.f==DFUIFocusFrame and "焦点" or a.f==PetFrame and "宠物" or "目标的目标"
    -- The five-character sample name needs more space than the mini health bar.
    local nameWidth=tot and 76 or bw
    caption(s,DFUI.L(title),x+(bx+(bw-nameWidth)/2)*k,y+(target and 12 or 2)*k,nameWidth*k,(target and 18 or 13)*k,(target and 14 or 11)*k,"CENTER")
    caption(s,"|cffffffff"..pct.."%|r",x+bx*k,y+(by+2)*k,bw*k,(target and 20 or 13)*k,11*k,"CENTER")
end
local function auras(s,a)
    -- Use the real row anchors, including the weapon row. Fill only empty slots.
    local cfg=DFUI.tempDB.Auras or {}
    local n=cfg.buffBarPerRow or 8
    local size,gap=cfg.buffBarSize or 25,cfg.buffBarSpacing or 5
    for j,row in pairs({DFUI_BuffBar_Buffs,DFUI_BuffBar_Debuffs,DFUI_BuffBar_Weapons}) do
        if row:IsVisible() and not row.hudDetached then
            local l,r,t,b=E.bounds(row)
            if l and t and r>l and t>b then
                local scale=1/DFUI:UIParentToFrameScale(row)
                local unit=math.min(size*scale,r-l,t-b)
                for i=1,math.min(n,j==1 and 6 or j==2 and 3 or 2) do
                    local live=row.buttons and row.buttons[i]
                    local x=r-a.x-unit-(i-1)*(unit+gap*scale)
                    local y=E.sh-t-a.y
                    if x>=-.01 and y>=-.01 and x+unit<=a.w+.01 and y+unit<=a.h+.01 and
                        not (live and live:IsVisible()) then
                        local image=icon(s,j==2 and i==3 and 5 or 1+math.mod(i+2*j,8),x,y,unit)
                        image:SetAlpha(.78)
                        if j==2 then
                            -- Use the same hollow border as live debuffs, never a solid tile.
                            local edge=region(s.borders,"OVERLAY",x,y,unit,unit)
                            edge:ClearAllPoints()
                            DFUI.StyleDebuffBorder(edge,image)
                            edge:SetVertexColor(.75,.12,.13)
                        end
                    end
                end
            end
        end
    end
end
function E:Illustrate(a,sim)
    local b,w,h=a.box,a.w,a.h
    local s=b.example
    local empty=a.meter and not a.meter.cfg.mini and not (a.f.pool[1] and a.f.pool[1]:IsShown())
    local quest=a.f==DFUI.questframe or a.f==QuestTimerFrame
    local aura=a.f==DFUI_BuffBar_Buffs
    local active=sim or a==self.selected and not a.f:IsVisible()
    -- The addon may keep the timer container visible even without a timed quest.
    if a.f==QuestTimerFrame and a.f:IsVisible() and GetQuestTimers and GetQuestTimers() then active=false end
    if not active or a.virtual or not (empty or aura or quest or a.party and sim or not a.f:IsVisible()) then
        if s then s:Hide() end
        return
    end
    if not s then
        s=CreateFrame("Frame",nil,b) b.example=s
        s:EnableMouse(false) s:SetAllPoints(b)
        s.art={frame=s} s.labels={frame=s} s.borders={frame=s}
    end
    s.art.used=0 s.labels.used=0 s.borders.used=0
    local tag
    if a.id=="MiniMapMailFrame" then
        -- 只在编辑层画空信箱的示例，不触发原生来信事件和提醒动画。
        local size=32/DFUI:UIParentToFrameScale(a.f)
        region(s.art,"ARTWORK",(w-size)/2,(h-size)/2,size,size):SetTexture(DFUI:GetInfoOrCons("tex").."minimap\\mail.tga")
    elseif a.id=="DFUIPersonalResource" then
        local k=w/a.f:GetWidth()
        DFUI.DrawPersonalResourceSample(function(x,y,width,height,r,g,b,path,alpha)
            local t=region(s.art,"ARTWORK",w/2+x*k,y*k,width*k,height*k)
            t:SetTexture(path or "Interface\\Buttons\\WHITE8X8")
            t:SetTexCoord(0,1,0,1)
            t:SetVertexColor(r,g,b,alpha or 1)
        end,DFUI.tempDB.PersonalResource.combo)
    elseif a.id=="DFUITooltipAnchor" then
        local k=a.value
        local pad=9*k
        region(s.art,"BACKGROUND",0,0,w,h-9*k):SetTexture(.62,.62,.66)
        tile(s,1,1,w-2,h-9*k-2,.045,.045,.09)
        region(s.art,"BACKGROUND",0,h-7*k,w,7*k):SetTexture(.025,.035,.025)
        tile(s,1,h-7*k+1,w-2,7*k-2,.1,.82,.13)
        local db,y=DFUI.tempDB.Tooltip,8
        local function line(text,size,r,g,b)
            local l=caption(s,text,pad,y*k,w-2*pad,18*k,size*k)
            l:SetTextColor(r,g,b)
            y=y+18
        end
        line(DFUI.L("鼠标提示").." · "..DFUI.L("示例"),16,1,.32,.2)
        line("33  "..DFUI.L("人型生物"),13,1,1,1)
        if db.showDistance then line(string.format(DFUI.L("距离: %.1f 码"),55.9),13,.6,.8,1) end
        if db.unitDetails then line(DFUI.L("生命").."  1667 / 1667",13,.5,1,.6) end
        if db.showTargetTarget then line(string.format(DFUI.L("目标: %s"),DFUI.L("友方玩家")),13,1,.83,.25) end
    elseif (a.party or a.f==TargetFrame or a.f==TargetofTargetFrame or a.f==DFUIFocusFrame or a.f==PetFrame) and w>=60 and h>=22 then
        unit(s,a,w,h)
    elseif a.f==DFUI.castbar or a.id=="DFUIAssistAttackBar" then
        local cast=a.f==DFUI.castbar
        if not cast then
            tile(s,1,1,w-2,h-2,.02,.06,.09,.93)
            tile(s,1,1,(w-2)*.54,h-2,.65,.44,.09)
        end
        local size=math.min(h-2,18)
        if cast then icon(s,5,1,(h-size)/2,size) end
        local x=cast and size+4 or 5
        caption(s,cast and "寒冰箭" or "普通攻击",x,0,w-x-34,h,12)
        caption(s,"1.2",w-33,0,28,h,12,"RIGHT")
    elseif quest then
        local timer=a.f==QuestTimerFrame
        s.timerSample=timer and (not a.f:IsVisible() or GetQuestTimers~=nil)
        local sy=not timer and a.y+58>self.sh and -54 or 0
        if not timer and QuestWatchFrame and QuestWatchFrame:IsVisible() and GetNumQuestWatches and GetNumQuestWatches()>0 then
            sy=a.y>20 and -19 or 0
            caption(s,"目标追踪栏",3,sy,w-6,17,12)
        else
            tile(s,0,sy,w,timer and 18 or 52,.025,.06,.095,.88)
            caption(s,timer and DFUI.L("任务计时").."   02:30" or "目标追踪栏 · 示例",5,sy+1,w-10,16,12)
            if not timer then
                caption(s,"|cffffffff"..DFUI.L("任务目标").."1   4/8|r",8,sy+18,w-12,15,12)
                caption(s,"|cffffffff"..DFUI.L("任务目标").."2   0/1|r",8,sy+33,w-12,15,12)
            end
        end
    elseif aura then
        auras(s,a) tag="增益效果和负面效果 · 示例"
    elseif empty and w>=76 and h>=48 then
        local y=26
        local row=math.min(22,math.max(12,a.meter.cfg.bar or 16))
        for i=1,3 do
            if y+row+14<=h then
                local c=colors[i]
                tile(s,4,y,(w-8)*(1-(i-1)*.22),row,c[1],c[2],c[3],.84)
                caption(s,"|cffffffff"..names[i].."|r",7,y,w-14,row,12)
                caption(s,"|cffffffff"..(1420-310*i).."|r",4,y,w-10,row,12,"RIGHT")
                y=y+row+2
            end
        end
        tag=(a==self.selected or a==self.hovered and self.meta.locks[a.id]) and DFUI.L("示例") or DFUI.L(a.name).." · "..DFUI.L("示例")
    elseif h>=16 then tag=a.name end
    for _,pool in ipairs({s.art,s.labels,s.borders}) do
        for j=pool.used+1,table.getn(pool) do pool[j]:Hide() end
    end
    if tag then
        if not b.placeholder then b.placeholder=I:Text(s,"",2,2,w,"alert",nil,"CENTER") end
        local l=b.placeholder
        l:ClearAllPoints() l:SetPoint("BOTTOM",s,"BOTTOM",0,1)
        l:SetWidth(math.max(10,w-4)) l:SetHeight(14) l:SetText(tag) l:Show()
    elseif b.placeholder then b.placeholder:Hide() end
    s:Show()
end
end
function E:PaintSample(a)
    local b=a.box
    local sim=self:SampleVisible(a)
    if a.lootPreview then
        if a.f:IsVisible() then a.lootPreview:Hide()
        else
            a.lootPreview:SetScale(a.w/a.lootPreview:GetWidth())
            a.lootPreview:Show()
        end
        return
    end
    if a.virtual and sim then paint(b,a.plan)
    elseif b.sample then b.sample:Hide() b.displayed=nil end
    if b.placeholder then b.placeholder:Hide() end
    self:Illustrate(a,sim)
end
local function muteMember(saved,f)
    if not f or saved[f] then return end
    local mouse=f:IsMouseEnabled()
    saved[f]={alpha=f:GetAlpha() or 1,mouse=mouse}
    if f.dfuiCancelPartyPress then f.dfuiCancelPartyPress() end
    if mouse then f:EnableMouse(false) end
    f:SetAlpha(0)
end
function E:MuteRoster(off)
    local preview=not off and not self.clean and self.items and (self.party or self.raid>0) or false
    local rosterError=DFUI.Raid:SetEditorMuted(preview)
    if preview then
        self.muted=self.muted or {}
        for _,a in ipairs(self.items) do
            if a.party then
                muteMember(self.muted,a.f)
                muteMember(self.muted,_G[a.id.."PetFrame"])
            end
        end
    else
        for f,state in pairs(self.muted or {}) do
            f:SetAlpha(state.alpha)
            if state.mouse then f:EnableMouse(true) end
        end
        self.muted={}
    end
    -- Enhanced aura rows and the tooltip panel are parented to UIParent.
    if (DFUI.editorHidesParty or false)~=preview then
        DFUI.editorHidesParty=preview
        if DFUI.RefreshPartyAuras then DFUI.RefreshPartyAuras() end
    end
    if rosterError then error(rosterError,0) end
end
function E:RosterChanged(redrawAll)
    if not self.items or self.clean or self.drag or self.slide then return end
    for _,a in ipairs(self.items) do
        if a.virtual or a.party then
            if not a.dirty and not self:SampleVisible(a) then
                if a.virtual and a.f:IsVisible() then a.plan=nil end
                self:Read(a)
            end
        end
        if redrawAll or a.virtual or a.party then self:Draw(a) end
    end
    self:Refresh()
end
function E:Party(on,selectItem)
    local a=self.byId.PartyMemberFrame1
    if on and self.prefs.Raid.partyMode and self.byId.DFUIPartyGrid then a=self.byId.DFUIPartyGrid end
    if not a and on then return end
    if self.raid>0 then self:Raid(0,true) end
    self.party=on self.single=false
    if on and self.prefs.Raid.partyMode then self:UpdateTeam(self.byId.DFUIPartyGrid) end
    self:MuteRoster()
    if on and selectItem then self:Select(a)
    elseif not on and self.selected and (self.selected.party or self.selected.id=="DFUIPartyGrid") then self:ClearSelection()
    else self:RosterChanged() end
end
function E:PartyStyle(grid)
    if self.prefs.Raid.partyMode==grid then return end
    if grid and not self.byId.DFUIPartyGrid then I:Say("请先启用团队框体并重载界面。") return end
    for _,a in ipairs(self.items) do
        if (a.party or a.id=="DFUIPartyGrid") and self.meta.locks[a.id] then
            I:Say(string.format(DFUI.L("请先解锁「%s」，再切换小队样式。"),DFUI.L(a.name)))
            return
        end
    end
    local before=self:Checkpoint()
    self.prefs.Raid.partyMode=grid
    self:Party(true,true)
    self:Complete(before)
end
function E:RowInfo()
    local list={}
    for i=1,4 do
        local a=self.byId["PartyMemberFrame"..i]
        if a then table.insert(list,a) end
    end
    local first=list[1]
    if not first then return list end
    local horizontal,space
    for i=2,table.getn(list) do
        local a,b=list[i-1],list[i]
        local h=math.abs(a.y-b.y)<.5
        local gap=h and b.x-a.x-a.w or b.y-a.y-a.h
        if not h and math.abs(a.x-b.x)>.5 or gap<-.1 or gap>80 or
            (space and (horizontal~=h or math.abs(gap-space)>.5)) then return list end
        horizontal,space=h,gap
    end
    return list,horizontal,space and math.floor(space+.5)
end
function E:PartyChange(key,v)
    local list,horizontal,gap=self:RowInfo()
    local first=list[1]
    if not first then return end
    for _,a in ipairs(list) do
        if self.meta.locks[a.id] or self.meta.links[a.id] then
            I:Say(string.format(DFUI.L("请先解除「%s」的锁定或跟随。"),DFUI.L(a.name))) return
        end
    end
    if key=="horizontal" then horizontal=v
    elseif key=="partyGap" then gap=v
    else self.prefs.Mini.partyFrameScale=v/100 end
    local x,y=first.x,first.y
    for _,a in ipairs(list) do
        if key=="partyScale" then
            local l,t=a.x,a.y
            a.f:SetScale(v/100) self:Read(a)
            if not gap then self:Place(a,l,t) end
        end
        -- Preserve explicit custom offsets. A regularly spaced party keeps its
        -- edge-to-edge gap even when the portraits grow during a slider drag.
        if key~="partyScale" or gap then
            self:Place(a,x,y)
            if horizontal then x=x+a.w+(gap or 8) else y=y+a.h+(gap or 8) end
        end
    end
    -- Reflowing at the bottom/right edge may need a single translation.
    -- Never clamp individual slots, which would collapse their spacing.
    if key~="partyScale" or gap then
        local r=self:PartyBounds()
        if r.w<=self.sw and r.h<=self.sh then
            local dx=math.max(-r.x,math.min(0,self.sw-r.x-r.w))
            local dy=math.max(-r.y,math.min(0,self.sh-r.y-r.h))
            if dx~=0 or dy~=0 then
                for _,b in ipairs(list) do self:Place(b,b.x+dx,b.y+dy) end
            end
        end
    end
end
function E:UseTeamField(key,value)
    local a=self.selected
    if key=="partyScale" or key=="partyGap" or key=="horizontal" then self:PartyChange(key,value)
    else
        if key=="scale" then value=value/100 end
        self:SetTeamField(a,key,value)
        self:UpdateTeam(a)
    end
end
function E:TeamStep(key,v)
    local before=self:Checkpoint()
    if self.meta.locks[self.selected.id] then return end
    self:UseTeamField(key,v)
    if self.selected.party then
        local _,bad=self:Check()
        if bad and bad.party then
            self:Apply(before) self:Refresh() I:Say("空间不足，请减小队友间距或框体大小。") return
        end
    end
    self:Complete(before)
end

local choices={
    {"目标和焦点","TargetFrame","TargetofTargetFrame","DFUIFocusFrame",key="targets"},
    {"施法条","DFUICastbar",key="cast"},{"小队框体"},{"团队框体"},{"宠物框体","PetFrame","DFUI_PetBar",key="pet"},
    {"增益效果和负面效果","DFUI_BuffBar_Buffs","BuffButton0","BuffButton8","BuffButton16","BuffButton32","TempEnchant1",key="auras"},
    {"战斗统计","DFUI_MeterWindow1","DFUI_MeterWindow2","DFUI_MeterWindow3",key="meter"},
    {"攻击计时条","DFUIAssistAttackBar",key="attack"},
    {"目标追踪栏和任务计时","DFUI_questframe","QuestTimerFrame",key="quest"}
}
-- Only explicit UI actions change character preferences. Opening, inspecting a
-- hidden frame, undoing a draft or closing for combat must not overwrite them.
function E:RememberPreview(key,value)
    if type(DFUI_CUR_PROFILE.__editPreview)~="table" then DFUI_CUR_PROFILE.__editPreview={} end
    DFUI_CUR_PROFILE.__editPreview[key]=value
end
function E:SetGrid(on)
    if on then self:Grid() self.grid:Show() else self.grid:Hide() end
    self:RememberPreview("grid",on)
    self:Refresh()
end
function E:ToggleSnap()
    self.snap=not self.snap
    self:RememberPreview("snap",self.snap)
    self:Refresh()
end
function E:ChooseRaid(n,quiet)
    if n>0 then
        self.lastRaidSize=n
        self:RememberPreview("raidSize",n)
    end
    self:Raid(n,quiet)
    self:RememberPreview("roster",n>0 and "raid" or self.party and "party" or "off")
end
function E:ChooseParty(on)
    self:Party(on)
    self:RememberPreview("roster",self.party and "party" or "off")
end
local function available(editor,index)
    if index==3 then return editor.byId.PartyMemberFrame1 or editor.prefs.Raid.partyMode and editor.byId.DFUIPartyGrid end
    if index==4 then return editor.byId.DFUIRaidFrame end
    local list=choices[index]
    for j=2,table.getn(list) do if editor.byId[list[j]] then return true end end
end
local function sampleChoice(editor,index,on)
    local list=choices[index]
    editor.samples[index]=on
    for i=2,table.getn(list) do
        editor.samples[list[i]]=on
        local a=editor.byId[list[i]]
        if a then editor:Draw(a) end
    end
end
function E:RestoreSnap()
    local saved=DFUI_CUR_PROFILE.__editPreview
    if type(saved)~="table" then saved={} end
    self.snap=saved.snap~=false
    self.gridSnap=saved.gridSnap~=false
    self.cell=(saved.cell==16 or saved.cell==64) and saved.cell or 32
    local dist=saved.distance
    self.dist=type(dist)=="number" and dist>=1 and dist<=12 and math.floor(dist) or 7
    self.gridWasVisible=nil
    if saved.grid==true then self:Grid() self.grid:Show() end
    return saved
end
function E:RestorePreviews()
    local saved=self:RestoreSnap()
    for i,list in ipairs(choices) do
        if list.key and available(self,i) then sampleChoice(self,i,saved[list.key]~=false) end
    end
    local n=saved.raidSize
    self.lastRaidSize=(n==10 or n==25 or n==40) and n or 20
    -- A raid also reports party members. Choose the live kind once on entry,
    -- leaving explicit preview changes and the character's solo defaults alone.
    if saved.roster=="off" then return end
    local raid=GetNumRaidMembers and GetNumRaidMembers() or 0
    if raid>0 then
        if available(self,4) then self:Raid(self:RaidPreviewSize(raid),true) end
    elseif GetNumPartyMembers and GetNumPartyMembers()>0 then
        if available(self,3) then self:Party(true) end
    elseif saved.roster=="raid" and available(self,4) then
        self:Raid(self.lastRaidSize,true)
    elseif available(self,3) then
        self:Party(true)
    end
end
function E:PreviewChoice(index)
    if not available(self,index) then return end
    if index==3 then self:ChooseParty(not self.party) return end
    if index==4 then self:ChooseRaid(self.raid==0 and self.lastRaidSize or 0,true) return end
    local on=not self.samples[index]
    local list=choices[index]
    if not on then
        for i=2,table.getn(list) do
            if self.hovered and self.hovered.id==list[i] then self.hovered=nil end
            if self.selected and self.selected.id==list[i] then self:ClearSelection() break end
        end
    end
    sampleChoice(self,index,on)
    self:RememberPreview(list.key,on)
    self:Refresh()
end
-- EditModeManagerFrame (10.1). Keep the check indices stable: their values
-- are used by the preview handlers and the layout editor's roster logic.
local managerOrder={1,2,3,4,6,8,7,9}
local spacing={16,32,64}
-- EditModeManagerFrame.BorderArt, OptionsFrame UniqueCornersLayout.
-- Coordinates are from UiTextureAtlasMember 20791-20798 (10.1.0.50000).
local function managerOptionsBorder(parent)
    local box=CreateFrame("Frame",nil,parent)
    box:SetPoint("TOPLEFT",parent,"TOPLEFT",20-16,-160+15)
    box:SetWidth(470+32)
    local path=DFUI:GetInfoOrCons("tex").."gui\\editmode\\graphicsectiontabframe"
    local function piece(anchor,x,y,vertical)
        local t=box:CreateTexture(nil,"BACKGROUND")
        local w,h=64,256
        if vertical then w,h=128,32 end
        t:SetTexture(path..(vertical and "vertical.tga" or ".tga"))
        t:SetTexCoord(x/w,(x+32)/w,y/h,(y+32)/h)
        t:SetWidth(32) t:SetHeight(32)
        if anchor then t:SetPoint(anchor,box,anchor,0,0) end
        return t
    end
    local tl=piece("TOPLEFT",1,137)
    local tr=piece("TOPRIGHT",1,171)
    local bl=piece("BOTTOMLEFT",1,69)
    local br=piece("BOTTOMRIGHT",1,103)
    local function edge(t,a,b,p,q)
        t:SetPoint(p,a,q,0,0)
        t:SetPoint(q,b,p,0,0)
    end
    edge(piece(nil,0,35),tl,tr,"LEFT","RIGHT")
    edge(piece(nil,0,1),bl,br,"LEFT","RIGHT")
    edge(piece(nil,1,0,true),tl,bl,"TOP","BOTTOM")
    edge(piece(nil,35,0,true),tr,br,"TOP","BOTTOM")
    return box
end
-- UIDropDownMenuTemplate uses 25-unit caps and a 200-unit middle
-- for a 220-unit control. Keep the transparent margins out of the hit area.
local function layoutMenuArt(button)
    local dir=DFUI:GetInfoOrCons("tex").."gui\\editmode\\layout-"
    local function segment(x,width,u,v)
        local part=button:CreateTexture(nil,"BACKGROUND")
        if not DFUI.TrySetTexture(part,dir.."frame") then
            part:SetTexture("Interface\\Glues\\CharacterCreate\\CharacterCreate-LabelFrame")
        end
        part:SetWidth(width) part:SetHeight(64)
        part:SetPoint("TOPLEFT",button,"TOPLEFT",x,17)
        part:SetTexCoord(u/128,v/128,0,1)
    end
    segment(-15,25,0,25)
    segment(10,200,25,103)
    segment(210,25,103,128)
    local function arrow(name)
        local tex=button:CreateTexture(nil,"ARTWORK")
        if not DFUI.TrySetTexture(tex,dir..name) then
            tex:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-"..(name=="arrow" and "Up" or "Down"))
        end
        tex:SetWidth(24) tex:SetHeight(24)
        tex:SetPoint("TOPRIGHT",button,"TOPRIGHT",-1,-1)
        return tex
    end
    button.dfMenuArrow=arrow("arrow")
    button:SetNormalTexture(button.dfMenuArrow)
    button:SetPushedTexture(arrow("arrow-down"))
    button.dfHighlight:ClearAllPoints()
    button.dfHighlight:SetAllPoints(button.dfMenuArrow)
    button.dfHighlight:SetTexture("Interface\\Buttons\\UI-Common-MouseHilight")
end
function E:BuildManager()
    local t,skin=self.tools,DFUI.gui.SettingsSkin
    self.sizeGrip=skin.WindowGestures(t,t,function(value)
        E.managerZoom=math.max(.7,math.min(value,1.5))
        E:PlaceManager()
        E:Context()
    end,function()
        E.manualManager,E.managerZoom=nil,nil
        E:PlaceManager()
        E:Context()
    end)
    t:SetScript("OnDragStop",function()
        t:StopMovingOrSizing()
        E.manualManager=true
        E.quick.owner=nil
        E:Context()
    end)
    -- The compact toolbar is shorter than the title and bottom corner tiles.
    self.compactBorder=DFUI.env.AddSubBorder(t,t,3)
    self.compactBorder:Hide()
    self.optionsBorder=managerOptionsBorder(t)
    self.managerLabel=I:Text(t,"布局：",25,35,208,"groupTitle")
    self.layoutRegion=CreateFrame("Frame",nil,t)
    self.layoutRegion:SetWidth(220) self.layoutRegion:SetHeight(50)
    self.layoutRegion:SetPoint("TOPLEFT",t,"TOPLEFT",20,-35)
    local layout=DFUI.tools.CreateButton(t,"我的布局",220,32,true)
    DFUI.tools.ButtonRole(layout,"value")
    self.layoutButton=layout
    layoutMenuArt(layout)
    self.managerLabel:ClearAllPoints()
    self.managerLabel:SetPoint("BOTTOMLEFT",layout,"TOPLEFT",5,2)
    layout.text:ClearAllPoints()
    layout.text:SetPoint("LEFT",layout,"LEFT",14,2)
    layout:SetScript("OnClick",function() E:Page("library") end)
    self.managerClose=I:PanelClose(t,function() E:Exit() end)
    local tutorial=DFUI.tools.HelpButton(t,DFUI.L("HUD编辑模式"),DFUI.L("拖动标题可移开面板。拖动选中的框体调整位置，按方向键微调。按住 Alt 可自由移动。"))
    tutorial:SetPoint("TOPLEFT",t,"TOPLEFT",3,1)
    self.managerHelp=tutorial
    self.listToggle=self:Action(t,"所有框体",0,0,166,function() E:Panel("list") end,32)
    self.listToggle:SetHitRectInsets(-4,-4,-1,-2)
    self.stepUndo=self:Action(t,"撤销",0,0,102,function() E:Undo() end,32)
    self.previewButton=self:Action(t,"隐藏编辑工具",0,0,166,function() E:Preview(true) end,32)
    self.expand=self:Action(t,"展开主窗",0,0,86,function() E.expanded=true E:Refresh() end,28)
    self.back=self:Action(t,"撤销所有变更",0,0,220,function() if E.selected and not E.expanded then E:Undo() else E:RevertMoves() end end,28)
    self.saveButton=self:Action(t,"保存并退出",0,0,220,function() E:Commit() end,28)
    self.gridCheck=self:CheckBox(t,"显示网格",20,85,130,function() E:SetGrid(not E.grid:IsShown()) end)
    self.snapCheck=self:CheckBox(t,"贴附到界面元素上",20,120,230,function() E:ToggleSnap() end)
    self.advancedCheck=self:CheckBox(t,"高级选项",255,120,230,function()
        E.simpleView=not E.simpleView
        E:Refresh()
    end)
    local slider=CreateFrame("Slider",nil,t)
    self.gridSlider=slider
    slider:SetOrientation("HORIZONTAL")
    slider:SetWidth(264) slider:SetHeight(32)
    slider:SetPoint("TOPLEFT",t,"TOPLEFT",168,-85)
    slider:SetMinMaxValues(1,3) slider:SetValueStep(1)
    skin.Slider(slider)
    self.gridLess,self.gridMore=skin.Steppers(t,slider,true)
    self.gridValue=I:Text(t,"32",450,93,40,"value",nil,"CENTER")
    function slider:StepValue(delta)
        if E.grid:IsShown() then self:SetValue(math.max(1,math.min(3,self:GetValue()+delta))) end
    end
    slider:SetScript("OnValueChanged",function()
        if slider.syncing or not E.grid:IsShown() then return end
        local value=spacing[math.floor(slider:GetValue()+.5)]
        if not value or E.cell==value then return end
        E.cell=value
        E:RememberPreview("cell",value)
        E:SetGrid(true)
    end)
    self.simpleView=true
    self.autoDock=true
    self.warnOverlap=true
    if DFUI.SkillAlerts and DFUI.SkillAlerts.L then
        self.skillCheck=self:CheckBox(t,DFUI.SkillAlerts.L.manager,255,352,225,function()
            E:SkillOptions()
        end)
    end
    self.extraChecks={}
    for i,spec in ipairs({{"autoDock","工具面板自动避开框体"},{"warnOverlap","提示框体重叠"},{"faint","淡化未选框体的蓝底"},{"light","降低主窗不透明度"}}) do
        local key=spec[1]
        local b=self:CheckBox(t,spec[2],20,160,225,function()
            E[key]=not E[key]
            if key=="autoDock" and E[key] then E.manualManager=nil end
            if key=="faint" then for _,a in ipairs(E.items) do E:Draw(a) end end
            E:Refresh()
        end)
        b.optionKey=key
        self.extraChecks[i]=b
    end
    self.resumeMoves=self:Action(t,"继续战斗前的调整",0,0,136,function() E:ResumeMoves() end,28)
    self.dropMoves=self:Action(t,"放弃更改",0,0,100,function() E.paused=nil E:Refresh() end,28)
    DFUI.tools.ButtonRole(self.dropMoves,"danger")
    self.raidSize=DFUI.tools.CreateIndiDropDown(t,nil,{"10 人","20 人","25 人","40 人"},102,26,function(v)
        local size=tonumber(string.sub(v,1,2))
        E:ChooseRaid(size,true)
    end)
    self.raidSize.choiceLabel=DFUI.L
    self.raidSize.dfFitChoice=true
    if not self.raidSize.dfMenuArrow then skin.MenuArrow(self.raidSize) end
    self.previewLabel=I:Text(t,"模拟成员不可选中",255,55,225,"note",nil,"RIGHT")
    self.choices={}
    for i,v in ipairs(choices) do
        local index=i
        self.choices[i]=self:CheckBox(t,v[1],20,160,225,function() E:PreviewChoice(index) end)
    end
end
local function show(b,x,y,w)
    if x then at(b,x,y) end
    if w then b:SetWidth(w) end
    b:Show()
end
local function snapArea(b,width)
    if b.SetHitRectInsets then b:SetHitRectInsets(0,32-width,0,0) end
    b.areaGlow:SetWidth(width)
end
function E:Manager()
    if self.clean or self.drag or self.slide then return end
    local full=not self.selected or self.expanded
    local team=full and self.raid>0
    if self.managerFull~=full then
        self.managerFull=full
        for _,edge in ipairs(self.tools.edges) do
            if full then edge:Show() else edge:Hide() end
        end
        if full then self.compactBorder:Hide() else self.compactBorder:Show() end
    end
    for _,b in ipairs({self.managerLabel,self.previewLabel,self.listToggle,self.expand,self.raidSize,self.stepUndo,self.resumeMoves,self.dropMoves,
        self.advancedCheck,self.gridLess,self.gridMore,self.gridValue}) do b:Hide() end
    if self.skillCheck then self.skillCheck:Hide() end
    for _,b in ipairs(self.extraChecks) do b:Hide() end
    for _,b in ipairs(self.choices) do b:Hide() end
    self.tools:SetAlpha(self.light and .72 or 1)
    if not full then
        self.optionsBorder:Hide()
        self.tools:SetWidth(416) self.tools:SetHeight(58)
        self.tools.dfHeading:Hide()
        self.managerClose:Hide() self.managerHelp:Hide() self.layoutButton:Hide()
        self.gridCheck:Hide() self.snapCheck:Hide() self.gridSlider:Hide()
        show(self.expand,16,15,86)
        show(self.previewButton,106,15,106)
        self.previewButton:SetHeight(28)
        self.previewButton:SetLabel(DFUI.L("隐藏编辑工具"))
        show(self.back,216,15,76) show(self.saveButton,296,15,104)
        self.back:SetLabel(DFUI.L("撤销"))
        local save=I.settingsOrigin and DFUI.L("保存并退出") or DFUI.L("保存")
        if I.settingsOrigin and DFUI.MeasureWidth(save,DFUI.tools.GUIFont(),10,"")>self.saveButton:GetWidth()-12 then
            save=DFUI.L("保存")
        end
        self.saveButton:SetLabel(save)
        self:PlaceManager()
        return
    end
    self.tools:SetWidth(510)
    self.tools.dfHeading:Show() self.managerClose:Show() self.managerHelp:Show()
    self.managerLabel:Show()
    self.layoutButton:ClearAllPoints()
    self.layoutButton:SetPoint("BOTTOMLEFT",self.layoutRegion,"BOTTOMLEFT",0,0)
    show(self.layoutButton,nil,nil,220)
    show(self.gridCheck,20,85) show(self.snapCheck,20,120)
    snapArea(self.gridCheck,130) snapArea(self.snapCheck,230)
    self.advancedCheck:Show()
    self.advancedCheck:SetChecked(not self.simpleView)
    local slider=self.gridSlider
    local enabled=self.grid:IsShown()
    local step=self.cell==16 and 1 or self.cell==64 and 3 or 2
    if slider:GetValue()~=step then
        slider.syncing=true
        slider:SetValue(step)
        slider.syncing=nil
    end
    slider:EnableMouse(enabled and true or false)
    slider:SetAlpha(enabled and 1 or .45)
    slider:Show()
    self.gridValue:SetText(tostring(self.cell))
    self.gridValue:SetAlpha(enabled and 1 or .45)
    self.gridValue:Show()
    self.gridLess.dfBlocked=not enabled or step==1
    self.gridMore.dfBlocked=not enabled or step==3
    for _,b in ipairs({self.gridLess,self.gridMore}) do b:SetAlpha(b.dfBlocked and .4 or 1) b:Show() end
    for slot,i in ipairs(managerOrder) do
        local b=self.choices[i]
        show(b,20+235*math.mod(slot-1,2),160+32*math.floor((slot-1)/2))
        if available(self,i) then b:Enable() else b:Disable() end
        b:SetChecked((i==3 and self.party or i==4 and team or self.samples[i]) and true or false)
    end
    snapArea(self.choices[4],120)
    show(self.raidSize,377,195)
    local count=(team and self.raid or self.lastRaidSize or 20).." 人"
    self.raidSize.selectedValue=count
    DFUI.gui.SettingsSkin.ChoiceLabel(self.raidSize,DFUI.L(count))
    if available(self,4) then self.raidSize:Enable() else self.raidSize:Disable() end
    if self.paused then
        self.resumeMoves:SetLabel(self.paused.settings and DFUI.gui.EditPanelText("继续编辑") or DFUI.L("继续战斗前的调整"))
        show(self.resumeMoves,248,53) show(self.dropMoves,390,53)
    elseif self.party or team then self.previewLabel:Show() end
    local y=288
    local pet=self.choices[5]
    if available(self,5) then pet:Enable() else pet:Disable() end
    if not self.simpleView then
        show(pet,20,y)
        pet:SetChecked(self.samples[5] and true or false)
        for i,b in ipairs(self.extraChecks) do
            show(b,20+math.mod(i,2)*235,y+32*math.floor(i/2))
            b:SetChecked(self[b.optionKey] and true or false)
        end
        if self.skillCheck then
            local alerts=DFUI.SkillAlerts
            show(self.skillCheck,255,y+64)
            self.skillCheck:SetChecked(alerts.owner==self)
            if alerts.db then self.skillCheck:Enable() else self.skillCheck:Disable() end
        end
        y=y+96
    end
    self.optionsBorder:SetHeight(y-160+30)
    self.optionsBorder:Show()
    show(self.listToggle,24,y+3,166)
    show(self.stepUndo,204,y+3,102)
    self.stepUndo:SetEnabledDF(self.history[1]~=nil)
    show(self.previewButton,320,y+3,166)
    self.previewButton:SetHeight(32)
    self.previewButton:SetLabel(DFUI.L("隐藏编辑工具"))
    show(self.back,15,y+41,220) show(self.saveButton,275,y+41,220)
    -- Fit both captions after restoring the full button widths.
    self.back:SetLabel(DFUI.L("撤销所有变更"))
    self.saveButton:SetLabel(I.settingsOrigin and DFUI.L("保存并退出") or DFUI.L("保存"))
    self.tools:SetHeight(y+85)
    self:PlaceManager()
end

function E:BuildChoices(p)
    self.pick={}
    self.labels={}
    for i=1,5 do
        self.labels[i]=I:Text(p,"",16,0,90)
        local row={}
        self.pick[i]=row
        for j=1,4 do
            local col=j
            local b=I:Button(p,"",0,0,72,function() row.action(col) end)
            row[j]=b
        end
    end
    self.summary=I:Text(p,"",16,0,300,"note")
    self.decor=self:CheckBox(p,"显示装饰",16,0,140,function()
        local s=E:Checkpoint()
        E.prefs.Bars.showGryphoon=not E.prefs.Bars.showGryphoon
        E:Decoration() E:Complete(s)
    end)
end
function E:Controls(a,y,hidden,spec)
    local k=0
    local function line(label,options,index,fn)
        if hidden or spec and (a.grid or a.virtual and (label=="排列方向" or label=="每行人数" or label=="每列人数")) then return end
        k=k+1
        local row=E.pick[k]
        row.action=fn
        local w=math.floor(217/table.getn(options))
        E.labels[k]:SetText(DFUI.L(label)) show(E.labels[k],16,y+6)
        for j,v in ipairs(options) do
            local b=row[j]
            show(b,103+(j-1)*w,y,w-4) E:OptionText(b,v)
            DFUI.tools.ButtonRole(b,"subTab",j==index)
            I:Tint(b,j==index and I.goldTint or I.blueTint,j==index and .22 or .04)
        end
        y=y+33
    end
    local function hint(text)
        if hidden or spec and a.grid then return end
        E.summary:SetText(DFUI.L(text)) show(E.summary,16,y+2)
        y=y+27
    end
    local def={}
    if a.grid then
        local h=a.grid<=3
        local count=h and a.grid or 7-a.grid
        line("排列方向",{"横向","纵向"},h and 1 or 2,function(i) E:BarGrid(i==1 and count or 7-count) end)
        line(h and "行数" or "列数",h and {"1 行","2 行","3 行"} or {"1 列","2 列","3 列"},count,function(i) E:BarGrid(h and i or 7-i) end)
        hint(string.format(h and DFUI.L("共 12 个按钮，每行 %d 个") or DFUI.L("共 12 个按钮，每列 %d 个"),12/count))
    elseif a.party and self.single then
        line("选择队友",{"1","2","3","4"},a.party,function(i) E:Select(E.byId["PartyMemberFrame"..i]) end)
        if self.prefs.Mini.partyFrameScale then
            local pct=math.floor(self.prefs.Mini.partyFrameScale*100+.5)
            table.insert(def,{"partyScale","小队尺寸",70,130,pct,pct.."%",true})
        end
        hint("位置仅调整选中队友，尺寸应用到小队。")
    else
        local party=a.party or a.id=="DFUIPartyGrid"
        if party and self.byId.DFUIPartyGrid and DFUI.Tweaks:Own(51) then
            line("显示样式",{"头像","团队框体"},a.party and 1 or 2,function(i) E:PartyStyle(i==2) end)
        end
        if a.party then
            local list,h,gap=self:RowInfo()
            line("排列方向",{"纵向","横向"},gap and (h and 2 or 1),function(i) E:TeamStep("horizontal",i==2) end)
            if self.prefs.Mini.partyFrameScale and DFUI:GetTempDB("Mini","enabled")~=false then
                local n=math.floor(self.prefs.Mini.partyFrameScale*100+.5)
                table.insert(def,{"partyScale","框体尺寸",70,130,n,n.."%",true})
            end
            table.insert(def,{"partyGap","队友间距",0,80,gap or 8,gap or "自定义",true})
            hint(gap and "整队移动，玩家框体留在原位。" or "保留原位置。修改间距后才排齐。")
        elseif a.virtual then
            local db=self:TeamDB(a)
            if not party then
                local sizes={10,20,25,40}
                local idx
                for j,v in ipairs(sizes) do if self.raid==v then idx=j end end
                line("预览人数",{"10","20","25","40"},idx,function(i) E:ChooseRaid(sizes[i]) end)
            end
            local flow=1
            for i,s in ipairs(flows) do if s==db.flow then flow=i end end
            local h=flow>4
            line("排列方向",{"纵向","横向"},h and 2 or 1,function(i)
                E:TeamStep("flow",flows[math.mod(flow-1,4)+1+4*(i-1)])
            end)
            if not db.compact and not party then
                line(h and "每行人数" or "每列人数",{"-",db.rows..DFUI.L(" 人"),"+"},2,function(i)
                    E:TeamStep("rows",math.min(40,math.max(5,db.rows+5*(i-2))))
                end)
            end
            table.insert(def,{"width","成员宽度",48,160,db.width,nil,true})
            if not db.compact then table.insert(def,{"height","成员高度",12,64,db.height,nil,true}) end
            table.insert(def,{"gap","成员间距",0,10,db.gap,nil,true})
            local pct=math.floor(db.scale*100+.5)
            local step=math.floor(DFUI.defaults.Raid.scale[3][3]*100+.5)
            table.insert(def,{"scale","框体尺寸",50,200,pct,pct.."%",true,step})
            local why=self:TeamConflict(a,a)
            if why and why~=a.keep then
                line("空间不足",why=="屏幕边缘" and {"预览调整"} or {"预览调整","保留重叠"},nil,function(i)
                    if i==1 then E:FitTeam() else a.keep=why E:Refresh() end
                end)
                hint(why=="屏幕边缘" and "框体超出画面，请调整位置或大小。" or string.format(DFUI.L("挡住了%s。可试排或保留原位置。"),DFUI.L(why)))
            elseif db.compact then hint("紧凑模式固定高度 12、容量 40，隐藏资源条。")
            else hint(party and "自己和四位队友，宠物单独排列。" or "预览不改变团队编组。") end
        end
    end
    return y,def
end
function E:TeamTools(a,row)
    local db=self:TeamDB(a)
    local function change(k,v) E:TeamStep(k,v) E:Refresh() end
    local function toggle(k,label)
        row(DFUI.L(label).." · "..(db[k] and DFUI.L("开") or DFUI.L("关")),function() change(k,not db[k]) end)
    end
    if not self.inspector or not self.panelSpecs[a.id] then
        row(db.flow,function(d)
            for i,v in ipairs(flows) do
                if v==db.flow then change("flow",flows[math.mod(i+7+d,8)+1]) return end
            end
        end,true)
    end
    toggle("smartCenter","按满团居中")
    toggle("compact","紧凑模式")
    if a.id=="DFUIRaidFrame" then
        toggle("combineGroups","合并小队")
        local key=db.combineGroups and "sortBy" or "groupSortBy"
        local sorts=DFUI.defaults.Raid[key][3]
        local count=table.getn(sorts)
        row(DFUI.L(DFUI.defaults.Raid[key][7]).." · "..DFUI.L(db[key]),function(d)
            for i,v in ipairs(sorts) do
                if v==db[key] then change(key,sorts[math.mod(i-1+d+count,count)+1]) return end
            end
        end,true)
    end
    if a.id=="DFUIPartyGrid" or not db.combineGroups then toggle("headers","显示小队标题") end
    if a.id=="DFUIPartyGrid" then toggle("pets","小队宠物") end
end

function E:ApplyOptions(t)
    local scale=t.Mini.partyFrameScale
    if scale and self.prefs.Mini.partyFrameScale~=scale then
        for _,a in ipairs(self.items) do if a.party then
            a.f:SetScale(scale==self.basePrefs.Mini.partyFrameScale and a.originalScale or scale)
            self:Read(a)
        end end
    end
    self.prefs=self:CloneOptions(t)
    self:Decoration()
    for _,a in ipairs(self.items) do if a.virtual then self:UpdateTeam(a) end end
    self:MuteRoster()
end
function E:HasOptions(a)
    if not self.prefs then return end
    if (a.part or a.hudRoot) and DFUI.hudParts:Changed(a) then return true end
    if self:ChangedPanel(a) then return true end
    if a==self.gryphons or (a.id=="DFUI_MainBar" and not self.gryphons) then return self.prefs.Bars.showGryphoon~=self.basePrefs.Bars.showGryphoon end
    local raid,base=self.prefs.Raid,self.basePrefs.Raid
    local party=a.party or a.id=="DFUIPartyGrid"
    if party and (self.prefs.Mini.partyFrameScale~=self.basePrefs.Mini.partyFrameScale
        or raid.partyMode~=base.partyMode or raid.pets~=base.pets) then return true end
    if a.party and not self.single then
        for _,v in ipairs(self.items) do
            if v.party and v.dirty and (v.detached or math.abs(v.x-v.initial.x)>.001 or math.abs(v.y-v.initial.y)>.001) then return true end
        end
    end
    if a.virtual then
        if party then
            for _,k in ipairs(geometry) do
                if partyValue(self.meta,raid,k)~=partyValue(self.original,base,k) then return true end
            end
        else
            if raid.combineGroups~=base.combineGroups or raid.sortBy~=base.sortBy or raid.groupSortBy~=base.groupSortBy then return true end
            for _,k in ipairs(geometry) do if raid[k]~=base[k] then return true end end
        end
    end
end
function E:ResetOptions(a)
    local s=self:Checkpoint()
    local t=self:CloneOptions(self.prefs)
    local party=a.party or a.id=="DFUIPartyGrid"
    for _,v in ipairs(s.items) do
        local b=v.a
        if b==a or party and (b.party or b.id=="DFUIPartyGrid") then
            if self.meta.locks[b.id] or self.meta.links[b.id] or self.meta.group[b.id] then
                I:Say(string.format(DFUI.L("请先解除%s的锁定或跟随。"),DFUI.L(b.name))) return
            end
        end
    end
    if party then
        t.Mini=self.basePrefs.Mini
        for _,k in ipairs({"partyMode","pets","hideParty"}) do t.Raid[k]=self.basePrefs.Raid[k] end
        for _,k in ipairs(geometry) do
            override(self,k,partyValue(self.original,self.basePrefs.Raid,k),t.Raid[k])
        end
    elseif a.virtual then
        t.Raid.combineGroups,t.Raid.sortBy=self.basePrefs.Raid.combineGroups,self.basePrefs.Raid.sortBy
        t.Raid.groupSortBy=self.basePrefs.Raid.groupSortBy
        for _,k in ipairs(geometry) do
            if self.byId.DFUIPartyGrid then
                override(self,k,partyValue(self.meta,t.Raid,k),self.basePrefs.Raid[k])
            end
            t.Raid[k]=self.basePrefs.Raid[k]
        end
    elseif a==self.gryphons or (a.id=="DFUI_MainBar" and not self.gryphons) then t.Bars=self.basePrefs.Bars end
    if a.part or a.hudRoot then self.meta.parts[a.id]=self.original.parts[a.id] end
    if a.party and not self.single then
        for i=1,4 do
            local id="PartyMemberFrame"..i
            self.meta.parts[id]=self.original.parts[id]
        end
    end
    self:ChangedPanel(a,t)
    self:ApplyOptions(t)
    self:RestoreMembers(a,party)
    if a.prefix then self:RaiseStack(s,a) end
    if party then self:Party(true,true) end
    self:Complete(s)
end

-- Reuse a small pool of dashed outlines for the original footprint of a trial.
function E:TrialMarks(t)
    if self.outlines then for _,f in ipairs(self.outlines) do f:Hide() end end
    if not t or t.kind=="load" then return end
    self.outlines=self.outlines or {}
    local n=0
    for _,v in ipairs(t.before.items) do
        local a=v.a
        if (v.x~=a.x or v.y~=a.y or v.w~=a.w or v.h~=a.h) and (a.box:IsShown() or a==self.selected) then
            n=n+1
            local f=self.outlines[n]
            if not f then
                f=CreateFrame("Frame",nil,self.view)
                self.outlines[n]=f
                f:SetFrameLevel(112) f:EnableMouse(false)
                f.dashes={}
                for j=1,32 do
                    local r=f:CreateTexture(nil,"OVERLAY")
                    r:SetTexture(1,.87,.52,.75)
                    f.dashes[j]=r
                end
            end
            at(f,v.x,v.y) f:SetWidth(v.w) f:SetHeight(v.h)
            for j,r in ipairs(f.dashes) do
                local vertical=j>16
                local side=math.mod(math.floor((j-1)/8),2)
                local amount=math.mod(j-1,8)/8
                r:SetWidth(vertical and 1 or v.w/13)
                r:SetHeight(vertical and v.h/13 or 1)
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT",f,"TOPLEFT",v.w*(vertical and side or amount),-v.h*(vertical and amount or side))
            end
            f:Show()
        end
    end
end
end

-- Context inspector. Both data files are loaded before the first editor open.
-- A cached TOC without them keeps the original context and shortcuts.
do
local I=DFUI.Interaction
local E=I.editor
local function L(key) return DFUI.gui.EditPanelText(key) end
local function plateReady()
    local c=DFUI_PlatesCharacter
    local g=DFUI.gui
    return c and not c.pendingStyle and not c.pendingScene and g.Base and g.Base.OpenConfig
        and (g.Base.enableWorkspace or g.Base.workspace and g.Base.workspace.v2)
        and not g.Workspace.review and g.Settings:CanEditPlate(g.Settings.entries["full.nameplates.width"])
        and (not g.Workspace.draft or DFUI.Plates:SceneCurrent(g.Workspace.draft))
end
function E:CanEditPlateSample()
    return plateReady()
end
function E:BeginEditPanels()
    if not self.inspector then return end
    self.panelBase,self.panelSamples,self.panelSpecs={},{},{}
    self.prefs.panel,self.basePrefs.panel={},{}
    local g=DFUI.gui
    local plate=g.Settings.entries["full.nameplates.width"] and plateReady()
    if plate then self.plateOrigin=g.Workspace.draft end
    for name,spec in pairs(g.EditPanels) do
        local available=true
        for _,row in ipairs(spec.rows) do
            for _,id in ipairs(row.keys) do
                local r=g.Settings.entries[id]
                if r and r.field then
                    if plate then
                        local config=(self.plateOrigin or DFUI.Plates.active).config
                        self.panelBase[id]=config[r.field.def.key]
                    end
                elseif r then self.panelBase[id]=DFUI:GetTempDB(r.m,r.k) end
                if self.panelBase[id]==nil then available=false end
            end
        end
        if available then self.panelSpecs[name]=spec end
    end
    -- These objects have their own position rules. The list selects an
    -- inert sample, without registering a mover or querying native anchors.
    local function sample(id,name,frame,category)
        if not E.panelSpecs[id] then return end
        local a={id=id,name=L(name),panelOnly=true,f=frame,x=0,y=0,w=0,h=0,category=category}
        table.insert(E.panelSamples,a)
        return a
    end
    self.gryphons=sample("DFUI_GryphonContainer","狮鹫",DFUI_GryphonContainer,3)
    self.comboSample=sample("DFUI_ComboPoints","连击点",DFUI_ComboPoints,3)
    sample("InventorySample","背包窗口")
    -- 固定位置直接用通用拖动、坐标和缩放控件，只有跟随模式需要光标偏移。
    local tip=self.panelSpecs.DFUITooltipAnchor
    if tip and not DFUI:GetTempDB("Tooltip","toolTipMouse") then
        self.panelSpecs.DFUITooltipAnchor={page=tip.page,rows={},fixedTooltip=true}
    end
    if plate then self.plateSample=sample("PlateSample","姓名板样例",g.EditPanels.PlateSample) end
end
-- Both wings edit the same offsets relative to the bar. Never register a
-- second absolute anchor or create an independent frame-position record.
local wingOffsets={"Bars.gryphoonX","Bars.gryphoonY"}
local function wingBox(side)
    local b=I:Box(E.view)
    local function selectWing()
        if not E.gryphons or E.clean or E.drag or E.slide or E.trial or I:Busy() then return end
        E:Select(E.gryphons)
        return E.panelOwner==E.gryphons
    end
    b:SetScript("OnMouseDown",function()
        if arg1~="LeftButton" or not selectWing() then return end
        local mx,my=GetCursorPosition()
        E.drag={wing=side,before=E:Checkpoint(),mx=mx,my=my,
            x=E:PanelValue(E.gryphons,wingOffsets[1]),y=E:PanelValue(E.gryphons,wingOffsets[2])}
    end)
    b:SetScript("OnMouseUp",function()
        if arg1=="LeftButton" and E.drag and E.drag.wing==side then E:Drag() E:EndDrag(false) end
    end)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel",function()
        local delta=arg1
        if selectWing() then E:StepPanel(E.gryphons,{"Bars.gryphoonScale"},delta) end
    end)
    return b
end
function E:DragGryphons(s)
    local mx,my=GetCursorPosition()
    if s.lastX==mx and s.lastY==my then return end
    s.lastX,s.lastY=mx,my
    local dx,dy=(mx-s.mx)*self.cursor*s.wing,(my-s.my)*self.cursor
    if not s.moved and dx*dx+dy*dy<9*self.pixel*self.pixel then return end
    s.moved=true
    for i,id in ipairs(wingOffsets) do
        local old=i==1 and s.x or s.y
        local delta=math.floor((i==1 and dx or dy)+.5)
        local v=self:NextPanelValue(E:PanelEntry(id),old,delta) or old
        if v==self.panelBase[id] then self.prefs.panel[id]=nil else self.prefs.panel[id]=v end
    end
    self.quick:Hide()
    self:DrawGryphons()
end
function E:DrawGryphons()
    local a=self.gryphons
    if not a or not DFUI.actionBarFrame or not DFUI_LeftGryphon or not DFUI_RightGryphon then
        if self.wingBoxes then for _,b in ipairs(self.wingBoxes) do b:Hide() end end
        if self.wingDraft then
            local d=DFUI.tempDB.Bars
            DFUI:LayoutGryphons(d.gryphoonScale,d.gryphoonX,d.gryphoonY,d.gryphoonAlpha)
            self.wingDraft=nil
        end
        return
    end
    local scale=self:PanelValue(a,"Bars.gryphoonScale")
    local x,y=self:PanelValue(a,wingOffsets[1]),self:PanelValue(a,wingOffsets[2])
    local alpha=self:PanelValue(a,"Bars.gryphoonAlpha")
    local draft=self:ChangedPanel(a) or self.rangePreview and self.rangePreview.owner==a
    if self.wingDraft or draft then
        DFUI:LayoutGryphons(scale,x,y,alpha)
        self.wingDraft=draft
    end
    if not self.wingBoxes then self.wingBoxes={wingBox(-1),wingBox(1)} end
    local size=180*scale
    for i,b in ipairs(self.wingBoxes) do
        if self.clean or not self.prefs.Bars.showGryphoon or not DFUI_LeftGryphon:IsShown()
            or DFUI.hudBars and DFUI.hudBars.main.hidden then b:Hide()
        else
            local active=self.panelSample==a
            b:SetWidth(.64*size) b:SetHeight(.77*size)
            b:ClearAllPoints()
            b:SetPoint("CENTER",DFUI.actionBarFrame,i==1 and "LEFT" or "RIGHT",(i==1 and -1 or 1)*(x+size/2),y+.055*size)
            b:SetFrameLevel(active and 81 or 79)
            I:Tint(b,active and I.goldTint or I.blueTint,active and .15 or .055)
            b:Show()
        end
    end
end
function E:PreviewLayout(restore)
    if not restore and self.meta and self.panelBase then DFUI.hudParts:RefreshOptions(self.meta.parts) end
    self:DrawGryphons()
    if not self.panelBase then DFUI.hudParts:Draw() return end
    local auras,text
    local function include(id,v)
        local r=E:PanelEntry(id)
        if not r then return end
        if r.m=="Auras" and not string.find(r.k,"^buffBar") then
            auras=auras or {}
            auras[r.k]=v
        elseif DFUI.PreviewUnitText and DFUI.PreviewUnitText[r.m] and DFUI.PreviewUnitText[r.m][r.k] then
            text=text or {}
            text[id]=v
        end
    end
    if not restore then
        for id,v in pairs(self.prefs.panel) do include(id,v) end
        if self.rangePreview then include(self.rangePreview.id,self.rangePreview.current) end
    end
    if DFUI.PreviewAuraLayout then DFUI:PreviewAuraLayout(auras) end
    local function paint(id,value)
        local r=E:PanelEntry(id)
        DFUI.PreviewUnitText[r.m][r.k](value or DFUI:GetTempDB(r.m,r.k))
    end
    if self.textDraft then
        for id in pairs(self.textDraft) do if not text or not text[id] then paint(id) end end
    end
    if text then
        for id,value in pairs(text) do
            if not self.textDraft or self.textDraft[id]~=value then paint(id,value) end
        end
    end
    self.textDraft=text
    self:DrawPlateSample(restore)
    if not restore then DFUI.hudParts:Draw() end
end
function E:FinishEditPanels()
    self.rangePreview,self.gryphons,self.comboSample,self.childOrigin=nil,nil,nil,nil
    self:PreviewLayout(true)
    self.panelSamples,self.panelSample,self.panelOwner=nil,nil,nil
    self.plateSample,self.fromPlate=nil,nil
    self.panelBase,self.panelSpecs,self.plateOrigin,self.hudFields=nil,nil,nil,nil
    if self.inspector then
        self.inspector.owner,self.inspector.spec,self.inspector.sections=nil,nil,nil
        self.inspector.scene.canvas:SetScript("OnUpdate",nil)
        self.inspector.scene.profile,self.inspector.scene.styleOverride=nil,nil
        self.inspector:Hide()
    end
    if self.prefs then self.prefs.panel=nil end
    if self.basePrefs then self.basePrefs.panel=nil end
end
function E:ChangedPanel(a,reset)
    local spec=self.panelSpecs and self.panelSpecs[a.id]
    if not spec then return end
    for _,row in ipairs(spec.rows) do
        for _,id in ipairs(row.keys) do
            local r=self:PanelEntry(id)
            local key=r.colorID or r.switch or id
            if self.prefs.panel[key]~=nil then
                if not reset then return true end
                reset.panel[key]=nil
            end
        end
    end
end
function E:OpenPanelPage(page)
    local a=self.panelOwner
    local base=DFUI.gui.Base
    if not a or not base or not base.OpenConfig or I:Busy() or self.slide or self.drag then return end
    local w=base.workspace
    local target=page and w and w.HUDTarget and w:HUDTarget(page)
    if target and self:FocusSetting(target,page) then return end
    if self.paused then I:Say(L("请先继续或放弃上次调整。")) return end
    self:Pause()
    if self.paused then self.paused.settings=true end
    -- A direct link back to its owner should keep the user's search, tab
    -- and scroll position. Opening a different object still uses its page.
    if page or not I.settingsOrigin or I.settingsOrigin.frameID~=a.id then
        I.settingsOrigin={base=base,panelPage=page or self.panelSpecs[a.id].page}
    end
    I:Close()
end

local function fieldSpec(r)
    if r.colorID then return "slider",r.range end
    if r.hud then return r.choices and "dropdown" or "slider",r.choices or r.range end
    if r.field then
        local d=r.field.def
        return d.kind,d.spec
    end
    if r.id=="Assist.targetArrowStyle" then
        local names={}
        for _,v in ipairs(DFUI.Assist.TargetArrowStyles) do table.insert(names,v.name) end
        return "dropdown",names
    end
    local d=DFUI.defaults[r.m][r.k]
    return d[2] or (type(d[1])=="boolean" and "checkbox"),d[3]
end
function E:NextPanelValue(r,v,dir)
    if v==nil or r.widget and r.widget.dfExternal or DFUI.gui.Settings:Conflict(r) then return end
    local kind,spec=fieldSpec(r)
    if r.id=="Assist.targetArrowStyle" then v=DFUI.Assist.ResolveTargetArrowStyle(v) end
    if kind=="checkbox" or kind=="boolean" then
        if v~=(dir>0) then return dir>0 end
        return
    end
    if kind=="dropdown" or kind=="choice" then
        local n=table.getn(spec)
        for i,value in ipairs(spec) do
            if v==value then return spec[1+math.mod(i-1+dir+n,n)] end
        end
    elseif kind=="slider" or kind=="number" then
        local step=spec[3] or 1
        local n=math.floor((v-spec[1])/step+.5)+dir
        local value=math.min(spec[2],math.max(spec[1],spec[1]+step*n))
        value=math.floor(value*100000+.5)/100000
        if math.abs(value-v)>.000001 then return value end
    end
end
function E:PanelEdits(edits)
    for id,v in pairs(self.prefs.panel or {}) do
        local r=E:PanelEntry(id)
        if not r then return end
        if r.meter then
            local w=r.meter
            if DFUI.Meter.windows[w.id]~=w or w.cfg~=r.cfg or w.cfg[r.k]~=self.panelBase[id]
                or type(v)~="number" or v<r.range[1] or v>r.range[2] or v~=math.floor(v) then return end
        elseif not r.field then
            local old=self.panelBase[id]
            if DFUI:GetTempDB(r.m,r.k)~=old or not DFUI.Tweaks:CheckValue(r.m,r.k,v)
                or r.widget and r.widget.dfExternal or DFUI.gui.Settings:Conflict(r) then return end
            table.insert(edits,{r.m,r.k,v,old})
        end
    end
    return true
end
function E:SavePanelDraft(plate,edits)
    if not self.inspector then return end
    local settings=DFUI.gui.Settings
    for _,v in ipairs(edits) do
        local id=v[1].."."..v[2]
        if self.panelBase[id]~=nil then
            -- Mark personal choices only after every callback and layout check succeeded.
            if settings.TrackGlobalLook and not DFUI.gui.Workspace.SameSnapshot(v[3],v[4]) then
                settings:TrackGlobalLook(v[1],v[2])
            end
            local ok,err=pcall(settings.Sync,settings,settings.entries[id])
            if not ok then DFUI:ReportError(id,err) end
        end
    end
    if plate then
        -- The full renderer owns application and its own history. Hand over
        -- the validated plan only after every layout check has succeeded.
        DFUI.gui.Workspace.draft=plate.rows[1] and plate or nil
        I.settingsOrigin={base=DFUI.gui.Base,panelPage="full.nameplates.width",panelReview=true}
    end
end
function E:PanelPlateDraft()
    local plan
    for id,v in pairs(self.prefs.panel or {}) do
        local r=E:PanelEntry(id)
        if r.field then
            if not plateReady() or DFUI.gui.Workspace.draft~=self.plateOrigin
                or (self.plateOrigin or DFUI.Plates.active).config[r.field.def.key]~=self.panelBase[id] then return end
            local raw=tostring(v)
            if type(v)=="boolean" then raw=v and "1" or "0" end
            plan=DFUI.Plates:DraftEdit(plan or self.plateOrigin,r.field,raw)
            if not plan then return end
        end
    end
    return plan,true
end

-- Separate composition, as in the installer. Only override modules used by
-- this object. A panel never swaps tempDB or invokes a live preview callback.
local function samplePrerequisite(scene,db,kind,mode)
    local key=scene.editKey
    -- All writes below must land on a private module overlay. Only overlay
    -- tables owned by the inspected object are available via rawget.
    if kind=="Unit" and mode==9 and key~="combatGlow" and not db.Player.combatGlow then
        db.Player.combatGlow=true
        return "Player.combatGlow"
    elseif kind=="Unit" and rawget(db,"Auras") then
        local d,prefix=db.Auras,scene.units[mode]
        local page
        if not d.enabled then d.enabled=true page="Auras.enabled" end
        if prefix=="buffBar" then
            if d.buffBarMode~="Buff Bar" then
                d.buffBarMode="Buff Bar"
                page=page or "Auras.buffBarMode"
            end
            if not d.buffBarShowBuffs and not d.buffBarShowDebuffs then
                d.buffBarShowBuffs=true
                page=page or "Auras.buffBarShowBuffs"
            end
        else
            if prefix=="party" and not d.partyEnhanced and db.Mini.enabled then
                d.partyEnhanced=true
                page=page or "Auras.partyEnhanced"
            end
            if not d[prefix.."Buffs"] and not d[prefix.."Debuffs"] then
                d[prefix.."Buffs"]=true
                page=page or "Auras."..prefix.."Buffs"
            end
        end
        return page
    elseif kind=="Unit" and key=="focusDebuffSize" and not db.Focus.focusShowDebuffs then
        db.Focus.focusShowDebuffs=true
        return "Focus.focusShowDebuffs"
    elseif kind=="Cast" then
        if key=="timeX" and not db.Cast.showTime then
            db.Cast.showTime=true
            return "Cast.showTime"
        elseif (key=="spellX" or key=="textAlign" or key=="fontSize" or key=="fontY") and not db.Cast.showSpell then
            db.Cast.showSpell=true
            return "Cast.showSpell"
        end
    elseif kind=="Raid" then
        local d=db.Raid
        local page
        if key=="trackSize" then
            if not d.tracking then d.tracking=true page="Raid.tracking" end
            if d.compact then d.compact=false page=page or "Raid.compact" end
            -- The live aura area reserves 11 units above three rows of
            -- indicators and at least five below them (Raid:Plan).
            local bottom=not d.hidePower and d.powerSide=="底部" and d.powerSize+1 or 5
            local minimum=math.max(32,11+d.trackSize*3+math.max(5,bottom))
            if d.height<minimum then d.height=minimum page=page or "Raid.height" end
        elseif key=="powerSize" or key=="powerSide" then
            if d.compact then d.compact=false page="Raid.compact" end
            if d.hidePower then d.hidePower=false page=page or "Raid.hidePower" end
        elseif d.compact and (key=="rows" or key=="height") then
            d.compact=false page="Raid.compact"
        end
        return page
    elseif kind=="Plate" then
        local d=db.full
        if key=="zoomBonus" and not d.targetZoom then
            d.targetZoom=true
            return "full.nameplates.targetzoom"
        elseif key=="castHeight" and not d.castbar then
            d.castbar=true
            return "full.nameplates.showcastbar"
        elseif key and (string.find(key,"^debuff") or key=="dynamicTimer" or key=="timerSize") then
            local page
            if not d.showDebuffs then d.showDebuffs=true page="full.nameplates.showdebuffs" end
            if (key=="dynamicTimer" or key=="timerSize") and not d.debuffTimers then
                d.debuffTimers=true page=page or "full.appearance.cd.debuffs"
            end
            return page
        end
    end
end
-- Tall action bars need an overview and a readable detail. Keep the
-- complete grid at left. Redraw the first two rows from the same inert
-- composition so icons, spacing and opacity follow the unsaved draft.
local function barDetail(scene,mode,grid,scale,fraction)
    local d=scene.draw
    d.fitBlock(0,0,-102,0,74,102,scale)
    local nt,nf=scene.nt,scene.nf
    scene:Bars(mode)
    local gap=scene.profile.Bars[scene.bars[mode].."Spacing"]
    local cutoff=(grid.rows/2-2)*(36+gap)
    local function crop(pool,first,last)
        for i=first,last do
            local v=pool[i]
            if v.previewY-v.previewH/2<cutoff then v:Hide() end
        end
    end
    crop(scene.textures,nt+1,scene.nt)
    crop(scene.texts,nf+1,scene.nf)
    local room=.65+.35*fraction
    d.fitBlock(nt,nf,84,0,116*room,102*room,scale)
    -- Dim the samples without dimming their explanation.
    local alpha=scene.canvas:GetAlpha()
    scene.canvas:SetAlpha(1)
    for i=1,scene.nt do
        local v=scene.textures[i]
        v:SetAlpha(v:GetAlpha()*alpha)
    end
    for i=1,scene.nf do
        local v=scene.texts[i]
        v:SetAlpha(v:GetAlpha()*alpha)
    end
    d.box(-57,49,1,98,.5,.5,.5,.5)
    d.text("局部放大",-48,10,70,20,12,nil,"LEFT",""):SetTextColor(unpack(DFUI.Typography.gold))
end
local function panelProfile(a,spec)
    local db=setmetatable({},{__index=DFUI.tempDB})
    for _,row in ipairs(spec.rows) do
        for _,id in ipairs(row.keys) do
            local r=E:PanelEntry(id)
            if not rawget(db,r.m) then
                local src=DFUI.tempDB[r.m]
                if r.field then src=(E.plateOrigin or DFUI.Plates.active).config end
                db[r.m]=setmetatable({},{__index=src})
            end
            if r.colorID then
                if not rawget(db[r.m],r.k) then db[r.m][r.k]={} end
                db[r.m][r.k][r.channel]=E:PanelValue(a,id)/255
            else
                db[r.m][r.field and r.field.def.key or r.k]=E:PanelValue(a,id)
            end
        end
    end
    if rawget(db,"Bars") then
        local count="HUD."..a.id..".buttons"
        if E.hudFields[count] then db.Bars.hudButtons=E:PanelValue(a,count) end
    end
    if spec.kind=="Unit" and a.id~="PetFrame" then
        db.hudPortrait=DFUI.hudParts:ClassIcon(a.id,a.id~="DFUIFocusFrame" and DFUI.tempDB.Player.classPortrait)
    end
    if a.combo then db.ComboPoints.hudGap=E:PanelValue(a,"HUD."..a.id..".gap") end
    return db
end

-- Nameplates follow their units horizontally. A drag adjusts the native
-- vertical offset, and the wheel steps the existing plate width.
local plateY="full.nameplates.vertical_offset"
local function plateBox(scene)
    local b=I:Box(scene.panel)
    b:SetFrameLevel(100)
    b.label=I:Text(b,E.plateSample.name,0,0,176,"note",nil,"CENTER")
    b.label:ClearAllPoints()
    b.label:SetPoint("TOP",b,"BOTTOM",0,-2)
    local function selectPlate()
        if not E.plateSample or E.clean or E.drag or E.slide or E.rangePreview or E.trial or I:Busy() then return end
        if E.panelOwner~=E.plateSample then E:Select(E.plateSample) end
        return E.panelOwner==E.plateSample
    end
    b:SetScript("OnMouseDown",function()
        if arg1~="LeftButton" or not selectPlate() then return end
        local _,my=GetCursorPosition()
        E.drag={plate=true,before=E:Checkpoint(),my=my,y=E:PanelValue(E.plateSample,plateY)}
    end)
    b:SetScript("OnMouseUp",function()
        if arg1=="LeftButton" and E.drag and E.drag.plate then E:Drag() E:EndDrag(false) end
    end)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel",function()
        local delta=arg1
        if selectPlate() then E:StepPanel(E.plateSample,{"full.nameplates.width"},delta) end
    end)
    return b
end
function E:DragPlate(s)
    local _,my=GetCursorPosition()
    local host=self.platePreview.panel
    local dy=(my-s.my)*self.cursor
    if not s.moved and math.abs(dy)<3*self.pixel then return end
    s.moved=true
    local delta=math.floor(dy/host:GetScale()+.5)
    if delta==s.delta then return end
    s.delta=delta
    local v=self:NextPanelValue(self:PanelEntry(plateY),s.y,delta) or s.y
    if v==self.panelBase[plateY] then self.prefs.panel[plateY]=nil else self.prefs.panel[plateY]=v end
    self.panelKey="verticalOffset"
    self.quick:Hide()
    host:ClearAllPoints()
    host:SetPoint("CENTER",UIParent,"CENTER",0,v)
end

-- The scene and the inspector read the same uncommitted plate fields.
-- Keep this sample out of the live unit scan and the frame position registry.
function E:DrawPlateSample(restore)
    local a,owner,scene=self.plateSample,self.panelSample,self.platePreview
    if scene and scene.profile then DFUI.gui.PresetView:Clear(scene) end
    if restore or self.clean or self.trial or not a or not owner or
        (owner~=a and (owner.id~="TargetArrow" or not self.fromPlate and owner.live and owner.live())) then
        if scene then scene.panel:Hide() end
        return
    end
    if not scene then
        local host=CreateFrame("Frame",nil,self.view)
        host:SetFrameLevel(95)
        host:SetWidth(1) host:SetHeight(1)
        scene=DFUI.gui.Samples:NewComposition(host)
        scene.canvas:SetAllPoints(host)
        scene.hudPlate=true
        scene.box=plateBox(scene)
        self.platePreview=scene
    end
    local spec=self.panelSpecs[a.id]
    local db=panelProfile(a,spec)
    local mode=self.panelKey=="inactiveAlpha" and 3 or spec.mode
    scene.profile,scene.styleOverride,scene.editKey,scene.mode=db,db.full,self.panelKey,mode
    samplePrerequisite(scene,db,"Plate",mode)
    local k=db.Nameplates.matchScale and 1 or 1/UIParent:GetScale()
    local y=db.full.verticalOffset
    scene.panel:SetScale(k)
    scene.panel:ClearAllPoints()
    scene.panel:SetPoint("CENTER",UIParent,"CENTER",0,y)
    scene.panel:Show()
    scene.canvas:SetAlpha(1)
    scene:Plate(mode)
    local w,h,x,cy=scene.draw.bounds(0,0)
    local top=cy+h/2
    scene.arrowY=(scene.classicGeometry and scene.classicGeometry.highest or top)*k
    a.x,a.y=self.sw/2+(x-w/2)*k,self.sh/2-(y+top)*k
    a.w,a.h=w*k,h*k
    local b=scene.box
    b:ClearAllPoints()
    b:SetWidth(w+6) b:SetHeight(h+6)
    b:SetPoint("CENTER",scene.canvas,"CENTER",x,cy)
    I:Tint(b,owner==a and I.goldTint or I.blueTint,.08)
end

local function preview(scene,a,spec)
    DFUI.gui.PresetView:Clear(scene)
    scene.canvas:SetScript("OnUpdate",nil)
    scene.canvas:SetAlpha(1)
    if spec.kind=="HUD" then return DFUI.hudParts:Preview(scene,a) end
    local db=panelProfile(a,spec)
    local kind,mode=spec.kind,spec.mode
    if a.id=="PlayerFrame" and (E.panelKey=="combatGlow" or E.panelKey=="glowAlpha" or E.panelKey=="glowSpeed") then
        mode=9
    end
    local _,class=UnitClass("player")
    scene.actorClass=class
    scene.profile,scene.kind,scene.mode,scene.editKey=db,kind,mode,E.panelKey
    local d,scale=scene.draw,1
    if kind=="Raid" and a.virtual then
        db.Raid=E:TeamDB(a)
        for id,v in pairs(E.prefs.panel) do
            local r=E:PanelEntry(id)
            if r.m=="Raid" then db.Raid[r.k]=v end
        end
    end
    local prerequisite=samplePrerequisite(scene,db,kind,mode)
    if kind=="BagButtons" then
        if not db.Bags.showBags then prerequisite="Bags.showBags" end
        scene:BagButtons(db.Bags,0,0,1)
    elseif kind=="Xprep" and mode==5 then
        -- The shared static Xprep scene contains only the experience bar.
        local x,art=db.Xprep,DFUI.XprepArt
        local w,h,size=x.repBarWidth,x.repBarHeight,x.repBarTextSize
        local half,eh,top=art.Layout(w,h)
        scene.canvas:SetAlpha(x.repBarAlpha)
        d.box(-w/2,0,w,h,.1,.1,.1,x.bgAlpha,"BACKGROUND")
        d.tile(-w/2,0,w*.36,h,art.fill,"BORDER"):SetVertexColor(.14,.67,.43)
        for i=1,2 do
            local t=d.tile(i==1 and -half or 0,top,half,eh,art.edge,"OVERLAY")
            art.Border(t,i==2)
            d.tint(t,x.xprepColor,x.xprepDarkMode)
        end
        d.text("4320 / 12000",-w/2,(size+4-h)/2,w,size+4,size,DFUI.env.GetFontPath(x.barFont))
    else
        if kind=="Plate" then
            scene.styleOverride=db.full
            if E.panelKey=="inactiveAlpha" then mode=3 end
        elseif kind=="Bars" and mode==8 then
            db.Bars.showGryphoon=true
            if not E.prefs.Bars.showGryphoon then prerequisite="Bars.showGryphoon" end
        elseif kind=="Bars" and mode<=7 then
            db.Bars.showGryphoon=E.prefs.Bars.showGryphoon
            if mode==1 and E.gryphons then
                for _,line in ipairs(E.panelSpecs.DFUI_GryphonContainer.rows) do
                    local id=line.keys[1]
                    if not E:PanelEntry(id).hud then db.Bars[E:PanelEntry(id).k]=E:PanelValue(E.gryphons,id) end
                end
            end
            -- Pet and stance buttons are only 30 units tall. Keep their
            -- key labels visible instead of layering sample cooldowns on top.
            if mode==6 or mode==7 then db.Cooldowns={enabled=false} end
            scene.canvas:SetAlpha(db.Bars[scene.bars[mode].."Alpha"])
        elseif kind=="Map" then
            scene.canvas:SetAlpha(db.Map.mapAlpha)
            if a.id=="MinimapTopPanel" and not db.Map.showTopPanel then
                db.Map.showTopPanel=true
                prerequisite="Map.showTopPanel"
            end
        elseif kind=="Xprep" then
            local x=db.Xprep
            if not x.showXpBar then prerequisite="Xprep.showXpBar" end
            x.showXpBar=true
            if E.panelKey=="xpBarTextSize" and not x.showXpText then
                x.showXpText=true
                prerequisite=prerequisite or "Xprep.showXpText"
            end
            if x.hoverXP then mode=2 end
        elseif kind=="Bags" then scale=.32*db.Bags.inventoryScale
        elseif kind=="Loot" then scale=.28*db.Loot.scale end
        scene[kind](scene,mode)
        if kind=="Bars" and mode==9 then
            d.box(-85,-db.ComboPoints.yOffset,170,2,1,.8,.3,1)
        end
    end
    if kind=="Plate" then
        -- Reference the original anchor so centering the composition does
        -- not cancel out a vertical offset. Include a larger timer example
        -- when the normal debuff icon is too small to show dynamic sizing.
        local w=d.bounds(0,0)
        d.box(-w/2-15,-db.full.verticalOffset,12,1,1,.8,.3,1)
        if scene.editKey=="dynamicTimer" or scene.editKey=="timerSize" then
            d.fitBlock(0,0,-25,0,246,104,1)
            d.tile(103,20,40,40,"Interface\\Icons\\Spell_Shadow_ShadowWordPain")
            DFUI_Libs.libnameplate:Timer(d.text("",103,20,40,40,db.full.timerSize),8,db.full,40)
            return prerequisite
        end
    end
    -- Reserve enough space for the largest permitted scale. Auto-fitting
    -- every size to the same rectangle made adjacent steps look identical.
    local fraction=1
    if kind=="Unit" and mode~=5 or kind=="Bars" and mode~=8 or kind=="Raid" then
        local r=DFUI.gui.Settings.entries[kind=="Raid" and "Raid.scale" or spec.page]
        scale=db[r.m][r.k]
        fraction=math.min(1,scale/DFUI.defaults[r.m][r.k][3][2])
    end
    if kind=="Bars" and mode<=7 then
        local grid=mode<=5 and DFUI.BarLayouts[db.Bars[scene.bars[mode].."Grid"]]
        if grid and mode>1 and grid.rows>=6 then
            barDetail(scene,mode,grid,scale,fraction)
            return prerequisite
        end
        -- Reserve some headroom without shrinking ordinary bars to half
        -- the available width at the default setting.
        fraction=.5+.5*fraction
    end
    d.fitBlock(0,0,0,0,296*fraction,104*fraction,scale)
    return prerequisite
end

-- Keep the full descriptions in settings and in the row tooltips.
local shortLabels={
    ["减益图标大小与位置"]="减益图标",
    ["团队标记大小与位置"]="团队标记",
    ["目标放大与非目标透明度"]="放大与淡化",
}
local visible=7
local tabs={"基础","外观","排列","文字","锚点"}
-- Classify stable setting IDs once. A grouped row and its individual
-- children always live in the same section, regardless of locale.
function E:EditTab(row)
    local k=string.lower(row.keys[1])
    local function has(pattern) return string.find(k,pattern) end
    if row.keys[2] and (has("^micro%.") or has("^xprep%.") or has("^bags%.")) then return "基础" end
    if has("colour") or has("color") or has("buffs$") or has("showbuttons$") or has("uicombatalert$") or has("uitargetarrow$") then return "外观" end
    if has("font") or has("dynamicsize") or has("text") or has("percent") or has("timer") or has("namesize")
        or has("healthsize") or has("hotkey") or has("macro") or has("showtime")
        or has("showspell") or has("reagentcount") then return "文字" end
    if has("spacing") or has("%.per$") or has("perrow") or has("layout") or has("grid$") or has("flow$")
        or has("gap$") or has("limit$") or has("count$") or has("buttons$") or has("rows$")
        or has("aurax$") or has("aurasize$") or has("debuffsize$") or has("raidicon")
        or has("direction") or has("headerbelow") or has("powerside") or has("grow") then return "排列" end
    if has("shadow$") or has("playerarrow$") or has("togglebags$") then return "外观" end
    if has("alpha") or has("opacity") or has("show") or has("hide") or has("glow") or has("portrait")
        or has("visibility") or has("empty") or has("style") or has("hover") or has("fade")
        or has("square") or has("darkmode") or has("bg$") or has("gryphoon$") then return "外观" end
    return "基础"
end
function E:SetEditTab(name)
    local p=self.inspector
    if not p or not p:IsShown() or not p.sections or not p.sections[name] or name==p.tab
        or I:Busy() or self.drag or self.slide then return end
    if self.rangePreview then self.rangePreview.cancelRange() end
    I:Blur()
    p.tab,p.offset,p.open,self.panelKey=name,0,nil,nil
    self:Refresh()
end
-- Resolve after Start has collected live frames and built the child panels.
-- Only a missing component requests a fallback. Busy/locked states never
-- bypass the editor guard or change a saved lock.
function E:FocusSetting(panel,key)
    local a=E.byId[panel]
    if not a then
        for _,v in ipairs(E.panelSamples or {}) do if v.id==panel then a=v break end end
    end
    local spec=a and E.panelSpecs and E.panelSpecs[panel]
    local line,entry,match
    if spec and spec.fixedTooltip and (key=="Tooltip.toolTipX" or key=="Tooltip.toolTipY") then key=nil end
    if spec and key then
        for i,row in ipairs(spec.rows) do
            for j,id in ipairs(row.keys) do
                local r=E:PanelEntry(id)
                if id==key or r.colorID==key or r.switch==key then
                    line,entry,match=row,r,id
                    break
                end
            end
            if line then break end
        end
    end
    if not spec or key and not line and key~="Bars.showGryphoon" then return false end
    E:Select(a)
    if not a.panelOnly then
        if E.selected~=a then return false end
        if E.meta.locks[a.id] then return a end
    end
    if line and E.panelOwner==a then
        local p=E.inspector
        p.open=line.keys[2] and line or nil
        p.tab,p.reveal,p.offset=E:EditTab(line),match,0
        E.panelKey=entry.field and entry.field.def.key or entry.k
        E:Refresh()
    end
    return a
end
function I:OpenSetting(panel,key)
    if self.mode then self:Say("请先保存或取消当前更改。") return end
    self:Open("editor")
    if self.mode~=E then return end
    local a=E:FocusSetting(panel,key)
    if not a then
        -- Start may have resumed a draft parked by "Open settings".
        if not E.paused then
            E:Pause()
            if E.paused then E.paused.settings=true end
        end
        self:Close()
        return false
    end
    if self.settingsOrigin then self.settingsOrigin.frameID=a.id end
    return a
end
local function scroll(delta)
    local p=E.inspector
    if not p.lines or I:Busy() or E.slide or E.rangePreview or E.drag then return end
    local offset=math.max(0,math.min(p.offset+delta,table.getn(p.lines)-p.capacity))
    if offset==p.offset then return end
    p.offset=offset
    E:Context()
end
local function caption(r,v)
    if r.colorID then return tostring(v) end
    if r.choices then return L(r.labels[v]) end
    if r.k=="rangeAlpha" then return v.."%" end
    if r.meter then return tostring(v)..(r.k=="alpha" and "%" or "") end
    if v==nil then return "-" end
    if type(v)=="boolean" then return L(v and "开" or "关") end
    local key=r.field and r.field.def.key or r.k
    if key=="zoomBonus" then return "+"..math.floor(v*100+.5).."%" end
    if type(v)=="number" and (string.find(key,"[Ss]cale$") or string.find(key,"[Aa]lpha$")
        or key=="dockOpacity" or key=="scaleZoom" or key=="alphaZoom") then
        return math.floor(v*100+.5).."%"
    end
    return DFUI.gui.Settings:DisplayValue(r.m,r.k,v) or tostring(v)
end
local function values(a,line)
    local texts,dirty={},false
    for _,id in ipairs(line.keys) do
        local r=E:PanelEntry(id)
        local v=E:PanelValue(a,id)
        if v~=E.panelBase[id] then dirty=true end
        table.insert(texts,caption(r,v))
    end
    if not texts[2] then return texts[1],dirty end
    if E:PanelEntry(line.keys[1]).colorID then
        return string.format("#%02X%02X%02X",tonumber(texts[1]),tonumber(texts[2]),tonumber(texts[3])),dirty
    end
    local name=line.data.name
    if name=="成员宽高" or name=="宽度与高度" then
        local n=table.getn(texts)
        return texts[n].." × "..texts[n-1],dirty
    end
    if name=="光环位置" then return texts[1]..", "..texts[2]..(texts[3]==L("开") and " →" or " ←"),dirty end
    if name=="排列与间距" then return texts[3].." / "..texts[2],dirty end
    if name=="资源条位置与厚度" then return texts[1].." "..texts[2],dirty end
    if name=="团队标记大小与位置" or name=="减益图标大小与位置" then
        return texts[3].." "..texts[4],dirty
    end
    if name=="宽高、字号与不透明度" then
        local n=table.getn(texts)
        return texts[n].." × "..texts[n-2],dirty
    end
    if name=="大小与文字位置" then return texts[5].." × "..texts[4],dirty end
    if name=="文字大小" then
        if texts[4] then
            local lo,hi=tonumber(texts[1]),tonumber(texts[1])
            for _,s in ipairs(texts) do
                if not tonumber(s) then return texts[1].." …",dirty end
                lo,hi=math.min(lo,tonumber(s)),math.max(hi,tonumber(s))
            end
            return lo==hi and texts[1] or lo.."–"..hi,dirty
        end
        return texts[2].." / "..texts[3],dirty
    end
    if name=="目标放大与非目标透明度" then return texts[2].." / "..texts[1],dirty end
    if name=="文字大小与位置" then return texts[1].." / Y "..texts[2],dirty end
    if name=="翻页按钮大小与位置" then
        return L(E:PanelValue(a,line.keys[2]) and "左侧" or "右侧").." "..texts[1],dirty
    end
    if name=="按钮文字大小与位置" then return texts[1].." / "..texts[4],dirty end
    if name=="大小、间距与不透明度" then return texts[2].." / "..texts[3],dirty end
    if name=="大小与不透明度" or name=="缩放按钮大小与位置" then
        return texts[2].." / "..texts[1],dirty
    end
    if not texts[3] then return table.concat(texts," / "),dirty end
    return texts[1].." …",dirty
end
local function describe(line,owner)
    if not E.panelOwner or not GameTooltip or not GameTooltip.AddLine then return end
    local side=E.quick:GetLeft() and E.quick:GetLeft()*E.quick:GetScale()>E.sw*.5
    GameTooltip:SetOwner(owner,side and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
    if line.keys[2] then GameTooltip:AddLine(L(line.data.name),1,.85,.5) end
    for _,id in ipairs(line.keys) do
        local r=E:PanelEntry(id)
        local old,v=E.panelBase[id],E:PanelValue(E.panelOwner,id)
        local detail=caption(r,v)
        if old~=v then detail=caption(r,old).." → "..detail end
        GameTooltip:AddLine(DFUI.gui.Settings:Title(r).."  "..detail,1,1,1,true)
        local owner=DFUI.gui.Settings:Conflict(r) or r.widget and r.widget.dfExternal and L("外部插件控制 · 只读")
        if owner then GameTooltip:AddLine(owner,1,.85,.5,true) end
    end
    if line.keys[2] then GameTooltip:AddLine(L("点行名展开，左右箭头调整整组"),1,.85,.5,true) end
    GameTooltip:Show()
end
local function fit(fs,text,w)
    fs:SetText(text)
    DFUI.tools.FitCaption(fs,w,DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(13),"")
end
local function hideTip()
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(this) then GameTooltip:Hide() end
end
-- Every inspector row shares the same two arrow columns. A slider and its
-- number share the space that a choice or group uses for a single value.
local labelWidth,stepWidth,numberWidth=110,24,54
-- Native thumb movement can precede the mouse-down script. Remember the
-- draft value, not the thumb value. One release goes through the exact
-- same bounds, ownership, collision checks and undo path as a step.
local function makeRange(row)
    local slider=CreateFrame("Slider",nil,row)
    slider:SetOrientation("HORIZONTAL")
    slider:SetPoint("TOPLEFT",row,"TOPLEFT",labelWidth+stepWidth,0)
    slider:SetWidth(row:GetWidth()-labelWidth-2*stepWidth-numberWidth)
    slider:SetHeight(row:GetHeight())
    DFUI.gui.SettingsSkin.Slider(slider)
    local function read()
        local spec=slider.spec
        local n=math.floor((slider:GetValue()-spec[1])/(spec[3] or 1)+.5)
        local v=math.min(spec[2],math.max(spec[1],spec[1]+n*(spec[3] or 1)))
        return math.floor(v*100000+.5)/100000,n
    end
    local function feedback()
        if not slider.owner or E.panelOwner~=slider.owner or not slider.spec or I:Busy() then return end
        local v=read()
        if E.rangePreview==slider and slider.current==v then return end
        slider.id,slider.current=row.keys[1],v
        E.rangePreview=slider
        E.panelKey=slider.entry.field and slider.entry.field.def.key or slider.entry.k
        fit(row.value,caption(slider.entry,v),numberWidth-2)
        E:PreviewUnitScale(slider)
        preview(E.inspector.scene,slider.owner,E.panelSpecs[slider.owner.id])
        E:PreviewLayout()
        if slider.owner.box then E:Draw(slider.owner) end
    end
    local function release(commit)
        local owner=slider.owner
        slider.owner=nil
        if E.rangePreview==slider then
            E.rangePreview=nil
            if slider.before then E:Apply(slider.before) slider.before=nil end
            if not commit then E:PreviewLayout() end
            if owner and owner.box and E.items and I.mode==E then E:Draw(owner) end
        end
    end
    slider.cancelRange=release
    slider:SetScript("OnValueChanged",feedback)
    slider:SetScript("OnMouseDown",function()
        if arg1~="LeftButton" or row.readOnly or not slider.spec or I:Busy() then return end
        slider.owner=E.panelOwner
        feedback()
    end)
    slider:SetScript("OnHide",function() release() hideTip() end)
    slider:SetScript("OnMouseUp",function()
        if arg1~="LeftButton" or not slider.owner then return end
        local owner=slider.owner
        if E.panelOwner~=owner or not E.inspector:IsShown() then release() return end
        release(true)
        local spec=slider.spec
        local v=E:PanelValue(owner,row.keys[1])
        local _,n=read()
        local delta=n-math.floor((v-spec[1])/(spec[3] or 1)+.5)
        if delta~=0 and not row.readOnly then E:StepPanel(owner,row.keys,delta) end
        if E.panelOwner==owner and not E.rangePreview and E:PanelValue(owner,row.keys[1])~=slider.current then
            E:PreviewLayout()
            preview(E.inspector.scene,owner,E.panelSpecs[owner.id])
        end
        -- A stale event or newly acquired external owner may reject the step.
        if E.panelOwner==owner and slider:IsShown() and slider.spec==spec then
            local current=E:PanelValue(owner,row.keys[1])
            slider:SetValue(current)
            fit(row.value,caption(slider.entry,current),numberWidth-2)
        end
    end)
    return slider
end
local function arrangeRow(row,r,v)
    local kind,spec=fieldSpec(r)
    local range=not row.keys[2] and (kind=="slider" or kind=="number") and type(v)=="number"
    local slider=row.slider
    if slider.owner then slider.cancelRange() end
    slider.entry,slider.spec=nil,nil
    if range then
        slider.entry,slider.spec=r,spec
        slider:SetMinMaxValues(spec[1],spec[2])
        slider:SetValueStep(spec[3] or 1)
        slider:SetValue(v)
        slider:Show()
    else slider:Hide() end
    local function align(b,x,w)
        b:ClearAllPoints()
        b:SetWidth(w)
        b:SetPoint("LEFT",row,"LEFT",x,0)
    end
    local indent=row.data and 0 or 12
    local right=row:GetWidth()-stepWidth
    local start=range and right-numberWidth or labelWidth+stepWidth
    align(row.label,indent,labelWidth-indent)
    align(row.less,labelWidth,stepWidth)
    align(row.more,right,stepWidth)
    align(row.readout,start,right-start)
    align(row.value,start,right-start)
    row.value:SetJustifyH(range and "RIGHT" or "CENTER")
end
function E:OpenChild(part)
    if not part or not self.panelOwner or I:Busy() or self.drag or self.slide or self.rangePreview then return end
    local p=self.inspector
    local back={owner=self.panelOwner,child=part,tab=p.tab,open=p.open,offset=p.offset,key=self.panelKey}
    self:Select(part)
    if self.panelSample==part then
        self.childOrigin=back
        self:Context()
    end
end
function E:FinishSelection()
    if self.drag or self.slide then return end
    local back=self.childOrigin
    if not back or back.child~=self.panelSample then self:ClearSelection() return end
    self.childOrigin=nil
    self:Select(back.owner)
    local p=self.inspector
    if self.panelOwner==back.owner and p.sections[back.tab] then
        p.tab,p.open,p.offset,self.panelKey=back.tab,back.open,back.offset,back.key
        self:Refresh()
    end
end
function E:BuildEditPanel(parent)
    local g=DFUI.gui
    if not g.EditPanels or not g.EditPanelText or not g.Settings then return end
    local p=CreateFrame("Frame",nil,parent)
    self.inspector=p
    p:SetAllPoints(parent) p:Hide()
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",function() scroll(arg1>0 and -1 or 1) end)
    p.tabs={}
    for i,name in ipairs(tabs) do
        local b=DFUI.tools.CreateButton(p,"",60,26,true)
        b:SetScript("OnClick",function() E:SetEditTab(b.section) end)
        p.tabs[i]=b
    end
    self:BuildAnchorTools(p)
    local host=CreateFrame("Frame",nil,p)
    p.host=host
    host:SetWidth(304) host:SetHeight(112)
    -- Separate the sample from editable values without shrinking the canvas.
    g.SettingsSkin.Inset(host,.065)
    g.SettingsSkin.Divider(p,16,-46,16,true)
    p.scene=DFUI.gui.Samples:NewComposition(host)
    p.scene.inspector=true
    p.scene.canvas:SetAllPoints(host)
    p.note=I:Text(p,"",16,155,304,"note",nil,"CENTER")
    p.guide=I:Button(p,"",16,151,304,function() E:OpenPanelPage(p.guide.page) end)
    p.lock=I:Button(p,"锁定",228,178,92,function()
        if not E.selected or E.selected~=E.panelOwner or I:Busy() then return end
        E.panelOwner=nil
        E:ToggleLock()
    end)
    p.controls={}
    for i=1,visible do
        local row=CreateFrame("Frame",nil,p)
        p.controls[i]=row
        row:SetWidth(304) row:SetHeight(26)
        row:SetPoint("TOPLEFT",p,"TOPLEFT",16,-178-(i-1)*30)
        local function selectLine()
            if row.keys[2] then
                if p.open==row.data then p.open=nil else p.open=row.data end
                p.offset=row.index-1
            else
                local r=E:PanelEntry(row.keys[1])
                E.panelKey=r.field and r.field.def.key or r.k
                if E.panelOwner==E.plateSample then E:PreviewLayout() end
            end
            E:Context()
        end
        row.label=DFUI.tools.CreateButton(row,"",160,26,true)
        row.label:SetScript("OnClick",selectLine)
        row.label.text:ClearAllPoints()
        row.label.text:SetPoint("LEFT",row.label,"LEFT",4,0)
        row.label.text:SetJustifyH("LEFT")
        row.slider=makeRange(row)
        row.less,row.more=g.SettingsSkin.Steppers(row,row.slider,true)
        row.less:SetScript("OnClick",function() E:StepPanel(E.panelOwner,row.keys,-1) end)
        row.more:SetScript("OnClick",function() E:StepPanel(E.panelOwner,row.keys,1) end)
        row.value=I:Text(row,"",labelWidth+stepWidth,4,row:GetWidth()-labelWidth-2*stepWidth,"value",nil,"CENTER")
        row.slider:SetScript("OnEnter",function() describe(row,this) end)
        row.slider:SetScript("OnLeave",hideTip)
        row.readout=CreateFrame("Button",nil,row)
        row.readout:SetHeight(26)
        row.readout:SetScript("OnClick",selectLine)
        for _,b in ipairs({row.label,row.readout,row.less,row.more}) do
            b:SetScript("OnEnter",function() describe(row,this) end)
            b:SetScript("OnLeave",hideTip)
            b:SetScript("OnHide",hideTip)
        end
    end
    p.count=I:Text(p,"",50,0,236,"note",nil,"CENTER")
    p.up,p.down=g.SettingsSkin.Steppers(p,p.count,true)
    p.up:SetScript("OnClick",function() scroll(-1) end)
    p.down:SetScript("OnClick",function() scroll(1) end)
    p.up:SetWidth(26) p.down:SetWidth(26)
    p.links={}
    p.back=I:Button(p,"完成",16,0,68,function()
        if not I:Busy() then E:FinishSelection() end
    end)
    p.reset=I:Button(p,L("恢复此框体"),89,0,106,function()
        local a=E.panelOwner
        if a and not I:Busy() and not E.drag and not E.slide then E:Restore(a) end
    end)
    p.settings=I:Button(p,L("打开设置页"),200,0,120,function() E:OpenPanelPage() end)
    self:OptionText(p.reset,L("恢复此框体"))
    self:OptionText(p.back,"返回")
    self:OptionText(p.lock,"锁定")
    self:OptionText(p.settings,L("打开设置页"))
end
function E:Inspect(a)
    if not a or not self.panelSpecs or not self.panelSpecs[a.id] then return end
    I:Blur()
    self.panelOwner,self.panelKey=a,nil
    self.childOrigin=nil
    self.inspector.owner=nil
    self:Refresh()
end
local function place(b,x,y)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT",E.inspector,"TOPLEFT",x,-y)
    b:Show()
end
function E:PrepareTabs(a,spec)
    local p=self.inspector
    if p.owner~=a or self.panelOwner~=a or p.spec~=spec then
        p.owner,self.panelOwner,p.spec=a,a,spec
        p.open,p.tab,p.reveal,p.offset,self.panelKey=nil,nil,nil,0,nil
        p.sections,p.rows,p.order={},spec and spec.rows or {},{}
        if not a.panelOnly or a==self.gryphons then p.sections["基础"]={} end
        if not a.panelOnly and not a.chat and not a.meter and not a.skill then p.sections["锚点"]={} end
        if a.virtual then p.sections["排列"]={} end
        for _,row in ipairs(p.rows) do
            local key=self:EditTab(row)
            if not p.sections[key] then p.sections[key]={} end
            table.insert(p.sections[key],row)
        end
        for _,key in ipairs(tabs) do
            if p.sections[key] then table.insert(p.order,key) end
        end
        p.tab=p.order[1]
    end
    local top=36
    local count=table.getn(p.order)
    for i,b in ipairs(p.tabs) do
        b.section=p.order[i]
        if b.section and count>1 then
            local w=math.floor(308/count)
            b:SetWidth(w-3)
            DFUI.gui.SettingsSkin.Tab(b,p.tab==b.section)
            self:OptionText(b,L(b.section))
            place(b,16+(i-1)*w,top)
        else b:Hide() end
    end
    if count>1 then top=top+32 end
    p.anchors:Hide() p.team:Hide()
    if p.tab=="锚点" then top=self:ShowTools(a,top,true) end
    p.host:Hide() p.note:Hide() p.guide:Hide()
    if spec and not spec.fixedTooltip and p.tab~="锚点" then
        place(p.host,16,top)
        place(p.note,16,top+118)
        place(p.guide,16,top+114)
        top=top+144
    end
    return top
end
function E:ShowEditPanel(a,top,spec)
    local p,q=self.inspector,self.quick
    if a.panelOnly then
        q.dfHeading:SetText(L(a.name))
        DFUI.tools.FitCaption(q.dfHeading,260,DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(15),"")
    end
    if a==self.gryphons and p.tab=="基础" then
        self.decor:SetChecked(self.prefs.Bars.showGryphoon and true or false)
        place(self.decor,16,top)
        top=top+30
    end
    if a.virtual and p.tab=="排列" then top=self:ShowTools(a,top,false) end
    p.lines={}
    for i,row in ipairs(p.sections[p.tab] or {}) do
        table.insert(p.lines,{data=row,keys=row.keys,index=i})
        if row==p.open then
            for _,id in ipairs(row.keys) do table.insert(p.lines,{keys={id}}) end
        end
    end
    local n=table.getn(p.lines)
    p.capacity=math.max(2,math.min(visible,math.floor((self.sh-top-128)/30)))
    if p.reveal then
        for i,line in ipairs(p.lines) do
            if not line.keys[2] and line.keys[1]==p.reveal then p.offset=math.max(0,i-p.capacity) break end
        end
        p.reveal=nil
    end
    p.offset=math.max(0,math.min(p.offset,n-p.capacity))
    local canAdjust,external=false,false
    for i,row in ipairs(p.controls) do
        local line=i<=p.capacity and p.lines[p.offset+i]
        if not line then row:Hide() else
            row.keys,row.data,row.index=line.keys,line.data,line.index
            local r=E:PanelEntry(row.keys[1])
            local name=line.data and line.data.name
            local label=name and L(shortLabels[row.keys[1]] or shortLabels[name] or name) or DFUI.gui.Settings:Title(r)
            local text,dirty=values(a,line)
            if row.keys[2] then
                label=(line.data==p.open and "- " or "> ")..label
            end
            place(row,16,top+(i-1)*30)
            arrangeRow(row,r,self:PanelValue(a,row.keys[1]))
            local key=r.field and r.field.def.key or r.k
            DFUI.tools.ButtonRole(row.label,line.data and "subTab" or "rowMain",line.data and line.data==p.open or not row.keys[2] and key==self.panelKey)
            self:OptionText(row.label,label)
            row.dirty=dirty
            if dirty then row.value:SetTextColor(unpack(DFUI.Typography.gold))
            else row.value:SetTextColor(DFUI.Typography.Color("value")) end
            fit(row.value,text,row.value:GetWidth()-2)
            row.readOnly=true
            for _,b in ipairs({row.less,row.more}) do
                local enabled
                for _,id in ipairs(row.keys) do
                    if self:NextPanelValue(E:PanelEntry(id),self:PanelValue(a,id),b==row.more and 1 or -1)~=nil then enabled=true end
                end
                if enabled then b:Enable() row.readOnly=false canAdjust=true else b:Disable() end
                b:SetAlpha(enabled and 1 or .32)
            end
            if row.slider:IsShown() then
                row.slider:EnableMouse(not row.readOnly)
                row.slider:SetAlpha(row.readOnly and .45 or 1)
            end
            if row.readOnly then
                row.value:SetTextColor(unpack(DFUI.Typography.hint))
                external=external or r.widget and r.widget.dfExternal or DFUI.gui.Settings:Conflict(r)
            end
            row:Show()
        end
    end
    local y=top+30*math.min(n,p.capacity)
    p.up:Hide() p.down:Hide() p.count:Hide()
    if n>p.capacity then
        if p.offset>0 then place(p.up,16,y) end
        if p.offset+p.capacity<n then place(p.down,294,y) end
        place(p.count,50,y+4)
        fit(p.count,L("滚轮滚动设置").."  "..(p.offset+1).."-"..(p.offset+p.capacity).."/"..n,234)
        y=y+30
    end
    local children={}
    for _,child in ipairs(DFUI.hudParts.parts) do
        if child.parent and (child.parent==a.id or a.party and child.parent=="PartyMemberFrame1") and self.panelSpecs[child.id] then
            table.insert(children,child)
        end
    end
    for _,button in ipairs(p.links) do button:Hide() end
    if children[1] then
        local width=math.floor(308/table.getn(children))
        for i,child in ipairs(children) do
            local button=p.links[i]
            if not button then
                button=I:Button(p,"",16,0,width-4,function() E:OpenChild(button.part) end)
                p.links[i]=button
            end
            button.part=child
            button:SetWidth(width-4)
            self:OptionText(button,child.short and L(child.short) or child.name)
            place(button,16+(i-1)*width,y)
        end
        y=y+32
    end
    y=y+6
    local base=DFUI.gui.Base
    local related=spec and spec.page and base and base.OpenConfig and (base.enableWorkspace or base.workspace and base.workspace.v2)
    local width=math.floor(308/(2+(a.panelOnly and 0 or 1)+(related and 1 or 0)))
    local x=16
    local function action(b,label)
        b:SetWidth(width-4)
        E:OptionText(b,label)
        place(b,x,y)
        x=x+width
    end
    if not a.panelOnly then action(p.lock,"锁定") else p.lock:Hide() end
    action(p.reset,L("恢复此框体"))
    if a.dirty or self:HasOptions(a) then p.reset:Enable() else p.reset:Disable() end
    if related then
        action(p.settings,L(I.settingsOrigin and I.settingsOrigin.frameID==a.id and "返回原设置" or "打开设置页"))
    else p.settings:Hide() end
    action(p.back,self.childOrigin and self.childOrigin.child==a and "返回" or "完成")
    if p.host:IsShown() then
        local hint="仅预览，尚未应用"
        for _,row in ipairs(p.sections[p.tab]) do if row.keys[2] then hint="点行名展开，左右箭头调整整组" break end end
        if spec.kind=="Plate" then hint="保存后请在设置页确认姓名板改动" end
        if a.id=="DFUITooltipAnchor" then hint="关闭跟随鼠标后使用固定位置" end
        if a.part then hint="拖动调整位置，滚轮缩放" end
        if a.enhanced and not DFUI:GetTempDB("Auras","partyEnhanced") then hint="开启增强小队光环后生效" end
        local page=preview(p.scene,a,spec)
        if not canAdjust and external then hint="外部插件控制 · 只读" page=nil end
        p.guide.page=page
        if page and p.settings:IsShown() and DFUI.gui.Settings.entries[page] then
            local w=DFUI.gui.Base.workspace
            local label=w and w.HUDTarget and w:HUDTarget(page) and DFUI.Presets.L("在 HUD 编辑") or L("仅为样例，前往设置")
            self:OptionText(p.guide,label.." · "..DFUI.gui.Settings:Title(DFUI.gui.Settings.entries[page]))
            p.note:Hide() p.guide:Show()
        else
            local label=L(hint)
            if a.part and not a.enhanced then label=label.."  X "..math.floor(a.value.x+.5).."  Y "..math.floor(a.value.y+.5) end
            fit(p.note,label,300)
            p.note:Show() p.guide:Hide()
        end
    end
    q:SetHeight(y+42)
    q.owner=nil
    if not self.slide or not q:IsShown() then self:Dock(q,a) end
    p:Show() q:Show()
end
end

-- Child regions keep their native anchors and lifetimes. Only relative
-- offsets (UIParent units) and a scale multiplier travel with the HUD layout.
do
local I=DFUI.Interaction
local E=I.editor
local H={parts={},roots={}}
DFUI.hudParts=H
local origin={x=0,y=0,scale=1}
local function bounded(n,min,max)
    return type(n)=="number" and n>=min and n<=max
end
local ranges={gap={0,32},per={1,64},limit={1,64},width={50,400},height={6,60},
    icon={8,64},font={6,32},alpha={.05,1},direction={1,4},
    portrait={1,3},visibility={1,4},empty={1,3},buttons={1,12}}
function H:Copy(v)
    local t={x=v.x,y=v.y,scale=v.scale}
    for k,r in pairs(ranges) do
        local n=v[k]
        if bounded(n,r[1],r[2]) and (k=="alpha" or n==math.floor(n)) then t[k]=n end
    end
    return t
end
local function equal(a,b)
    if a.x~=b.x or a.y~=b.y or a.scale~=b.scale then return false end
    for k in pairs(ranges) do if a[k]~=b[k] then return false end end
    return true
end
function H:LayoutGeometry(parts,current)
    local out={}
    -- Start with the current appearance and visibility, including entries
    -- absent from the incoming slot. Never copy these from another layout.
    for id,v in pairs(current or {}) do
        local t=self:Copy(origin)
        for _,k in ipairs({"portrait","visibility","empty","buttons","alpha","font","limit"}) do
            t[k]=v[k]
        end
        if not equal(t,origin) then out[id]=t end
    end
    for id,v in pairs(parts or {}) do
        local t=out[id] or self:Copy(origin)
        for _,k in ipairs({"x","y","scale","per","gap","icon","width","height","direction"}) do
            t[k]=v[k]
        end
        if not equal(t,origin) then out[id]=t end
    end
    return out
end
function H:Changed(a)
    if a.party and not E.single then
        for i=1,4 do
            local id="PartyMemberFrame"..i
            if not equal(E.meta.parts[id] or origin,E.original.parts[id] or origin) then return true end
        end
    end
    return not equal(E.meta.parts[a.id] or origin,E.original.parts[a.id] or origin)
end
function H:Validate(parts)
    local t={}
    if type(parts)=="table" then
        for id,v in pairs(parts) do
            if type(id)=="string" and type(v)=="table" and bounded(v.x,-32768,32768)
                and bounded(v.y,-32768,32768) and bounded(v.scale,.5,2) then
                t[id]=self:Copy(v)
            end
        end
    end
    return t
end
local function apply(a,v,editing)
    local x,y,z=v.x,v.y,v.scale
    if a.combo then
        local d=DFUI.tempDB.ComboPoints
        y,z=d.yOffset,d.scale
        if editing and E.comboSample then
            y=E:PanelValue(E.comboSample,"ComboPoints.yOffset")
            z=E:PanelValue(E.comboSample,"ComboPoints.scale")
        end
    end
    if not a.combo and a.value and equal(a.value,v) then return end
    local t=H:Copy(v)
    t.x,t.y,t.scale=x,y,z
    for _,field in ipairs(a.fields or {}) do
        local n=t[field[1]]
        if n and not bounded(n,field[4],field[5]) then t[field[1]]=nil end
    end
    if a.value and equal(a.value,t) then return end
    a.value=t
    a.apply(x,y,z,t)
end

-- Only explicit per-frame choices override the inherited settings.
local unitFrames={PlayerFrame=true,TargetFrame=true,TargetofTargetFrame=true,DFUIFocusFrame=true}
for i=1,4 do unitFrames["PartyMemberFrame"..i]=true end
local barFrames={DFUI_MainBar=true,MultiBarBottomLeft="Bars.multiBarOneShow",
    MultiBarBottomRight="Bars.multiBarTwoShow",MultiBarLeft="Bars.multiBarThreeShow",
    MultiBarRight="Bars.multiBarFourShow",DFUI_PetBar=true,DFUI_ShapeshiftBar=true}
function H:Option(id,key,default)
    if not self.options then
        local lib=E:CurrentLibrary()
        self.options=self:Validate(type(lib.meta)=="table" and lib.meta.parts)
    end
    local row=self.options[id]
    return row and row[key] or default or 1
end
function H:ClassIcon(id,default)
    local n=self:Option(id,"portrait")
    if n==1 then return default end
    return n==3
end
function H:RefreshOptions(parts,force)
    local last=self.options or {}
    local portraits,bars
    for id in pairs(unitFrames) do
        if (last[id] or origin).portrait~=(parts[id] or origin).portrait then portraits=true end
        last[id]=parts[id]
    end
    for id in pairs(barFrames) do
        local before,after=last[id] or origin,parts[id] or origin
        if before.visibility~=after.visibility or before.empty~=after.empty or before.buttons~=after.buttons then bars=true end
        last[id]=parts[id]
    end
    self.options=last
    if portraits or force then
        if DFUI.refreshHudPortraits then DFUI.refreshHudPortraits() end
        if DFUI.refreshHudFocus then DFUI.refreshHudFocus() end
    end
    if DFUI.hudBars then DFUI.hudBars:Refresh(bars or force,self.active and E.prefs.panel,self.active and E.rangePreview) end
end
function H:Replay(lib)
    local saved=self:Validate(type(lib.meta)=="table" and lib.meta.parts)
    self:RefreshOptions(saved,true)
    for _,a in ipairs(self.parts) do apply(a,saved[a.id] or origin) end
end
function H:Bind(a)
    self.revision=(self.revision or 0)+1
    for i,prev in ipairs(self.parts) do
        if prev.id==a.id then
            if prev.hit then prev.hit:Hide() end
            table.remove(self.parts,i)
            break
        end
    end
    if a.root then self.roots[a.id]=a end
    a.panelOnly,a.part=true,true
    a.name=a.title or DFUI.L(a.label)
    a.alias=string.lower(a.id).." "..(a.icons and "光环" or "")
    a.x,a.y,a.w,a.h=0,0,0,0
    table.insert(self.parts,a)
    local lib=E:CurrentLibrary()
    local saved=self:Validate(type(lib.meta)=="table" and lib.meta.parts)
    a.value=origin
    apply(a,saved[a.id] or origin)
end

-- Reuse the inspector's slider, stepper, tooltip and scroll paths.
-- Geometry is layout-local. Existing preferences still use PanelEdits.
local hotkeys=" Bars.hotkeyShow Bars.macroShow Cooldowns.showText Cooldowns.fontSize Bars.hotkeyFont Bars.hotkeyColour Bars.macroColour Bars.macroIcons Bars.reagentCount Bars.barsDarkMode Bars.barsColor Bars.highlightColor"
local extra={
    PlayerFrame="Player.textShow Player.textMaxShow Player.noPercent Player.combatGlow Player.glowSpeed Player.glowAlpha",
    TargetFrame="Target.textShow Target.textMaxShow Target.noPercent",
    PetFrame="Mini.noPetPercent Mini.miniPetTextMaxShow",
    TargetofTargetFrame="Mini.noTotPercent Mini.miniTotTextMaxShow",
    DFUIFocusFrame="Focus.focusShowDebuffs",
    DFUI_BuffBar_Buffs="Auras.buffBarShowBuffs Auras.buffBarShowDebuffs Auras.buffBarShowWeapons Auras.buffBarTimerStyle Auras.buffBarTimerFontSize Auras.buffBarTimerInside Auras.buffBarShowSpiral",
    DFUI_MainBar="Bars.mainBarBG Bars.pagingShow Bars.multiBarOneShow Bars.multiBarTwoShow Bars.multiBarThreeShow Bars.multiBarFourShow"..hotkeys,
    MultiBarBottomLeft="Bars.multiBarOneShow"..hotkeys,MultiBarBottomRight="Bars.multiBarTwoShow"..hotkeys,
    MultiBarLeft="Bars.multiBarThreeShow"..hotkeys,MultiBarRight="Bars.multiBarFourShow"..hotkeys,
    DFUI_PetBar=hotkeys,DFUI_ShapeshiftBar=hotkeys,
    DFUI_GryphonContainer="Bars.altGryphoon Bars.flipGryphoon",
    DFUICastbar="Cast.showIcon Cast.showSpell Cast.showTime Cast.setFillDirection Cast.showShadow",
    DFUIRaidFrame="Raid.rangeAlpha Raid.buffLayout Raid.hidePower Raid.buffs Raid.debuffs",
    Minimap="Map.mapSquare Map.mapShadow Map.alphaShadow Map.headerBelow Map.showZoom Map.showSunMoon Map.playerArrow Map.mapDarkMode Map.mapColor",
    MinimapTopPanel="Map.headerBelow Map.showTopPanel Map.topPanelFont",
    DFUI_XPBar="Xprep.showXpBar Xprep.showXpText Xprep.hoverXP",DFUI_RepBar="Xprep.showRepText Xprep.hoverRep",
    ChatFrame1="Chat.showButtons Chat.dockStyle Chat.fadeChat",
    DFUIMicroMenuContainer="Micro.switchColor Micro.microDarkMode Micro.microColor",
    MainMenuBarBackpackButton="Bags.showBags Bags.hoverShow Bags.showToggle Bags.toggleBags Bags.bagDarkMode Bags.bagColor"
}
for i=1,4 do extra["PartyMemberFrame"..i]="Mini.noPartyPercent Mini.miniPartyTextMaxShow" end
-- Only divert keys actually represented by a loaded component. Shared
-- defaults, behavior switches and combat scope stay on the settings page.
local sharedSettings={
    ["Auras.partyEnhanced"]=true,["Raid.prediction"]=true,
    ["Mini.miniTextShow"]=true,
}
function H:SettingsTargets(frames,labels)
    local panels=DFUI.gui.EditPanels
    local names,targets={},{}
    if not frames then frames,labels=E:PanelFrames() end
    for _,f in ipairs(frames) do
        local id=f:GetName()
        if id and panels[id] and labels[f] and (f~=DFUIRaidFrame or DFUI.ShowRaidPreview)
            and (not string.find(id,"^PartyMemberFrame") or id=="PartyMemberFrame1") then
            names[id]=DFUI.L(id=="PartyMemberFrame1" and "小队框体" or labels[f])
        end
    end
    if ChatFrame1 and DFUI.ChatDock then names.ChatFrame1=DFUI.L("聊天窗口") end
    for id,title in pairs({DFUI_GryphonContainer="狮鹫",DFUI_ComboPoints="连击点",
        InventorySample="背包窗口",PlateSample="姓名板样例"}) do
        if panels[id] then names[id]=DFUI.gui.EditPanelText(title) end
    end
    local function add(id,keys,prefer)
        for key in string.gfind(keys or "","%S+") do
            local r=DFUI.gui.Settings.entries[key]
            if r and not sharedSettings[key] and r.m~="Shield" and r.m~="HealPredict"
                and (prefer or not targets[key]) and DFUI:GetTempDB(r.m,r.k)~=nil then
                targets[key]=id
            end
        end
    end
    for id,title in pairs(names) do
        for _,row in ipairs(panels[id].rows) do
            for _,key in ipairs(row.keys) do targets[key]=id end
        end
        add(id,extra[id])
    end
    -- Shared action text belongs to the main bar. Each visibility switch
    -- should instead open its own bar, even when that bar is currently hidden.
    if names.DFUI_MainBar then add("DFUI_MainBar",hotkeys,true) end
    for id,switch in pairs(barFrames) do
        if names[id] and type(switch)=="string" then add(id,switch,true) end
    end
    if names.MinimapTopPanel then add("MinimapTopPanel","Map.headerBelow",true) end
    if names.DFUI_GryphonContainer then targets["Bars.showGryphoon"]="DFUI_GryphonContainer" end
    for _,part in ipairs(self.parts) do
        if not part.root and part.settings then
            names[part.id]=part.name
            add(part.id,part.settings)
            if part.id=="FocusDebuffs" then add(part.id,"Focus.focusShowDebuffs",true)
            elseif part.id=="WeaponEnchants" then add(part.id,"Auras.buffBarShowWeapons",true)
            elseif part.id=="BuffBarDebuffs" then add(part.id,part.settings,true)
            elseif string.find(part.id,"Debuffs$") then
                for key in string.gfind(part.settings,"%S+") do
                    if string.find(key,"ShowSpiral$") then add(part.id,key,true) end
                end
            end
        end
    end
    return targets,names
end

local meterFields={{"width","窗口宽度",0,140,600},{"height","窗口高度",0,52,460},
    {"bar","条形高度",0,14,40},{"gap","条形间距",0,0,10},{"font","文字大小",0,10,20},{"alpha","不透明度",0,20,100}}
local function panel(a,targets)
    local base=E.panelSpecs[a.id]
    if not base and not a.meter and not a.part then return end
    local spec={rows={},kind="HUD",page=a.page}
    if base then
        spec.kind,spec.mode,spec.page=base.kind,base.mode,base.page
        for _,row in ipairs(base.rows) do table.insert(spec.rows,row) end
    end
    local function field(def)
        local k,title,init=unpack(def)
        local id="HUD."..a.id.."."..k
        local function default()
            if a.meter then return a.meter.cfg[k] end
            if type(init)=="function" then return init() end
            return init
        end
        if not default() then return end
        local r={id=id,m="HUD",k=k,hud=true,title=title,default=default,range={def[4],def[5],def[6] or 1},
            meter=a.meter,cfg=a.meterConfig,choices=def.choices,labels=def.labels,switch=def.switch}
        E.hudFields[id]=r
        E.panelBase[id]=(a.part or a.hudRoot) and E.original.parts[a.id] and E.original.parts[a.id][k] or default()
        table.insert(spec.rows,{keys={id},name=title})
    end
    if unitFrames[a.id] then
        a.hudRoot=true
        field({"portrait","职业头像",1,1,3,choices={1,2,3},labels={"沿用默认","角色头像","职业图标"}})
    end
    if barFrames[a.id] then
        a.hudRoot=true
        local link=barFrames[a.id]
        field({"visibility","显示条件",1,1,4,choices={1,2,3,4},labels={"始终显示","仅战斗中","仅脱战时","隐藏"},
            switch=type(link)=="string" and link or nil})
        local slots=(a.id=="DFUI_PetBar" or a.id=="DFUI_ShapeshiftBar") and 10 or 12
        field({"buttons","显示按钮数",slots,1,slots})
        field({"empty","空按钮",1,1,3,choices={1,2,3},labels={"沿用默认","始终显示","隐藏"}})
    end
    if a.part and not a.combo then field({"scale","大小",1,.5,2,.05}) end
    for _,def in ipairs(a.meter and meterFields or a.fields or {}) do field(def) end
    for id in string.gfind(extra[a.id] or a.settings or "","%S+") do
        local r=DFUI.gui.Settings.entries[id]
        -- A side bar's visibility selector also owns its legacy boolean.
        -- Keep the original binding for save/reset and search, without a
        -- second checkbox which could contradict "combat only" or "hidden".
        local owner=targets[id]
        if r and id==barFrames[a.id] then
            E.panelBase[id]=DFUI:GetTempDB(r.m,r.k)
        elseif r and not sharedSettings[id] and (not owner or owner==a.id or a.party and owner=="PartyMemberFrame1")
            and DFUI:GetTempDB(r.m,r.k)~=nil then
            E.panelBase[id]=DFUI:GetTempDB(r.m,r.k)
            local row={keys={id},name=id=="Bars.mainBarBG" and "单排底板" or r.title}
            if DFUI.defaults[r.m][r.k][2]=="colour" then
                row.keys={}
                for i,ch in ipairs({"R","G","B"}) do
                    local key=id.."."..ch
                    E.hudFields[key]={m=r.m,k=r.k,id=key,title=DFUI.L(r.title).." · "..ch,
                        colorID=id,channel=i,range={0,255,1}}
                    E.panelBase[key]=math.floor(E.panelBase[id][i]*255+.5)
                    table.insert(row.keys,key)
                end
            end
            table.insert(spec.rows,row)
        end
    end
    if spec.rows[1] then E.panelSpecs[a.id]=spec end
end
function H:Panels(frames,labels)
    if not E.panelSpecs then return end
    E.hudFields={}
    local targets=self:SettingsTargets(frames,labels)
    for _,a in ipairs(E.items) do
        if self.roots[a.id] then
            a.hudRoot=true
            a.fields=self.roots[a.id].fields
        end
        panel(a,targets)
    end
    if E.gryphons then panel(E.gryphons,targets) end
    -- Roots were already attached to their live movers above.
    for _,a in ipairs(self.parts) do if not a.root then panel(a,targets) end end
end
function H:SaveMeters()
    local dirty={}
    for id,v in pairs(E.prefs.panel or {}) do
        local r=E.hudFields[id]
        if r and r.meter then r.cfg[r.k]=v dirty[r.meter]=true end
    end
    for w in pairs(dirty) do DFUI.Meter:Place(w) DFUI.Meter:Draw(w) end
end
function H:Preview(scene,a)
    local d=scene.draw
    local function value(key) return E:PanelValue(a,"HUD."..a.id.."."..key) end
    if a.meter then
        local w,h,bar,gap=value("width"),value("height"),value("bar"),value("gap")
        d.box(0,0,w,h,.1,.12,.14,value("alpha")/100)
        for i=1,math.min(5,math.floor(h/(bar+gap))) do
            local y=-(i-1)*(bar+gap)
            d.box(0,y,w*(1-i*.12),bar,.15,.43,.65,.9)
            d.text(i..".  "..UnitName("player"),4,y,w-8,bar,value("font"),nil,"LEFT","")
        end
        d.fitBlock(0,0,0,0,292,104,.7)
        return
    end
    local function setting(id) return E:PanelValue(a,id) end
    local z=value("scale")
    if a.preview then a.preview(d,value,z,setting)
    elseif a.icons then
        local n,per,sz,gap=a.icons(a,value,z)
        local style,font
        if a.timer then style,font=a.timer(setting) end
        for i=0,n-1 do
            local x,y=math.mod(i,per)*(sz+gap),-math.floor(i/per)*(sz+gap)
            d.tile(x,y,sz,sz,a.texture)
            if style then
                local t=d.text("",x,y,sz,sz,font)
                t:SetText(DFUI.Typography.AuraTime(n-i+1,style,true))
                DFUI.Typography.AuraColor(t,style)
            end
        end
    else
        d.box(0,0,130*z,22*z,.35,.24,.1,.8)
        d.text(a.name,0,0,130*z,22*z,12*z)
    end
    d.fitBlock(0,0,0,0,292,99,1)
end
function H:Begin(frames,labels)
    if not E.inspector or not E.panelSpecs then return end
    self.active=true
    self:Panels(frames,labels)
    E.panelSamples=E.panelSamples or {}
    for _,a in ipairs(self.parts) do
        if a.combo and E.comboSample then
            for i,item in ipairs(E.panelSamples) do
                if item==E.comboSample then E.panelSamples[i]=a end
            end
            E.comboSample=a
        elseif not a.combo and not a.root then table.insert(E.panelSamples,a) end
    end
end
function H:Finish()
    self.active=nil
    for _,a in ipairs(self.parts) do if a.hit then a.hit:Hide() end end
    self:Replay(E:CurrentLibrary())
end
local function ready(a)
    if I.mode~=E or E.clean or E.trial or E.drag or E.slide or E.rangePreview or I:Busy() then return end
    if E.panelSample~=a then
        H.choosing=a
        E:Panel(nil) E:Select(a)
        H.choosing=nil
    end
    return E.panelSample==a
end
local function store(a,x,y,z)
    local t=H:Copy(E.meta.parts[a.id] or origin)
    t.x,t.y,t.scale=x,y,z
    if equal(t,origin) then t=nil end
    E.meta.parts[a.id]=t
end
-- A layout can be prepared while enhanced party auras are off.
-- Store geometry only. The settings page owns the feature switch.
function H:Set(a,r,v)
    if r.switch then
        local show=v~=4
        if show==E.panelBase[r.switch] then E.prefs.panel[r.switch]=nil else E.prefs.panel[r.switch]=show end
        if not show then v=1 end
    end
    local t=self:Copy(E.meta.parts[a.id] or origin)
    t[r.k]=v
    if v==r.default() and r.k~="scale" then t[r.k]=nil end
    if equal(t,origin) then t=nil end
    E.meta.parts[a.id]=t
    if a.party and not E.single and r.k=="portrait" then
        for i=1,4 do
            local id="PartyMemberFrame"..i
            if id~=a.id then self:Set({id=id},r,v) end
        end
    end
end
local function clamp(n,lo,hi) return math.min(hi,math.max(lo,n)) end
local function round(v) return math.floor(v+.5) end
function H:BeginDrag(a)
    if not ready(a) then return end
    local mx,my=GetCursorPosition()
    E.drag={part=a,mx=mx,my=my,before=E:Checkpoint(),initial=a.value,left=a.x,top=a.y,baseY=a.baseline and a.baseline(a.value) or 0}
end
function H:Drag(s)
    local mx,my=GetCursorPosition()
    if mx==s.lastX and my==s.lastY then return end
    s.lastX,s.lastY=mx,my
    local dx,dy=(mx-s.mx)*E.cursor,(my-s.my)*E.cursor
    if not s.moved and dx*dx+dy*dy<9*E.pixel*E.pixel then return end
    s.moved=true
    self:Move(s,dx,dy)
    E.quick:Hide()
    self:Draw()
end
function H:Nudge(a,dx,dy)
    if not ready(a) then return end
    local before=E:Checkpoint()
    self:Move({part=a,initial=a.value,left=a.x,top=a.y,baseY=a.baseline and a.baseline(a.value) or 0},dx,dy,true)
    E:Complete(before)
end
function H:Move(s,dx,dy,precise)
    local a,v=s.part,s.initial
    if a.placed then
        dx=clamp(dx,-s.left,E.sw-s.left-a.w)
        dy=clamp(dy,s.top+a.h-E.sh,s.top)
    end
    local x,y=v.x+dx,v.y+dy+s.baseY
    if not precise then x,y=round(x),round(y) end
    if a.combo then
        local id="ComboPoints.yOffset"
        local range=DFUI.defaults.ComboPoints.yOffset[3]
        y=clamp(round(v.y+dy/v.scale),range[1],range[2])
        if E.comboSample then
            if y==E.panelBase[id] then E.prefs.panel[id]=nil else E.prefs.panel[id]=y end
        end
        store(a,x,0,1)
    else store(a,x,y,v.scale) end
end
function H:Wheel(a,delta)
    if not ready(a) or not delta or delta==0 then return end
    if a.combo then
        E:StepPanel(a,{"ComboPoints.scale"},delta)
        return
    end
    local v=a.value
    local z=clamp(round(v.scale*20+delta)/20,.5,2)
    if z==v.scale then return end
    local s=E:Checkpoint()
    store(a,v.x,v.y,z)
    E:Complete(s)
end
local function handle(a)
    local b=I:Box(E.view)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseDown",function() if arg1=="LeftButton" then H:BeginDrag(a) end end)
    b:SetScript("OnMouseUp",function()
        if arg1=="LeftButton" and E.drag and E.drag.part==a then E:Drag() E:EndDrag(false) end
    end)
    b:SetScript("OnMouseWheel",function() H:Wheel(a,arg1) end)
    b.label=I:Text(b,a.name,0,0,176,"note",nil,"CENTER")
    b.label:ClearAllPoints()
    b.label:SetPoint("BOTTOM",b,"TOP",0,2)
    b:SetScript("OnEnter",function() b.hover=true b.label:Show() end)
    b:SetScript("OnLeave",function() b.hover=nil if E.panelSample~=a then b.label:Hide() end end)
    return b
end
local function draw(a)
    local active=E.panelSample==a
    local selected=E.selected or E.panelSample
    local related=selected and (selected.id==a.parent or selected.party and a.parent=="PartyMemberFrame1")
    if E.clean or E.trial or a.combo and not E.comboSample or not (active or related or H.choosing==a or a.live and a.live()) then
        if a.hit then a.hit:Hide() end
        return
    end
    local anchor,point,at,x,y,w,h=a.rect(a.value,selected,a)
    if not anchor then
        if a.hit then a.hit:Hide() end
        return
    end
    if not a.hit then a.hit=handle(a) end
    local b=a.hit
    b:SetWidth(math.max(w,12)) b:SetHeight(math.max(h,12))
    b:ClearAllPoints()
    b:SetPoint(point,anchor,at,x,y)
    b:SetFrameLevel(active and 136 or related and 106 or 85)
    I:Tint(b,active and I.goldTint or I.blueTint,active and .14 or .08)
    if active or b.hover then b.label:Show() else b.label:Hide() end
    if a.paint then a.paint(b,a.value) end
    if a.icons then H:Grid(b,a) end
    b:Show()
    local l,r,t,bottom=E.bounds(b)
    a.placed=l and r and t and bottom and r>l and t>bottom
    if a.placed then a.x,a.y,a.w,a.h=l,E.sh-t,r-l,t-bottom end
end
-- A detached illustration for rows without any live icons. It never
-- populates the unit buttons or changes their mouse or tooltip scripts.
function H:Icons(box,paths,size,gap,visible)
    box.icons=box.icons or {}
    for i,path in ipairs(paths) do
        local t=box.icons[i]
        if not t then t=box:CreateTexture(nil,"ARTWORK") box.icons[i]=t end
        if visible then t:Hide() else
            t:SetTexture(path)
            t:SetWidth(size) t:SetHeight(size)
            t:ClearAllPoints()
            t:SetPoint("LEFT",box,"LEFT",(i-1)*(size+gap),0)
            t:Show()
        end
    end
    for i=table.getn(paths)+1,table.getn(box.icons) do box.icons[i]:Hide() end
end
-- Empty units use a detached grid. Live icons keep their exact hit order.
function H:Grid(b,a)
    local visible=a.live and a.live()
    local n,per,size,gap=a.grid(a.value)
    b.icons=b.icons or {}
    local point=a.reverse and "TOPRIGHT" or "TOPLEFT"
    for i=1,math.max(n,table.getn(b.icons)) do
        local t=b.icons[i]
        if not visible and i<=n then
            if not t then t=b:CreateTexture(nil,"ARTWORK") b.icons[i]=t end
            t:SetTexture(a.texture) t:SetAlpha(.78)
            t:SetWidth(size) t:SetHeight(size)
            t:ClearAllPoints()
            local x=math.mod(i-1,per)*(size+gap)
            t:SetPoint(point,b,point,a.reverse and -x or x,-math.floor((i-1)/per)*(size+gap))
            t:Show()
        elseif t then t:Hide() end
    end
end
function H:GridRect(a,v,anchor,point,at,x,y)
    local n,per,size,gap,reverse=a.grid(v)
    a.reverse=reverse
    local width=math.min(n,per)*(size+gap)-gap
    local height=math.ceil(n/per)*(size+gap)-gap
    if point=="TOPRIGHT" and not reverse then x=x+width-size
    elseif point=="TOPLEFT" and reverse then x=x-width+size end
    return anchor,point,at,x,y,width,height
end
function H:Draw()
    if not self.active or not E.meta then return end
    for _,a in ipairs(self.parts) do
        local v=E.meta.parts[a.id] or origin
        local range=E.rangePreview
        if range and range.owner.id==a.id and range.entry.hud then
            v=self:Copy(v)
            v[range.entry.k]=range.current
        end
        apply(a,v,true)
    end
    for _,a in ipairs(self.parts) do if not a.root then draw(a) end end
end
end

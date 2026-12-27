-- inspect.lua — 观察面板（Blizzard_InspectUI，LoadOnDemand）DF 换皮
-- 4 子页：角色(id1) / 荣誉(id2) / 竞技场(id3) / 天赋(id4，内含 Turtle 自定义 TWTalentFrame)
-- 荣誉/竞技场照搬 character.lua 玩家面板做法；天赋树 Tab 复用 DFUI.ApplySubTabSkin、
-- 滚动条复用 DFUI.AttachMinimalScrolls（questskin.lua）
setfenv(1, DFUI:GetEnv())

local TEX = DFUI:GetInfoOrCons("tex")

DFUI:NewDefaults("Inspect", {
    enabled = {true},
})

DFUI:NewMod("Inspect", 5, function()
    local skinned = false

    -- Temporary /dfarena diagnostics. Only the raw replies persist across reloads.
    local recording=false
    local function inspectMessage(cn,en)
        DFUI.Inventory:Message(GetLocale()=="zhCN" and cn or en)
    end
    _G.SLASH_DFUIARENA1="/dfarena"
    _G.SlashCmdList.DFUIARENA=function(input)
        local cmd=string.lower(string.gsub(input or "","^%s*(.-)%s*$","%1"))
        local db=_G.DFUI_CharacterDB
        local entries=db and db.arenaInspectLog
        local count=entries and table.getn(entries) or 0
        if cmd=="on" then
            recording=true
            inspectMessage("竞技场记录已开启。选中玩家，打开观察 → 竞技场。","Arena logging on. Target a player and open Inspect > Arena.")
        elseif cmd=="off" then
            recording=false
            inspectMessage("已停止记录，输入 /reload 保存回包。","Logging off. Use /reload to save replies.")
        elseif cmd=="clear" then
            recording=false
            if db then db.arenaInspectLog=nil end
            inspectMessage("已停止并清空竞技场记录。","Arena logging stopped and replies cleared.")
        elseif cmd=="show" and count>0 then
            -- Escape WoW chat markup only for display. Keep the saved bytes intact.
            DFUI.Inventory:Message((string.gsub(entries[count].raw,"|","||")))
        else
            inspectMessage("竞技场记录"..(recording and "开启" or "关闭").."，共 "..count.." 条。/dfarena on / off / show / clear",
                "Arena logging "..(recording and "on" or "off")..", "..count.." replies. /dfarena on / off / show / clear")
        end
    end

    -- Passively note the native LFT login reply. Only an explicit /dfinspect
    -- requests a transmog check, addressed to the player, never to the target.
    local check=CreateFrame("Frame")
    local lft,probe,deadline
    local function finishCheck()
        check:UnregisterEvent("CHAT_MSG_ADDON")
        check:SetScript("OnUpdate",nil)
        local p=probe
        probe=nil
        if not p then return end
        local zh=GetLocale()=="zhCN"
        DFUI.Inventory:Message(string.format(zh and "观察自检  组队回包 %d  自收 %d  回复 %d  原样回显 %d"
            or "Inspect check  LFT %d  self %d  reply %d  echo %d",lft and 1 or 0,
            p.request and 1 or 0,p.reply and 1 or 0,p.echo and 1 or 0))
        if p.reply then
            inspectMessage("本机收到了自己的幻化回复。仍需核对跨玩家转发。","Self reply received. Cross-player delivery remains unverified.")
        elseif p.request then
            inspectMessage("已收到自发请求，未识别到本机幻化回复。","Self request received, no matching transmog reply.")
        elseif p.echo then
            inspectMessage("只收到带收件人的原样请求，未见私聊转发。","Only the original addressed request returned.")
        else
            inspectMessage("未收到自发请求。单凭此结果不能判断服务器是否支持自发自收。","No self request seen. Self routing may be unavailable.")
        end
    end
    local function checkTime()
        if GetTime()>=deadline then finishCheck() end
    end
    check:SetScript("OnEvent",function()
        if type(arg2)~="string" then return end
        if arg1=="TW_LFG" and string.find(arg2,"^S2C_GROUPS_STATUS;") then
            lft=true
            if not probe then finishCheck() end
        elseif probe and arg4==probe.name then
            if arg1=="TW_CHAT_MSG_WHISPER" then
                if arg2=="INSShowTransmogs" then probe.request=true end
                if arg2=="INSTransmogs;start;0;0" then probe.reply=true end
            elseif arg1==probe.prefix and arg2=="INSShowTransmogs" then probe.echo=true end
        end
    end)
    if _G.LFT_ADDON_PREFIX=="TW_LFG" then
        deadline=GetTime()+15
        check:RegisterEvent("CHAT_MSG_ADDON")
        check:SetScript("OnUpdate",checkTime)
    end
    _G.SLASH_DFUIINSPECT1="/dfinspect"
    _G.SlashCmdList.DFUIINSPECT=function()
        if probe then return end
        if InspectFrame and InspectFrame:IsVisible() then
            inspectMessage("请先关闭观察窗口再自检。","Close Inspect before running the check.")
            return
        end
        local name=UnitName("player")
        if not name or name=="" or not _G.TransmogFrame or not _G.SendAddonMessage then
            inspectMessage("本机幻化组件或发送接口不可用。","Transmog or addon messaging unavailable.")
            return
        end
        probe={name=name,prefix="TW_CHAT_MSG_WHISPER<"..name..">"}
        deadline=GetTime()+8
        check:RegisterEvent("CHAT_MSG_ADDON")
        check:SetScript("OnUpdate",checkTime)
        if not pcall(_G.SendAddonMessage,probe.prefix,"INSShowTransmogs","GUILD") then
            probe=nil
            finishCheck()
            inspectMessage("自检发送接口报错。","Self check send failed.")
            return
        end
        inspectMessage("观察自检已开始，8 秒后显示结果。","Inspect check started. Results in 8 seconds.")
    end

    -- 通用纹理隐藏：保留图标/头像/高亮/状态条
    -- GetRegions 不递归：只扫直属 region，子 frame（HK/DK 数据条、TWTalentFrame 等）不受影响
    local function HideBlizzardTextures(frame)
        if not frame then return end
        local regions = {frame:GetRegions()}
        for i = 1, table.getn(regions) do
            local region = regions[i]
            if region:GetObjectType() == "Texture" then
                local name = region:GetName()
                local texture = region:GetTexture()
                local skip = false
                if name then
                    if string.find(name, "Icon") or string.find(name, "Portrait") or string.find(name, "Check") or string.find(name, "Highlight") then
                        skip = true
                    end
                end
                if texture and (string.find(texture, "Icon") or string.find(texture, "Portrait") or string.find(texture, "StatusBar")) then
                    skip = true
                end
                if not skip then
                    region:Hide()
                end
            end
        end
    end

    local function matchingTarget()
        local unit=InspectFrame.unit
        if not unit or not UnitExists(unit) or not UnitExists("target") then return end
        if unit=="target" or UnitIsUnit(unit,"target") then return UnitName(unit) end
    end

    local function SkinTalents(customBg)
        if not InspectTalentsFrame or not TWTalentFrame then return end

        -- TWTalentFrame toplevel="true" 显示时自动蹿层会盖住 DF 金属框 → 压回
        if TWTalentFrame.SetToplevel then TWTalentFrame:SetToplevel(false) end

        -- 暗岩石凹陷承载树插画。levelOffset 0：压到 customBg 同级，
        -- 低于 TWTalentFrame（插画/天赋按钮天然浮其上）
        local talentInset = DFUI.CreateRetailInset(customBg, {
            name         = "DFUI_InspectTalentInset",
            anchors      = {3, -58, -6, 6},
            levelOffset  = 0,
            followFrames = {InspectTalentsFrame},
        })
        talentInset.bg:SetVertexColor(0.35, 0.32, 0.28)   -- 暗岩石凹陷底（同玩家天赋页）

        -- 树插画：弃用原生 4 拼重锚缩放（只动得了 TopLeft，其余三块锚链/尺寸对不齐 → 铺不满凹陷）
        -- → 改玩家天赋页(ui\talents.lua)同款：单张预裁 POT 整图 dfbg_<树名> SetAllPoints 铺满凹陷，
        --   素材 media\tex\talents\ 27 张全职业树齐。树名从原生 TopLeft 纹理路径解析
        --   在原生更新后同步树名、选中页签和插画。
        local bgPieces = {TWTalentFrameBackgroundTopLeft, TWTalentFrameBackgroundTopRight,
                          TWTalentFrameBackgroundBottomLeft, TWTalentFrameBackgroundBottomRight}
        for i = 1, 4 do
            if bgPieces[i] then bgPieces[i]:SetAlpha(0) end   -- Update 只 SetTexture 不碰 alpha，恒隐
        end
        -- ⭐ BORDER 层，不用 SetDrawLayer 第二参：1.12 下 subLevel 被静默忽略，写 ("BACKGROUND",2)
        --    会与 talentInset.bg（铺满的暗岩石）同落 BACKGROUND → 同层顺序不稳、岩石随机盖住插画。
        --    与本文件 :235 的 inspectCharBg 同一约定（bg=BACKGROUND < BORDER < 描线 ARTWORK < 圆角 OVERLAY）。
        local illust = talentInset:CreateTexture(nil, "BORDER")
        illust:SetAllPoints(talentInset)
        illust:SetAlpha(1.0)   -- 同玩家天赋页：0.9 会掺 10% 暗岩石底进画面拉低对比，提亮已烘进素材

        -- 比例修正：dfbg_* 内容 568×620(=0.917) 非等比压进 512² 画布，本面板 inset 331×361(=0.917)
        -- → 恰好全采不裁。仍走工厂而不是写死 (0,1,0,1)：inset anchors 将来一改就自动跟上，
        --   不用回头重裁素材（玩家天赋页 0.593 就是靠同一个工厂横向裁回去的）。
        local function FitIllust()
            DFUI.FitIllustCrop(illust, talentInset, DFUI.DFBG_SRC_W, DFUI.DFBG_SRC_H)
        end

        local illustName
        local function UpdateTalentIllust()
            local path = TWTalentFrameBackgroundTopLeft and TWTalentFrameBackgroundTopLeft:GetTexture()
            local base = string.lower(path or "")
            base = string.gsub(base, "%.blp$", "")
            base = string.gsub(base, "%.tga$", "")
            local _, _, name = string.find(base, "([^\\/]+)%-topleft$")
            if name and name == illustName and illust:GetTexture() then return end
            if name and DFUI.TrySetTexture(illust, DFUI:GetInfoOrCons("tex").."talents\\dfbg_" .. name) then
                illustName = name
                FitIllust()     -- 换树后重设采样窗口（SetTexture 后一律重设，别赌 texcoord 是否被保留）
                illust:Show()
            else
                -- 保留凹陷底，下一次同步继续尝试，避免残留上一个天赋树的插画。
                illustName = nil
                illust:Hide()
            end
        end
        -- inset 建出来时是 Hide 状态，双锚 frame 此时 GetTop 可能为 nil（上面已守卫 → no-op）
        -- → 显示时再算一次兜底。用 HookScript 不用 SetScript：工厂当前没给 inset 设 OnShow，
        --   但 followFrames 逻辑将来若改成挂 inset 自身，SetScript 会把它顶掉。
        HookScript(talentInset, "OnShow", FitIllust)

        -- 树 Tab 贴皮：灭 TabButtonTemplate 原生纹理后套 DF 子 tab 皮。
        -- PanelTemplates 切换会反复 Show 这些纹理，SetTexture(nil) 才恒隐。
        -- 保留点击逻辑，选中态文字色走 Button 状态色
        -- （PanelTemplates 选中即 Disable → 白，未选中 Enable → 金）
        for i = 1, 3 do
            local tab = getglobal("TWTalentFrameTab" .. i)
            if tab and not tab._dfSubTabSkin then
                tab._dfSubTabSkin = true
                local pieces = {"Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled"}
                for j = 1, 6 do
                    local t = getglobal("TWTalentFrameTab" .. i .. pieces[j])
                    if t then t:SetTexture(nil) end
                end
                local hl = tab.GetHighlightTexture and tab:GetHighlightTexture()
                if hl then hl:SetTexture(nil) end
                tab._label = tab:GetFontString()
                DFUI.ApplySubTabSkin(tab)
                local style = DFUI.Typography
                if tab.SetTextColor then tab:SetTextColor(style.Color("subTab")) end
                if tab.SetHighlightTextColor then tab:SetHighlightTextColor(style.Color("subTab", "hover")) end
                if tab.SetDisabledTextColor then tab:SetDisabledTextColor(style.Color("subTab", "selected")) end
            end
        end

        -- Native TabResize runs again whenever the talent data arrives.
        InspectTalentsFrame:SetFrameLevel(talentInset:GetFrameLevel()+1)
        if TWTalentFrameScrollFrame then
            TWTalentFrameScrollFrame:ClearAllPoints()
            TWTalentFrameScrollFrame:SetPoint("TOPLEFT",talentInset,"TOPLEFT",6,-5)
            TWTalentFrameScrollFrame:SetHeight(345)
        end
        local function syncTree()
            UpdateTalentIllust()
            for i=1,3 do
                local tab=getglobal("TWTalentFrameTab"..i)
                if tab and tab.SetSelected then
                    tab:ClearAllPoints()
                    tab:SetPoint("TOPLEFT",customBg,"TOPLEFT",50+(i-1)*94,-26)
                    tab:SetWidth(91)
                    tab:SetHeight(32)
                    tab:RefreshSubTabWidth()
                    tab:SetSelected(i==TWTalentFrame.selectedTab)
                    local text=tab:GetFontString()
                    if text then
                        text:SetWidth(85)
                        text:ClearAllPoints()
                        text:SetPoint("CENTER",tab,"CENTER",0,tab._dfSelState and -4 or -8)
                    end
                end
            end
        end
        local update=_G.TWTalentFrame_Update
        if update then
            _G.TWTalentFrame_Update=function()
                update()
                syncTree()
            end
        end
        HookScript(TWTalentFrame,"OnShow",syncTree)
        HookScript(InspectTalentsFrame,"OnHide",function()
            TWTalentFrame:Hide()
            illustName=nil
            illust:Hide()
        end)
        illust:Hide()
        illustName=nil
        if DFUI.AttachMinimalScrolls then
            DFUI.AttachMinimalScrolls(InspectTalentsFrame, {
                {sf = "TWTalentFrameScrollFrame", sb = "TWTalentFrameScrollFrameScrollBar"},
            })
        end
        -- 滚动条旁 2 块 UI-Character-ScrollBar 装饰纹理
        HideBlizzardTextures(TWTalentFrameScrollFrame)
    end

    local function SkinInspectFrame()
        if skinned or not InspectFrame then return end
        skinned = true

        -- 隐藏主框架 + 所有子框架的暴雪纹理
        HideBlizzardTextures(InspectFrame)
        HideBlizzardTextures(InspectPaperDollFrame)
        HideBlizzardTextures(InspectHonorFrame)
        if InspectTalentsFrame then HideBlizzardTextures(InspectTalentsFrame) end
        if InspectArenaFrame then HideBlizzardTextures(InspectArenaFrame) end

        -- 隐藏所有暴雪 Tab
        for i = 1, 5 do
            local tab = getglobal("InspectFrameTab" .. i)
            if tab then tab:Hide() end
        end
        if InspectFrameCloseButton then InspectFrameCloseButton:Hide() end

        local customBg = DFUI.CreatePaperDollFrame("DFUI_InspectBg", InspectFrame, 384, 512, 1)
        customBg:SetPoint("TOPLEFT", InspectFrame, "TOPLEFT", 12, -12)
        customBg:SetPoint("BOTTOMRIGHT", InspectFrame, "BOTTOMRIGHT", -32, 75)
        DFUI.StylePanelTitle(customBg, InspectNameText)
        InspectNameText:SetWidth(216)
        customBg:SetFrameLevel(InspectFrame:GetFrameLevel() + 1)
        customBg.Bg:SetDrawLayer("BACKGROUND", -1)

        -- 头像
        if InspectFramePortrait then
            InspectFramePortrait:SetWidth(62)
            InspectFramePortrait:SetHeight(62)
            DFUI.AttachPortrait(customBg, InspectFramePortrait)
        end

        local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(InspectFrame) end)
        closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
        closeButton:SetWidth(20)
        closeButton:SetHeight(20)
        closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

        -- Keep the native unit, transmog and slot scripts. The layout follows
        -- the paper doll only, so the stage cannot cover honor or talents.
        if InspectPaperDollFrame and InspectModelFrame and InspectLevelText
            and InspectModelFrameRotateLeftButton and InspectModelFrameRotateRightButton then
            local left=CreateFrame("Frame",nil,InspectPaperDollFrame)
            left:SetWidth(338)
            left:SetHeight(424)
            left:SetPoint("TOP",customBg,"TOP",0,0)
            left:SetFrameLevel(customBg:GetFrameLevel()+1)
            InspectPaperDollFrame.dfLayout=left
            local scene=left:CreateTexture(nil,"BACKGROUND")
            DFUI.SetupPaperDoll(left,scene,true)
        else
            DFUI.ItemInfo:Bind(InspectPaperDollFrame,true)
        end

        -- ===== 荣誉/竞技场页：marble 凹陷（两页共用，同玩家面板 honorInset）=====
        local honorInset = DFUI.CreateRetailInset(customBg, {
            name         = "DFUI_InspectHonorInset",
            anchors      = {9, -51, -10, 6},
            followFrames = {InspectHonorFrame, InspectArenaFrame},
        })
        -- 抬两页跨过 honorInset：数据 FontString/槽位底图浮在 marble 之上
        if InspectHonorFrame then InspectHonorFrame:SetFrameLevel(honorInset:GetFrameLevel() + 1) end
        if InspectArenaFrame then InspectArenaFrame:SetFrameLevel(honorInset:GetFrameLevel() + 1) end

        DFUI.SkinHonorPage("InspectHonorFrame",honorInset)
        DFUI.SkinArenaTeams("InspectArenaFrame",honorInset)
        SkinTalents(customBg)

        -- Only equipment is keyed by InspectFrame.unit. Turtle's other pages use target.
        local pages={InspectPaperDollFrame,InspectHonorFrame,InspectArenaFrame,InspectTalentsFrame}
        local tabs={}
        local activeName,completedTree,interrupted
        local status=CreateFrame("Frame",nil,customBg)
        status:SetAllPoints(customBg)
        status:SetFrameLevel(customBg:GetFrameLevel()+5)
        local waiting=DFUI.Typography.Apply(status:CreateFontString(nil,"OVERLAY"),"body")
        waiting:SetPoint("CENTER",status,"CENTER",0,0)
        waiting:SetWidth(278)
        waiting:Hide()
        local crest=status:CreateTexture(nil,"ARTWORK")
        crest:SetWidth(42)
        crest:SetHeight(42)
        crest:SetPoint("BOTTOM",waiting,"TOP",0,10)
        crest:Hide()
        local diagnostic=DFUI.tools.HelpButton(status)
        diagnostic:SetPoint("LEFT",waiting,"RIGHT",0,0)
        status.diagnostic=diagnostic
        local function pending(cn,en)
            diagnostic:SetHelp()
            waiting:SetText(GetLocale()=="zhCN" and cn or en)
            waiting:Show()
        end
        local readingTalents
        local function stopReading()
            diagnostic:SetHelp()
            readingTalents=nil
            status:SetScript("OnUpdate",nil)
            status:UnregisterEvent("CHAT_MSG_ADDON")
            waiting:Hide()
            crest:Hide()
        end
        local function current(page)
            return activeName and page:IsVisible() and activeName==matchingTarget()
        end
        local function showPage(id)
            local name=id~=1 and matchingTarget()
            if id~=1 and not name then
                DFUI.Inventory:Message(DFUI.L("请先选中正在观察的玩家，再查看荣誉、天赋或竞技场。"))
                id=1
            end
            -- Show() on an already visible page does not run its XML OnShow.
            if id==4 and current(InspectTalentsFrame) then
                if not readingTalents and TWTalentFrame and not TWTalentFrame:IsVisible()
                    and _G.InspectTalentsFrame_OnShow then
                    _G.InspectTalentsFrame_OnShow()
                end
                return
            end
            stopReading()
            activeName=id~=1 and name or nil
            for i=1,4 do
                if pages[i] and i~=id then pages[i]:Hide() end
                if tabs[i] then tabs[i]:SetSelected(i==id) end
            end
            customBg.selectedTab=tabs[id]
            PanelTemplates_SetTab(InspectFrame,id)
            if id==2 and HasInspectHonorData and not HasInspectHonorData() then
                InspectHonorFrame:SetAlpha(0)
                local faction=UnitFactionGroup and UnitFactionGroup("target")
                if faction=="Alliance" or faction=="Horde" then
                    crest:SetTexture(TEX.."unitframes\\UI-PVP-"..faction..".blp")
                    crest:Show()
                end
                pending(activeName.." · 荣誉\n正在读取荣誉数据…",activeName.." · Honor\nWaiting for honor data…")
            end
            pages[id]:Show()
        end
        local function addPage(id,label,width)
            if pages[id] then tabs[id]=customBg:AddTab(label,function() showPage(id) end,width) end
        end
        addPage(1,"角色",72)
        addPage(2,"荣誉",72)
        addPage(4,"天赋",72)
        -- 本服观察天赋的超时提示要求再次点击当前页发起重试。
        if tabs[4] then tabs[4].retryOnClick=true end
        addPage(3,"竞技场",72)
        if InspectArenaFrame then
            HookScript(InspectArenaFrame,"OnEvent",function()
                if not recording or event~="CHAT_MSG_ADDON" or arg1~="TW_ARENA"
                    or type(arg2)~="string" or not current(InspectArenaFrame) then return end
                -- Inspect replies include the target between two field delimiters.
                -- A player's own S2C_INFO has no such name field.
                if string.find(arg2,"S2C_INFO;"..activeName..";",1,true)~=1 or UnitIsUnit("target","player") then return end
                _G.DFUI_CharacterDB=_G.DFUI_CharacterDB or {}
                local db=_G.DFUI_CharacterDB
                db.arenaInspectLog=db.arenaInspectLog or {}
                local entries=db.arenaInspectLog
                if table.getn(entries)>=20 then table.remove(entries,1) end
                table.insert(entries,{target=activeName,prefix=arg1,raw=arg2,at=date("%Y-%m-%d %H:%M:%S")})
                inspectMessage("已记录竞技场回包，输入 /dfarena show 查看。","Arena reply captured. Use /dfarena show to view it.")
            end)
        end
        local receive=_G.InspectTalentsFrame_HandleMessage
        if receive and InspectTalentsFrame and TWTalentFrame then
            HookScript(TWTalentFrame,"OnShow",function()
                if current(InspectTalentsFrame) then stopReading() end
            end)
            HookScript(InspectTalentsFrame,"OnHide",stopReading)
            -- Some clients use OctoTurtleBridge, others use Turtle_General.
            -- Count raw events separately from the native handler during this request.
            local forwarded=_G.OctoTurtleBridgeFrame~=nil
            local function reply(message,sender)
                local t=readingTalents
                if not t or not current(InspectTalentsFrame) then return end
                if sender~=activeName then
                    t.mismatch=true
                    return
                end
                if string.find(message,"^INSTalentEND;") then
                    completedTree,interrupted=sender,nil
                    t.finished=true
                    if CanInspect and not CanInspect("target") then t.unavailable=true end
                elseif string.find(message,"^INSTalentTabInfo;") then t.tabs=t.tabs+1
                else t.nodes=t.nodes+1 end
                return receive(message,sender)
            end
            local function isReply(message)
                return type(message)=="string" and (string.find(message,"^INSTalentTabInfo;")
                    or string.find(message,"^INSTalentInfo;") or string.find(message,"^INSTalentEND;"))
            end
            -- Octo sends the paper doll's transmog query through the same route.
            -- Compare the two native calls without sending any extra messages.
            local function observeCall(fn,name,command,sample)
                local send=_G.SendAddonMessage
                local prefix="TW_CHAT_MSG_WHISPER<"..name..">"
                DFUI.Tweaks:Before(_G,"SendAddonMessage",function(p,msg,channel)
                    if msg==command and p==prefix then
                        sample.sent=true
                        sample.guild=channel=="GUILD"
                    end
                end)
                local observed=_G.SendAddonMessage
                local ok,err=pcall(fn)
                if _G.SendAddonMessage==observed then _G.SendAddonMessage=send end
                return ok,err
            end
            local route=CreateFrame("Frame",nil,InspectFrame)
            local paper
            route:SetScript("OnEvent",function()
                if not paper or type(arg2)~="string" then return end
                if arg1=="TW_CHAT_MSG_WHISPER" and arg4==paper.name then
                    if string.find(arg2,"^INSTransmogs;") then paper.transmog=true end
                    if readingTalents then
                        paper.whispers=paper.whispers+1
                        if isReply(arg2) then paper.replies=paper.replies+1 end
                    end
                elseif readingTalents and arg1=="TW_CHAT_MSG_WHISPER<"..paper.name..">"
                    and arg2=="INSTalentShow" then paper.echo=true end
            end)
            local function clearRoute()
                paper=nil
                route:UnregisterEvent("CHAT_MSG_ADDON")
            end
            HookScript(InspectFrame,"OnHide",clearRoute)
            local openPaper=_G.InspectPaperDollFrame_OnShow
            if openPaper then
                _G.InspectPaperDollFrame_OnShow=function()
                    clearRoute()
                    local name=matchingTarget()
                    if not name then return openPaper() end
                    paper={name=name,whispers=0,replies=0}
                    route:RegisterEvent("CHAT_MSG_ADDON")
                    local ok,err=observeCall(openPaper,name,"INSShowTransmogs",paper)
                    if not ok then clearRoute() error(err) end
                end
            end
            status:SetScript("OnEvent",function()
                local t=readingTalents
                if not t or not isReply(arg2) then return end
                if arg1~="TW_CHAT_MSG_WHISPER" then t.otherPrefix=true return end
                t.raw=t.raw+1
                if arg4==activeName and string.find(arg2,"^INSTalentEND;") then t.rawEnd=true end
                if not forwarded then reply(arg2,arg4) end
            end)
            _G.InspectTalentsFrame_HandleMessage=function(message,sender)
                -- Older Turtle_General also forwards these events, without a named frame.
                if not forwarded and event=="CHAT_MSG_ADDON" and arg1=="TW_CHAT_MSG_WHISPER" and arg2==message then
                    forwarded=true
                end
                if isReply(message) then return reply(message,sender) end
                return receive(message,sender)
            end
            local function tick()
                local t=readingTalents
                if not t or GetTime()-t.started<8 then return end
                stopReading()
                if not current(InspectTalentsFrame) then return end
                local missed=paper and paper.name==activeName and paper.replies>0 and t.raw==0
                local cn,en
                if t.unavailable then
                    cn,en="收到结束包时无法观察目标","Target unavailable at end of reply"
                elseif t.finished then
                    cn,en="已收到结束包，天赋树未显示","Reply ended but tree did not open"
                elseif t.rawEnd then
                    cn,en="收到结束包，未转交解析","End marker did not reach the handler"
                elseif t.tabs+t.nodes>0 then
                    cn,en="已收到部分天赋，缺少结束包","Partial reply, no end marker"
                elseif t.mismatch then
                    cn,en="天赋回包与目标姓名不符","Reply sender did not match target"
                elseif t.raw>0 then
                    cn,en="收到天赋回包，未转交解析","Reply did not reach the handler"
                elseif t.otherPrefix then
                    cn,en="天赋消息前缀不匹配","Unexpected talent message prefix"
                elseif missed then
                    cn,en="客户端收到天赋回复，天赋页未收到","Talent replies reached the client but not the tab"
                elseif t.sent then
                    cn,en="已调用发送接口，未收到天赋回包","Request issued, no talent replies"
                else
                    cn,en="未检测到天赋请求","No talent request detected"
                end
                local zh=GetLocale()=="zhCN"
                local label,english="数据不完整","Incomplete talent data"
                if t.unavailable then label,english="暂时无法观察","Target unavailable"
                elseif t.mismatch then label,english="目标不符","Target mismatch"
                elseif t.tabs+t.nodes==0 and t.raw==0 and not t.otherPrefix and not missed then
                    label,english="读取超时","Request timed out"
                end
                local check=t.unavailable or t.mismatch
                pending(label..(check and "\n核对目标后点击「天赋」重试" or "\n点击「天赋」重试"),
                    english..(check and "\nCheck target, then click Talents to retry" or "\nClick Talents to retry"))
                local body=(zh and cn or en)..string.format(zh and "\n回包 %d  ·  分系 %d  ·  天赋 %d" or "\nPackets %d  ·  Trees %d  ·  Talents %d",t.raw,t.tabs,t.nodes)
                if t.raw==0 and paper and paper.name==activeName then
                    body=body..string.format(zh and "\n幻化请求 %d  回复 %d  ·  天赋请求 %d" or "\nTransmog sent %d  reply %d  ·  Talents sent %d",
                        paper.guild and 1 or 0,paper.transmog and 1 or 0,t.guild and 1 or 0)
                        ..string.format(zh and "\n目标消息 %d  天赋 %d  回显 %d" or "\nTarget messages %d  talents %d  echo %d",
                            paper.whispers,paper.replies,paper.echo and 1 or 0)
                end
                diagnostic:SetHelp(zh and label or english,body)
            end
            -- Turtle resets SPEC when it requests B, but keeps loadedFor=A
            -- until B's END. Reopening A in that gap would render B under A.
            local openTree=_G.InspectTalentsFrame_OnShow
            if openTree then
                _G.InspectTalentsFrame_OnShow=function()
                    if readingTalents or not current(InspectTalentsFrame) then return end
                    if completedTree and completedTree~=activeName then interrupted=true end
                    if interrupted and completedTree==activeName then
                        pending("上次观察中断。请先完整查看另一名玩家的天赋，再返回查看。",
                            "Inspection interrupted. Finish inspecting another player's talents first, then return.")
                        return
                    end
                    readingTalents={started=GetTime(),raw=0,tabs=0,nodes=0}
                    pending("正在读取天赋…","Waiting for talents…")
                    status:SetScript("OnUpdate",tick)
                    status:RegisterEvent("CHAT_MSG_ADDON")
                    -- Observe only the synchronous native request. Never replay it or save its contents.
                    if paper then paper.whispers,paper.replies,paper.echo=0,0,nil end
                    local ok,err=observeCall(openTree,activeName,"INSTalentShow",readingTalents)
                    if not ok then
                        stopReading()
                        pending("原生天赋请求报错，点击「天赋」重试。","Native talent request failed. Click Talents to retry.")
                        error(err)
                    end
                    if not IsAddOnLoaded("Blizzard_TalentUI") then
                        stopReading()
                        pending("天赋组件加载失败，点击「天赋」重试。","Talent UI failed to load. Click Talents to retry.")
                    end
                end
            end
        end
        local updateHonor=_G.InspectHonorFrame_Update
        if updateHonor and InspectHonorFrame then
            _G.InspectHonorFrame_Update=function()
                if not current(InspectHonorFrame) or (HasInspectHonorData and not HasInspectHonorData()) then return end
                updateHonor()
                InspectHonorFrame:SetAlpha(1)
                waiting:Hide()
                crest:Hide()
            end
        end
        if _G.InspectFrame_ShowSubFrame then
            local original=_G.InspectFrame_ShowSubFrame
            _G.InspectFrame_ShowSubFrame=function(name)
                for id=1,4 do
                    if pages[id] and pages[id]:GetName()==name then return showPage(id) end
                end
                return original(name)
            end
        end
        HookScript(InspectFrame,"OnHide",function()
            -- The parent is already hidden, so no native request is made for the cleared unit.
            showPage(1)
        end)
        HookScript(InspectFrame,"OnEvent",function()
            if activeName and activeName~=matchingTarget() then showPage(1) end
        end)
        CenterFrame(InspectFrame)
        HookScript(InspectFrame, "OnShow", function()
            customBg:Show()
        end)
    end

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("ADDON_LOADED")
    frame:SetScript("OnEvent", function()
        if arg1 == "Blizzard_InspectUI" then
            SkinInspectFrame()
        end
    end)

    if InspectFrame then
        SkinInspectFrame()
    end

    local callbacks = {}
    DFUI:NewCallbacks("Inspect", callbacks)
end)

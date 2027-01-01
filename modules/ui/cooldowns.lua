-- ═══════════════════════════════════════════════════════════════
-- 冷却时间数字显示模块
-- 在技能/物品冷却时显示倒计时数字
-- ═══════════════════════════════════════════════════════════════

DFUI:NewDefaults("Cooldowns", {
    enabled = {true},
    showText = {true, "checkbox", nil, nil, "通用", 1, "显示冷却数字", nil, nil},
    fontSize = {14, "slider", {8, 32, 1}, "showText", "通用", 2, "字号", "开启「将姓名板计时样式用于原生和第三方冷却」后，动作条和背包等按钮改用姓名板的字号和最短时长。DFUI 法术书仍用此处的设置。"},
    minDuration = {1.5, "slider", {0, 5, 0.5}, "showText", "通用", 3, "最短总冷却时长（秒）", "1.5 秒及以内的冷却始终不显示，设为 0 到 1.5 效果相同。开启「将姓名板计时样式用于原生和第三方冷却」后，动作条和背包等按钮改用姓名板的字号和最短时长。DFUI 法术书仍用此处的设置。"},
    lastSecondTenths = {false, "checkbox", nil, "showText", "通用", 4, "最后 1 秒显示小数", nil, nil},
})

-- The nameplate text object is owned by the plate pool. Ordinary cooldowns
-- use the same formatter when the full nameplate style is selected.
local P=DFUI_Libs.libnameplate
-- 层数在右上角，时间在下方。过小的格子优先保留层数。
function DFUI.DebuffSizes(side, timer, count, both)
    if both then
        if side < 12 then return 0, math.min(count, side) end
        count = math.min(count, math.floor((side-1)/2))
        timer = math.min(timer, side-count-1)
    end
    return math.min(timer, side), math.min(count, side)
end

-- 只在文字或尺寸变化时测量，避免每帧扫描相同的姓名板文字。
function DFUI.FitDebuffText(label, value, side, face, size, flags, compact)
    if size < 5 or side < 6 then return "", size end
    if label.dfValue==value and label.dfSide==side and label.dfFace==face
        and label.dfRequested==size and label.dfFlags==flags and label.dfCompact==compact then
        return label.dfResult,label.dfFitted
    end
    label.dfValue,label.dfSide,label.dfFace=value,side,face
    label.dfRequested,label.dfFlags,label.dfCompact=size,flags,compact
    local width=side-1
    if compact and DFUI.MeasureWidth(value,face,size,flags)>width then value=compact end
    while size>5 and DFUI.MeasureWidth(value,face,size,flags)>width do size=size-1 end
    if size==5 and DFUI.MeasureWidth(value,face,size,flags)>width then value="" end
    label.dfResult,label.dfFitted=value,size
    return value,size
end

-- 时间戳相减会留下浮点尾差，已到达的十分秒边界不要再多进一档。
local function tenthsLeft(seconds)
    return math.max(1,math.ceil(seconds*10-0.000001))
end

local function secondsLabel(seconds,db)
    if db.lastSecondTenths and seconds<1 then
        local n=tenthsLeft(seconds)
        if n<10 then return "0."..n end
    end
    return tostring(math.ceil(seconds))
end

-- 只有姓名板的实时光环控件传入 plateIcon。预览及通用冷却文字可能被其他调用方改写。
local function timerText(text,label,plateIcon)
    if plateIcon and plateIcon.timerText==label then return end
    if not plateIcon and text.GetText and text:GetText()==label then return end
    text:SetText(label)
    if plateIcon then plateIcon.timerText=label end
end

function P:Timer(text,remaining,c,iconSize,requestedSize,stackFontSize,cooldownDB,plateIcon)
    if not remaining or remaining<=0 then timerText(text,"",plateIcon) return end
    local key,value,unit
    if remaining>356400 then key,value,unit="timerDays",remaining/86400,"d"
    elseif remaining>5940 then key,value,unit="timerHours",remaining/3600,"h"
    elseif remaining>99 then key,value,unit="timerMinutes",remaining/60,"m"
    elseif remaining>5 then key,value,unit="timerSeconds",remaining,""
    else key,value,unit="timerLow",remaining,"" end
    local rgb=c[key]
    local size=requestedSize or c.timerSize
    if c.dynamicTimer then size=math.max(size,iconSize and iconSize>0 and math.floor(iconSize*.64+.5) or 16) end
    local font=DFUI.PlateSettings:FontPath(c.timerFont,GetLocale(),c.regionFont)
    local label,compact
    -- 原生按钮沿用共享的字体和颜色，秒数精度由冷却数字选项控制。
    if cooldownDB and unit=="" then
        label=secondsLabel(remaining,cooldownDB)
    elseif remaining<=5 and c.timerTenths then
        label=string.format("%.1f",math.floor(remaining*10+.5)/10)
        compact=tostring(math.ceil(remaining))
    else
        label=math.floor(value+.5)..unit
    end
    -- 普通冷却数字不受姓名板的尺寸限制。
    if stackFontSize~=nil then
        size=DFUI.DebuffSizes(iconSize,size,stackFontSize,stackFontSize>0)
        label,size=DFUI.FitDebuffText(text,label,iconSize,font,size,"OUTLINE",compact)
        -- 最窄的图标上，48h 等三字符时长仍可能超宽。
        if label=="" and unit=="h" and remaining>=86400 and size>=5 then
            label,size=DFUI.FitDebuffText(text,math.ceil(remaining/86400).."d",iconSize,font,size,"OUTLINE")
        end
        if label=="" then timerText(text,"",plateIcon) return end
    end
    if text.dfSize~=size or text.dfFont~=font then
        text:SetFont(font,size,"OUTLINE")
        text.dfSize,text.dfFont=size,font
        if plateIcon then plateIcon.timerR=nil end
    end
    local r,g,b,a=rgb[1],rgb[2],rgb[3],c[key.."Alpha"] or 1
    if not plateIcon then
        text:SetTextColor(r,g,b,a)
        timerText(text,label)
        return
    end
    if plateIcon.timerR~=r or plateIcon.timerG~=g or plateIcon.timerB~=b or plateIcon.timerA~=a then
        text:SetTextColor(r,g,b,a)
        plateIcon.timerR,plateIcon.timerG,plateIcon.timerB,plateIcon.timerA=r,g,b,a
    end
    timerText(text,label,plateIcon)
end

local function detect(cd)
    local parent=cd:GetParent()
    local name=parent and parent:GetName()
    if name and (string.find(name,"^ActionButton%d+$") or string.find(name,"^BonusActionButton%d+$")
        or string.find(name,"^MultiBar%a+Button%d+$") or string.find(name,"^PetActionButton%d+$")
        or string.find(name,"^ShapeshiftButton%d+$") or string.find(name,"^SpellButton%d+$")
        or string.find(name,"^ContainerFrame%d+Item%d+$") or string.find(name,"^Character%a+Slot$")
        or string.find(name,"^Trinket%d+Slot$") or string.find(name,"^BuffButton%d+$")) then
        return "blizzard"
    end
    if name and string.find(name,"^DFUI") then return "dfui" end
    return "foreign"
end
-- 冷却框体的父按钮和名称创建后不变，按名称判断的结果记在框体上。
local function source(cd)
    if cd.dfuiSource then return cd.dfuiSource end
    if not cd.dfuiDetected then cd.dfuiDetected=detect(cd) end
    return cd.dfuiDetected
end

local function swipe(f,hide)
    local cd=f.cooldown
    if hide and f.oldAlpha==nil then
        f.oldAlpha=cd:GetAlpha()
        cd:SetAlpha(0)
    elseif not hide and f.oldAlpha~=nil then
        if cd:GetAlpha()==0 then cd:SetAlpha(f.oldAlpha) end
        f.oldAlpha=nil
    end
end
local function stop(f)
    swipe(f,false)
    if f:IsShown() then f:Hide() end
end

-- 颜色阈值：根据剩余时间着色
local function GetColor(remaining)
    if remaining < 10 then
        return unpack(DFUI.Typography.red)      -- <10秒: 红色
    elseif remaining < 60 then
        return unpack(DFUI.Typography.gold)         -- <1分钟: 黄色
    elseif remaining < 300 then
        return unpack(DFUI.Typography.green)        -- <5分钟: 绿色
    else
        return unpack(DFUI.Typography.disabled)      -- 5分钟+: 灰色
    end
end

-- 格式化剩余时间为简短字符串
local function FormatTime(seconds,db)
    if seconds >= 86400 then
        return string.format('%dd', seconds / 86400)
    elseif seconds >= 3600 then
        return string.format('%dh', seconds / 3600)
    elseif seconds >= 60 then
        return string.format('%dm', seconds / 60)
    else
        return secondsLabel(seconds,db)
    end
end


function P:SharedTimerStyle()
    local c=DFUI.Plates and DFUI.Plates.active and DFUI.Plates.active.config or DFUI.tempDB.Nameplates
    if P:Mode()=="full" and c.useSharedTimers then return c end
end

function P:OrdinaryTimer(text,left,db)
    if text.dfSize~=db.fontSize or text.dfFont then
        text:SetFont(DFUI.Typography.face,db.fontSize,"OUTLINE")
        text.dfSize,text.dfFont=db.fontSize,nil
    end
    timerText(text,FormatTime(left,db))
    text:SetTextColor(GetColor(left))
end

DFUI:NewMod("Cooldowns", 5, function()
    local all={}
    local function update(f,now,full)
        local db=DFUI.tempDB.Cooldowns
        local cd=f.cooldown
        local finish=f.start and (f.start+f.duration)
        local left=finish and (finish-now)
        -- The module gate is evaluated when installing this hook, at login.
        if not left or left<=0 or not db.showText or cd.noCooldownCount
            or cd.pfCooldownText or cd.pfCooldownStyleText==0 or cd.cdText~=f then
            stop(f)
            return
        end
        if full and f.kind~="dfui" then
            local foreign=f.kind=="foreign"
            if (foreign and not full.foreignText) or (not foreign and not full.blizzardText)
                or f.duration<full.totalThreshold or (not foreign and f.duration<=1.5) then
                stop(f)
                return
            end
            swipe(f,foreign and full.hideForeignSwipe and cd.pfCooldownStyleAnimation==nil)
            local parent=cd:GetParent()
            local size=foreign and full.foreignSize or full.blizzardSize
            P:Timer(f.text,left,full,parent:GetHeight(),size,nil,not foreign and db)
        else
            swipe(f,false)
            -- 按总时长过滤公共冷却和短技能，已显示的数字保留到冷却结束。
            if f.duration<=1.5 or f.duration<(db.minDuration or 1.5) then stop(f) return end
            P:OrdinaryTimer(f.text,left,db)
        end
        -- 最后一秒按结束时间对齐，避免逐帧累积误差跳过 0.1 或到期后残留数字。
        if left<=1 then
            f.tick=finish-(tenthsLeft(left)-1)/10
        else
            f.tick=math.min(now+.1,finish-(math.ceil(left)-1))
        end
        if not f:IsShown() then f:Show() end
    end

    local function tick()
        local now=GetTime()
        if this.tick and this.tick>now then return end
        if not this.cooldown:IsShown() then stop(this) return end
        update(this,now,P:SharedTimerStyle())
    end
    local function create(cd)
        local parent=cd:GetParent()
        local f=CreateFrame("Frame",nil,parent)
        f:SetAllPoints(cd)
        f:SetFrameLevel(parent:GetFrameLevel()+2)
        f.text=f:CreateFontString(nil,"OVERLAY")
        f.text:SetPoint("CENTER",0,0)
        f.cooldown=cd
        f:SetScript("OnUpdate",tick)
        f:SetScript("OnHide",function() swipe(f,false) end)
        f:Hide()
        cd.cdText=f
        table.insert(all,f)
        return f
    end
    hooksecurefunc("CooldownFrame_SetTimer",function(cd,start,duration,enable)
        if not cd or not cd.GetParent or not cd:GetParent() then return end
        local f=cd.cdText
        if f and ((type(f)~="table" and type(f)~="userdata") or f.cooldown~=cd) then return end
        if cd.noCooldownCount or cd.pfCooldownText or cd.pfCooldownStyleText==0
            or not start or start<=0 or not duration or duration<=0 or enable==0 or enable==false then
            if f then f.start=nil stop(f) end
            return
        end
        local shared=P:SharedTimerStyle()
        if not f and duration<=1.5 and not shared then return end
        local kind=source(cd)
        local db=DFUI.tempDB.Cooldowns
        if not f and (not db.showText or (shared and
            ((kind=="foreign" and not shared.foreignText) or (kind=="blizzard" and not shared.blizzardText)))) then return end
        -- The client can return an unsigned, wrapped millisecond timestamp.
        local now=GetTime()
        if start>now+2147483.648 then start=start-4294967.296 end
        f=f or create(cd)
        f.start,f.duration,f.kind,f.tick=start,duration,kind,nil
        update(f,now,shared)
    end)
    local function refresh()
        local now,shared=GetTime(),P:SharedTimerStyle()
        for _,f in ipairs(all) do update(f,now,shared) end
    end
    P.refreshTimers=refresh
    DFUI:NewCallbacks("Cooldowns",{showText=refresh,fontSize=refresh,minDuration=refresh,lastSecondTenths=refresh,
        foreignText=refresh,blizzardText=refresh,foreignSize=refresh,blizzardSize=refresh,
        totalThreshold=refresh,hideForeignSwipe=refresh})
end)

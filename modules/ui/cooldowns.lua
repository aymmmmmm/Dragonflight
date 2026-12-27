-- ═══════════════════════════════════════════════════════════════
-- 冷却时间数字显示模块
-- 在技能/物品冷却时显示倒计时数字
-- ═══════════════════════════════════════════════════════════════

DFUI:NewDefaults("Cooldowns", {
    enabled = {true},
    showText = {true, "checkbox", nil, nil, "通用", 1, "显示冷却数字", nil, nil},
    fontSize = {14, "slider", {8, 32, 1}, "showText", "通用", 2, "字号", nil, nil},
    minDuration = {1.5, "slider", {0, 5, 0.5}, "showText", "通用", 3, "最小显示时长(秒)", nil, nil},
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

function P:Timer(text,remaining,c,iconSize,requestedSize,stackFontSize)
    if not remaining or remaining<=0 then text:SetText("") return end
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
    if remaining<=5 and c.timerTenths then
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
        if label=="" then text:SetText("") return end
    end
    if text.dfSize~=size or text.dfFont~=font then
        text:SetFont(font,size,"OUTLINE")
        text.dfSize,text.dfFont=size,font
    end
    text:SetTextColor(rgb[1],rgb[2],rgb[3],c[key.."Alpha"] or 1)
    text:SetText(label)
end

local function source(cd)
    if cd.dfuiSource then return cd.dfuiSource end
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
    f:Hide()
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
local function FormatTime(seconds)
    if seconds >= 86400 then
        return string.format('%dd', seconds / 86400)
    elseif seconds >= 3600 then
        return string.format('%dh', seconds / 3600)
    elseif seconds >= 60 then
        return string.format('%dm', seconds / 60)
    elseif seconds < 1 then
        return string.format('%.1f', seconds)
    else
        return string.format('%d', seconds)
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
    text:SetText(FormatTime(left))
    text:SetTextColor(GetColor(left))
end

DFUI:NewMod("Cooldowns", 5, function()
    local all={}
    local function update(f)
        local db=DFUI.tempDB.Cooldowns
        local cd=f.cooldown
        local full=P:SharedTimerStyle()
        local left=f.start and (f.start+f.duration-GetTime())
        if not left or left<=0 or not db.showText or cd.noCooldownCount
            or cd.pfCooldownText or cd.pfCooldownStyleText==0 or cd.cdText~=f then
            stop(f)
            return
        end
        if full and f.kind~="dfui" then
            db=full
            local foreign=f.kind=="foreign"
            if (foreign and not db.foreignText) or (not foreign and not db.blizzardText)
                or f.duration<db.totalThreshold or (not foreign and f.duration<=1.5) then
                stop(f)
                return
            end
            swipe(f,foreign and db.hideForeignSwipe and cd.pfCooldownStyleAnimation==nil)
            local parent=cd:GetParent()
            local size=foreign and db.foreignSize or db.blizzardSize
            P:Timer(f.text,left,full,parent:GetHeight(),size)
        else
            swipe(f,false)
            if f.duration<=1.5 or left<(db.minDuration or 1.5) then stop(f) return end
            P:OrdinaryTimer(f.text,left,db)
        end
        f:Show()
    end

    local function tick()
        if this.tick and this.tick>GetTime() then return end
        this.tick=GetTime()+.1
        if not this.cooldown:IsShown() then stop(this) return end
        update(this)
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
        if not f and duration<=1.5 and not P:SharedTimerStyle() then return end
        local kind=source(cd)
        local db=DFUI.tempDB.Cooldowns
        local shared=P:SharedTimerStyle()
        if not f and (not db.showText or (shared and
            ((kind=="foreign" and not shared.foreignText) or (kind=="blizzard" and not shared.blizzardText)))) then return end
        -- The client can return an unsigned, wrapped millisecond timestamp.
        if start>GetTime()+2147483.648 then start=start-4294967.296 end
        f=f or create(cd)
        f.start,f.duration,f.kind,f.tick=start,duration,kind,nil
        update(f)
    end)
    local function refresh()
        for _,f in ipairs(all) do update(f) end
    end
    P.refreshTimers=refresh
    DFUI:NewCallbacks("Cooldowns",{showText=refresh,fontSize=refresh,minDuration=refresh,
        foreignText=refresh,blizzardText=refresh,foreignSize=refresh,blizzardSize=refresh,
        totalThreshold=refresh,hideForeignSwipe=refresh})
end)

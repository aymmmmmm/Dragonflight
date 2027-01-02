-- Native options. Existing modules retain their original flags and callbacks.
local N = DFUI.Tweaks
N.options = {}
local function option(mod, key, value, group, label, kind, spec, parent, note)
    local def = {value, kind or "checkbox", spec, parent, group, 30, label, note}
    N.options[mod] = N.options[mod] or {}
    N.options[mod][key] = def
    DFUI:NewDefaults(mod, {[key] = def})
end

-- Keep a decoder for older DFUI1 strings, never re-export this section.
DFUI:NewDefaults("Gui-shag", {shaguSnapshot = {{}}})
for _, mod in ipairs({"Items", "Nameplates", "TargetCast", "MacroTools", "Raid"}) do
    DFUI:NewDefaults(mod, {enabled={true}})
end
option("Ui", "darkFrames", false, "界面增强", "统一暗化原生窗口边框")
option("Ui", "darkTint", {.3,.3,.3}, "界面增强", "暗色边框颜色", "colour", nil, "darkFrames")
option("Ui", "turtleAdjustments", true, "界面增强", "乌龟服适配（自动检测客户端）")
option("Colors", "unitNameClass", false, "单位文字", "按职业着色姓名背景和队友姓名")
option("Colors", "statusTextMode", "原样", "单位文字", "状态文字配色", "dropdown", {"原样","生命渐变与资源色"})
option("Nameplates", "matchScale", true, "原生姓名板", "姓名板跟随界面缩放")
option("Nameplates", "classColor", true, "原生姓名板", "玩家姓名板职业色")
option("Nameplates", "castbar", true, "原生姓名板", "姓名板施法条")
option("TargetCast", "showBar", true, "目标施法条", "显示目标施法和引导进度")
DFUI:NewDefaults("SuperWoW", {castTracking={true}})
DFUI:NewDefaults("Assist", {autoStance={false}})

option("WorldMap","zoneLevels",false,"世界地图","区域推荐等级","checkbox",nil,nil,
    "在大陆地图的地名后显示参考等级。地标和未识别的区域保持原样。")
option("WorldMap", "coordinates", true, "世界地图", "玩家和光标坐标", "checkbox", nil, nil,
    "在世界地图的筛选菜单中，可分别关闭玩家坐标和光标坐标。")
option("WorldMap", "windowed", true, "世界地图", "窗口模式（拖动标题，Shift 滚轮调透明度）")
option("WorldMap", "memberColors", true, "世界地图", "地图成员职业色")
option("WorldMap", "reveal", true, "世界地图", "显示未探索区域")
option("WorldMap", "markers", true, "世界地图", "未探索区域提示", "checkbox", nil, "reveal")
DFUI:NewDefaults("WorldMap", {windowScale={.85}, windowAlpha={1}, windowX={0}, windowY={30}})

option("Items", "sellJunkButton", true, "物品与商人", "手动出售灰色物品")
option("Items", "vendorPrice", true, "物品与商人", "物品提示框显示商人收购价")
option("Items", "qualityBorders", true, "物品与商人", "背包、银行和原生观察框品质边框")
option("Items", "bagRightClick", false, "物品与商人", "右键添加交易或拍卖物品", "checkbox", nil, nil,
    "浏览拍卖行时，右键点击物品可搜索同名物品。按住 Shift 可使用原有右键功能。")
option("Items", "bagSearch", true, "物品与商人", "背包和银行搜索")
option("Tooltip", "unitDetails", true, "增强信息", "显示职业、公会、会阶和生命值")
option("Bars", "macroIcons", true, "动作信息", "识别宏中的技能图标")
option("Bars", "reagentCount", true, "动作信息", "显示施法材料数量")
option("MacroTools", "commands", false, "宏增强", "启用 /equip、/use 及宏指令过滤（重载生效）")
option("Chat", "playerColors", true, "聊天交互", "聊天玩家职业色")
option("Chat", "richLinks", true, "聊天交互", "解析物品、任务和玩家链接")
option("Chat", "shortcuts", true, "聊天交互", "滚轮翻页和方向键历史")
option("Chat", "rememberChannel", true, "聊天交互", "频道记忆（含密语对象）")
option("Chat", "centerInput", false, "聊天交互", "输入框居中并避让动作条")
option("Chat", "history", false, "聊天交互", "按角色保存每窗口最近 30 条消息（关闭即清除）")
option("Chat", "outline", false, "聊天交互", "文字描边")
option("Chat", "timestampFormat", "时分", "时间戳", "时间戳格式", "dropdown", {"时分","时分秒","十二小时"}, "chatTimestamps", "只对新消息生效。")
option("Chat", "timestampBrackets", "[]", "时间戳", "时间戳括号", "dropdown", {"[]","()","<>","无"}, "chatTimestamps", "只对新消息生效。")

DFUI:NewDefaults("Raid",{collapsed={false}})
option("Raid", "partyMode", false, "小队与交互", "普通小队使用团队框架")
option("Raid", "hideParty", true, "小队与交互", "团队框架显示时隐藏原小队框")
option("Raid", "headers", true, "团队布局", "显示小队标题")
option("Raid", "compact", false, "团队布局", "紧凑模式（隐藏资源条）")
option("Raid","dragon",true,"团队布局","巨龙 10.1 样式","checkbox",nil,nil,
    "只切换外观，保留尺寸和增益筛选。紧凑、八向追踪或高度不足时使用增强顶栏。")
option("Raid","greenHealth",false,"团队布局","巨龙样式使用绿色生命条","checkbox",nil,"dragon")
option("Raid","debuffs",true,"团队指示器","巨龙样式显示减益","checkbox",nil,"dragon","独立于可驱散提示，最多显示三个减益。")
option("Raid", "width", 72, "团队布局", "成员宽度", "slider", {48,160,1})
option("Raid", "height", 36, "团队布局", "成员高度（紧凑时固定 12）", "slider", {12,64,1})
option("Raid", "rows", 5, "团队布局", "每行或每列人数（紧凑时固定 40）", "slider", {5,40,5})
option("Raid", "scale", 1, "团队布局", "整体缩放", "slider", {.5,2,.05})
N.raidFlows={"向下，向右换列","向下，向左换列","向上，向右换列","向上，向左换列",
    "向右，向下换行","向左，向下换行","向右，向上换行","向左，向上换行"}
option("Raid","flow",N.raidFlows[1],"团队布局","成员排列方向","dropdown",N.raidFlows)
N.raidSorts={"职责","小队","姓名"}
N.raidGroupSorts={"姓名","团队名单","职责"}
option("Raid","combineGroups",false,"团队布局","合并小队","checkbox",nil,nil,
    "合并后连续排列团队成员，暂时隐藏小队标题。关闭后按小队编号分组，恢复组内排序。只对团队生效。")
option("Raid","groupSortBy",N.raidGroupSorts[1],"团队布局","组内排序","dropdown",N.raidGroupSorts,nil,
    "分开显示时，先按小队编号，再在各小队内排序。默认按姓名让不同客户端保持相同顺序。团队名单沿用本机索引，职责相同或未知时按姓名排列。只对团队生效，普通小队固定自己在前。")
option("Raid","sortBy",N.raidSorts[1],"团队布局","成员排序","dropdown",N.raidSorts,"combineGroups",
    "合并小队时生效。职责相同或未知时按姓名排序。按小队排序时，组内使用本机团队名单顺序。选择姓名可让两端按相同名字排列。只对团队生效，普通小队固定自己在前。")
option("Raid","gap",0,"团队布局","成员间距","slider",{0,10,1})
option("Raid","vertical",false,"团队布局","生命条从下往上填充")
option("Raid","hidePower",false,"团队布局","隐藏资源条")
N.raidPowerSides={"底部","顶部","左侧","右侧"}
option("Raid","powerSide","底部","团队布局","资源条位置","dropdown",N.raidPowerSides)
option("Raid","powerSize",8,"团队布局","资源条厚度","slider",{2,8,1})
option("Raid","smartCenter",false,"团队布局","按满团宽度或高度居中小队")
option("Raid","nameSize",(GetLocale()=="zhCN" or GetLocale()=="zhTW") and 15 or GetLocale()=="koKR" and 11 or 10,"团队布局","成员字号","slider",{8,18,1},nil,
    "最大不超过成员高度减 2，紧凑模式下最大为 10。")
option("Raid","pets",false,"小队与交互","显示普通小队宠物","checkbox",nil,"partyMode")
option("Raid","clique",false,"团队交互","使用 Clique 点击施法（需安装 Clique）")
option("Raid","clickOnDown",false,"团队交互","按下鼠标时触发团队框点击","checkbox",nil,nil,
    "仅影响 DFUI 团队成员格，包括选人、右键菜单和点击施法。开启后按下即生效，移开鼠标不能撤销。")
option("Raid","deficit",0,"团队指示器","生命低于此百分比时，用缺血量代替名字（0 关闭）","slider",{0,100,5})
option("Raid","lowMana",0,"团队指示器","法力低于此百分比时显示蓝色提示（0 关闭）","slider",{0,100,5})
option("Raid","combat",false,"团队指示器","战斗中显示红色边框")
option("Raid", "feedback", true, "团队指示器", "战斗反馈数字")
option("Raid", "dispel", true, "团队指示器", "显示可驱散效果","checkbox",nil,nil,"只显示你的职业能驱散的类型。")
option("Raid", "buffs", true, "团队指示器", "按职业显示重要增益","checkbox",nil,nil,"只显示为你的职业预设的增益，不能自选。")
option("Raid","ownHots",true,"团队指示器","我的持续治疗倒计时","checkbox",nil,"buffs",
    "显示我施放的恢复、回春术和愈合的预计剩余时间。")
option("Raid","ownShield",false,"团队指示器","我的真言术：盾倒计时","checkbox",nil,"buffs",
    "仅在能确认施法者和目标时计时。盾破或被覆盖时清除，不显示吸收量。")
option("Raid","buffLayout","完整优先","团队指示器","增益排布","dropdown",{"完整优先","姓名优先"},"buffs",
    "完整优先保留最多六个增益。姓名优先在空间不足时收起部分增益。两种方式都保留可驱散提示。")
option("Raid", "aggro", true, "团队指示器", "成员被攻击提示")
option("Raid", "prediction", true, "团队指示器", "治疗和复活预读（需启用治疗预读模块）")
option("Raid","healDisplay","条和数字","团队指示器","治疗预读显示","dropdown",{"条和数字","仅条","仅数字"},"prediction")
option("Raid","rangeAlpha",48,"团队指示器","确认超出 40 码时的不透明度（%）","slider",{10,100,1},nil,
    "需要 SuperWoW 测量距离。无法测量时，固定为 88%。")
option("Raid","tracking",false,"八向光环","启用八向光环（成员高度至少 32）","checkbox",nil,nil,
    "填写法术规则后，会停用巨龙样式和它的减益图标。紧凑模式下不显示。")
option("Raid","trackSize",6,"八向光环","光环色块大小","slider",{3,10,1},"tracking",
    "实际大小受成员高度限制。默认高度 36 时最大为 5，高度 64 时最大为 10。")
for _,def in pairs(N.options.Raid) do
    if def[5]=="团队指示器" then def[6]=31 end
    if def[5]=="八向光环" then def[6]=32 end
end
-- The eight rows share a single editor, with ordinary profile keys for each field.
for i,rgb in ipairs({{0,1,0},{1,.5,0},{0,1,1},{1,1,0},{1,0,1},{.6,.6,1},{1,.6,.6},{1,1,1}}) do
    DFUI:NewDefaults("Raid",{["trackSpell"..i]={""},["trackMissing"..i]={false},["trackTint"..i]={rgb}})
end
N.options.WorldMap.windowed[8]="重载生效"
N.options.Ui.turtleAdjustments[8]="重载生效"

function N:CheckValue(mod, key, value)
    local plate = DFUI.PlateSettings and DFUI.PlateSettings.keys[key]
    if plate and plate.mod == mod then return DFUI.PlateSettings:Valid(plate,value) end
    local def = self.options[mod] and self.options[mod][key]
    if mod=="Raid" and string.find(key,"^trackSpell[1-8]$") then
        return type(value)=="string" and string.len(value)<=240 and not string.find(value,"[|%c]")
    elseif mod=="Raid" and string.find(key,"^trackTint[1-8]$") then
        def={DFUI.defaults.Raid[key][1],"colour"}
    end
    if mod == "WorldMap" and key == "windowScale" then return type(value)=="number" and value>=.5 and value<=1.6 end
    if mod == "WorldMap" and key == "windowAlpha" then return type(value)=="number" and value>=.25 and value<=1 end
    if mod=="WorldMap" and (key=="windowX" or key=="windowY") then return type(value)=="number" and math.abs(value)<=10000 end
    if not def then return true end
    if type(value) ~= type(def[1]) then return false end
    if def[2]=="colour" then
        for i=1,3 do
            if type(value[i])~="number" or not (value[i]>=0 and value[i]<=1) then return false end
        end
    elseif def[2] == "dropdown" then
        for _, allowed in ipairs(def[3]) do if allowed == value then return true end end
        return false
    elseif def[2] == "slider" then
        local spec = def[3]
        if not (value >= spec[1] and value <= spec[2]) then return false end
        local steps = (value - spec[1]) / spec[3]
        return math.abs(steps - math.floor(steps+.5)) < .0001
    end
    return true
end

function N:TurtleClient()
    return TargetHPText and TargetHPPercText
end

function N:Turtle()
    return self:TurtleClient() and self:On(33)
end

-- The legacy owner is selected once at login. Never switch hooks in mid-session.
N.external = {}
function N:Own(id)
    return not self.external[id]
end
function N:On(id)
    local row = self.sources[id]
    local db = DFUI.tempDB[row[3]]
    return self:Own(id) and db and db.enabled ~= false and db[row[4]]
end

-- Already-running displays keep their login gate until reload. Their child
-- switches and external ownership still take effect on the original event.
function N:LiveOption(id)
    local row = self.sources[id]
    local db = DFUI.tempDB[row[3]]
    return self:Own(id) and db and db[row[4]]
end

function N:SocialMatch(field,value)
    if not self:On(18) or value==nil or value=="" then return false end
    if field=="zone" then return value==GetRealZoneText() end
    if field=="race" then return value==UnitRace("player") end
    local guild,_,rank=GetGuildInfo("player")
    return (field=="guild" and value==guild) or (field=="rank" and guild and value==rank)
end

-- External chat hooks only colour native widgets. DFUI owns its social rows.
function N:SocialColorsEnabled()
    if not DFUI:GetTempDB("Social","enabled") then return false end
    return DFUI:GetTempDB("Social","classColors")
end

function N:SocialColor(token)
    if self:SocialColorsEnabled() then return DFUI:GetClassColor(token) end
end

-- Hooks are installed after other addons have registered their modules.
function N:Login(fn)
    -- Before VARIABLES_LOADED the name may still arrive normally. Only
    -- listeners installed during the actual late boot missed PLAYER_LOGIN.
    if DFUI.loginQueue and DFUI.profileCharacter then return DFUI:RunLogin(fn) end
    local f=CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent",function()
        f:UnregisterAllEvents()
        DFUI:RunLogin(fn)
    end)
end

-- Only adjacent silent registrations in a single login callback can share a
-- scan. Other listeners (and even a chat notice) can register more commands.
local function commandConflicts(aliases)
    local owners={}
    for _,alias in ipairs(aliases) do owners[alias]=false end
    local kind,find,lower=type,string.find,string.lower
    for name,value in pairs(_G) do
        if kind(value)=="string" and kind(name)=="string" and find(name,"^SLASH_") then
            local alias=lower(value)
            if owners[alias]==false then owners[alias]=name end
        end
    end
    return owners
end

function N:CommandConflicts(aliases)
    -- A third-party registration hook can add another alias synchronously.
    if type(getmetatable)=="function" and (getmetatable(SlashCmdList)~=nil or getmetatable(_G)~=nil) then return end
    return commandConflicts(aliases)
end

-- Check both the alias and the internal key after the other addons load.
function N:RegisterCommand(aliases,key,handler,quiet,owners)
    if not SlashCmdList then return end
    self.commandOwners=self.commandOwners or {}
    if type(aliases)=="string" then aliases={aliases} end
    local prefix="SLASH_"..key
    local busy=SlashCmdList[key]
    for i,alias in ipairs(aliases) do
        busy=busy or _G[prefix..i]
        if owners and owners[alias]==nil then owners=nil end
    end
    owners=owners or commandConflicts(aliases)
    -- FrameXML stops at the first missing alias. Pack only free slots.
    local count=0
    for _,alias in ipairs(aliases) do
        local owner=owners[alias] or busy and key
        self.commandOwners[alias]=owner or "DFUI"
        if owner then
            if not quiet then DEFAULT_CHAT_FRAME:AddMessage("DFUI 保留已有命令 "..alias.." ("..owner..")") end
        else
            count=count+1
            _G[prefix..count]=alias
            owners[alias]=prefix..count
        end
    end
    if count>0 then SlashCmdList[key]=handler end
end

function N:Before(obj,key,fn)
    DFUI.env.hooksecurefunc(key,fn,false,obj)
end

function N:After(obj,key,fn)
    DFUI.env.hooksecurefunc(key,fn,true,obj)
end

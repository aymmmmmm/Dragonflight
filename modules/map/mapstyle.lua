-- 地图专用。10.1.0.50000 原图裁片，四周各复制一个边缘像素，避免缩放串色。
setfenv(1,DFUI:GetEnv())
local P=DFUI.MapQuestCompat
local S={}
DFUI.MapStyle=S

-- 1.12 按任务等级判定，返回的颜色表通常没有 font。只在地图内替换旧端纯黄。
-- 常态与悬停取自 10.1 Constants.lua 的 QuestDifficultyColors / QuestDifficultyHighlightColors。
local questGold={r=1,g=.82,b=0}
local questTones={
    {1,.10,.10, "QuestDifficulty_Impossible",    {r=1,g=.40,b=.40}},
    {1,.50,.25, "QuestDifficulty_VeryDifficult", {r=1,g=.75,b=.44}},
    {1,.82,0,   "QuestDifficulty_Difficult",     {r=1,g=1,b=.10}},
    {.25,.75,.25,"QuestDifficulty_Standard",     {r=.43,g=.93,b=.43}},
    {.50,.50,.50,"QuestDifficulty_Trivial",      {r=.70,g=.70,b=.70}},
}
function S.QuestColor(level,hover)
    if not level or level<=0 or not GetDifficultyColor then return end
    local c=GetDifficultyColor(level,true)
    if not c then return end
    if c.r==1 and c.g==1 and c.b==0 then c=questGold end
    if not hover then return c end
    for _,tone in ipairs(questTones) do
        if c.font==tone[4] or (c.r==tone[1] and c.g==tone[2] and c.b==tone[3]) then
            return tone[5]
        end
    end
    return {r=math.min(1,c.r+.2),g=math.min(1,c.g+.2),b=math.min(1,c.b+.2)}
end

local T=DFUI.Typography
local media=DFUI:GetInfoOrCons("media").."map\\"
-- 1.12 实机无法显示 1024 宽的整张图集。原尺寸裁片，格式为页号、左右、上下。
local atlas={media.."journal-main.tga",media.."journal-parts.tga",media.."journal-details.tga",media.."journal-rewards.tga"}
local heights={512,256,512,512}
local uv={
    -- QuestMapLogAtlas 904010，保留原始像素和一像素护边。
    detailPaper={3,1,288,1,465},
    detailTop={4,1,288,278,329},
    rewardEdge={4,1,288,363,409},
    rewardItem={4,1,103,331,361},
    rewardPaper={4,1,288,1,276},
    book={1,1,288,1,511},
    insetSide={1,290,293,1,257},
    metalTL={1,295,445,1,151},
    metalTR={1,295,445,153,303},
    tip={1,447,511,1,65},
    metalBL={1,447,511,67,131},
    metalBR={1,447,511,133,197},
    story={2,1,261,1,59},
    selected={2,1,261,61,119},
    upL={1,447,463,199,245},
    upM={1,465,481,199,245},
    upR={1,483,499,199,245},
    overL={1,447,463,247,293},
    overM={1,465,481,247,293},
    overR={1,483,499,247,293},
    pushL={1,447,463,295,341},
    pushM={1,465,481,295,341},
    pushR={1,483,499,295,341},
    searchM={2,263,487,1,41},
    searchL={1,290,306,305,345},
    searchR={1,308,324,305,345},
    divider={2,1,261,121,158},
    offer={1,326,358,305,337},
    ready={1,360,392,305,337},
    hide={1,394,426,305,337},
    show={1,326,358,339,371},
    hideDown={1,360,392,339,371},
    showDown={1,394,426,339,371},
    check={1,428,460,343,375},
    glass={1,462,486,343,367},
    active={1,488,507,343,362},
    trim={2,1,261,160,178},
    shine={1,290,418,373,389},
    tipL={1,488,495,364,380},
    tipR={1,497,504,364,380},
    fold={1,462,477,369,383},
    unfold={1,420,435,377,391},
    down={1,437,451,377,385},
    tipT={1,479,495,382,389},
    tipB={1,453,469,385,392},
    tipTL={1,497,504,382,389},
    tipTR={1,437,444,387,394},
    tipBL={1,290,297,391,398},
    tipBR={1,299,306,391,398},
    insetT={2,1,257,180,183},
    insetB={2,1,257,185,188},
}
local function crop(t,r)
    local h=heights[r[1]]
    t:SetTexCoord(r[2]/512,r[3]/512,r[4]/h,r[5]/h)
    return t
end
function S.Set(t,id)
    local r=uv[id]
    t:SetTexture(atlas[r[1]])
    return crop(t,r)
end
-- 旧客户端启动后新增的图集页可能在 /reload 后仍不可读。失败时不要套用新页的 UV。
function S.TryImage(frame,id,layer)
    local r=uv[id]
    local t=frame:CreateTexture(nil,layer)
    if DFUI.TrySetTexture(t,atlas[r[1]]) then return crop(t,r) end
    t:Hide()
end
function S.Image(frame,id,layer,w,h)
    local t=S.Set(frame:CreateTexture(nil,layer),id)
    if w then t:SetWidth(w) end
    if h then t:SetHeight(h) end
    return t
end

function S.Frame(frame)
    frame.Bg:SetTexture(media.."journal-rock.tga")
    for i,key in ipairs({"metalTL","metalTR","metalBL","metalBR"}) do
        S.Set(frame.edges[i],key)
    end
end
function S.Inset(frame)
    S.Set(frame.edges.top,"insetT")
    S.Set(frame.edges.bot,"insetB")
    S.Set(frame.edges.left,"insetSide")
    S.Set(frame.edges.right,"insetSide")
end
function S.RedButton(b)
    b.normalTex:SetTexture(media.."map-buttons.tga")
    b.pushedTex:SetTexture(media.."map-buttons.tga")
    local hl=b:GetHighlightTexture()
    if hl then hl:SetTexture(media.."map-buttons.tga") end
end

-- 3 片固定端帽。地图工具、筛选、区域切换和 pfQuest 共用原版 Dropdown。
local function backing(b)
    local l=S.Image(b,"upL","BACKGROUND",8)
    l:SetPoint("TOPLEFT",b,"TOPLEFT",0,0)
    l:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",0,0)
    local r=S.Image(b,"upR","BACKGROUND",8)
    r:SetPoint("TOPRIGHT",b,"TOPRIGHT",0,0)
    r:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",0,0)
    local m=S.Image(b,"upM","BACKGROUND")
    m:SetPoint("TOPLEFT",l,"TOPRIGHT",0,0)
    m:SetPoint("BOTTOMRIGHT",r,"BOTTOMLEFT",0,0)
    local state="up"
    return function(nextState)
        if state==nextState then return end
        state=nextState
        S.Set(l,state.."L") S.Set(m,state.."M") S.Set(r,state.."R")
    end
end

-- 10.1 NavigationBar.xml 的 30 高箭头与横向底纹，压入旧端 33 高的工具区。
-- 地图选择仍由切换区域菜单处理，不给路径增加无功能的下拉箭头。
function S.NavPath(path,host)
    -- 底槽属于外框，层级低于工具按钮和 pfQuest 下拉。路径自身只负责可点击区。
    local bg=(host or path):CreateTexture(nil,"ARTWORK")
    local probe=path:CreateTexture(nil,"BACKGROUND")
    probe:Hide()
    if not DFUI.TrySetTexture(bg,media.."cs_helptextures_tile.blp") or
        not DFUI.TrySetTexture(probe,media.."cs_helptextures.blp") then
        bg:Hide()
        return
    end
    bg:SetTexCoord(0,1,96/512,130/512)
    bg:SetPoint("LEFT",path,"LEFT",0,0)
    bg:SetHeight(31)
    return bg
end

function S.NavSegment(b,home)
    local body=b:CreateTexture(nil,"BACKGROUND")
    local arrow=b:CreateTexture(nil,"ARTWORK")
    body:SetPoint("LEFT",b,"LEFT",0,0)
    body:SetPoint("RIGHT",b,"RIGHT",0,0)
    body:SetHeight(26)
    body:SetTexture(media..(home and "cs_helptextures.blp" or "cs_helptextures_tile.blp"))
    arrow:SetTexture(media.."cs_helptextures.blp")
    arrow:SetPoint("LEFT",b,"RIGHT",0,0)
    arrow:SetWidth(14) arrow:SetHeight(26)
    b.navArrow=arrow
    b.navPaint=function(down,over)
        if home then
            local y=down and 33 or 1
            body:SetTexCoord(232/512,337/512,y/128,(y+30)/128)
            arrow:SetTexCoord(337/512,360/512,y/128,(y+30)/128)
        else
            local y=down and 64 or 32
            body:SetTexCoord(0,1,y/512,(y+30)/512)
            local x=down and 324 or 455
            local top=down and 97 or 38
            arrow:SetTexCoord(x/512,(x+21)/512,top/128,(top+30)/128)
        end
        body:SetAlpha(over and 1 or .9)
    end
end

function S.Button(parent,width,text,click,kind)
    local b=CreateFrame("Button",nil,parent)
    b:SetFrameLevel(parent:GetFrameLevel()+5)
    b:SetWidth(width) b:SetHeight(23)
    local crumb,drop=kind=="crumb",kind=="drop"
    local menu=kind=="menu"
    local face=not crumb and not menu and backing(b)
    if drop then
        b.arrow=S.Image(b,"down","ARTWORK",12,7)
        b.arrow:SetPoint("RIGHT",b,"RIGHT",-7,0)
    end
    local label=b:CreateFontString(nil,"OVERLAY")
    b.label=label
    local over,down,styled
    -- 菜单项是列表行，下拉框显示当前值，其余为按钮，23 高的按钮取正文字号。
    local role=menu and "rowMain" or drop and "value" or "button"
    local function paint()
        if b.navPaint then b.navPaint(down,over) end
        if face then face(down and "push" or over and "over" or "up") end
        -- 导航路径的当前一级不可点击，但不是不可用，保持默认色。
        local state=b.dfDisabled and not crumb and "disabled" or over and "hover" or nil
        local danger=b.dfRole=="danger" or b.action=="abandon"
        local key=(danger and "danger" or role)..(state or "")
        if styled~=key then
            styled=key
            T.Apply(label,danger and not menu and "danger" or role,state,nil,T.body)
            if danger and menu and state~="disabled" then label:SetTextColor(unpack(T.red)) end
        end
        if menu then label:SetPoint("LEFT",b,"LEFT",down and 9 or 8,down and -1.5 or -.5)
        else label:SetPoint("CENTER",b,"CENTER",(drop and -7 or 0)+(down and 1 or 0),down and -1.5 or -.5) end
    end
    b.dfPaintLabel=paint
    function b:SetLabel(value) label:SetText(value) end
    function b:SetEnabledDF(v)
        self.dfDisabled=not v
        if not v then over,down=nil,nil end
        paint()
    end
    b:SetScript("OnMouseDown",function() if not b.dfDisabled then down=true paint() end end)
    b:SetScript("OnMouseUp",function() down=false paint() end)
    b:SetScript("OnEnter",function() if not b.dfDisabled then over=true paint() end end)
    local function leave() over,down=nil,nil paint() end
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",leave)
    if click then b:SetScript("OnClick",function() if not b.dfDisabled then click(b) end end) end
    paint() -- 无模板的标签必须先由 T.Apply 设置字体，再写入首个标题。
    b:SetLabel(text)
    return b
end
function S.Filter(parent,width,text,menuWidth)
    local b=S.Button(parent,width,text,nil,"drop")
    return DFUI.CreatePanelFilter(parent,"WorldMapFilter",T.body,menuWidth,b)
end

-- pfQuest 每次 OnShow 都会重设原生菜单宽度和对齐。只处理外观和锚点，保留原生按钮和脚本。
function S.QuestDrop(drop,width,ratio)
    local btn,fs=P.DropParts()
    if not btn or not fs then return false end
    if not drop._dfMapSkin then
        if DFUI.SkinDropDown then DFUI.SkinDropDown(drop) end
        if drop._dfBg then drop._dfBg:Hide() end
        local bg=CreateFrame("Frame",nil,drop)
        bg:EnableMouse(false)
        bg:SetFrameLevel(math.max(0,drop:GetFrameLevel()-1))
        local face=backing(bg)
        local arrow=S.Image(bg,"down","ARTWORK",12,7)
        arrow:SetPoint("RIGHT",bg,"RIGHT",-7,0)
        for _,t in pairs({btn:GetNormalTexture(),btn:GetPushedTexture(),btn:GetHighlightTexture(),btn:GetDisabledTexture()}) do
            if t then t:SetAlpha(0) end
        end
        HookScript(btn,"OnEnter",function() face("over") end)
        HookScript(btn,"OnLeave",function() face("up") end)
        HookScript(btn,"OnMouseDown",function() face("push") end)
        HookScript(btn,"OnMouseUp",function() face("over") end)
        HookScript(btn,"OnHide",function() face("up") end)
        drop._dfMapSkin=bg
    end
    local bg=drop._dfMapSkin
    bg:SetScale(1/ratio)
    bg:SetWidth(width) bg:SetHeight(23)
    bg:ClearAllPoints()
    bg:SetPoint("RIGHT",drop,"RIGHT",-14*ratio,0)
    btn:ClearAllPoints()
    btn:SetPoint("CENTER",bg,"CENTER",0,0)
    btn:SetWidth(width/ratio) btn:SetHeight(23/ratio)
    fs:ClearAllPoints()
    fs:SetPoint("CENTER",bg,"CENTER",-7/ratio,-.5/ratio)
    fs:SetWidth((width-26)/ratio)
    fs:SetJustifyH("CENTER")
    T.Apply(fs,"value",nil,ratio)
    return true
end

-- 10.1 MinimalScrollBar 使用 2403/2404 的 8 像素端帽，不含大滑块的透明过渡段。
local scrollParts={
    up={1,31,17,11}, ["up-down"]={1,44,17,11}, ["up-over"]={20,31,17,11},
    down={1,18,17,11}, ["down-down"]={20,18,17,11}, ["down-over"]={39,18,17,11},
    trackTop={40,54,8,8}, trackBot={40,44,8,8}, trackMid={1,0,8,1,true},
    top={20,54,8,8}, ["top-down"]={30,44,8,8}, ["top-over"]={30,54,8,8},
    mid={31,1,8,715,true}, ["mid-down"]={11,1,8,715,true}, ["mid-over"]={21,1,8,715,true},
    bot={39,31,8,8}, ["bot-down"]={49,31,8,8}, ["bot-over"]={20,44,8,8},
}
local function scrollRegion(t,id)
    local r=scrollParts[id]
    local w,h=64,64
    -- 纵向渐变压至 512 高，归一化坐标仍按 10.1 源图的 1024 高计算。
    if r[5] then h=1024 end
    t:SetTexture(media..(r[5] and "scroll-track.tga" or "scroll-proportional.tga"))
    t:SetTexCoord(r[1]/w,(r[1]+r[3])/w,r[2]/h,(r[2]+r[4])/h)
end
S.scroll={region=scrollRegion,up="up",down="down",trackTop="trackTop",trackMid="trackMid",
    trackBot="trackBot",trackCapH=8,thumbTop="top",thumb="mid",thumbBot="bot"}

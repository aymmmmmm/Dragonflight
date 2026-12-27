local I=DFUI.Inventory
local function label(w,at,x,y,role)
    local l=DFUI.Typography.Apply(w:CreateFontString(nil,"OVERLAY"),role or "body")
    l:SetPoint(at,w,at,x,y)
    return l
end
I.Label=label
local function texture(w,layer,file,width,height,point,x,y)
    local t=w:CreateTexture(nil,layer)
    t:SetTexture(I.art..file..".tga")
    t:SetWidth(width)
    t:SetHeight(height)
    t:SetPoint(point,w,point,x,y)
    return t
end
local function tooltip(b,title,detail)
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    GameTooltip:SetText(DFUI.L(title))
    if detail then GameTooltip:AddLine(DFUI.L(detail),1,.85,.58,1) end
    GameTooltip:Show()
end
local function leave() GameTooltip:Hide() end

-- ContainerFrame slots are reused for the backpack, carried bags, bank bags
-- and keyring. Put a single return button on the currently visible backpack
-- portrait, falling back to the lowest open bag ID when it is closed.
function I:UpdateReturnButton()
    self.nativeDirty=nil
    local target,portrait
    if self:Active() and not self:Combined() then
        for i=1,NUM_CONTAINER_FRAMES or 12 do
            local frame=_G["ContainerFrame"..i]
            if frame and frame:IsShown() then
                local id=frame:GetID()
                local anchor=_G["ContainerFrame"..i.."PortraitButton"]
                if anchor and id and id>=0 and id<=10 and (not target or id<target:GetID()) then
                    target,portrait=frame,anchor
                end
            end
        end
    end
    if self.returnButton then self.returnButton:Hide() end
    if not target then return end
    if not target.dfCombine then
        local b=DFUI.CreateActionButton(target,39,DFUI.L("合并"),function()
            if I:Active() and not I:Combined() then I:Command("combined") end
        end,18)
        b:SetPoint("BOTTOM",portrait,"BOTTOM",0,2)
        DFUI.env.HookScript(b,"OnEnter",function()
            tooltip(b,"切回组合背包","只切换窗口布局，不移动物品。也可输入 /dfbags combined")
        end)
        DFUI.env.HookScript(b,"OnLeave",leave)
        target.dfCombine=b
    end
    self.returnButton=target.dfCombine
    self.returnButton:Show()
end

function I:FormatGold(n)
    local s=tostring(math.floor(tonumber(n) or 0))
    local k
    while true do
        s,k=string.gsub(s,"^(%d+)(%d%d%d)","%1,%2")
        if k==0 then break end
    end
    return s
end

function I:CreateDivider(parent,width,height,alpha)
    local h=height or 10
    local f=CreateFrame("Frame",nil,parent)
    f:SetWidth(width)
    f:SetHeight(h)
    local function piece(name)
        local t=f:CreateTexture(nil,"ARTWORK")
        t:SetTexture(self.art.."bank-divider-"..name..".tga")
        if alpha then t:SetAlpha(alpha) end
        return t
    end
    local left,mid,right=piece("left"),piece("mid"),piece("right")
    left:SetWidth(h) left:SetHeight(h)
    left:SetPoint("LEFT",f,"LEFT",0,0)
    right:SetWidth(h) right:SetHeight(h)
    right:SetPoint("RIGHT",f,"RIGHT",0,0)
    mid:SetHeight(h)
    mid:SetPoint("LEFT",left,"RIGHT",0,0)
    mid:SetPoint("RIGHT",right,"LEFT",0,0)
    f.left,f.mid,f.right=left,mid,right
    return f
end

-- Tile a 256x256 seamless stone texture strictly inside [0,1] UVs so 1.12/DXVK
-- never clamps edges or shows rectangular patch seams as the window resizes.
function I:CreateRockBackdrop(w,file,topInset,bottomInset)
    if w.Bg then w.Bg:Hide() end
    local holder=CreateFrame("Frame",nil,w)
    holder:SetFrameLevel(w:GetFrameLevel())
    local topY=topInset or 20
    local botY=bottomInset or 4
    holder:SetPoint("TOPLEFT",w,"TOPLEFT",2,-topY)
    holder:SetPoint("BOTTOMRIGHT",w,"BOTTOMRIGHT",-3,botY)
    local tiles={}
    local columns=math.ceil((w:GetWidth()-5)/256)
    local texture=self.art..file..".tga"
    local function shade(point,rel,wSize,hSize,horiz,a1,a2)
        local s=holder:CreateTexture(nil,"BORDER")
        s:SetTexture("Interface\\Buttons\\WHITE8X8")
        if wSize then s:SetWidth(wSize) end
        if hSize then s:SetHeight(hSize) end
        s:SetPoint(point,holder,point,0,0)
        s:SetPoint(rel,holder,rel,0,0)
        s:SetGradientAlpha(horiz and "HORIZONTAL" or "VERTICAL",0,0,0,a1,0,0,0,a2)
    end
    shade("TOPLEFT","TOPRIGHT",nil,16,false,0,.52)
    shade("BOTTOMLEFT","BOTTOMRIGHT",nil,16,false,.52,0)
    shade("TOPLEFT","BOTTOMLEFT",16,nil,true,.48,0)
    shade("TOPRIGHT","BOTTOMRIGHT",16,nil,true,0,.48)
    function holder:SyncSize(winW,winH)
        local innerW=math.max(1,(winW or w:GetWidth())-5)
        local innerH=math.max(1,(winH or w:GetHeight())-topY-botY)
        local y=0
        -- Large banks can grow past three texture rows. Reuse rows on shrink.
        for row=1,math.max(table.getn(tiles),math.ceil(innerH/256)) do
            if not tiles[row] then
                tiles[row]={}
                for col=1,columns do
                    local t=holder:CreateTexture(nil,"BACKGROUND")
                    t:SetTexture(texture)
                    tiles[row][col]=t
                end
            end
            local remH=innerH-y
            local th=math.min(256,math.max(0,remH))
            local x=0
            for col=1,columns do
                local t=tiles[row][col]
                local remW=innerW-x
                local tw=math.min(256,math.max(0,remW))
                if tw>0 and th>0 then
                    t:ClearAllPoints()
                    t:SetPoint("TOPLEFT",holder,"TOPLEFT",x,-y)
                    t:SetWidth(tw)
                    t:SetHeight(th)
                    t:SetTexCoord(0,tw/256,0,th/256)
                    t:Show()
                else
                    t:Hide()
                end
                x=x+256
            end
            y=y+256
        end
    end
    w.rockBackdrop=holder
    return holder
end

function I:Search(w,width,height,point,x,y)
    local e=CreateFrame("EditBox",w:GetName().."Filter",w)
    w.filter=e
    e:SetWidth(width)
    e:SetHeight(height)
    e:SetPoint(point,w,point,x,y)
    e:SetFrameLevel(w:GetFrameLevel()+5)
    e:SetAlpha(1)
    e:SetAutoFocus(false)
    local hint,clear=DFUI.StylePanelSearch(e,DFUI.Typography.body)
    e.clear=clear
    hint:SetText(DFUI.L("搜索"))
    local function reset()
        e:ClearFocus()
        e:SetText("")
    end
    clear:SetScript("OnClick",reset)
    e:SetScript("OnEscapePressed",reset)
    e:SetScript("OnTabPressed",reset)
    e:SetScript("OnEnterPressed",function() e:ClearFocus() end)
    e:SetScript("OnTextChanged",function()
        if (e:GetText() or "")=="" then hint:Show() clear:Hide() else hint:Hide() clear:Show() end
        if w.archive then
            w.page=1
        else
            local other
            if w==I.pack then other=I.vault else other=I.pack end
            local query=e:GetText() or ""
            if other and other.filter and (other.filter:GetText() or "")~=query then other.filter:SetText(query) end
        end
        I.dirty=true
    end)
    local peer=w==self.vault and self.pack or self.vault
    if not w.archive and peer and peer.filter and peer:IsShown() then e:SetText(peer.filter:GetText() or "") end
    e:Show()
end
function I:Query(w)
    local e=w.filter
    if w.archive or self:Enhance("bagSearch") then
        e:Show()
        return e:GetText() or ""
    end
    if e:IsShown() then
        e:ClearFocus()
        if (e:GetText() or "")~="" then e:SetText("") end
        e:Hide()
    end
    return ""
end
function I:SearchStatus()
    self:Message("物品增强 "..tostring(DFUI:GetTempDB("Items","enabled")))
    for _,key in ipairs({"bagSearch","qualityBorders"}) do
        self:Message((key=="bagSearch" and "搜索" or "品质边框").." · 档案 "..tostring(DFUI:GetTempDB("Items",key))..
            " · 当前背包 "..tostring(self:Enhance(key)))
    end
    for _,key in ipairs({"pack","vault","archive"}) do
        local w=self[key]
        if w then
            local e=w.filter
            self:Message(string.format("%s %dx%d 层 %d/%d 透明度 %.2f 显示 %s 可见 %s",
                e:GetParent():GetName(),e:GetWidth(),e:GetHeight(),e:GetFrameLevel(),w:GetFrameLevel(),
                e:GetAlpha(),tostring(e:IsShown()),tostring(e:IsVisible())))
        end
    end
end

function I:SortButton(w,bank)
    local b=CreateFrame("Button",nil,w)
    w.sort=b
    b:SetWidth(28)
    b:SetHeight(26)
    b:SetPoint("TOPRIGHT",w,"TOPRIGHT",bank and -12 or -9,bank and -31 or -34)
    b:SetNormalTexture(self.art.."sort-up.tga")
    b:SetPushedTexture(self.art.."sort-down.tga")
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
    b.stop=label(b,"CENTER",0,0,"alert")
    b.stop:SetTextColor(1, .4, .4)
    b:SetScript("OnEnter",function()
        tooltip(b,I.job and "停止整理" or (bank and "整理银行" or "整理背包"),
            bank and "合堆并整理银行全部物品，不移动随身物品。再次点击停止。"
            or "先合堆，再按收纳规则整理随身物品。再次点击停止。")
    end)
    b:SetScript("OnLeave",leave)
    b:SetScript("OnClick",function() I:StartSort(false,nil,nil,bank) end)
end
function I:CreateCoinStrip(w)
    local bar=CreateFrame("Frame",nil,w)
    bar:SetPoint("BOTTOMLEFT",w,"BOTTOMLEFT",8,8)
    bar:SetPoint("BOTTOMRIGHT",w,"BOTTOMRIGHT",-8,8)
    bar:SetHeight(18)
    local leftCap=texture(bar,"BACKGROUND","coin-left",8,18,"LEFT",0,0)
    local rightCap=texture(bar,"BACKGROUND","coin-right",8,18,"RIGHT",0,0)
    local midCap=bar:CreateTexture(nil,"BACKGROUND")
    midCap:SetTexture(self.art.."coin-middle.tga")
    midCap:SetHeight(18)
    midCap:SetPoint("LEFT",leftCap,"RIGHT",0,0)
    midCap:SetPoint("RIGHT",rightCap,"LEFT",0,0)
    bar.leftCap,bar.midCap,bar.rightCap=leftCap,midCap,rightCap
    return bar
end
function I:CreateMoneyBar(w,withCapacity)
    local bar=self:CreateCoinStrip(w)
    w.money=bar
    if withCapacity then
        w.left=label(bar,"LEFT",8,0)
        -- Use the space between capacity and money only while a bag is pinned.
        local unpin=CreateFrame("Button",nil,bar)
        w.unpin=unpin
        unpin:SetWidth(104)
        unpin:SetHeight(18)
        unpin:SetPoint("CENTER",bar,"CENTER",-36,0)
        unpin.caption=DFUI.Typography.Apply(unpin:CreateFontString(nil,"OVERLAY"),"option","selected")
        unpin.caption:SetPoint("CENTER",unpin,"CENTER",-7,0)
        texture(unpin,"ARTWORK","search-clear",10,10,"RIGHT",-4,0)
        unpin:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
        unpin:SetScript("OnEnter",function() tooltip(unpin,"取消固定高亮","保留当前搜索条件") end)
        unpin:SetScript("OnLeave",leave)
        unpin:SetScript("OnClick",function()
            if w.selectedBag then leave() I:ToggleBagPin(w,w.selectedBag) end
        end)
        unpin:Hide()
    end
    for i,key in ipairs({"copper","silver","gold"}) do
        local x=-6-(i-1)*44
        texture(bar,"ARTWORK",key,14,14,"RIGHT",x,0)
        bar[key]=label(bar,"RIGHT",x-17,0)
    end
    return bar
end
function I:UpdateMoneyBar(w,value)
    if not w or not w.money then return end
    local v=value or GetMoney() or 0
    local g=math.floor(v/10000)
    w.money.rawGold=g
    w.money.gold:SetText(g>=1000 and self:FormatGold(g) or g)
    w.money.silver:SetText(math.mod(math.floor(v/100),100))
    w.money.copper:SetText(math.mod(v,100))
end
function I:PackControls(w)
    self:SortButton(w)
    self:CreateMoneyBar(w,true)
end
function I:UpdatePack(w)
    self:UpdateMoneyBar(w)
    w.sort.stop:SetText(self.job and DFUI.L("停") or "")
end

local function settings()
    local base=DFUI.gui and DFUI.gui.Base
    if base and base.OpenConfig then base:OpenConfig(8) else I:Message("请打开 DFUI 背包设置") end
end
local function toggleEnhancement(key)
    if not DFUI:GetTempDB("Items","enabled") then
        I:Message("请先在模块管理启用物品增强并重载界面")
        return
    end
    DFUI.gui.Settings:Shortcut("Items",key,not I:Enhance(key))
    I.dirty=true
end
local menuWidth=254
local function menuRow(menu,kind,title)
    local b
    if kind=="tab" then
        b=DFUI.CreateSubTab(menu,title,72)
    elseif kind=="action" then
        b=DFUI.CreateActionButton(menu,112,title,nil,22)
    else
        b=CreateFrame("Button",nil,menu)
        b:SetWidth(230)
        b:SetHeight(23)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
        local indent=7
        if kind=="check" then
            -- The entire row handles the click, including the checkbox.
            b.check=DFUI.env.CreatePanelCheckbox(b,"")
            b.check:SetPoint("LEFT",b,"LEFT",3,0)
            b.check:EnableMouse(false)
            indent=28
        elseif kind=="next" or kind=="back" or kind=="stack" then
            local icon=b:CreateTexture(nil,"ARTWORK")
            b.icon=icon
            icon:SetWidth(19)
            icon:SetHeight(19)
            if kind=="back" then
                icon:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
                icon:SetPoint("LEFT",b,"LEFT",3,0)
                indent=28
            else
                icon:SetTexture(kind=="stack" and I.art.."sort-up.tga" or "Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
                icon:SetPoint("RIGHT",b,"RIGHT",-4,0)
            end
        end
        b.textLabel=label(b,"LEFT",indent,0,"option")
        b.textLabel:SetWidth(197)
        b.textLabel:SetJustifyH("LEFT")
    end
    b.kind=kind
    DFUI.env.HookScript(b,"OnEnter",function()
        if b.bag then I:HighlightBag(menu.owner,b.bag) end
        if b.tip then tooltip(b,b.title,b.tip) end
    end)
    DFUI.env.HookScript(b,"OnLeave",function()
        if b.bag then I:HighlightBag(menu.owner) end
        leave()
    end)
    b:SetScript("OnClick",function()
        if b.disabled or (I.job and b.move) then return end
        local fn=b.action
        if not b.keep then menu.cover:Hide() end
        fn()
    end)
    return b
end

-- Remember each panel's top-left corner in UIParent units for this session.
-- StartMoving can change the anchor to the nearest screen edge. Normalize it
-- so that navigating to a shorter page never moves the title bar.
local function placeMenu(menu)
    local w=menu.owner
    local _,screenH=DFUI:GetScreenSizeFor(UIParent)
    local scale=math.min(w:GetScale(),(screenH-20)/menu:GetHeight())
    menu:SetScale(scale)
    menu:ClearAllPoints()
    local pos=w.menuPosition
    if pos then
        menu:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",pos.x/scale,pos.y/scale)
    else
        local left=w:GetLeft()
        local room=left and left*w:GetScale()
        if (room and room>=(menuWidth+12)*scale) or (not room and w==I.pack) then
            menu:SetPoint("TOPRIGHT",w,"TOPLEFT",-12,0)
        else
            menu:SetPoint("TOPLEFT",w,"TOPRIGHT",12,0)
        end
    end
end

local function makeMenu()
    local cover=CreateFrame("Button",nil,UIParent)
    cover:Hide()
    cover:SetAllPoints(UIParent)
    DFUI.SetWindowLayer(cover,"InventoryMenu")
    cover:RegisterForClicks("LeftButtonUp","RightButtonUp")
    local proxy=CreateFrame("Button",nil,cover)
    local menu=DFUI.CreatePaperDollFrame(nil,cover,menuWidth,260,2)
    menu.proxy=proxy
    proxy:SetScript("OnEnter",function() menu.owner.avatar.glow:Show() end)
    proxy:SetScript("OnLeave",function() menu.owner.avatar.glow:Hide() end)
    proxy:SetScript("OnClick",function() cover:Hide() end)
    menu.cover,menu.pool,menu.lines=cover,{},{}
    menu:SetClampedToScreen(true)
    menu:SetMovable(true)
    menu:EnableMouse(true)
    menu.title=label(menu,"TOP",0,0,"windowTitle")
    DFUI.StylePanelTitle(menu,menu.title)
    menu.title:SetWidth(menuWidth-58)
    menu.close=DFUI.CreateRedButton(menu,"close",function() cover:Hide() end)
    menu.close:SetPoint("TOPRIGHT",menu,"TOPRIGHT",-3,-2)
    local handle=CreateFrame("Button",nil,menu)
    menu.handle=handle
    handle:SetPoint("TOPLEFT",menu,"TOPLEFT",3,0)
    handle:SetWidth(menuWidth-31)
    handle:SetHeight(DFUI.PANEL_TITLE_HEIGHT)
    handle:RegisterForDrag("LeftButton")
    handle:RegisterForClicks("RightButtonUp")
    handle:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    handle:SetScript("OnEnter",function()
        if not menu.moving then tooltip(handle,menu.title:GetText(),"左键拖动窗口 · 右键恢复位置") end
    end)
    handle:SetScript("OnLeave",leave)
    handle:SetScript("OnClick",function()
        if arg1=="RightButton" and not menu.moving then
            menu.owner.menuPosition=nil
            placeMenu(menu)
        end
    end)
    local function stop()
        if not menu.moving then return end
        local x,y=menu:GetLeft(),menu:GetTop()
        menu:StopMovingOrSizing()
        menu.moving=nil
        if not x or not y then x,y=menu:GetLeft(),menu:GetTop() end
        if x and y then
            menu.owner.menuPosition={x=x*menu:GetScale(),y=y*menu:GetScale()}
            placeMenu(menu)
        end
    end
    handle:SetScript("OnDragStart",function()
        leave()
        menu.moving=true
        menu:StartMoving()
    end)
    handle:SetScript("OnDragStop",stop)
    cover:SetScript("OnClick",function() cover:Hide() end)
    -- Only intercept Escape for the lifetime of the open menu. Leave other hooks intact.
    cover:SetScript("OnHide",function()
        stop()
        if ToggleGameMenu==menu.escape then ToggleGameMenu=menu.previous end
        menu.owner.avatar:SetMenuActive(false)
        if I.pack and menu.owner==I.pack then
            I.pack.stripPanel:Hide()
            I.pack.hoveredBag=nil
        end
        I:HighlightBag(menu.owner)
        leave()
    end)
    cover:SetScript("OnShow",function()
        local previous=ToggleGameMenu
        menu.previous=previous
        -- clicked 为真表示点了主菜单按钮，收起本菜单后照常交给主菜单
        menu.escape=function(clicked)
            if cover:IsShown() then
                cover:Hide()
                if not clicked then return end
            end
            if previous then return previous(clicked) end
        end
        ToggleGameMenu=menu.escape
    end)
    return menu
end
local function bagTitle(id)
    if id==0 then return "主背包" end
    return id.." 号包"
end
local function routeMenu(w,row,divider,group)
    local owner=I.owner
    local function back() I:Menu(w,"routes") end
    if group then
        row("back","返回按类型收纳",back,{keep=true})
        divider()
        row("check","不指定目标",function()
            I.incoming=nil
            owner.routes[group]=nil
            back()
        end,{checked=not owner.routes[group],move=true,keep=true})
        local function destination(id)
            local available=I:RouteTarget(id)
            local title=bagTitle(id).."  ·  "..(GetContainerNumSlots(id) or 0).." 格"
            row("check",title,function()
                if not I:RouteTarget(id) then return end
                I.incoming=nil
                owner.routes[group]=id
                back()
            end,{checked=owner.routes[group]==id,move=true,bag=id,keep=true,disabled=not available,
                tip=available and ("将"..I.groups[group].."优先放入"..bagTitle(id))
                    or "未装备、已排除、锁定或不属于通用背包"})
        end
        for id=0,4 do destination(id) end
        return
    end
    row("back","返回背包管理",function() I:Menu(w) end,{keep=true})
    divider()
    local function category(g)
        local id=owner.routes[g]
        local target=id and bagTitle(id) or "不指定"
        if id and not I:RouteTarget(id) then target=target.."（暂停）" end
        row("next",I.groups[g].."  ·  "..target,function() I:Menu(w,g) end,
            {checked=id~=nil,move=true,bag=id,keep=true,tip="点击选择目标包。扫帚整理会优先满足这些分配。"})
    end
    for g=1,6 do category(g) end
    divider()
    row("check","自动收纳新增物品",function()
        I.incoming=nil
        owner.autoRoute=not owner.autoRoute or nil
        back()
    end,{checked=owner.autoRoute,move=true,keep=true,tip="开启后即使背包关闭也会移动新获得的物品。目标满时保留原位。"})
    row("stack","立即按类型收纳",function() I:StartSort(false,"manual") end,
        {move=true,disabled=not next(owner.routes),tip="移动已有物品，只合入同类堆叠或使用空格，不替换其他物品。"})
end

function I:InventoryMenu()
    self.menu=self.menu or makeMenu()
    return self.menu
end

function I:Menu(w,exclude)
    local m=self:InventoryMenu()
    local pack=w==self.pack
    local y=28
    if self.pack then
        if pack and not exclude and not self:HudExpanded() then
            self.pack.stripPanel:Show()
            y=y+self.pack.stripPanel:GetHeight()
        else self.pack.stripPanel:Hide() end
    end
    if m.owner and m.owner~=w then m.owner.avatar:SetMenuActive(false) end
    m.owner,m.exclude=w,exclude
    w.avatar:SetMenuActive(true)
    m.proxy:ClearAllPoints()
    m.proxy:SetAllPoints(w.avatar)
    self:HighlightBag(w)
    for _,b in ipairs(m.rows or {}) do b:Hide() end
    for _,line in ipairs(m.lines) do line:Hide() end
    m.rows={}
    local lines=0
    local function divider()
        lines=lines+1
        local line=m.lines[lines]
        if not line then
            line=m:CreateTexture(nil,"ARTWORK")
            line:SetTexture(DFUI:GetInfoOrCons("tex").."panels\\df\\professions\\divider.tga")
            line:SetTexCoord(0,272/512,0,12/16)
            line:SetWidth(230)
            line:SetHeight(8)
            m.lines[lines]=line
        end
        line:ClearAllPoints()
        line:SetPoint("TOP",m,"TOP",0,-y)
        line:Show()
        y=y+8
    end
    local function row(kind,title,fn,opts)
        local o=opts or {}
        local n=table.getn(m.rows)+1
        local key=kind..n
        local caption=DFUI.L(title)
        local b=m.pool[key] or menuRow(m,kind,caption)
        m.pool[key],m.rows[n]=b,b
        b.title,b.action,b.tip,b.bag,b.keep,b.move=title,fn,DFUI.L(o.tip),o.bag,o.keep,o.move
        b.disabled=o.disabled or (o.move and self.job)
        local x=12
        if kind=="tab" then
            x=13+(n-1)*77
            b:SetSelected(o.checked)
            b:SetAlpha(b.disabled and .5 or 1)
        elseif kind=="action" then
            if o.right then x=130 end
            b:SetLabel(caption)
            b:SetEnabledDF(not b.disabled)
        else
            if b.check then b.check:SetChecked(o.checked and true or false) end
            local t=DFUI.Typography
            b.textLabel:SetText(caption)
            DFUI.tools.FitCaption(b.textLabel,197,t.face,t.style.option.size,"")
            b.textLabel:SetTextColor(t.Color("option",b.disabled and "disabled" or o.checked and "selected" or nil))
            if b.icon then b.icon:SetAlpha(b.disabled and .4 or 1) end
        end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT",m,"TOPLEFT",x,-y)
        if kind=="tab" then
            if n==3 then y=y+28 end
        elseif kind~="action" or o.right then y=y+b:GetHeight() end
        b:Show()
    end
    if exclude=="routes" or type(exclude)=="number" then
        local group=type(exclude)=="number" and exclude
        m.title:SetText(group and (DFUI.L(I.groups[group]).." · "..DFUI.L("收纳")) or DFUI.L("按类型收纳"))
        routeMenu(w,row,divider,group)
    elseif exclude then
        local sale=exclude=="sale"
        m.title:SetText(sale and DFUI.L("包位出售保护") or DFUI.L("整理排除"))
        row("back","返回背包管理",function() I:Menu(w) end,{keep=true})
        divider()
        local function bagRow(id)
            local size=I.packList and I.packList.sizes[id] or 0
            local name=id==0 and DFUI.L("主背包") or (GetBagName(id) or DFUI.L("未装备"))
            local title=id.."  "..size..DFUI.L(" 格").."  "..name
            local state=sale and I.owner.saleExcluded or I.owner.excluded
            row("check",title,function()
                if not sale then I.incoming=nil end
                state[id]=not state[id] or nil
                I.dirty=true
                if sale and I.RefreshSeller then I:RefreshSeller() end
                I:Menu(w,exclude)
            end,{checked=state[id],move=not sale,tip=sale and "保护此包位，更换背包后仍生效。阻止 DFUI 批量出售及组合、分类背包中的右键出售。"
                or "勾选后跳过整理与合堆。如需防止出售，请使用「包位出售保护」或按住 Alt 右键点击物品。",bag=id,keep=true,disabled=size==0 and not state[id]})
        end
        for id=0,4 do bagRow(id) end
    else
        m.title:SetText(pack and DFUI.L("背包管理") or DFUI.L("银行管理"))
        if pack then
            local function mode(title,cmd)
                row("tab",title.."背包",function() I:Command(cmd) end,{checked=I:Option("inventoryMode")==title,move=true})
            end
            mode("组合","combined")
            mode("分类","grouped")
            mode("独立","separate")
            divider()
            row("stack","合并可堆叠物品",function() I:StartSort(true) end,{move=true,tip="合并可堆叠的同类物品，不重新排序。已排除的背包不受影响。"})
            row("next","整理排除",function() I:Menu(w,true) end,{move=true,keep=true})
            row("next","按类型收纳",function() I:Menu(w,"routes") end,{move=true,keep=true,
                tip="指定每类物品的目标包，设置自动收纳或立即收纳。"})
            row("next","包位出售保护",function() I:Menu(w,"sale") end,{keep=true,
                tip="选择不允许出售物品的包位。与整理排除分开设置。"})
        else
            row("next","购买或更换银行包",function() I:NativeBank() end)
        end
        divider()
        local function toggle(title,checked,fn,tip)
            row("check",title,function() fn() I:Menu(w) end,{checked=checked,keep=true,tip=tip})
        end
        toggle("显示搜索框",self:Enhance("bagSearch"),function() toggleEnhancement("bagSearch") end,
            "可搜索名称、分类、类型、子类型或物品 ID。")
        toggle("物品品质边框",self:Enhance("qualityBorders"),function() toggleEnhancement("qualityBorders") end)
        if pack then
            toggle("显示包栏",self:BarExpanded(),function() I:ToggleBagBar() end,
                "展开随身附加背包。收起后可在背包头像菜单查看随身包。")
        else
            toggle("显示银行包位",w.barShown,function()
                if I.dragging or CursorHasItem() then return end
                w.barShown=not w.barShown
                I.dirty=true
            end,"查看已购包位和已装备的银行包。左键固定高亮，重载界面后默认展开。")
        end
        divider()
        row("action","角色库存",function() I:OpenHistory(pack and "bags" or "bank") end,
            {tip=self:Option("rememberStock") and "查看只读快照" or "请先开启库存快照",disabled=not self:Option("rememberStock")})
        row("action","背包设置",settings,{right=true})
    end
    m:SetHeight(y+12)
    if not m.moving then placeMenu(m) end
    m.cover:Show()
end
function I:SetLargePortrait(w,unit,fallback)
    local p=w.portrait
    if not p then return end
    local usedUnit=false
    if unit and SetPortraitTexture and UnitExists and UnitExists(unit) then
        p:SetTexCoord(0,1,0,1)
        local ok,res=pcall(SetPortraitTexture,p,unit)
        usedUnit=ok and res~=false and res~=0 and p:GetTexture()~=nil
    end
    local size=56
    if not usedUnit then
        size=DFUI.ItemArt.Portrait(p,fallback,56)
    end
    p:SetWidth(size)
    p:SetHeight(size)
    p:ClearAllPoints()
    p:SetPoint("CENTER",w.edges[1],"CENTER",.75,-.75)
    p.isUnitPortrait=usedUnit
end
function I:Portrait(w,icon,largeSocket,readOnly)
    local portrait=w.portrait
    if largeSocket then
        if not portrait then
            portrait=w:CreateTexture(nil,"ARTWORK")
            w.portrait=portrait
        end
        self:SetLargePortrait(w,nil,icon)
    else
        -- HeldBagLayout: use the small socket built into the metal corner.
        -- This is the 512x512 atlas already bound by CreatePaperDollFrame.
        w.edges[1]:SetTexCoord(1/512,151/512,305/512,455/512)
        portrait=w:CreateTexture(nil,"ARTWORK")
        w.portrait=portrait
        local size=DFUI.ItemArt.Portrait(portrait,icon,36)
        portrait:SetWidth(size)
        portrait:SetHeight(size)
        -- 小金圈圆心在裁片 (54,67)，相对窗口左上角为 (14,17.5)。
        portrait:SetPoint("TOPLEFT",w,"TOPLEFT",14-size/2,size/2-17.5)
    end
    if readOnly then
        local title=CreateFrame("Button",nil,w)
        w.titleButton=title
        title:SetPoint("TOPLEFT",w,"TOPLEFT",52,-1)
        title:SetPoint("TOPRIGHT",w,"TOPRIGHT",-24,-1)
        title:SetHeight(20)
        title:RegisterForDrag("LeftButton")
        title:SetScript("OnDragStart",w:GetScript("OnDragStart"))
        title:SetScript("OnDragStop",w:GetScript("OnDragStop"))
        return
    end

    local b=CreateFrame("Button",nil,w)
    w.avatar=b
    if largeSocket then
        b:SetWidth(58)
        b:SetHeight(58)
        b:SetPoint("CENTER",w.edges[1],"CENTER",.75,-.75)
    else
        b:SetWidth(50)
        b:SetHeight(40)
        b:SetPoint("CENTER",portrait,"CENTER",3,-3)
    end
    -- bags-roundhighlight (element 3841). Use the coordinates of the
    -- bundled 969828 atlas, not the differently packed Camelot build.
    -- Keep the additive light inside the OVERLAY corner, above the icon.
    local glow=w:CreateTexture(nil,"ARTWORK")
    b.glow=glow
    glow:SetTexture(self.art.."bags-atlas.tga")
    glow:SetTexCoord(209/512,245/512,212/256,248/256)
    local glowSize=largeSocket and 54 or 36
    glow:SetWidth(glowSize)
    glow:SetHeight(glowSize)
    if largeSocket then glow:SetPoint("CENTER",b,"CENTER",0,0)
    else glow:SetPoint("CENTER",b,"CENTER",-3,3) end
    glow:SetBlendMode("ADD")
    function b:SetMenuActive(active)
        self.menuActive=active
        if not active then glow:Hide() end
    end
    b:SetMenuActive(false)
    local function clear()
        glow:Hide()
        if GameTooltip:IsOwned(b) then leave() end
    end
    local function open()
        if w.moving or IsShiftKeyDown() then return end
        clear()
        w.filter:ClearFocus()
        I:Menu(w)
    end
    local function enter(button)
        if w.moving or b.menuActive then return end
        if w==I.pack and I.dragging and CursorHasItem() then
            if not I:HudExpanded() then open() end
            return
        end
        if button==b then glow:Show() end
        local pack=w==I.pack
        GameTooltip:SetOwner(b,pack and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
        local key=pack and GetBindingKey and GetBindingKey("TOGGLEBACKPACK")
        local name=pack and (BACKPACK_TOOLTIP or "行囊") or (w.title and w.title:GetText() or "银行")
        GameTooltip:SetText(name..(key and (" |cffffd200("..key..")|r") or ""),1,1,1)
        GameTooltip:AddLine(pack and (CLICK_BAG_SETTINGS or DFUI.L("点击打开背包设置")) or DFUI.L("点击管理银行包位"),1,.82,0)
        GameTooltip:Show()
    end
    -- Route the title to the same menu without stealing window dragging or
    -- the close button. A release after dragging must not open the menu.
    local title=CreateFrame("Button",nil,w)
    w.titleButton=title
    title:SetPoint("TOPLEFT",w,"TOPLEFT",largeSocket and 52 or 35,-1)
    title:SetPoint("TOPRIGHT",w,"TOPRIGHT",-24,-1)
    title:SetHeight(20)
    local function bind(button)
        local dragged
        button:RegisterForDrag("LeftButton")
        button:SetScript("OnMouseDown",function() dragged=nil end)
        button:SetScript("OnDragStart",function()
            dragged=true
            clear()
            w:GetScript("OnDragStart")()
        end)
        button:SetScript("OnDragStop",w:GetScript("OnDragStop"))
        button:SetScript("OnEnter",function() enter(button) end)
        button:SetScript("OnLeave",clear)
        button:SetScript("OnHide",clear)
        button:SetScript("OnClick",function() if not dragged then open() end end)
    end
    bind(b)
    bind(title)
end

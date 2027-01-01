DFUI:NewDefaults("Gui-info", {
    enabled = {true},
})

DFUI:NewMod("Gui-info", 5, function()
    --=================
    -- SETUP
    --=================
    local Base = DFUI.gui.Base
    local panel = Base.scrollChildren[2]
    local guiNames = {
        ["Gui-base"]="配置主窗", ["Gui-superwow"]="SuperWoW", ["Gui-prof"]="档案设置",
        ["Gui-mods"]="模块管理", ["Gui-assist"]="辅助设置", ["Gui-elem"]="选项控件",
        ["Gui-home"]="首页动画", ["GUI-Dragonflight"]="主屏幕", ["Gui-bugs"]="诊断",
        ["Gui-info"]="信息",
    }
    local names = DFUI.gui.moduleLabels or {}
    local W, skin, colors = DFUI.gui.Workspace, DFUI.gui.SettingsSkin, DFUI.Typography
    local body = skin.Group(panel, 645, 1)
    body:SetPoint("TOP", panel, "TOP", 0, 0)
    local function label(value,x,y,width,size,tint)
        return W:PageText(body,value,x,y,size or 13,width,tint)
    end
    local function section(value,y)
        W:PageRule(body,y,645)
        label(value,10,y+10,400,14)
    end
    local function pair(x,y,key,value,tint)
        label(key,x,y,149,13,colors.gold)
        local field=label("",x+156,y,144,13,tint)
        field:SetText(tostring(value or "—"))
        W:Font(field,13,144)
        return field
    end

    section("系统",10)
    local version,build=GetBuildInfo()
    local last=DFUI_DB_SETUP and DFUI_DB_SETUP.lastVersionCheck
    pair(20,54,"插件版本:",DFUI:GetInfoOrCons("version"))
    pair(334,54,"客户端版本:",version)
    pair(20,88,"数据库版本:",DFUI.DBversion)
    pair(334,88,"构建号:",build)
    pair(20,122,"上次更新:",last and last.date or DFUI.L("从未"))
    pair(334,122,"语言:",GetLocale())
    local count=pair(20,156,"活跃模块:",0)
    pair(334,156,"服务器:",GetRealmName())
    section("可选插件",198)
    local function addon(x,name,installed)
        pair(x,242,name,DFUI.L(installed and "已安装" or "未安装"),installed and colors.green or colors.disabled)
    end
    addon(20,"Bagshui",DFUI.addon3)
    addon(334,"Immersion",DFUI.addon4)

    -- 两个表复用同一块区域，长脚本名不必挤在性能数字旁。
    local perf=skin.Group(body,645,1)
    local scripts=skin.Group(body,645,1)
    local selected=perf
    local function syncScroll()
        if not Base.scrollFrame then return end
        Base.scrollFrame:UpdateScrollChildRect()
        Base:SyncScrollRange(Base.scrollFrame:GetVerticalScroll())
        if Base.scrollRange>0 then Base.slider:Show() else Base.slider:Hide() end
    end
    local function tableView(view,caption,x)
        view:SetPoint("TOPLEFT",body,"TOPLEFT",0,-326)
        view.rows={}
        view.tab=T.CreateButton(body,caption,164,30,true)
        view.tab:SetPoint("TOPLEFT",body,"TOPLEFT",x,-282)
        view.tab:SetScript("OnClick",function()
            selected=view
            panel.layoutSettings(panel:GetWidth())
            syncScroll()
        end)
    end
    tableView(perf,"性能",10)
    tableView(scripts,"活跃脚本",178)
    W:PageRule(body,316,645)
    W:PageButton(body,"插件采样",471,280,164,function() DFUI.Profiler:Toggle() end)
    local function cell(view,i,x,width,value,color)
        view.rows[i]=view.rows[i] or {}
        local fs=view.rows[i][x]
        if not fs then
            fs=W:PageText(view,"",x,i*30,13,width)
            view.rows[i][x]=fs
        end
        if fs.value~=value then
            fs.value=value
            fs:SetText(value)
            W:Font(fs,13,width)
        end
        if fs.tint~=color then
            fs.tint=color
            fs:SetTextColor(unpack(color))
        end
        fs:Show()
    end
    local function resize(view,n)
        if view.n==n then return end
        if view.n and n<view.n then
            for i=n+1,view.n do
                for _,fs in pairs(view.rows[i]) do fs:Hide() end
            end
        end
        view.n=n
        view:SetHeight((n+1)*30)
    end
    local function updatePerformance()
        local data,totalTime,totalMem={},0,0
        for name,v in pairs(DFUI.performance) do
            table.insert(data,{name=name,time=v.time,memory=v.memory,gui=string.find(string.upper(name),"^GUI%-")})
            totalTime=totalTime+v.time
            totalMem=totalMem+v.memory
        end
        table.sort(data,function(a,b)
            if a.gui~=b.gui then return a.gui~=nil end
            if a.memory==b.memory then return a.name<b.name end
            return a.memory>b.memory
        end)
        count:SetText(tostring(table.getn(data)))
        cell(perf,0,20,306,DFUI.L("模块"),colors.hint)
        cell(perf,0,338,144,DFUI.L("时间 (毫秒)"),colors.hint)
        cell(perf,0,496,138,DFUI.L("内存 (KB)"),colors.hint)
        table.insert(data,1,{name="合计",time=totalTime,memory=totalMem})
        for i,v in ipairs(data) do
            local color=i==1 and colors.gold or colors.white
            cell(perf,i,20,306,DFUI.L(guiNames[v.name] or names[v.name] or v.name),color)
            cell(perf,i,338,144,string.format("%.2f",v.time*1000),color)
            cell(perf,i,496,138,string.format("%.1f",v.memory),color)
        end
        resize(perf,table.getn(data))
    end
    local function updateScripts()
        local keys,active={},0
        for name,on in pairs(DFUI.activeScripts) do
            table.insert(keys,name)
            if on then active=active+1 end
        end
        table.sort(keys,function(a,b)
            local ga,gb=string.find(string.upper(a),"^GUI"),string.find(string.upper(b),"^GUI")
            if ga~=gb then return ga~=nil end
            return a<b
        end)
        cell(scripts,0,20,466,DFUI.L("脚本"),colors.hint)
        cell(scripts,0,496,138,DFUI.L("状态"),colors.hint)
        cell(scripts,1,20,466,DFUI.L("合计"),colors.gold)
        cell(scripts,1,496,138,active.." / "..table.getn(keys),colors.gold)
        for i,name in ipairs(keys) do
            local on=DFUI.activeScripts[name]
            cell(scripts,i+1,20,466,name,colors.white)
            cell(scripts,i+1,496,138,DFUI.L(on and "开启" or "关闭"),on and colors.green or colors.disabled)
        end
        resize(scripts,table.getn(keys)+1)
    end
    local function height()
        local h=344+selected:GetHeight()
        if panel:GetHeight()~=h then body:SetHeight(h) panel:SetHeight(h) end
    end
    function panel.layoutSettings(width)
        panel:SetWidth(width)
        updatePerformance()
        if selected==scripts then updateScripts() end
        for _,view in ipairs({perf,scripts}) do
            skin.Tab(view.tab,view==selected)
            W:Font(view.tab.text,13,150)
            if view==selected then view:Show() else view:Hide() end
        end
        height()
    end
    panel.info={performance=perf,scripts=scripts}
    local lastUpdate=0
    local timer=CreateFrame("Frame",nil,panel)
    timer:SetScript("OnUpdate",function()
        if not panel:IsVisible() then return end
        local now=GetTime()
        if now-lastUpdate<.1 then return end
        lastUpdate=now
        if not perf.n then panel.layoutSettings(panel:GetWidth())
        elseif selected==scripts then
            local n=scripts.n
            updateScripts()
            if n~=scripts.n then height() syncScroll() end
        end
    end)
    panel:SetScript("OnShow",function()
        if not Base.workspace then panel.layoutSettings(panel:GetWidth()) end
    end)
end)

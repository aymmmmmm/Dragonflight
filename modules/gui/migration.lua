local L=DFUI.L
-- Preview edits are local to the dialog until the user explicitly applies them.
local N,T = DFUI.Tweaks,DFUI.tools
local groups={"|cff66ff66"..L("可迁移"),"|cff999999"..L("已保留"),"|cffff9933"..L("冲突"),"|cff999999"..L("待核对")}
local function fmt(value,r)
    if r and r.k=="healDisplay" then return DFUI.gui.Settings:DisplayValue(r.m,r.k,value) or value or "—" end
    if type(value)=="boolean" then return value and L("开") or L("关") end
    if value=="生命渐变与资源色" then return L("渐变") end
    if type(value)=="table" then
        if value.point then return value.point.." "..value.ox..","..value.oy end
        if type(value[1])=="number" and type(value[2])=="number" and type(value[3])=="number" then
            return string.format("%.2f/%.2f/%.2f",value[1],value[2],value[3])
        end
        return L("自定义")
    end
    return value~=nil and tostring(value) or "—"
end

local function createDialog(grid)
    local work=DFUI.gui.Base and DFUI.gui.Base.workspace
    local perPage=work and 8 or 10
    local skin=work and work.v2 and not grid and DFUI.gui.SettingsSkin
    local embedded=work and not grid
    local f=embedded and work:CreateSheet("DFUIMigrationDialog")
        or CreateFrame("Frame",grid and "DFUIGridMigrationDialog" or "DFUIMigrationDialog",UIParent)
    f:SetWidth(730)
    f:SetHeight(468)
    if not embedded then
        if UIParent:GetWidth()>100 and UIParent:GetWidth()<760 then f:SetScale(UIParent:GetWidth()/760) end
        f:SetPoint("CENTER",UIParent,"CENTER",0,0)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
    end
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8x8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=14})
    f:SetBackdropColor(.045,.055,.075,1)
    if skin then
        skin.Inset(f,.11)
        skin.Divider(f,16,85)
        skin.Divider(f,16,341)
        skin.Divider(f,16,412)
    end
    f:EnableMouse(true)
    table.insert(UISpecialFrames,f:GetName())
    local function label(x,y,role,txt)
        local t=T.CreateText(f,role,txt,"LEFT")
        if work then work:Style(t,role) end
        t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
        return t
    end
    local function btn(x,y,w,title,fn)
        local b=T.CreateButton(f,title,w,skin and 26 or 22,true)
        if skin then
            skin.Button(b,title=="应用并重载",true)
            work:Font(b.text,13,w-10)
        end
        b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
        b:SetScript("OnClick",fn)
        return b
    end
    local title=T.CreatePanelTitle(f,"",21)
    title:SetWidth(f:GetWidth()-36)
    local hint=label(18,43,"note","")
    -- 表头、内容和按钮共用列起点，字体变化时不靠空格对齐。
    local x={group=18,name=82,owner=250,source=356,change=468,action=620}
    local function cell(col, y, value, role)
        return label(x[col],y,role or "rowSub",value or "")
    end
    for key,caption in pairs({group="分组", name="功能", owner="执行方", source="来源",
        change="当前值 → 新值", action="操作"}) do
        local header=cell(key,66,caption,"note")
        if skin then
            local widths={group=58,name=162,owner=100,source=106,change=146,action=94}
            work:Font(header,12,widths[key])
        end
    end
    local function swatch(offset, y)
        local t=f:CreateTexture(nil,"ARTWORK")
        t:SetWidth(30)
        t:SetHeight(16)
        t:SetPoint("TOPLEFT",f,"TOPLEFT",offset,-y)
        return t
    end
    local function color(tex, v)
        if type(v)=="table" and type(v[1])=="number" and type(v[2])=="number" and type(v[3])=="number" then
            tex:SetTexture(v[1],v[2],v[3],1)
            tex:Show()
            return true
        end
        tex:Hide()
    end
    local lines={}
    for i=1,perPage do
        local y=skin and (95+(i-1)*31) or (90+(i-1)*26)
        local line={y=y,group=cell("group",y),name=cell("name",y,nil,"rowMain"),owner=cell("owner",y),
            source=cell("source",y),change=cell("change",y,nil,"rowMain"),
            before=swatch(x.change,y),after=swatch(x.change+88,y)}
        local function details()
            local r=line.row
            if not r then return end
            GameTooltip:SetOwner(this,"ANCHOR_RIGHT")
            GameTooltip:SetText(L(r.label))
            GameTooltip:AddLine(L("来源").."  "..(L(r.source) or "—"))
            GameTooltip:AddLine(L("当前值").."  "..fmt(r.current,r))
            GameTooltip:AddLine(L("新值").."  "..fmt(r.value,r))
            if r.detail then GameTooltip:AddLine(L(r.detail),1,.82,.45,1) end
            GameTooltip:Show()
        end
        -- 悬停只占非按钮区域，完整名称与 RGB 数值均可查。
        local function hover(left,right)
            local hit=CreateFrame("Frame",nil,f)
            hit:SetPoint("TOPLEFT",f,"TOPLEFT",left,-y+3)
            hit:SetWidth(right-left)
            hit:SetHeight(skin and 26 or 22)
            hit:EnableMouse(true)
            hit:SetScript("OnEnter",details)
            local function clear()
                if GameTooltip:IsOwned(hit) then GameTooltip:Hide() end
            end
            hit:SetScript("OnLeave",clear)
            hit:SetScript("OnHide",clear)
            table.insert(line.hits,hit)
        end
        line.hits={}
        hover(x.group,x.source)
        hover(x.source,x.action)
        -- Keep the selected source separate from consent to migrate the row.
        local function sourceMenu()
            local function value(key)
                local r=line.row
                if r and r.choices then return N.Translate(r.id,r.choices[key]) end
            end
            local function selectSource(key)
                local r=line.row
                local v=value(key)
                if v==nil or not r.selectable or not f.plan or f.plan.saved then return end
                r.choice,r.value,r.chosen=key,v,false
                f:Refresh()
            end
            local b=T.CreateIndiDropDown(f,nil,{"zh","en"},104,skin and 26 or 22,selectSource)
            b:SetPoint("TOPLEFT",f,"TOPLEFT",x.source,-y+3)
            b.choiceLabel=function(key)
                return L(key=="zh" and "中文来源" or "英文来源").." · "..fmt(value(key),line.row)
            end
            b.isItemEnabled=function(key) return value(key)~=nil end
            DFUI.gui.SettingsSkin.MenuArrow(b)
            return b
        end
        line.sourceMenu=sourceMenu
        line.button=btn(x.action,y-3,94,"",function()
            local r=line.row
            if not r or not r.selectable or f.plan.saved then return end
            if r.conflict and not r.choice then return end
            r.chosen=not r.chosen
            f:Refresh()
        end)
        lines[i]=line
    end
    local status=label(18,355,"note","")
    local page=label(549,355,"note","")
    f.lines,f.status=lines,status
    f.prev=btn(461,350,75,"上一页",function() f.page=math.max(1,f.page-1) f:Refresh() end)
    f.next=btn(621,350,90,"下一页",function() f.page=math.min(f.pages,f.page+1) f:Refresh() end)
    if skin then
        f:EnableMouseWheel(true)
        f:SetScript("OnMouseWheel",function()
            if not f.plan or work.sheet~=f or work.searching or work.modal:IsShown() then return end
            local page=math.min(f.pages,math.max(1,f.page+(arg1>0 and -1 or 1)))
            if page~=f.page then f.page=page f:Refresh() end
        end)
    end
    local function apply(copy)
        if work and not work.SameSnapshot(f.before,DFUI:ProfileSnapshot()) then
            status:SetText(DFUI.L("设置已变化，请重新预览"))
            return
        end
        local ok,err=N:Commit(f.plan,copy)
        if ok then
            local plates=DFUI.PlateSettings
            if plates and f.plan.plateSource then
                local backup=DFUI_CUR_PROFILE.__importBackup
                -- 合并会直接改写当前记录，备份须保存独立副本。
                if not copy and backup then backup.plate=N.Clone(DFUI_NameplateMigration[f.plan.name]) end
                plates:Copied(f.plan.plateSource,not f.plan.plateReplace and not copy)
            end
            ReloadUI()
        else status:SetText(L(err)) end
    end
    local function request(copy)
        if f.plan.grid then return end
        if not work then return apply(copy) end
        local plan=f.plan
        work:Ask(nil,copy and L("另存所选设置并切换档案？") or L("应用所选设置并重载界面？"),function()
            if f.plan==plan then apply(copy) end
        end)
    end
    f.apply=btn(15,385,132,"应用并重载",function() request(false) end)
    f.copy=btn(152,385,112,"另存并切换",function() request(true) end)
    local function confirm(key,msg)
        if f.confirm==key then return true end
        f.confirm=key
        status:SetText("|cffff9933"..L(msg).." · "..L("再点确认").."|r")
    end
    f.saveGrid=btn(15,385,170,"另存为新档案",function()
        if not f.plan or not f.plan.grid or f.plan.saved then return end
        if not confirm("grid","另存新档，当前档案不变") then return end
        f.confirm=nil
        local name,err=N:SaveGridCopy(f.plan)
        if not name then status:SetText(L(err)) return end
        local base=DFUI.gui.Base
        if base and base.RefreshProfileList then base.RefreshProfileList() end
        f:Refresh()
    end)
    local restore=btn(270,385,108,"恢复备份",function()
        -- 旧版备份没有记录时间，保存的是首次操作之前的设置。
        local at=N.state.backupAt
        local msg="恢复到首次迁移或导入之前的设置（备份时间未记录）并重载"
        if type(at)=="number" then msg=string.format(L("恢复到 %s 迁移或导入之前的设置并重载"),date("%Y-%m-%d %H:%M",at)) end
        if confirm("restore",msg) and N:Restore() then ReloadUI() end
    end)
    local clean=btn(525,385,100,"清理备份",function()
        if confirm("clear","删除本档迁移备份") then
            N.state.backup,N.state.backupAt=nil,nil
            N.state.before=nil
            N.state.previous=nil
            f:Refresh()
        end
    end)
    T.ButtonRole(restore,"danger")
    T.ButtonRole(clean,"danger")
    f.back=btn(628,385,80,"取消",function()
        if work and not grid then work:ReturnToProfiles() else f:Hide() end
    end)
    local foot=label(18,426,"note","")
    local help=T.HelpButton(f)
    help:SetPoint("LEFT",hint,"RIGHT",4,0)
    function f:Refresh()
        self.confirm=nil
        local p=self.plan
        local n=0
        for _,r in ipairs(p.rows) do if r.chosen then n=n+1 end end
        self.pages=math.max(1,math.ceil(table.getn(p.rows)/perPage))
        if self.page>1 then self.prev:Enable() else self.prev:Disable() end
        if self.page<self.pages then self.next:Enable() else self.next:Disable() end
        page:SetText(self.page.." / "..self.pages)
        if p.grid then
            title:SetText("NotGrid "..L("迁移预览").." · "..p.name)
            hint:SetText(L("NotGrid 迁移"))
            foot:SetText(L("迁移结果会保存为新档案，当前档案和 NotGrid 设置保持不变。待核对的设置保留原值。"))
            help:SetHelp(L("NotGrid 迁移"),L("光环按位置迁移名称、反向显示和颜色。").."\n"..L("点击选择设置，悬停查看数值。切换档案后，若仍显示其他插件的团队框体，请停用对应插件并重载界面。"))
            self.apply:Hide() self.copy:Hide()
            if p.saved then
                self.saveGrid:Hide()
                status:SetText(L("已另存").." "..p.saved.." · "..L("可在档案页切换。"))
            else
                status:SetText(L("已选").." "..n.." · "..L("原档案保持不变。"))
                self.saveGrid:Show()
                if n>0 then self.saveGrid:Enable() else self.saveGrid:Disable() end
            end
            self.back.text:SetText(p.saved and DFUI.L("关闭") or DFUI.L("取消"))
        else
            self.saveGrid:Hide() self.apply:Show() self.copy:Show()
            title:SetText((p.imported and DFUI.L("导入预览") or DFUI.L("迁移与恢复")).."    "..p.name)
            local conflicts,manual=0,0
            for _,r in ipairs(p.rows) do
                if r.group==3 then conflicts=conflicts+1 end
                if r.group==4 or r.confirm and not r.chosen and r.selectable then manual=manual+1 end
            end
            hint:SetText(L("冲突").." "..conflicts.."  ·  "..L("待核对").." "..manual)
            status:SetText(L("已选").." "..n.." · "..L("应用后需重载界面。"))
            foot:SetText(L("未选中的设置保留当前值，缺失项使用默认值。建议另存档案，以免影响共用档案的角色。"))
            help:SetHelp(L("迁移与恢复"),L("点击右侧按钮选择设置。插件冲突时请停用重复插件后重载。悬停查看完整数值。"))
        end
        if skin then
            work:Font(hint,13,650)
            work:Font(foot,13,694)
            work:Font(status,13,432)
        end
        if not p.grid and N.state.backup and not p.imported then restore:Show() clean:Show()
        else restore:Hide() clean:Hide() end
        for i,line in ipairs(lines) do
            local r=p.rows[(self.page-1)*perPage+i]
            line.row=r
            -- Paging and conflict selection recycle the row under the cursor.
            for _,hit in ipairs(line.hits) do
                if GameTooltip:IsOwned(hit) then GameTooltip:Hide() end
            end
            line.group:SetText(r and groups[r.group].."|r" or "")
            line.name:SetText(DFUI.TruncateToWidth(r and L(r.label), x.owner-x.name-6, line.name))
            line.owner:SetText(r and (N.external[r.id] and L("因冲突暂停") or "DFUI") or "")
            if skin then
                work:Font(line.group,12,x.name-x.group-4)
                work:Font(line.owner,12,x.source-x.owner-4)
            end
            local pick=r and r.selectable and r.conflict and r.choices and not p.saved
            if line.menu then line.menu:Hide() end
            if pick then
                local b=line.menu or line.sourceMenu()
                line.menu=b
                line.source:Hide()
                line.hits[2]:Hide()
                b.selectedValue=r.choice
                DFUI.gui.SettingsSkin.ChoiceLabel(b,L(r.choice=="zh" and "中文来源" or r.choice=="en" and "英文来源" or "选择来源"))
                b:Show()
            else
                line.hits[2]:Show()
                line.source:SetText(DFUI.TruncateToWidth(r and L(r.source), x.change-x.source-6, line.source))
                line.source:Show()
            end
            local before=color(line.before,r and r.current)
            local after=color(line.after,r and (not pick or r.choice) and r.value)
            line.change:ClearAllPoints()
            if before or after then
                line.change:SetPoint("TOPLEFT",f,"TOPLEFT",x.change+38,-line.y)
                line.change:SetText((before and "" or "—").." → "..(after and "" or "—"))
            else
                line.change:SetPoint("TOPLEFT",f,"TOPLEFT",x.change,-line.y)
                local change=r and (fmt(r.current,r).." → "..(pick and not r.choice and "—" or fmt(r.value,r)))
                line.change:SetText(DFUI.TruncateToWidth(change, x.action-x.change-6, line.change))
            end
            if r and r.selectable and not p.saved then
                line.button.text:SetText(r.chosen and "|cff66ff66"..L("已选中").."|r" or r.confirm and "|cffffd46b"..L("需确认").."|r" or L("未选中"))
                if pick and not r.choice then line.button:Disable() else line.button:Enable() end
                if skin then work:Font(line.button.text,13,86) end
                line.button:Show()
            else line.button:Hide() end
        end
    end
    function f.resetSheet()
        f.plan,f.before=nil,nil
        for _,line in ipairs(lines) do line.row=nil if line.menu then line.menu:Hide() end end
    end
    f:SetScript("OnHide",function() if not work or work.sheet~=f then f.resetSheet() end end)
    return f
end

function N:ShowMigration(plan)
    if plan.grid then
        if self.dialog and self.dialog:IsShown() then self.dialog:Hide() end
        self.gridDialog=self.gridDialog or createDialog(true)
        local f=self.gridDialog
        f.plan,f.page=plan,1
        f:Refresh()
        f:Show()
        return
    end
    if self.gridDialog and self.gridDialog:IsShown() then self.gridDialog:Hide() end
    local work=DFUI.gui.Base and DFUI.gui.Base.workspace
    if work and work.current.name~="迁移与恢复" then return work:Open("迁移与恢复",nil,plan) end
    self.dialog=self.dialog or createDialog()
    local f=self.dialog
    f.plan=plan
    if work then f.before=DFUI:ProfileSnapshot() end
    f.page=1
    f:Refresh()
    if work then work:ShowSheet(f) else f:Show() end
end

-- NotGrid 1.132 uses clockwise indicators and a different group-direction enum.
-- Read only the current character's exposed options. Never load the other addon.
local N=DFUI.Tweaks
local same=DFUI.gui.Workspace.SameSnapshot
local slots={1,2,3,5,8,7,6,4}
local points={"左上","上方","右上","左侧","右侧","左下","下方","右下"}
local flows={1,3,4,2,5,7,8,6}
local sides={"顶部","底部","左侧","右侧"}

local function names(list)
    if type(list)~="table" then return end
    local out,count={},0
    for index in pairs(list) do
        if type(index)~="number" or index<1 or index>80 or math.floor(index)~=index then return end
        count=count+1
    end
    for i=1,count do
        local item=list[i]
        if type(item)~="string" or string.len(item)>240 or string.find(item,"[/|%c]") then return end
        local name=string.gsub(item,"^%s*(.-)%s*$","%1")
        if name~="" then table.insert(out,name) end
    end
    local result=table.concat(out,"/")
    local _,length=string.gsub(result,"[^\128-\191]","")
    if length<=80 and string.len(result)<=240 then return result end
end

local function valid(key,value)
    local def=DFUI.defaults.Raid[key]
    return def and type(value)==type(def[1]) and N:CheckValue("Raid",key,value)
end

local function rowsFor(o,db)
    local rows={}
    local function add(key,label,value,source,note,patch)
        local current=db[key]
        local ok=valid(key,value)
        patch=patch or {[key]=value}
        local changed=false
        for k,v in pairs(patch) do
            if not valid(k,v) then ok=false end
            if not same(db[k],v) then changed=true end
        end
        local group=not ok and 4 or changed and 1 or 2
        if not ok then
            value,patch=nil,nil
            source=source or "超出范围或步长"
        end
        table.insert(rows,{m="Raid",k=key,id=50,label=label,group=group,current=current,
            source=source or (changed and "NotGrid" or "与当前相同"),detail=note,
            value=value,patch=patch,selectable=group==1,confirm=true})
    end
    local function direct(field,key,label,note)
        if o[field]~=nil then
            local value=o[field]
            local why
            if not valid(key,value) then
                why=type(value)=="number" and ("不支持 "..value) or "格式不符"
            end
            add(key,label,value,why,note)
        end
    end
    local function reverse(field,key,label)
        if o[field]~=nil then
            if type(o[field])=="boolean" then add(key,label,not o[field],"显示开关取反")
            else add(key,label,nil,"格式不符") end
        end
    end
    direct("unitwidth","width","成员宽度","原值为生命条宽度。DFUI 成员宽度 48 至 160，包含边框。")
    direct("unitheight","height","成员高度","DFUI 成员高度 12 至 64，含边框和资源条。")
    direct("unitpadding","gap","成员间距","DFUI 间距 0 至 10，不使用负间距。")
    direct("unitnamehealthtextsize","nameSize","姓名字号")
    if o.growthdirection~=nil then
        local index=flows[o.growthdirection]
        add("flow","排列方向",N.raidFlows[index],index and "方向换算" or "单排或未知方向")
    end
    if o.unithealthorientation~=nil then
        local value=({true,false})[o.unithealthorientation]
        add("vertical","纵向生命条",value,value~=nil and "方向换算" or "未知方向","仅支持 1 纵向、2 横向。")
    end
    direct("smartcenter","smartCenter","按满团居中","以 DFUI 满团布局为基准，不导入外部锚点。")
    reverse("showpowerbar","hidePower","隐藏资源条")
    if o.powerposition~=nil then
        local value=sides[o.powerposition]
        add("powerSide","资源条位置",value,value and "方向换算" or "未知位置","仅支持 1 顶部、2 底部、3 左侧、4 右侧。")
    end
    direct("powersize","powerSize","资源条厚度")
    direct("healththreshhold","deficit","缺血阈值","DFUI 严格小于阈值才替换姓名，步长 5。")
    if o.trackmana==false then add("lowMana","低蓝阈值",0,"原提示关闭")
    else direct("manathreshhold","lowMana","低蓝阈值","有效范围 0 至 100，步长 5。") end
    direct("trackaggro","aggro","仇恨提示")
    if type(o.showhealcommbar)=="boolean" and type(o.showhealcommtext)=="boolean" then
        local bar,num=o.showhealcommbar,o.showhealcommtext
        local mode=bar and (num and "条和数字" or "仅条") or num and "仅数字" or nil
        add("healDisplay","治疗预读显示",mode,not mode and "两项均关闭" or "组合换算","不改变治疗和复活预读总开关。")
    end
    if o.ooralpha~=nil then
        local alpha=type(o.ooralpha)=="number" and o.ooralpha*100 or nil
        if o.useproximity==false then alpha=100 end
        add("rangeAlpha","超距不透明度",alpha,nil,"DFUI 仅在可确认超距时使用此值，不迁移地图探测。")
    end
    direct("showinparty","partyMode","小队模式")
    direct("showpets","pets","小队宠物","只在普通小队模式显示宠物。")
    reverse("showblizzframes","hideParty","隐藏原小队框")
    -- Surface active external behaviours that a copy cannot safely reproduce.
    if o.showwhilesolo then
        add("showwhilesolo","单人常显",nil,"不支持","DFUI 单人模式仅提供设置预览，实战需组队或进团。")
    end
    if o.showpartyinraid then
        add("showpartyinraid","团内另显小队",nil,"不支持","DFUI 团队内只显示一套成员格，不额外显示本队。")
    end
    if o.cliquehook then
        add("clique","Clique 点击施法",nil,"保留原设置","请在更多设置中的交互分区手动核对点击施法。")
    end
    direct("unittrackingiconsize","trackSize","光环色块大小")
    local any=false
    for i,target in ipairs(slots) do
        local src="trackingicon"..i
        local key="trackSpell"..target
        if o[src]~=nil then
            local name=names(o[src])
            local rgb,inv=o[src.."color"],o[src.."invert"]
            local title=points[target].."光环 "..i.." → "..target
            if not name or name=="" then
                add(key,title,nil,name=="" and "空规则，保留" or "名称无效或过长")
            elseif type(inv)~="boolean" or not valid("trackTint"..target,rgb) then
                add(key,title,nil,"颜色或反显无效")
            else
                local tint={rgb[1],rgb[2],rgb[3]}
                local patch={[key]=name,["trackMissing"..target]=inv,["trackTint"..target]=tint}
                local detail=string.format("同时迁移颜色 %.2f / %.2f / %.2f。请核对本地技能名称。",unpack(tint))
                add(key,title,name,inv and "缺失时显示" or "命中时显示",detail,patch)
                any=true
            end
        end
    end
    if any then add("tracking","启用八向光环",true,"单独确认","成员高度至少 32，紧凑布局暂不显示。") end
    return rows
end

local function current()
    return DFUI_CUR_PROFILE[UnitName("player")] or "Default"
end
function N:GridPreview()
    if type(NotGridOptions)~="table" then return nil,"未读取到当前角色的 NotGrid 配置，请先加载 NotGrid。" end
    local before=DFUI:ProfileSnapshot()
    local rows=rowsFor(NotGridOptions,before.Raid)
    if not rows[1] then return nil,"当前 NotGrid 配置没有可识别的字段。" end
    return {grid=true,name=current(),data=before,rows=rows}
end

function N:SaveGridCopy(plan)
    if not plan or not plan.grid or plan.saved or plan.name~=current() then return nil,"请重新预览" end
    local fresh=self:GridPreview()
    if not fresh or not same(fresh.data,plan.data) or table.getn(plan.rows)~=table.getn(fresh.rows) then
        return nil,"配置已变化，请重新预览"
    end
    local count=0
    for i,row in ipairs(fresh.rows) do
        local prior=plan.rows[i]
        if not prior or row.k~=prior.k or not same(row.patch,prior.patch) then return nil,"来源已变化，请重新预览" end
        if prior.chosen and row.selectable then
            for k,v in pairs(row.patch) do fresh.data.Raid[k]=v end
            count=count+1
        end
    end
    if count==0 then return nil,"请先选择要迁移的项目" end
    local num=0
    for _ in pairs(DFUI_PROFILES) do num=num+1 end
    if num>=10 then return nil,"档案已满，无法另存" end
    local i=1
    while DFUI_PROFILES["NotGrid-"..i] do i=i+1 end
    local name="NotGrid-"..i
    local ok,err=DFUI:CreateProfile(name)
    if not ok then return nil,err end
    DFUI_PROFILES[name]=fresh.data
    local plates=DFUI_NameplateMigration and DFUI_NameplateMigration[plan.name]
    if plates and plates.present then DFUI_NameplateMigration[name].present=self.Clone(plates.present) end
    plan.saved=name
    return name
end

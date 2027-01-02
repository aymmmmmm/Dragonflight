-- Visual checks for the client renderer. All frames belong to this window.
-- No profile writes, simulated game events, real unit bars or swing clocks.
local A = DFUI.Assist
local panel
local function L(cn,en) if GetLocale()=="enUS" then return en end return DFUI.L(cn) end
local function at(obj,parent,x,y)
    obj:SetPoint("CENTER",parent,"TOP",x,-y)
    return obj
end
local function label(parent,y,role,text,x)
    local fs=DFUI.Typography.Apply(parent:CreateFontString(nil,"OVERLAY"),role)
    fs:SetText(text or "")
    return at(fs,parent,x or 0,y)
end
local function rect(parent,w,h,y,r,g,b)
    local t=parent:CreateTexture(nil,"BACKGROUND")
    t:SetWidth(w)
    t:SetHeight(h)
    t:SetTexture(r,g,b,1)
    return at(t,parent,0,y)
end

local function bannerScene(scene)
    local art=A.CombatAlertArt
    local banner=at(art.Create(scene),scene,0,144)
    local caption=label(scene,216,"body")
    local phases={
        L("进入战斗","Enter combat"), L("脱离战斗","Leave combat"),
        L("重新触发","Retrigger"), L("模拟关闭提示","Simulated disable")
    }
    function scene:Paint(t)
        local index=t<5 and 1 or t<10 and 2 or t<11 and 3 or 4
        if self.phase~=index then
            self.phase=index
            caption:SetText(phases[index])
            if index==4 then art.Cancel(banner) else art.Start(banner,index==2) end
        end
        if index~=4 then art.Paint(banner,t-(index-1)*5) end
    end
    scene.banner=banner
end

local function targetScene(scene)
    local list=A.TargetArrowStyles
    local arrow=scene:CreateTexture(nil,"OVERLAY")
    local name=label(scene,151,"body",L("晨雾守卫","Mistguard"))
    local caption=label(scene,102,"body",nil,-175)
    rect(scene,204,18,173,.09,.07,.05)
    local plate=rect(scene,200,14,173,.61,.12,.08)
    plate:SetTexture(DFUI.PlateSettings:BarPath(1))
    plate:SetVertexColor(.80,.18,.13)
    label(scene,173,"barValue","100%")
    local attack=at(A.AttackBarArt.CreateSample(scene),scene,0,214)
    label(scene,214,"body",L("主手","Main hand"),-175)
    -- Same anchor convention as the live nameplate.
    arrow.dfAnchor=name
    arrow.dfRise=0
    function scene:Paint(t)
        if not self.phase then attack:RefreshStyle() end
        local i=math.min(table.getn(list),1+math.floor(t*table.getn(list)/self.duration))
        if self.phase~=i then
            self.phase=i
            A.PaintTargetArrow(arrow,list[i].name)
            caption:SetText(i.." / "..table.getn(list).."  "..L(list[i].zh,list[i].en))
        end
        A.FloatTargetArrow(arrow,t)
        local elapsed=math.mod(t,2.6)
        attack:Paint(elapsed/2.6,2.6-elapsed)
    end
    scene.arrow,scene.attack=arrow,attack
end

local function healthScene(scene)
    local hp=DFUI.env.CreateStatusBar(scene,300,26,{barAnim=false,pulse=false,cutout=false})
    at(hp,scene,0,151)
    hp.max=100
    hp:SetTextures(DFUI:GetInfoOrCons("tex").."unitframes\\healthDF2.tga",
        "Interface\\Buttons\\WHITE8X8")
    hp:SetBgColor(.04,.06,.09,1)
    hp:SetFillColor(.12,.74,.31,.82)
    hp:SetPulseColor(1,1,1,1)
    hp:EnableAbsorb()
    hp:SetPredictionColor(.43,1,.59,.68)
    local text=label(scene,108,"body")
    local values=label(scene,200,"body")
    local stages={
        {40,0,30,L("基础护盾","Shield")},
        {40,20,30,L("治疗预读推移护盾","Incoming heal moves the shield")},
        {40,0,30,L("取消治疗，护盾回位","Heal cancelled")},
        {40,20,55,L("溢出时显示右侧光柱","Overflow glow")},
        {40,1,30,L("小额治疗预读","Small incoming heal")},
        {25,0,0,L("受击闪色，恢复原色","Damage pulse and recovery")}
    }
    function scene:Paint(t)
        local i=1+math.floor(t/2)
        if self.phase~=i then
            self.phase=i
            local v=stages[i]
            hp:SetValue(v[1],true)
            hp:SetPrediction(v[2])
            hp:SetAbsorb(v[3])
            text:SetText(v[4])
            values:SetText(string.format(L("生命 %d     预读 +%d     护盾 %d","Health %d     Heal +%d     Shield %d"),v[1],v[2],v[3]))
        end
        if i==6 then DFUI.PaintStatusBarPulse(hp,t-10) end
    end
    scene.hp=hp
end

local function castScene(scene)
    local cast=DFUI.CreateCastSample(scene)
    at(cast.frame,scene,0,150)
    local text=label(scene,101,"body")
    local result=label(scene,207,"body")
    local cases={
        {"left","SPELLCAST_STOP",L("向右填充","Left to right"),L("成功","Success")},
        {"right","SPELLCAST_FAILED",L("向左填充","Right to left"),L("失败","Failed")},
        {"center","SPELLCAST_INTERRUPTED",L("从中心填充","From center"),L("中断","Interrupted")},
        {"left","SPELLCAST_CHANNEL_STOP",L("引导法术","Channel"),L("引导完成","Channel complete")}
    }
    function scene:Paint(t)
        if not self.phase then
            local db=DFUI.tempDB.Cast
            local c,light=db.castColor,1-db.castDarkMode
            cast.backdrop:SetVertexColor(c[1]*light,c[2]*light,c[3]*light)
            cast.borderframe:SetVertexColor(c[1]*light,c[2]*light,c[3]*light)
        end
        local i=1+math.floor(t/3)
        local v=cases[i]
        local elapsed=t-(i-1)*3
        if self.phase~=i then
            self.phase=i
            self.finished=false
            text:SetText(v[3])
            result:SetText("")
            cast.config.fillDirection=v[1]
            if i==4 then cast:HandleEvent("SPELLCAST_CHANNEL_START",2000,v[3])
            else cast:HandleEvent("SPELLCAST_START",v[3],2000) end
        end
        if elapsed<2 then
            local pct=elapsed/2
            cast:UpdateBarVisual(i==4 and 1-pct or pct)
        elseif not self.finished then
            self.finished=true
            cast:HandleEvent(v[2])
            if i==2 or i==3 then cast:HandleEvent("SPELLCAST_STOP") end
            result:SetText(v[4])
        end
        -- Sample the flash ramp only. Never run the live frame's fade/idle handler.
        if self.finished and cast.state.flash then
            cast.flashTex:SetAlpha(math.min(1,(elapsed-2)*cast.config.flashSpeed))
        end
    end
    scene.cast=cast
end

-- Same order as docs/motion.md. Only created on the first animation preview.
local function motionScenes()
    local M=DFUI.Motion
    local paint=M.preview
    local tex=DFUI:GetInfoOrCons("tex")
    local icons="Interface\\Icons\\"
    local stock=DFUI.gui.Samples.lootItems
    local function text(cn,en)
        if GetLocale()=="zhCN" or GetLocale()=="zhTW" then return DFUI.L(cn) end
        return en
    end
    local function host(p,w,h,x,y)
        local f=CreateFrame("Frame",nil,p)
        f:SetWidth(w)
        f:SetHeight(h)
        return at(f,p,x or 0,y or 149)
    end
    local function picture(f,path)
        local icon=f:CreateTexture(nil,"BACKGROUND")
        icon:SetAllPoints(f)
        icon:SetTexture(path)
        return icon
    end
    local function meter(p,r,g,b,y)
        local f=host(p,316,18,0,y)
        local t=picture(f,DFUI.PlateSettings:BarPath(1))
        t:SetVertexColor(r,g,b)
        return f
    end
    local function spell(p,path,x)
        local f=host(p,56,56,x)
        f.icon=picture(f,icons..path)
        return f
    end
    local function effect(p,f,draw,start,duration,data)
        table.insert(p.effects,{host=f,draw=draw,start=start,duration=duration,
            layers={},data=data,preview=true})
    end
    -- Start on frame zero even when a low frame rate skips over the cue.
    local function paintPage(p,t)
        if p.update then p.update(t) end
        for _,e in ipairs(p.effects) do
            local age=t-e.start
            if age>=0 and age<e.duration then
                if not e.active and age>0 then e.draw(e,0) end
                e.draw(e,age)
                e.active=true
            elseif e.active then
                for _,layer in ipairs(e.layers) do layer:Hide() end
                e.active=nil
            end
        end
    end
    local function build(p,i)
        p.effects={}
        p.Paint=paintPage
        if i==1 then
            local bar=meter(p,.87,.53,.07)
            label(bar,9,"barValue",text("治疗术","Heal"))
            effect(p,bar,paint.outline,.5,2)
        elseif i==2 then
            for n=1,2 do
                local x=n==1 and -110 or 110
                label(p,202,"body",n==1 and text("盗贼","Rogue") or text("猫德","Cat"),x)
                local point=host(p,26,26,x)
                effect(p,point,paint.slash,.6,n==1 and .57 or 1,n==1 and 19975 or 19523)
                for j=-2,2 do
                    local cell=j==0 and point or host(p,26,26,x+j*30)
                    picture(cell,tex.."generic\\combo_"..(j<0 and "full" or "empty")..".blp")
                end
                point.full=point:CreateTexture(nil,"ARTWORK")
                point.full:SetAllPoints(point)
                point.full:SetTexture(tex.."generic\\combo_full.blp")
            end
            p.update=function(t)
                for _,e in ipairs(p.effects) do e.host.full:SetAlpha(t>=.6 and 1 or 0) end
            end
        elseif i==3 then
            local bar=meter(p,.85,.12,.08)
            local before=meter(p,.87,.53,.07)
            label(before,9,"barValue",text("治疗术","Heal"))
            label(bar,9,"barValue",text("已打断","Interrupted"))
            effect(p,bar,paint.interrupt,.65,1)
            p.update=function(t)
                before:SetAlpha(t<.65 and 1 or 0)
                bar:SetAlpha(t>=.65 and 1 or 0)
            end
        elseif i==4 then
            local row=host(p,180,20)
            local objective=text("任务目标","Objective")
            row.text=label(row,10,"body")
            row.check=row:CreateTexture(nil,"ARTWORK")
            row.check:SetTexture(tex.."small\\"..DFUI.SmallWindowArt.quest[1]..".tga")
            row.check:SetTexCoord(300/512,316/512,67/512,83/512)
            row.check:SetPoint("RIGHT",row.text,"LEFT",-6,0)
            effect(p,row,paint.complete,.65,.91)
            p.update=function(t)
                if t==0 then row.text:SetText(objective.."   9 / 10")
                elseif t>=.65 and not p.phase then
                    p.phase=1
                    row.text:SetText(objective.."   10 / 10")
                end
                row.check:SetAlpha(t>=.65 and 1 or 0)
                if t<.65 or t>=1.56 then row.check:SetWidth(16) row.check:SetHeight(16) end
            end
        elseif i==5 then
            for j=1,2 do
                local bar=at(CreateFrame("StatusBar",nil,p),p,0,j==1 and 123 or 174)
                local xp=DFUI.XPTracker
                local s=xp.Bar(bar)
                xp.Resize(s,{xpBarWidth=352,xpBarHeight=20})
                s.cap,s.value,s.rest=100,41,j==1 and 0 or 36
                xp.Paint(s)
                effect(p,bar,paint.sweep,.55,1.5,j==1 and 20883 or 20880)
            end
        elseif i==6 then
            for j,v in ipairs({{2,.8,.1,.08},{4,1,.82,0},{5,.2,.62,.38}}) do
                local bar=host(p,316,14,0,82+j*34)
                local art=DFUI.XprepArt
                picture(bar,"Interface\\TargetingFrame\\UI-StatusBar"):SetVertexColor(.1,.1,.1,.8)
                local segment=bar:CreateTexture(nil,"BORDER")
                segment:SetTexture(art.fill)
                segment:SetVertexColor(v[2],v[3],v[4])
                segment:SetWidth(237)
                segment:SetHeight(14)
                segment:SetPoint("LEFT",bar,"LEFT",0,0)
                M.tip(bar,.75,316,14)
                local half,h,top=art.Layout(316,14)
                for side=1,2 do
                    local edge=bar:CreateTexture(nil,"OVERLAY")
                    art.Border(edge,side==2)
                    edge:SetPoint(side==1 and "TOPRIGHT" or "TOPLEFT",bar,"TOP",0,top)
                    edge:SetWidth(half)
                    edge:SetHeight(h)
                end
                local flare,fill=M.reputationArt(v[1])
                effect(p,bar,paint.gain,.4,.9,{id=flare,ratio=.75})
                effect(p,bar,paint.sweep,1.55,1.5,fill)
            end
        elseif i==7 then
            local rows={}
            for j=1,3 do
                rows[j]=host(p,32,32,-80,106+42*(j-1))
                picture(rows[j],icons..stock[j][1])
                label(rows[j],16,"body",DFUI.L(stock[j][2]),98)
            end
            p.update=function(t)
                local remaining=1-M.unit((t-1)/.3)
                for j,row in ipairs(rows) do
                    row:ClearAllPoints()
                    at(row,p,-80+M.lootOffset(j,remaining),106+42*(j-1))
                    row:SetAlpha(remaining*remaining)
                end
            end
        elseif i==8 then
            effect(p,spell(p,"Ability_Warrior_SavageBlow"),paint.commit,.55,1.2,17730)
        elseif i==9 then
            local bag=host(p,48,48,32,177)
            picture(bag,icons.."INV_Misc_Bag_08")
            effect(p,bag,paint.fly,.5,1,icons..stock[1][1])
        elseif i==10 then
            local toast=at(M.lootPanel(p,false),p,0,149)
            local drop=stock[2]
            effect(p,toast,paint.toast,0,3,{name=DFUI.L(drop[2]),quality=drop[3],texture=icons..drop[1],count=drop[5]})
        elseif i==11 then
            local button=host(p,54,54,0,187)
            picture(button,icons.."Spell_Holy_FlashHeal")
            local sample=DFUI.CreateCastSample(p)
            at(sample.frame,p,0,105)
            label(p,128,"body",text("圣光闪现","Flash of Light"))
            effect(p,button,paint.cast,.4,1.5+M.castFade,{length=1.5})
            effect(p,sample.frame,paint.finish,1.9,.5)
            p.update=function(t)
                sample:UpdateBarVisual(M.unit((t-.4)/1.5),t>=1.9 and "success" or "cast")
            end
        elseif i==12 then
            effect(p,spell(p,"Ability_Warrior_Overpower"),paint.proc,.4,2.3)
        elseif i==13 then
            effect(p,spell(p,"Spell_Frost_IceStorm"),paint.reticle,0,5)
        elseif i==14 then
            local art=DFUI.LootRoll.art
            local roll=at(M.lootPanel(p,true),p,0,142)
            roll.dice=roll:CreateTexture(nil,"ARTWORK")
            roll.dice:SetTexture(art.dice)
            roll.dice:SetWidth(58)
            roll.dice:SetHeight(74)
            at(roll.dice,roll,0,40)
            effect(p,roll,paint.reveal,1.47,3.4,{name=DFUI.L(stock[1][2]),quality=stock[1][3],number=87})
            p.update=function(t)
                if t<1.47 then
                    roll:SetAlpha(1)
                    roll.number:SetAlpha(0)
                    roll.item:SetText("")
                    roll.dice:Show()
                    art.DiceFrame(roll,math.floor(t*44/1.47))
                else roll.dice:Hide() end
            end
        elseif i==15 then
            local banner=at(M.levelBanner(p,40),p,0,155)
            effect(p,banner,paint.level,0,M.levelDuration)
        elseif i==16 then
            local button=host(p,44,44,48,198)
            local icon=icons.."Spell_Frost_FrostBolt02"
            picture(button,icon)
            effect(p,button,paint.rank,.45,1.1,{x=-100,icon=icon})
        elseif i==17 then
            spell(p,"Spell_Fire_FireBall02",-72)
            spell(p,"Spell_Frost_IceStorm",72)
            effect(p,spell(p,"Spell_Frost_FrostBolt02"),paint.mark,0,3)
        elseif i==18 then
            local zone=host(p,375,63)
            zone.title=label(zone,32,"groupTitle",text("艾尔文森林","Elwynn Forest").."    1–10")
            effect(p,zone,paint.zone,0,2)
        elseif i==19 or i==20 or i==21 then
            local sample=DFUI.CreateCastSample(p)
            local bar=at(sample.frame,p,0,149)
            local mode=i==20 and "channel" or i==21 and "craft" or "cast"
            local caption=i==19 and text("火球术","Fireball") or i==20 and text("暴风雪","Blizzard") or text("亚麻布卷","Bolt of Linen Cloth")
            label(bar,30,"barValue",caption)
            effect(p,bar,i==19 and paint.finish or i==20 and paint.channel or paint.craft,1.5,.5)
            p.update=function(t)
                local v=M.unit(t/1.5)
                if v>=1 then sample:UpdateBarVisual(1,"success")
                else sample:UpdateBarVisual(i==20 and 1-v or v,mode) end
            end
        elseif i==22 then
            local icon=spell(p,"Spell_Nature_Lightning")
            local count=label(icon,28,"groupTitle")
            effect(p,icon,paint.cooldown,1.75,M.cooldownDuration)
            p.update=function(t)
                count:SetText(t<1.75 and tostring(math.ceil(1.75-t)) or "")
            end
        elseif i==23 then
            local mail=host(p,52,52)
            mail.icon=M.sprite({host=mail,layers={}},1,14966,20,15)
            effect(p,mail,paint.mail,.5,.5,22445)
            effect(p,mail,paint.mail,1.8,.4,22446)
            p.update=function(t)
                mail.icon:SetAlpha((t>=1 and t<1.8 or t>=2.2) and 1 or 0)
            end
        elseif i==24 then
            local buff=spell(p,"Spell_Holy_WordFortitude",-52)
            local debuff=spell(p,"Spell_Shadow_ShadowWordPain",52)
            local count=label(p,203,"body")
            effect(p,buff,paint.expiry,2,3)
            effect(p,debuff,paint.expiry,2,3)
            p.update=function(t)
                local a=M.auraAlpha(5-t)
                buff.icon:SetAlpha(a)
                debuff.icon:SetAlpha(a)
                count:SetText(tostring(math.ceil(5-t)).." s")
            end
        elseif i==25 then
            for j,kit in ipairs({"jewelcrafting","alchemy","enchanting"}) do
                local y=80+j*34
                label(p,y,"body",({"44","60","74"})[j],-203)
                local row=host(p,352,18,14,y)
                picture(row,tex.."panels\\df\\professions\\recipe\\rank-bg.tga")
                effect(p,row,paint.profession,0,2.99,kit)
            end
        elseif i==26 or i==27 then
            local recipe=i==26
            local notice=M.learnPanel(p,recipe)
            if recipe then
                at(notice,p,0,152)
                M.learnIcon(notice,true,icons..DFUI.SkillLineIcons.Cooking)
                M.noticeText(notice.nameLine,text("丛林大杂烩","Jungle Stew"),182)
                effect(p,notice,paint.recipe,0,5.55)
                p.update=function(t) if t>=5.55 then notice:SetAlpha(0) end end
            else
                at(notice,p,0,155)
                effect(p,notice,paint.skill,0,11,{
                    {name=text("寒冰箭","Frostbolt"),icon=icons.."Spell_Frost_FrostBolt02"},
                    {name=text("火球术","Fireball"),icon=icons.."Spell_Fire_FlameBolt"},
                })
            end
        elseif i==28 then
            local corner=host(p,150,155,0,151)
            effect(p,corner,paint.corner,.35,2.3)
        elseif i==29 then
            local map=host(p,144,144)
            picture(map,"Textures\\Minimap\\8b89a1a8708c4fd57cf24ba14c79c755.blp")
            effect(p,map,paint.ping,.45,.7,{map=map,x=-28,y=26,scale=.8})
            effect(p,map,paint.ping,1.75,.7,{map=map,x=26,y=-20,scale=.8})
        end
    end
    return {
        {build,text("重要施法","Important cast"),text("观察读条外缘明暗变化","Watch the outline pulse"),3},
        {build,text("连击点","Combo points"),text("盗贼斩光与猫德爪痕","Rogue slash and cat claw marks"),2},
        {build,text("施法打断","Interrupt"),text("红色外光轻震，断点短暂发亮","Brief shake and spark at the interruption point"),2},
        {build,text("任务完成","Quest complete"),text("勾号放大回落，文字上扫过一道光","Check mark and text sweep"),2},
        {build,text("经验升级","Level up"),text("上方为普通经验，下方为双倍经验","Normal XP above, rested XP below"),3},
        {build,text("声望","Reputation"),text("敌对、中立、友善，先增长再晋级","Hostile, neutral, friendly: gain and rank up"),4},
        {build,text("自动拾取","Auto loot"),text("物品逐行滑出并淡去","Items slide out and fade"),2},
        {build,text("学习天赋","Talent learned"),text("战士职业纹样","Warrior crest"),2},
        {build,text("物品入包","Item received"),text("物品飞向背包按钮","Item flies into the backpack"),2},
        {build,text("稀有掉落","Rare loot"),text("观察品质边框、堆叠数量和扫光","Quality border, stack count and sweep"),3},
        {build,text("动作条施法","Action buttons"),text("光点沿按钮边框移动，圣光闪现读条完成时金线升起","The light circles the button as Flash of Light casts. Gold streaks rise on completion."),3},
        {build,text("技能触发","Ability ready"),text("按钮闪光后亮边流动","Flash followed by a moving border"),3},
        {build,text("选点准星","Ground targeting"),text("准星旋转一圈","One full turn"),5},
        {build,text("投骰揭晓","Loot roll"),text("示例点数 87","Sample roll of 87"),5},
        {build,text("人物升级","Level up"),text("1.5 秒后展开金线，显示升级提示和等级","After 1.5 s the gold lines and level text appear"),8},
        {build,text("技能升阶","Spell rank"),text("技能图标飞入已替换的动作格","New rank flies into the updated slot"),2},
        {build,text("法术书定位","Spell lookup"),text("法术书悬停时，对应动作格呼吸高亮","Hover a spell to highlight its action slot"),3},
        {build,text("世界地图","World map"),text("区域名称与底板淡入淡出","Zone label and background fade"),2},
        {build,text("施法成功","Cast complete"),text("金色能量线和碎光上扬","Rising gold streaks and flakes"),3},
        {build,text("引导完成","Channel complete"),text("引导结束，星光消散","Sparkles fade as the channel ends"),3},
        {build,text("专业制作","Crafting"),text("制作完成时亮带扫过","Blue sweep on completion"),3},
        {build,text("冷却结束","Cooldown"),text("独立冷却结束时蓝色星光淡出","A blue star fades as an individual cooldown ends"),3},
        {build,text("新邮件","New mail"),text("先到信，再演示未读提醒","Arrival and unread reminder"),3},
        {build,text("光环到期","Aura expiry"),text("剩余 5 秒开始呼吸，最后 3 秒边缘流光","Pulses at 5 seconds, glowing border at 3 seconds"),5},
        {build,text("专业进度条","Profession rank"),text("珠宝、炼金、附魔，用两秒播放完整序列","Jewelcrafting, alchemy and enchanting in two seconds"),3},
        {build,text("新学配方","New recipe"),text("配方横幅与图标扫光","Recipe banner and icon sweep"),6},
        {build,text("新学技能","New skill"),text("连续学习的技能依次显示","New skills appear one at a time"),11},
        {build,text("法术书翻页","Book corner"),text("悬停时卷起，移开时复原","Hover to curl the corner, leave to reverse"),3},
        {build,text("小地图信号","Minimap ping"),text("两次队友信号，各播放 21 帧","Two party pings, 21 frames each"),3}
    }
end

local scenes={
    {bannerScene,L("战斗横幅","Combat banner"),L("前 0.5 秒淡入，2 秒后淡出。最后一次模拟关闭应立即隐藏。","Fade in for 0.5 s, fade after 2 s. Disable hides the banner immediately.")},
    {targetScene,L("目标箭头与攻击计时","Target markers and swing timer"),L("三色箭头应居中轻浮动。观察攻击计时条的移动亮点。","Check the gentle bob of all three arrows and the swing timer spark.")},
    {healthScene,L("治疗预读、护盾与受击","Incoming heals, shields and damage"),L("护盾应紧贴预读末端，不重叠。受击闪色后恢复原色。","Shield starts at the heal edge. The damage pulse returns to the base color.")},
    {castScene,L("施法与引导","Casting and channeling"),L("成功显示绿色。失败和中断后即使收到结束事件，也应保持红色。","Success is green. Failure and interruption stay red after a late stop.")}
}

local function display(f,t)
    local scene=f.current
    f.elapsed=t
    scene:Paint(t)
    f.progress:SetWidth(math.max(.1,520*t/scene.duration))
    local tick=math.floor(t*10)
    if f.tick~=tick then
        f.tick=tick
        f.clock:SetText(string.format("%.1f / %d s",tick/10,scene.duration))
    end
end
local function selectPage(f,index)
    if f.current then f.current:Hide() end
    local list=f.once and f.motions or scenes
    local count=table.getn(f.order or list)
    if index>count then
        if f.once then f:Hide() return end
        index=1
    elseif index<1 then index=f.once and 1 or count end
    f.index=index
    f.tick=nil
    local id=f.order and f.order[index] or index
    local page=f.pages[id]
    if not page then
        page=CreateFrame("Frame",nil,f)
        page:SetAllPoints(f)
        page.duration=list[id][4] or 12
        list[id][1](page,id)
        f.pages[id]=page
    end
    f.current=page
    page.phase=nil
    page:Show()
    f.heading:SetText(index.." / "..count.."     "..list[id][2])
    f.hint:SetText(list[id][3])
    display(f,0)
end
local function advance()
    local f=this
    local elapsed=f.elapsed+arg1
    if elapsed>=f.current.duration then selectPage(f,f.index+1)
    else display(f,elapsed) end
end
local function pause(f,paused)
    f.paused=paused
    f.pause:SetLabel(paused and L("继续","Resume") or L("暂停","Pause"))
    if paused then f:SetScript("OnUpdate",nil) else f:SetScript("OnUpdate",advance) end
end

local function create()
    local f=DFUI.CreatePaperDollFrame("DFUICombatDemo",UIParent,580,350,2)
    f:Hide()
    f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    DFUI.SetWindowLayer(f)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() this:StartMoving() end)
    f:SetScript("OnDragStop",function() this:StopMovingOrSizing() end)
    if UISpecialFrames then table.insert(UISpecialFrames,"DFUICombatDemo") end
    local title=f:CreateFontString(nil,"OVERLAY")
    DFUI.StylePanelTitle(f,title,nil,{font=DFUI.Typography.face})
    f.demoTitle=title
    f.close=DFUI.CreateRedButton(f,"close",function() f:Hide() end,f)
    f.mode=at(DFUI.CreateActionButton(f,114,"",function()
        SlashCmdList.DFUICOMBATDEMO(f.once and "1" or "all")
    end),f,-210,53)
    f.heading=label(f,53,"groupTitle")
    f.heading:SetWidth(290)
    f.heading:SetHeight(48)
    f.hint=label(f,251,"note")
    f.hint:SetWidth(540)
    f.hint:SetHeight(40)
    f.clock=label(f,53,"note",nil,217)
    rect(f,520,3,282,.18,.17,.15)
    f.progress=f:CreateTexture(nil,"ARTWORK")
    f.progress:SetTexture(.98,.76,.23,1)
    f.progress:SetHeight(3)
    f.progress:SetPoint("LEFT",f,"TOPLEFT",30,-282)
    f.normalPages,f.motionPages={},{}
    local function button(x,title,click)
        return at(DFUI.CreateActionButton(f,114,title,click),f,x,314)
    end
    f.prev=button(-198,L("上一项","Previous"),function() selectPage(f,f.index-1) end)
    f.pause=button(-66,L("暂停","Pause"),function() pause(f,not f.paused) end)
    f.replay=button(66,L("重播本项","Replay"),function() selectPage(f,f.index) pause(f,false) end)
    f.next=button(198,L("下一项","Next"),function() selectPage(f,f.index+1) end)
    f:SetScript("OnHide",function()
        this:SetScript("OnUpdate",nil)
        this:StopMovingOrSizing()
        this:UnregisterEvent("PLAYER_REGEN_DISABLED")
        this:UnregisterEvent("PLAYER_LEAVING_WORLD")
    end)
    f:SetScript("OnEvent",function() this:Hide() end)
    return f
end

SLASH_DFUICOMBATDEMO1="/dftest"
SlashCmdList.DFUICOMBATDEMO=function(msg)
    local cmd=string.lower(string.gsub(msg or "","%s+",""))
    if cmd=="stop" or (cmd=="" and panel and panel.once and panel:IsShown()) then
        if panel then panel:Hide() end
        return
    end
    local index=tonumber(cmd)
    local once=cmd=="" or cmd=="all" or cmd=="new" or cmd=="batch2" or cmd=="cast" or cmd=="alerts" or cmd=="edges"
    if not once and not scenes[index] then
        DEFAULT_CHAT_FRAME:AddMessage("/dftest   ·   /dftest 1-4   ·   /dftest cast   ·   /dftest alerts   ·   /dftest edges   ·   /dftest new   ·   /dftest batch2   ·   /dftest all   ·   /dftest stop")
        return
    end
    if UnitAffectingCombat and UnitAffectingCombat("player") then
        DEFAULT_CHAT_FRAME:AddMessage(L("DFUI 请在脱战后打开演示。","DFUI preview is available out of combat."))
        return
    end
    if not panel then panel=create() end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if w and h and w>0 and h>0 then panel:SetScale(math.min(1,w/610,h/380)) end
    panel:RegisterEvent("PLAYER_REGEN_DISABLED")
    panel:RegisterEvent("PLAYER_LEAVING_WORLD")
    if panel.current then panel.current:Hide() end
    panel.index=nil
    panel.order=cmd=="edges" and {19,5,20,21,6,25,11,13,24} or cmd=="alerts" and {9,10,14,26,27}
        or cmd=="cast" and {11} or cmd=="new" and {6,25,26,27,28,29}
        or cmd=="batch2" and {15,16,17,18,19,20,3,21,22,23,24} or nil
    panel.once=once
    if once and not panel.motions then panel.motions=motionScenes() end
    panel.pages=once and panel.motionPages or panel.normalPages
    panel.mode:SetLabel(once and L("战斗演示 · 4","Combat · 4") or L("动画连播 · 29","Play all · 29"))
    panel.demoTitle:SetText(once and L("DFUI  ·  动画演示","DFUI  ·  Animation preview")
        or L("DFUI  ·  战斗效果演示","DFUI  ·  Combat preview"))
    panel:Show()
    selectPage(panel,index or 1)
    pause(panel,false)
end

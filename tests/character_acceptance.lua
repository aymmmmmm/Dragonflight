-- Loaded only by ui_character.lua in the isolated acceptance runner.
local qa={}
local w,h,gui,zoom=tonumber(arg[3]),tonumber(arg[4]),tonumber(arg[5]),tonumber(arg[6])
local pixels=h/768*zoom
UIParent:SetWidth(w/pixels)
UIParent:SetHeight(h/pixels)
UIParent:SetScale(zoom)
DFUI:InitTempDB()
DFUI.tempDB["GUI-Dragonflight"].guiFontScale=gui
assert(DFUI.tools.ScaledSize(20)==math.floor(20*gui+.5))
local count,briefMax,detailMax,design=0,0,0,0
-- Conservative advances for the 1.12 mock. Actual font rasterization is a live check.
function qa.measure(fs)
    local t=string.gsub(string.gsub(tostring(fs:GetText() or ""),"|c%x%x%x%x%x%x%x%x",""),"|r","")
    local _,ascii=string.gsub(t,"[%z\1-\127]","")
    local _,wide=string.gsub(t,"[\192-\255]","")
    return (fs.fontSize or 12)*(ascii*.56+wide)
end
function qa.bind(pane,bg)
    local p=pane.dfComparison
    qa.tip=p
    for _,fs in ipairs({p.title,p.note,p.tag}) do fs.GetStringWidth=qa.measure end
    function p.note:GetStringHeight()
        if self.measured then return self.measured end
        local n=math.max(1,math.ceil(self:GetStringWidth()/self:GetWidth()))
        return n*(self.fontSize+4)
    end
    p.note.GetHeight=p.note.GetStringHeight
    local setHeight=p.SetHeight
    function p:SetHeight(height)
        setHeight(self,height)
        local d=self.entry
        if not d then return end
        local lines=self.expanded and d.analysis or d.summary
        assert(pane.width==202 and self.anchor=="RIGHT" and self.relativeTo==pane and self.relativePoint=="LEFT")
        assert(self.x==-6 and self.y==0 and not self.mouse and self.level==pane.level+8)
        assert(self.title.x==12 and self.title.y==-13 and self.title.red==1 and self.title.green==.82)
        local font=DFUI.Typography.Character
        assert(self.tag.fontSize==(GetLocale()=="zhCN" and 11 or font.detail) and self.title.fontPath==font.face)
        assert(self.width>=251 and self.width<=338-6 and height<=UIParent:GetHeight(),d.label.." size "..self.width.."x"..height)
        assert(bg.width<=UIParent:GetWidth() and bg.height<=UIParent:GetHeight())
        -- All offsets are logical. Round only after projecting onto the display.
        local right=(338+self.x)*pixels
        local edge=math.floor(right+.5)-math.floor((right-self.width*pixels)+.5)
        assert(math.abs(edge-self.width*pixels)<=1)
        if self.tag:IsShown() then
            assert(self.title:GetStringWidth()+self.tag:GetStringWidth()+38<=self.width+.01,d.label)
        end
        local y=self.expanded and 37 or 38
        for i,line in ipairs(lines) do
            local c=self.lines[i]
            if line.divider then
                assert(c.rule.y==-y-2 and c.rule.width==self.width-26)
                y=y+(self.expanded and 11 or 10)
            end
            assert(c.rule:IsShown()==(line.divider and true or false))
            assert(c.left.x==13 and c.right.x==-13 and c.left.y==-y and c.right.y==-y)
            assert(c.left.fontSize==font.detail and c.right.fontSize==font.detail)
            local room=self.width-26-c.left:GetStringWidth()-c.right:GetStringWidth()
            if line.middle then
                local gap=-c.middle.x
                assert(c.middle:IsShown() and c.middle.relativeTo==c.right and c.middle.y==0)
                assert(gap>=c.right:GetStringWidth()+12 and room+c.right:GetStringWidth()>=gap+c.middle:GetStringWidth()+12,d.label)
            else
                assert(room>=13.99 and not (c.middle and c.middle:IsShown()),d.label)
            end
            if self.expanded then y=y+(table.getn(lines)>12 and 18 or 20)
            elseif line.middle then y=y+(i==1 and 18 or 20)
            else y=y+19 end
        end
        if self.expanded then
            assert(self.note:IsShown() and self.note.content==d.analysis.note and height>=y+32)
            detailMax=math.max(detailMax,height)
        else
            local padding=lines[1].middle and 7 or 8
            assert(not self.note:IsShown() and table.getn(lines)<=4 and height==y+padding and height<=150,d.label)
            briefMax=math.max(briefMax,height)
        end
        count=count+1
    end
end

-- Match the six compact cards in 属性精简方案.html at the same stats.
function qa.design(p,data,on)
    local rows=p.lines
    local current,other=rows[2],rows[3]
    assert(p.title.content=="防御技能   390" and p.tag.content=="首领正面普攻")
    assert(rows[1].left.content=="盾牌格挡" and rows[1].middle.content=="被暴击" and rows[1].right.content=="被碾压")
    assert(current.left.content==(on and "当前已开启" or "当前未开启"))
    assert(other.left.content==(on and "效果结束后" or "开启后"))
    assert(current.left.red==1 and current.left.green==.82 and current.middle.x==other.middle.x)
    assert(p.width==251 and p.height==132 and current.middle.x==-70)
    assert(rows[1].left.y==-38 and current.left.y==-56 and other.left.y==-76 and rows[4].left.y==-106)
    local safe=on and current or other
    local risk=on and other or current
    assert(safe.middle.content=="免暴" and safe.right.content=="免碾压" and safe.right.green==1)
    assert(risk.middle.content=="2%" and risk.right.content=="15%" and risk.right.green==.64)
    assert(rows[4].rule:IsShown() and rows[4].left.content=="防御免暴需 440 点" and rows[4].right.content=="还差 50 点")
    local armor,hit,block,hp=data["护甲"].summary,data["近战命中"].summary,data["格挡"].summary,data["生命值"].summary
    assert(armor[1].value=="56.45%" and armor[2].value=="57.57%" and armor[3].value=="约掉 4355 血")
    assert(hit[1].label=="首领需 7.6%" and hit[1].value=="差 3.6%" and hit[2].value=="差 0.6%" and hit[3].value==302)
    assert(block[1].value==(on and "88%" or "13%") and block[2].value==(on and "13%" or "88%"))
    assert(hp.value=="4200 / 5569" and hp.tag=="75.42%" and hp[1].value==1369 and hp[2].value=="约 12788")
    design=design+1
end
function qa.finish(log)
    assert(count>60 and briefMax>=132 and detailMax>briefMax and design==3)
    log("PASS character matrix",count,briefMax,detailMax)
end
return qa

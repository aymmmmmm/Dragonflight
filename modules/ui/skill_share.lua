-- Forever v5 single-layout exchange. Bounded data only, no Lua evaluation.
local A=DFUI.SkillAlerts
local floor,mod,n=math.floor,math.mod,table.getn
local char,byte,sub,len=string.char,string.byte,string.sub,string.len
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local reverse={}
for i=1,64 do reverse[sub(alphabet,i,i)]=i-1 end
local function base64(s,decode)
    local buf,bits,out=0,0,{}
    local a,b=8,6
    if decode then a,b=6,8 end
    for i=1,len(s) do
        local v=byte(s,i)
        if decode then
            if v==61 then assert(i>len(s)-2) break end
            v=assert(reverse[char(v)])
        end
        buf,bits=buf*2^a+v,bits+a
        while bits>=b do
            bits=bits-b
            local k=floor(buf/2^bits)
            buf=mod(buf,2^bits)
            table.insert(out,decode and char(k) or sub(alphabet,k+1,k+1))
        end
    end
    if not decode and bits>0 then
        local k=buf*2^(6-bits)+1
        table.insert(out,sub(alphabet,k,k)..(bits==2 and "==" or "="))
    end
    return table.concat(out)
end

-- RFC 1951 stored, fixed and dynamic blocks. Byte and node budgets apply
-- even when an imported string expands to repeated back references.
local function tree(lengths)
    local count,t={},{}
    for i=1,n(lengths) do
        local l=lengths[i]
        if l>0 then count[l]=(count[l] or 0)+1 end
    end
    local k=0
    for l=1,15 do
        k=k*2
        if count[l] then
            assert(k+count[l]<=2^l)
            for i=1,n(lengths) do
                if lengths[i]==l then t[2^l+k]=i-1 k=k+1 end
            end
        end
    end
    return t
end
local order={16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15}
local function inflate(s,z)
    local p,buf,bits=1,0,0
    local limit=len(s)
    if z then
        assert(mod(byte(s,1),16)==8 and mod(byte(s,1)*256+byte(s,2),31)==0)
        p,limit=3,limit-4
    end
    local function take(k)
        while bits<k do
            assert(p<=limit)
            buf,bits,p=buf+byte(s,p)*2^bits,bits+8,p+1
        end
        local v=mod(buf,2^k)
        buf,bits=floor(buf/2^k),bits-k
        return v
    end
    local function symbol(t)
        local k=1
        for i=1,15 do
            k=k*2+take(1)
            if t[k] then return t[k] end
        end
        error("invalid code")
    end
    local function trees(kind)
        local l,d={},{}
        if kind==1 then
            for i=0,287 do l[i+1]=i<144 and 8 or i<256 and 9 or i<280 and 7 or 8 end
            for i=1,32 do d[i]=5 end
        else
            local nl=take(5)+257
            local nd=take(5)+1
            local nc=take(4)+4
            local codes={}
            for i=1,19 do codes[i]=0 end
            for i=1,nc do codes[order[i]+1]=take(3) end
            local t=tree(codes)
            local a={}
            while n(a)<nl+nd do
                local v,r=symbol(t),1
                if v==16 then v,r=assert(a[n(a)]),take(2)+3
                elseif v==17 then v,r=0,take(3)+3
                elseif v==18 then v,r=0,take(7)+11 end
                for j=1,r do table.insert(a,v) end
            end
            assert(n(a)==nl+nd and a[257]>0)
            for i=1,nl do l[i]=a[i] end
            for i=1,nd do d[i]=a[nl+i] end
        end
        return tree(l),tree(d)
    end
    local out,blocks,last={},0
    local function add(v)
        assert(n(out)<32768)
        table.insert(out,v)
    end
    repeat
        last=take(1)
        local kind=take(2)
        blocks=blocks+1
        assert(blocks<=32 and kind<3)
        if kind==0 then
            bits,buf=0,0
            local size=take(16)
            assert(size+take(16)==65535)
            for i=1,size do add(char(take(8))) end
        else
            local lt,dt=trees(kind)
            while true do
                local k=symbol(lt)
                if k<256 then add(char(k))
                elseif k==256 then break
                else
                    assert(k<=285)
                    local size=k-254
                    if k==285 then size=258
                    elseif k>=265 then
                        local extra=floor((k-261)/4)
                        size=3+(4+mod(k-265,4))*2^extra+take(extra)
                    end
                    local ds=symbol(dt)
                    assert(ds<30)
                    local offset=ds+1
                    if ds>=4 then
                        local extra=floor(ds/2)-1
                        offset=1+(2+mod(ds,2))*2^extra+take(extra)
                    end
                    assert(offset<=n(out))
                    for i=1,size do add(out[n(out)-offset+1]) end
                end
            end
        end
    until last==1
    assert(p==limit+1)
    if z then
        local a,b=1,0
        for _,v in ipairs(out) do a=mod(a+byte(v),65521) b=mod(a+b,65521) end
        assert(sub(s,p)==char(floor(b/256),mod(b,256),floor(a/256),mod(a,256)))
    end
    return table.concat(out)
end
local function decode(data)
    local pos,nodes=1,0
    local function read(depth)
        nodes=nodes+1
        assert(depth<=12 and nodes<=4096)
        local h=byte(data,pos)
        pos=pos+1
        local kind,k=floor(h/32),mod(h,32)
        if k>=24 then
            assert(k<=27)
            local count=2^(k-24)
            k=0
            for i=1,count do k=k*256+byte(data,pos) pos=pos+1 end
        end
        if kind==0 then return k end
        if kind==1 then return -1-k end
        if kind==2 or kind==3 then
            assert(k<=512 and pos+k-1<=len(data))
            pos=pos+k
            return sub(data,pos-k,pos-1)
        end
        assert((kind==4 or kind==5) and k<=1024)
        local t={}
        for i=1,k do
            local key=i
            if kind==5 then key=read(depth+1) end
            assert(type(key)=="number" and math.abs(key)<2147483648 and t[key]==nil)
            t[key]=read(depth+1)
        end
        return t
    end
    local result=read(0)
    assert(pos==len(data)+1 and result[1]==5)
    return result
end
local function head(base,k)
    if k<24 then return char(base+k) end
    if k<256 then return char(base+24,k) end
    if k<65536 then return char(base+25,floor(k/256),mod(k,256)) end
    return char(base+26,floor(k/16777216),mod(floor(k/65536),256),mod(floor(k/256),256),mod(k,256))
end
local function encode(t)
    if type(t)=="number" then return t<0 and head(32,-1-t) or head(0,t) end
    if type(t)=="string" then return head(96,len(t))..t end
    local keys,out={},{}
    for k in pairs(t) do table.insert(keys,k) end
    table.sort(keys)
    local array=n(keys)>0 and keys[1]==1 and keys[n(keys)]==n(keys)
    table.insert(out,head(array and 128 or 160,n(keys)))
    for _,k in ipairs(keys) do
        if not array then table.insert(out,encode(k)) end
        table.insert(out,encode(t[k]))
    end
    return table.concat(out)
end
local eventNames={[1]="ready",[3]="start",[5]="gain",[6]="loss"}
local eventIDs={ready=1,start=3,gain=5,loss=6}
local function identity(item)
    if item.equipSlot then return "s"..item.equipSlot end
    return (item.team and "team" or item.kind)..":"..item.name
end
local function catalog(A)
    local byID,byName,teamIDs={},{},{}
    local rows={}
    for _,row in ipairs(A.foreverRows) do table.insert(rows,row) end
    for _,r in ipairs(A.conditional or {}) do
        if A.availableConditional and A.availableConditional[r[1]] then table.insert(rows,{r[1],r[2],r[3],r[2]}) end
    end
    for _,row in ipairs(rows) do
        for j=4,n(row) do
            local ref=A.spells[row[j]]
            if ref and ref.name then
                local category=row[3]
                local v={name=ref.name,icon=ref.icon,team=category==4 or nil,kind=category>=2 and "buff" or "spell"}
                if category==2 then v=A:AuraSource(row[j]) end
                byName[identity(v)]=row
                if v.team then teamIDs[row[2]]=v
                else
                    byID[row[1]]=byID[row[1]] or {}
                    table.insert(byID[row[1]],v)
                end
            end
        end
    end
    for slot=13,14 do
        local src=A.bySlot and A.bySlot[slot]
        local id=200244+slot
        byName["s"..slot]={id,0,7}
        byID[id]={{kind="item",equipSlot=slot,name=src and src.name or ((INVTYPE_TRINKET or "Trinket").." "..(slot-12)),icon=src and src.icon,id=src and src.id or "0"}}
    end
    return byID,byName,teamIDs
end
local function visual(id)
    assert(type(id)=="number" and id>=1 and id<=10)
    return id<=5 and "ants" or "flash",1+mod(id-1,5)
end
local function unpackLayout(A,code)
    local payload=assert(string.gsub(code,"^1[|][|]?",""))
    assert(payload~=code and len(payload)<=30000 and mod(len(payload),4)==0)
    local compressed=base64(payload,true)
    local ok,raw=pcall(inflate,compressed,false)
    if not ok then raw=inflate(compressed,true) end
    local root=decode(raw)
    local layouts=root[3][A.foreverTag]
    local id,l=next(layouts)
    assert(id and not next(layouts,id))
    local byID,byName,teams=catalog(A)
    local snapshot=A:Defaults()
    snapshot.seeded=true
    local cats,used,skipped={},{},0
    for c,ids in pairs(l[2] or {}) do
        for _,k in ipairs(ids) do cats[k]=c end
    end
    local function assign(v,c)
        local k=identity(v)
        if used[k] then return end
        used[k]=true
        v.hidden=c<0 or c==7
        v.group=(c>=0 and c<4) and c+1 or (A:IsAura(v) and 3 or v.equipSlot and 2 or 1)
        v.rules,v.seconds={},5
        table.insert(snapshot.items,v)
    end
    local function add(k)
        local entries=byID[k]
        if not entries then skipped=skipped+1 return end
        for _,v in ipairs(entries) do
            local key=identity(v)
            if not used[key] then
                local row=byName[key]
                local c=cats[k]
                if not c then
                    c=row[3]
                    if A.defaultHiddenIDs[k] then c=c==2 and -2 or -1 end
                end
                if A:IsAura(v) then assert(c==2 or c==3 or c==-2)
                else assert(c==0 or c==1 or (v.equipSlot and c==7) or (not v.equipSlot and c==-1)) end
                assign(v,c)
                for _,r in ipairs(l[3] and l[3][k] or {}) do
                    local ev=eventNames[r[2]]
                    local effect,color
                    if r[1]==1 then effect,color=A.soundIDs[r[3]],1
                    elseif r[1]==2 then effect,color=visual(r[3]) end
                    if ev and effect and (effect~="voice" or A.voiceIDs[v.name]) and
                        ((ev=="gain" or ev=="loss")==A:IsAura(v)) and n(v.rules)<3 then
                        table.insert(v.rules,{trigger=ev,effect=effect,color=color})
                    else skipped=skipped+1 end
                end
            end
        end
    end
    local done={}
    for _,k in ipairs(l[1] or {}) do if not done[k] then add(k) done[k]=true end end
    for _,r in ipairs(A.foreverRows) do
        if r[3]~=4 and not done[r[1]] then add(r[1]) done[r[1]]=true end
    end
    for k in pairs(cats) do if not done[k] then add(k) done[k]=true end end
    for k in pairs(l[3] or {}) do if not done[k] then add(k) end end
    local hidden={}
    for _,k in ipairs(l[4] or {}) do hidden[k]=true end
    for _,r in ipairs(A.foreverRows) do
        local v=r[3]==4 and teams[r[2]]
        if v then
            local hide=hidden[r[2]] or (not l[4] and A.defaultTeamHidden[r[4]])
            assign(v,hide and -2 or 2)
            if l[5] and l[5][r[2]] then
                local fx,color=visual(l[5][r[2]])
                table.insert(v.rules,{trigger="gain",effect=fx,color=color})
            end
        end
    end
    assert(snapshot.items[1])
    return snapshot,skipped
end
function A:ImportForever(code)
    local ok,result,count=pcall(unpackLayout,self,code)
    if ok then return result,count end
end
local function payload(rule)
    if rule.effect=="flash" then return 2,5+(rule.color or 1) end
    if rule.effect=="ants" then return 2,rule.color or 1 end
    for i,v in pairs(A.soundIDs) do if v==rule.effect then return 1,i end end
end
function A:ExportForever()
    local _,byName=catalog(self)
    local tag=self.foreverTag
    if not tag then return end
    local order,cats,rules,hidden,groupFX,used={},{},{},{},{},{}
    local skipped=0
    for _,item in ipairs(self:ExportItems()) do
        local row=byName[identity(item)]
        if not row then skipped=skipped+1
        elseif item.team then
            used["t"..row[2]]=true
            if item.hidden then table.insert(hidden,row[2]) end
            if item.rules[1] then local _,fx=payload(item.rules[1]) groupFX[row[2]]=fx end
        elseif not used[row[1]] then
            local k=row[1]
            used[k]=true
            table.insert(order,k)
            local c=item.hidden and (item.equipSlot and 7 or self:IsAura(item) and -2 or -1) or item.group-1
            cats[c]=cats[c] or {}
            table.insert(cats[c],k)
            for _,rule in ipairs(item.rules) do
                local t,v=payload(rule)
                local ev=eventIDs[rule.trigger]
                if t and ev then
                    rules[k]=rules[k] or {}
                    table.insert(rules[k],{t,ev,v})
                else skipped=skipped+1 end
            end
        else skipped=skipped+1 end
    end
    for _,row in ipairs(self.foreverRows) do
        if row[3]==4 and self.defaultTeamHidden[row[4]] and not used["t"..row[2]] then table.insert(hidden,row[2]) end
    end
    local name=self.db.layout
    if not name or name=="" then name=UnitClass("player") end
    local raw=encode({5,{}, {[tag]={{order,cats,rules,hidden,groupFX}}},{name}})
    local size=len(raw)
    if size>21000 then return end
    local lo,hi=mod(size,256),floor(size/256)
    return "1|"..base64(char(1,lo,hi,255-lo,255-hi)..raw),skipped
end

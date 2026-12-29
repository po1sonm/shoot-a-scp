-- No yielding inside a transaction. Only the server owns live targets and profiles.
return function(C,roll)
    local G={seats={},profiles={},live={},timers={}}
    function G.join(uid,saved)
        if G.profiles[uid] then return nil end
        for seat=1,C.seats do
            if not G.seats[seat] then
                local p=saved or {version=1,cash=100,xp=0,cam=1,owned={["1"]=true},dummy=1,capacity=1,
                    bag={},pen={},seen={},claimed={},serial=0,quest=0,score=0}
                p.seat=seat
                G.seats[seat]=uid
                G.profiles[uid]=p
                G.timers[uid]=-math.huge
                return p
            end
        end
    end
    function G.leave(uid)
        local p=G.profiles[uid]
        if not p then return end
        G.seats[p.seat]=nil
        G.profiles[uid],G.timers[uid]=nil,nil
        return p
    end
    local function spend(p,price)
        if price<0 or price>p.cash then return false end
        p.cash-=price
        return true
    end
    function G.tick(p) p.cash+=C.income(p) end
    function G.act(uid,op,id,now)
        local p=G.profiles[uid]
        if not p or type(id)~="number" or id%1~=0 or id<0 or id>1e9 then return false,"Неверный запрос" end
        if op=="photo" or op=="train" then
            if now-G.timers[uid]<C.cooldown then return false,"Затвор ещё закрыт" end
            if op=="train" then
                if p.seat~=id then return false,"Чужой манекен" end
                G.timers[uid]=now
                local xp=C.dummy[p.dummy][1]
                p.xp+=xp
                return true,"+"..xp.." XP  •  "..C.range(p).." м"
            end
            local t=G.live[id]
            if not t or now>=t.expires then return false,"Объект ушёл" end
            local s=C.species[t.kind]
            if t.depth>C.range(p) or s.zone>C.zone(p) then return false,"За пределами дальности" end
            if #p.bag>=80 then return false,"Альбом полон" end
            G.live[id]=nil
            G.timers[uid]=now
            local luck=0
            for _=1,C.cameras[p.cam][3] do luck=math.max(luck,roll()) end
            local m=if luck>.987 then 4 elseif luck>.94 then 3 elseif luck>.78 then 2 else 1
            local size=math.floor(t.size*(1+luck*.32)*100+.5)/100
            local rate=math.max(1,math.floor(s.rate*size*C.mutations[m][2]+.5))
            p.serial+=1
            local item={id=p.serial,kind=t.kind,rate=rate,price=rate*6,size=size,mut=m}
            table.insert(p.bag,item)
            p.seen[tostring(t.kind)]=true
            p.xp+=5
            if s.zone==2 and p.quest==1 then p.score=math.min(3,p.score+1) end
            return true,"Снимок",item
        elseif op=="camera" and C.cameras[id] then
            if not p.owned[tostring(id)] then
                if not spend(p,C.cameras[id][2]) then return false,"Мало денег" end
                p.owned[tostring(id)]=true
            end
            p.cam=id
            return true,"В руках • "..C.cameras[id][1]
        elseif op=="dummy" or op=="capacity" then
            if id~=p.seat then return false,"Это чужой загон" end
            local list=if op=="dummy" then C.dummy else C.pens
            if not list[p[op]+1] then return false,"Максимальный уровень" end
            if not spend(p,list[p[op]][2]) then return false,"Мало денег" end
            p[op]+=1
            return true,"Уровень "..p[op]
        elseif op=="all" then
            local sum=0
            for _,v in ipairs(p.bag) do sum+=v.price end
            if sum==0 then return false,"Нет свободных фото" end
            p.cash+=sum
            table.clear(p.bag)
            return true,"+"..C.money(sum)
        elseif op=="sell" or op=="place" or op=="take" then
            local items=if op=="take" then p.pen else p.bag
            for i,v in ipairs(items) do
                if v.id~=id then continue end
                if op=="place" and #p.pen>=C.pens[p.capacity][1] then return false,"Расширь загон" end
                if op=="take" and #p.bag>=80 then return false,"Альбом полон" end
                table.remove(items,i)
                if op=="sell" then p.cash+=v.price return true,"+"..C.money(v.price) end
                table.insert(if op=="place" then p.pen else p.bag,v)
                return true,if op=="place" then "В загоне • +"..C.money(v.rate).."/с" else "В альбоме"
            end
        elseif op=="collect" and C.zones[id] and not p.claimed[tostring(id)] and C.count(p,id)==8 then
            p.claimed[tostring(id)]=true
            p.cash+=500*id
            return true,"Коллекция • +"..C.money(500*id)
        elseif op=="quest" and C.zone(p)>=2 then
            if p.quest==0 then p.quest=1 return true,"Сними 3 объекта в каньоне" end
            if p.quest==1 and p.score==3 then p.quest=2 p.cash+=600 return true,"Награда • +$600" end
        end
        return false,"Действие недоступно"
    end
    return G
end

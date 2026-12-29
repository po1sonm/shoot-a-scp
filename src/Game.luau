-- No yielding inside a transaction. Only the server owns live targets and profiles.
return function(C,roll)
    local G={seats={},profiles={},live={},timers={},focus={},nonce={}}
    function G.join(uid,saved)
        if G.profiles[uid] then return nil end
        for seat=1,C.seats do
            if not G.seats[seat] then
                local p=saved or {version=2,cash=C.capture.initial,xp=0,cam=1,owned={["1"]=true},dummy=1,capacity=1,
                    bag={},pen={},seen={},claimed={},serial=0,quest=0,score=0}
                if p.version==1 then
                    for _,items in {p.pen,p.bag} do
                        for _,it in items do
                            it.mult=({1,1.6,2.5,4})[it.mut]
                            it.tier=({1,2,3,4})[it.mut]
                        end
                    end
                    p.version=2
                end
                p.seat=seat
                G.nonce[uid]=0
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
        G.focus[uid],G.nonce[uid]=nil,nil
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
    -- No client operation can pass the private proof required to award a photo.
    local proof={}
    function G.cancel(uid) G.focus[uid]=nil end
    function G.track(uid,op,id,now,token,valid)
        local p=G.profiles[uid]
        local t=G.live[id]
        local function reject(reason)
            G.cancel(uid)
            return false,reason
        end
        if not p or not valid or not t or now>=t.expires then return reject("Цель потеряна") end
        if not p.owned[tostring(p.cam)] or t.depth>C.range(p) or C.species[t.kind].zone>C.zone(p) then return reject("Вне дальности") end
        if type(token)~="number" or token%1~=0 or token<1 or token>2^31 then return reject("Повторите попытку") end
        if op=="begin" then
            if G.focus[uid] or token<=G.nonce[uid] or now-G.timers[uid]<C.capture.cooldown then return reject("Затвор закрыт") end
            G.nonce[uid]=token
            G.focus[uid]={id=id,token=token,start=now,last=now,cam=p.cam,samples=1}
            return true
        end
        local f=G.focus[uid]
        if not f or f.token~=token or f.cam~=p.cam or f.id~=id or now-f.last>C.capture.gap or now<f.last then return reject("Фокус потерян") end
        f.last=now f.samples+=1
        if op=="hold" then return true end
        G.cancel(uid)
        if op~="finish" or now-f.start+C.capture.grace<C.cameras[p.cam].focus then return false,"Недостаточно фокуса" end
        return G.act(uid,"photo",id,now,proof)
    end
    local function sell(p,ids)
        if type(ids)~="table" or #ids==0 or #ids>C.capture.limit then return false,"Нет выбора" end
        local set={}
        for j=1,#ids do
            local id=ids[j]
            if type(id)~="number" or id%1~=0 or set[id] then return false,"Неверный выбор" end
            set[id]=true
        end
        local sum,matched=0,0
        for _,it in p.bag do
            if set[it.id] and not it.favorite then sum+=it.price matched+=1 end
        end
        if matched~=#ids then return false,"Проверь выбор" end
        for j=#p.bag,1,-1 do if set[p.bag[j].id] then table.remove(p.bag,j) end end
        p.cash+=sum
        return true,"+"..C.money(sum)
    end
    function G.act(uid,op,id,now,auth)
        if op=="photo" and auth~=proof then return false,"Сначала наведи камеру" end
        if op=="batch" and G.profiles[uid] then return sell(G.profiles[uid],id) end
        local p=G.profiles[uid]
        if not p or type(id)~="number" or id%1~=0 or id<0 or id>1e9 then return false,"Неверный запрос" end
        if op=="photo" or op=="train" then
            if now-G.timers[uid]<(op=="photo" and C.capture.cooldown or C.cooldown) then return false,"Затвор ещё закрыт" end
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
            if #p.bag>=C.capture.limit then return false,"Альбом полон" end
            G.live[id]=nil
            G.timers[uid]=now
            local best,dice=0,{}
            for i=1,C.cameras[p.cam][3] do
                dice[i]=math.clamp(1+math.floor(roll()*1000),1,1000)
                best=math.max(best,dice[i])
            end
            local tier=C.tier(best)
            local mult=C.frames[tier][2]
            local size=math.floor(t.size*100+.5)/100
            local base=math.max(1,math.floor(s.rate*size+.5))
            local rate=base*mult
            p.serial+=1
            local item={id=p.serial,kind=t.kind,rate=rate,base=base,price=rate*C.capture.sale,size=size,
                tier=tier,mult=mult,mut=if tier>=5 then 4 elseif tier>=4 then 3 elseif tier>=2 then 2 else 1,dice=dice}
            table.insert(p.bag,item)
            p.seen[tostring(t.kind)]=true
            p.xp+=C.capture.photoXP
            if s.zone==2 and p.quest==1 then p.score=math.min(3,p.score+1) end
            return true,"Снимок",item
        elseif op=="camera" and C.cameras[id] then
            if not p.owned[tostring(id)] then
                if p.xp<C.cameras[id].xp or not p.owned[tostring(id-1)] then return false,"Нужны предыдущая камера и "..C.cameras[id].xp.." XP" end
                if not spend(p,C.cameras[id][2]) then return false,"Мало денег" end
                p.owned[tostring(id)]=true
            end
            G.cancel(uid)
            p.cam=id
            return true,"В руках • "..C.cameras[id][1]
        elseif op=="dummy" or op=="capacity" then
            if id~=p.seat then return false,"Это чужой загон" end
            local list=if op=="dummy" then C.dummy else C.pens
            if not list[p[op]+1] then return false,"Максимальный уровень" end
            if not spend(p,list[p[op]][2]) then return false,"Мало денег" end
            p[op]+=1
            return true,"Уровень "..p[op]
        elseif op=="sell" then return sell(p,{id})
        elseif op=="favorite" then
            for _,list in {p.bag,p.pen} do
                for _,v in list do if v.id==id then v.favorite=not v.favorite return true end end
            end
        elseif op=="place" or op=="take" then
            local items=if op=="take" then p.pen else p.bag
            for i,v in ipairs(items) do
                if v.id~=id then continue end
                if op=="place" and #p.pen>=C.pens[p.capacity][1] then return false,"Расширь загон" end
                if op=="take" and #p.bag>=C.capture.limit then return false,"Альбом полон" end
                table.remove(items,i)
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

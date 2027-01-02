-- No yielding inside a transaction. Only the server owns live targets and profiles.
local Pen=if script then require(game.ReplicatedStorage.Pen) else require("./Pen")
return function(C,roll)
    local G={seats={},profiles={},live={},timers={},focus={},nonce={},training={},pending={}}
    function G.join(uid,saved)
        if G.profiles[uid] then return nil end
        for seat=1,C.seats do
            if not G.seats[seat] then
                local p=saved or {version=3,skillCurve=2,cash=C.capture.initial,xp=0,cam=1,owned={["1"]=true},dummy=1,capacity=1,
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
                if p.version==2 then
                    -- Keep earned XP as-is. Camera ownership never grants skill.
                    for i,v in p.pen do v.slot=i end
                    p.version=3
                end
                -- Preserve unlocked lanes for existing saves, including the canyon.
                if not p.skillCurve then
                    local level=1
                    for i,threshold in {0,40,90,150,220,330,470,660,900,1250} do
                        if p.xp<threshold then break end
                        level=i
                    end
                    p.xp=math.max(p.xp,C.skill[level][1])
                    p.skillCurve=2
                end
                p.cash=C.balance(p.cash)
                -- Pre-quest saves can lack these fields. Preserve accepted and paid states.
                if p.quest==nil then p.quest=0 end
                if p.score==nil then p.score=0 end
                if type(p.bestShots)~="table" then p.bestShots={} end
                if type(p.frameArchive)~="table" then p.frameArchive={} end
                if p.capacity>#C.pens then
                    p.legacyCapacity=p.capacity
                    p.capacity=#C.pens
                end
                -- Keep overflow even with a full album. Never sell during migration.
                while #p.pen>8 do table.insert(p.bag,table.remove(p.pen)) end
                for _,list in {p.pen,p.bag} do
                    for _,v in list do
                        -- Preserve the original value. Never reprice a saved pet from today's catalog.
                        if v.rate~=nil then v.rate=C.balance(v.rate) end
                        if v.base~=nil then v.base=C.balance(v.base) end
                        if v.price~=nil then v.price=C.balance(v.price) end
                        C.rememberFrame(p,v) -- old tier is a stable ID, never a roll
                        v.photoMultiplier=C.photoBonus(v.quality)
                        if list==p.bag then v.slot=nil v.position=nil end
                    end
                end
                p.penRevision=p.penRevision or 0
                if not C.carried(p) then p.hand=nil end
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
        G.focus[uid],G.nonce[uid],G.training[uid],G.pending[uid]=nil,nil,nil,nil
        G.seats[p.seat]=nil
        G.profiles[uid],G.timers[uid]=nil,nil
        return p
    end
    local function spend(p,price)
        local remaining=C.subtract(p.cash,price)
        if not remaining then return false end
        p.cash=remaining
        return true
    end
    function G.tick(p)
        -- Existing saves store tenths, including half a tenth during SCP-294.
        local total=C.adjust(C.income20(p),2*(p.incomeRemainder or 0))
        local amount,r=C.divide(total,20)
        p.incomeRemainder=r/2
        p.cash=C.adjust(p.cash,amount)
    end
    -- No client operation can pass the private proof required to award a photo.
    local proof={}
    function G.cancel(uid) G.focus[uid]=nil end
    function G.drill(uid,on)
        G.cancel(uid)
        local p=G.profiles[uid]
        G.training[uid]=if on and p and not p.hand then p.seat else nil
    end
    -- Synchronous second half of a validated, graded capture. Not an Action op.
    function G.confirmFrame(uid,item,record,xpBefore,eventType,draw)
        local p=G.profiles[uid]
        if not p or not item or item.frameId or record==nil or not item.quality
            or G.pending[uid]~=item.id or p.hand~=item.id or p.bag[#p.bag]~=item then return end
        local z=item.sector
        local factors=C.frameFactors(p.cam,z,C.frameProgress(xpBefore,z),item.quality.rank,
            C.species[item.kind].rarity,eventType)
        local m=C.frameMultiplier(item.dice,factors)
        local f=C.selectFrame(m,draw(1,C.frameLuck.tickets))
        item.frameId=f.id
        item.tier=f.family -- compatibility for the six existing timelines only
        C.rememberFrame(p,item)
        if record then p.bestShots[tostring(item.kind)].frameId=f.id end
        return m
    end
    function G.returnPet(uid,id)
        local p=G.profiles[uid]
        if not p or not id or G.pending[uid]~=id or p.hand~=id then return false end
        G.pending[uid]=nil
        return true
    end
    function G.track(uid,op,id,now,token,valid)
        local p=G.profiles[uid]
        local t=G.live[id]
        local function reject(reason)
            G.cancel(uid)
            return false,reason
        end
        if not p or (not valid and op~="lost") or p.hand or not p.owned[tostring(p.cam)] then return reject("Цель потеряна") end
        local drill=G.training[uid]
        if drill then
            if id~=-p.seat or drill~=p.seat then return reject("Чужой манекен") end
        else
            if not t or (t.start and now<t.start) or now>=t.expires then return reject("Цель потеряна") end
            if t.depth>C.range(p) or (t.sector or 1)>C.zone(p) or C.species[t.kind].zone>C.zone(p) then return reject("Вне дальности") end
        end
        if type(token)~="number" or token%1~=0 or token<1 or token>2^31 then return reject("Повторите попытку") end
        if op=="begin" then
            if G.focus[uid] or token<=G.nonce[uid] or now-G.timers[uid]<(drill and C.drill.cooldown or C.capture.cooldown) then return reject("Затвор закрыт") end
            G.nonce[uid]=token
            G.focus[uid]={id=id,token=token,start=now,last=now,cam=p.cam,samples=1}
            return true
        end
        local f=G.focus[uid]
        if not f or f.token~=token or f.cam~=p.cam or f.id~=id or now-f.last>C.capture.gap or now<f.last then return reject("Фокус потерян") end
        if op=="lost" then
            if drill or f.lost then return reject("Фокус потерян") end
            f.lost=now
            f.last=now
            return true
        end
        if f.lost then
            if op~="hold" or now-f.lost>C.capture.recovery then return reject("Фокус потерян") end
            f.start=C.recover(f.start,f.lost,now)
            f.lost=nil
        end
        f.last=now f.samples+=1
        if op=="hold" then return true end
        G.cancel(uid)
        if op~="finish" or now-f.start+C.capture.grace<C.cameras[p.cam].focus then return false,"Недостаточно фокуса" end
        if drill then
            local amount=math.round(C.dummy[p.dummy][1]*C.drinkFactor(p,"xp"))
            G.timers[uid]=f.start
            local zone=C.zone(p)
            p.xp+=amount
            return true,if zone~=C.zone(p) then "Открыт "..C.sectors[C.zone(p)][1] else "+"..amount.." XP  •  "..C.range(p).." м",nil,true
        end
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
            if set[it.id] and it.id~=p.hand and not it.favorite then sum=C.adjust(sum,it.price) matched+=1 end
        end
        if matched~=#ids then return false,"Проверь выбор" end
        for j=#p.bag,1,-1 do if set[p.bag[j].id] then table.remove(p.bag,j) end end
        p.cash=C.adjust(p.cash,sum)
        return true,"+"..C.money(sum)
    end
    function G.act(uid,op,id,now,auth)
        if op=="photo" and auth~=proof then return false,"Сначала наведи камеру" end
        if op=="batch" and G.profiles[uid] then return sell(G.profiles[uid],id) end
        local p=G.profiles[uid]
        if not p or type(id)~="number" or id%1~=0 or id<0 or id>1e9 then return false,"Неверный запрос" end
        if op=="photo" then
            if p.hand or now-G.timers[uid]<C.capture.cooldown then return false,"Руки заняты" end
            local t=G.live[id]
            if not t or (t.start and now<t.start) or now>=t.expires then return false,"Объект ушёл" end
            local s=C.species[t.kind]
            if t.depth>C.range(p) or (t.sector or 1)>C.zone(p) or s.zone>C.zone(p) then return false,"За пределами дальности" end
            if #p.bag>=C.capture.limit then return false,"Альбом полон" end
            G.live[id]=nil
            G.timers[uid]=now
            local best,dice=0,{}
            for i=1,C.cameras[p.cam][3] do
                dice[i]=roll(1,C.diceSides)
                assert(dice[i]%1==0 and dice[i]>=1 and dice[i]<=C.diceSides,"Invalid die face")
                best=math.max(best,dice[i])
            end
            local tier=C.tier(best)
            local mult=C.diceMultiplier(dice)*C.drinkFactor(p,"luck")
            local size100=math.round(t.size*100)
            local sector=t.sector or s.zone
            local base,rate,price=C.newRate(s,sector,size100,mult)
            p.serial+=1
            local item={id=p.serial,kind=t.kind,sector=sector,rate=rate,base=base,price=price,size=size100/100,
                rawMax=best,tier=tier,mult=mult,mut=if best>=5 then 4 elseif best>=4 then 3 elseif best>=2 then 2 else 1,dice=dice}
            table.insert(p.bag,item)
            p.seen[tostring(t.kind)]=true
            p.hand=item.id G.pending[uid]=item.id
            if (t.sector or s.zone)==2 and p.quest==1 then p.score=math.min(C.questGoal,p.score+1) end
            return true,"Снимок",item
        elseif op=="camera" and C.cameras[id] then
            if p.hand then return false,"Сначала убери SCP в альбом" end
            if not p.owned[tostring(id)] then
                if not p.owned[tostring(id-1)] then return false,"Нужна предыдущая камера" end
                local catches=C.cameras[id].catches
                if catches and p.serial<catches then
                    return false,("Сними SCP • %d / %d"):format(p.serial,catches)
                end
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
        elseif op=="stash" and p.hand==id and not G.pending[uid] then
            p.hand=nil
            return true,"В альбоме"
        elseif op=="carry" and not p.hand and not G.training[uid] then
            for _,v in p.bag do
                if v.id==id then
                    p.hand=id G.cancel(uid)
                    return true,"Войди в свой загон"
                end
            end
        elseif op=="take" then
            if #p.bag>=C.capture.limit then return false,"Альбом полон" end
            for i,v in p.pen do
                if v.id==id then
                    table.remove(p.pen,i) v.position=nil v.slot=nil p.penRevision+=1
                    table.insert(p.bag,v)
                    return true,"В альбоме"
                end
            end
        elseif op=="collect" and C.zones[id] and not p.claimed[tostring(id)] and C.count(p,id)==8 then
            p.claimed[tostring(id)]=true
            p.cash=C.adjust(p.cash,C.collectionRewards[id])
            return true,"Коллекция • +"..C.money(C.collectionRewards[id])
        elseif op=="quest" and C.zone(p)>=2 then
            if p.quest==0 then p.quest=1 return true,"Снимки в каньоне • "..C.questGoal end
            if p.quest==1 and p.score==C.questGoal then p.quest=2 p.cash=C.adjust(p.cash,C.questReward) return true,"Награда • +"..C.money(C.questReward) end
        end
        return false,"Действие недоступно"
    end
    -- Only Server constructs the layout, including radius, current paths and pad dimensions.
    function G.place(uid,seat,id,point,near,layout)
        local p=G.profiles[uid]
        if not p or not near or seat~=p.seat or G.pending[uid] or G.training[uid] then return false,"Подойди к своему загону" end
        if type(point)~="table" or point.revision~=p.penRevision or type(id)~="number" or id%1~=0
            or not layout or not Pen.inside(point.x,point.z,layout.r,layout.w,layout.h,layout.wallR) then return false,"Выбери место внутри загона" end
        if p.hand~=id or point.move then return false,"Проверь выбранного SCP" end
        if #p.pen>=C.pens[p.capacity][1] then return false,"Загон заполнен • забери одного SCP" end
        if not Pen.clear(point.x,point.z,layout.r,layout.others,id,layout.wallR~=nil and point.soft==true) then return false,"Место занято" end
        for i,v in p.bag do
            if v.id==id then
                table.remove(p.bag,i)
                p.hand=nil
                table.insert(p.pen,v)
                for _,item in p.pen do
                    local b=if item==v then point else layout.others[item.id]
                    if b then item.position={x=b.x,z=b.z} end
                end
                p.penRevision+=1
                return true,"В загоне • +"..C.itemRateText(v).."/с",v
            end
        end
        return false,"Питомец недоступен"
    end
    return G
end

-- Plain data shared by the build, game and deterministic tests.
local C = {
    seats=6, length=216, half=48, speed=58,
    capture={gap=.28,sample=.065,grace=.025,recovery=.20,decay=.48,cooldown=.45,limit=80,sale=6,initial=30},
    optics={assistEdge=1.28,evadeScale=.55,steadyCore=.12,fov=68,tilt=.155,sampleSlack=1.7,farRadius=7,rangeGrowth=10,lensNear=.35,
        zones={{30,47,19,48},{32,53,21,56}},lens={0,1,2,3,4,5,6,7,8,9}},
    zones={{"Лаймовый луг",0,"73E623",haze=.12},{"Янтарный каньон",243,"FFC63A",haze=.33}},
    -- Client visibility only. Spawn and reward multipliers stay in AnomalyConfig.
    anomalyView={fogStart=26,far=150,farTouch=170,rise=1.6,fade=1.2,
        width=.23,sway=.085,transparency=.84,touchTransparency=.89,pulse=.05},
    showWildRarity=true, radius=.048, drillRadius=.092,
    -- Required practice XP and longitudinal range, independent of equipment.
    skill={{0,92},{40,140},{220,194},{650,216},{1600,257},{3800,304},{8500,350},{18500,380},{39000,409},{80000,432}},
    drill={cooldown=1.1,poseSeconds=2.8,offset=10,reach=3.8},
    placementRadius=5.6, returnDelay=9, zoneReward=12000, questReward=4500, questGoal=3,
    rebirth={enabled=false},
    rarity={{"Обычный","E4E9F4"},{"Необычный","50F06B"},{"Редкий","31B6FF"},{"Элитный","FFD445"},
        {"Легенда","FF4857"},{"Мифический","CD76FF"},{"Теневой","383247"},{"Космический","8CE3FF"}},
    -- Name, price, luck dice, body finish, rarity. The shared radius is a fraction of viewport height.
    cameras={
        {"Искра",0,1,"FFBB20",1,focus=1.15,assist=0},
        {"Полярис",1200,2,"16E7AB",2,focus=.96,assist=.04,catches=4},
        {"Комета",4000,2,"309AFF",3,focus=.81,assist=.08},
        {"Квазар",10500,3,"E055FF",4,focus=.67,assist=.12},
        {"Солярис",24000,4,"FF5732",4,focus=.56,assist=.16},
        {"Сириус",65000,4,"54D4F0",5,focus=.46,assist=.20},
        {"Аврора",200000,5,"FF72B7",5,focus=.36,assist=.25},
        {"Зенит",680000,6,"A277FF",6,focus=.27,assist=.35},
        {"Затмение",2000000,7,"53567D",7,focus=.19,assist=.48},
        {"Горизонт",5200000,8,"8DFFDF",8,focus=.12,assist=.6},
    },
    dummy={{10,60,"B46C38"},{16,650,"B8DBFF"},{24,3800,"FFD33C"},{36,18500,"B948FE"},
        {72,91000,"74E7E7"},{160,405000,"FF6980"},{360,1590000,"5983FF"},{760,0,"FFFFFF"}},
    pens={{2,110},{4,900},{6,4200},{8,0}},
    photoTenths={C=10,B=11,A=13,S=16},
    -- Exact uniform d6: one integer draw in 1..6 for each die.
    -- The best face selects the cinematic only; every face contributes to luck.
    diceSides=6,
    frames={{1,2,"Бумага","FFFCF2","CFD6DE"},{2,2,"Дерево","FFCB77","854123"},
        {3,3,"Серебро","FFFFFF","799ACB"},{4,4,"Золото","FFF691","EA8618"},
        {5,5,"Кристалл","68FFFF","803DF6"},{6,6,"Сингулярность","E285FF","211157"}},
    names={"Пиксель","Клякса","Бип","SCP-999","SCP-2295","SCP-049","Глитч","Фантом",
        "Ирис","Кекс","Неуязвимая рептилия","Огонёк","SCP-096","Мираж","Магма","Солнце"},
    colors={"6EB5FF","FD6779","FFDB30","93F229","FF9521","FF8CD1","20EAD7","9F60FF",
        "CC8EFF","F68236","61EEFC","FF415C","FFE150","2B9DFF","FF558A","FFC311"},
    reptile=11,
    species={},
}
for i,name in ipairs(C.names) do
    local k=(i-1)%8+1
    local zone=math.ceil(i/8)
    C.species[i]={key=if i==4 then "SCP-999" elseif i==5 then "SCP-2295" elseif i==6 then "SCP-049" elseif i==C.reptile then "SCP-682" elseif i==13 then "SCP-096" else string.format("SCP-P%03d",i),name=name,zone=zone,
        rarity=if zone==1 then ({1,1,1,2,2,3,3,4})[k] else ({2,2,3,4,5,6,7,8})[k],
        rate=if zone==1 then ({1,2,2,3,4,7,9,13})[k] else ({11,13,17,23,30,39,50,64})[k],
        color=C.colors[i],shape=k}
end
-- One integer draw per lane, independent of camera luck. Rows follow catalog order.
C.spawnWeights={
    {3000,2850,2650,700,520,135,105,40},
    {4700,2900,1450,560,235,100,40,15},
}
-- Collection and admin zone IDs remain unchanged. Physical sectors may share a pool.
C.sectors={C.zones[1],C.zones[2],{"Биолаборатория",459,"CADDE9",haze=.33,pool=2},{"Карантин",675,"D6AB65",haze=.33,pool=2}}
for id=3,#C.sectors do C.optics.zones[id]=C.optics.zones[C.sectors[id].pool] end
local pools={}
local function addWeight(pool,id,weight)
    assert(weight>0 and weight%1==0)
    pool.total+=weight
    table.insert(pool,{limit=pool.total,id=id,weight=weight})
end
for id,s in ipairs(C.species) do
    local zone=s.zone
    local pool=pools[zone] or {total=0}
    pools[zone]=pool
    local row=C.spawnWeights[zone]
    -- New locations without a curated row start from a flatter rarity curve.
    local weight=if row then assert(row[#pool+1]) else math.max(1,math.round(10000*math.exp(-s.rarity*2.7/zone)))
    addWeight(pool,id,weight)
end
for id=3,#C.sectors do pools[id]=pools[C.sectors[id].pool] end
-- Derived once per event. The integer total normalizes the entire distribution.
function C.eventPool(zone,percent)
    local pool={total=0}
    for _,entry in ipairs(pools[zone]) do
        addWeight(pool,entry.id,entry.weight*(percent[C.species[entry.id].rarity] or 100))
    end
    return pool
end
-- Sample space: one spawn in the species' zone, then the best of n independent uniform six-sided dice.
-- Presentation metadata only. Never used to draw or credit an item.
function C.exposure(item)
    local pool=pools[C.species[item.kind].zone]
    local previous=0
    for _,entry in ipairs(pool) do
        if entry.id==item.kind then
            local weight=entry.limit-previous
            local n=#item.dice
            local out={weight=weight,total=pool.total,count=n,sides=C.diceSides,steps={}}
            for i=1,item.tier do
                local below=C.frames[i][1]-1
                local p=1-(below/C.diceSides)^n
                out.steps[i]={below=below,oneIn=pool.total/(weight*p)}
            end
            return out
        end
        previous=entry.limit
    end
    error("Unknown specimen")
end
function C.spawnKind(zone,randomInteger,override)
    local pool=override or assert(pools[zone])
    local ticket=randomInteger(1,pool.total)
    for _,entry in ipairs(pool) do
        if ticket<=entry.limit then return entry.id end
    end
    error("Invalid spawn ticket")
end
function C.level(p)
    for i=#C.skill,1,-1 do if p.xp>=C.skill[i][1] then return i end end
    return 1
end
-- Training milestones and purchased mannequin finishes can unlock the same effect.
C.effects={"Калибровка","Искры","Пламя","Сияние","Разряд","Северное сияние"}
function C.effect(p)
    local skill=1+math.floor(C.level(p)/2)
    return math.max(skill,({1,2,3,3,4,5,5,6})[p.dummy])
end
local last=C.skill[#C.skill]
local step=last[1]-C.skill[#C.skill-1][1]
local extensions={}
for i=1,4*(#C.sectors-2) do extensions[i]={last[1]+step*i,C.sectors[3][2]+54*(i-1)} end
local function extra(p) return math.clamp(math.floor((p.xp-last[1])/step),0,#extensions) end
function C.range(p)
    local ext=extensions[extra(p)]
    return ext and ext[2] or C.skill[C.level(p)][2]
end
function C.nextRange(p)
    return C.skill[C.level(p)+1] or extensions[extra(p)+1]
end
-- Same viewfinder and scoring distances on the server and in the HUD.
function C.focusRadius(depth,training)
    return math.min(training and C.drillRadius or C.radius,C.optics.farRadius/math.max(depth,1))
end
function C.assistance(spec,errorRatio,evading)
    -- Preserve fine manual aim and never drag a distant reticle onto a target.
    if errorRatio>C.optics.assistEdge then return 0 end
    local strength=spec.assist*(evading and C.optics.evadeScale or 1)
    return strength*math.clamp(1-C.optics.steadyCore/math.max(errorRatio,.001),0,1)
end
function C.comfort(p,zone)
    local band=C.optics.zones[zone]
    local lens=C.optics.lens[p.cam] or 0
    local accessible=math.clamp((math.min(C.range(p),zone>=3 and zone*C.length or last[2])-C.sectors[zone][2])/C.length,0,1)
    return band[1]+lens*C.optics.lensNear,band[2]+lens+accessible*C.optics.rangeGrowth,band
end
function C.recover(start,lost,now)
    return math.min(now,start+(now-lost)*(1+C.capture.decay))
end
function C.zone(p)
    for id=#C.sectors,2,-1 do if C.range(p)>=C.sectors[id][2] then return id end end
    return 1
end
function C.skillText(p)
    local i=C.level(p)
    local nextStep=C.nextRange(p)
    local current=extensions[extra(p)] or C.skill[i]
    return C.range(p).." м"..(nextStep and " → "..nextStep[2].." м" or " • МАКС"),
        (nextStep and p.xp.." / "..nextStep[1].." XP" or p.xp.." XP"),
        if nextStep then (p.xp-current[1])/(nextStep[1]-current[1]) else 1
end
function C.carried(p)
    if p.hand then for _,v in p.bag do if v.id==p.hand then return v end end end
end
function C.photoBonus(q)
    return (q and C.photoTenths[q.rank] or 10)/10
end
function C.rate10(v)
    return v.rate*(v.quality and C.photoTenths[v.quality.rank] or 10)
end
function C.bonusText(v)
    return ("×%.2f"):format(C.photoBonus(v.quality))
end
function C.tier(face)
    for i=#C.frames,1,-1 do if face>=C.frames[i][1] then return i end end
    return 1
end
-- The server calculates the whole confirmed product; no client-supplied result.
function C.diceMultiplier(dice)
    local mult=1
    for _,number in ipairs(dice) do
        mult*=C.frames[C.tier(number)][2]
    end
    return mult
end
-- Keep small balances numeric. Larger balances travel through JSON and remotes
-- as integer decimal strings; never convert the whole string to a double.
local threshold=1e12
local function digits(n)
    if type(n)=="string" then
        assert(n:match("^%d+$") and (#n==1 or n:sub(1,1)~="0"),"Invalid cash")
        return n
    end
    assert(type(n)=="number" and n>=0 and n%1==0,"Invalid cash")
    return string.format("%.0f",n)
end
function C.balance(n)
    local s=digits(n)
    return if #s<=12 then tonumber(s) else s
end
-- All item rates, purchase prices and batch deltas fit safely below 2^53.
-- Return nil on insufficient funds. Carry/borrow through six-digit limbs.
function C.adjust(n,delta)
    assert(delta%1==0 and math.abs(delta)<threshold)
    if type(n)=="number" and n>=0 and n%1==0 and n<threshold then
        if n+delta<0 then return nil end
        if n+delta<threshold then return n+delta end
        return C.balance(n+delta)
    end
    local s=digits(n)
    local out=""
    while #s>0 do
        local v=tonumber(s:sub(-6))+delta
        delta=math.floor(v/1000000)
        out=string.format("%06d",v%1000000)..out
        s=s:sub(1,-7)
    end
    if delta<0 then return nil end
    if delta>0 then out=tostring(delta)..out end
    return C.balance(out:match("^0*(%d+)$"))
end
local units={"K","M","B","T","Qa","Qi","Sx","Sp","Oc","No","Dc"}
function C.money(n)
    local s=digits(n)
    local group=math.floor((#s-1)/3)
    if group==0 then return "$"..s end
    local cut=#s-group*3
    local fraction=s:sub(cut+1,cut+2):gsub("0+$","")
    return "$"..s:sub(1,cut)..(fraction=="" and "" or "."..fraction)..(units[group] or "e"..group*3)
end
function C.count(p,z)
    local n=0
    for i,v in ipairs(C.species) do if (not z or v.zone==z) and p.seen[tostring(i)] then n+=1 end end
    return n
end
function C.rateText(rate)
    local n=math.round(rate*10)
    if n%10==0 then return C.money(n/10) end
    return ("$%.1f"):format(n/10)
end
-- Sort a view only. Keep the saved list and placement IDs intact.
function C.byIncome(a,b,ascending)
    local x,y=C.rate10(a),C.rate10(b)
    if x==y then return a.id<b.id end
    return if ascending then x<y else x>y
end
function C.penView(p,ascending)
    local rows=table.clone(p.pen)
    table.sort(rows,function(a,b) return C.byIncome(a,b,ascending) end)
    local weakest
    for _,v in rows do
        if not weakest or C.byIncome(v,weakest,true) then weakest=v end
    end
    local best
    for _,v in p.bag do
        if not best or C.byIncome(v,best,false) then best=v end
    end
    return rows,weakest,best
end
function C.improvement(candidate,resident)
    if not candidate or not resident then return end
    local gain=C.rate10(candidate)-C.rate10(resident)
    if gain>0 then return "+"..C.rateText(gain/10).."/с" end
end
function C.drinkFactor(p,key,at)
    local d=p.coffee
    if not d or d.effect~=key then return 1 end
    local stamp=at or (workspace and workspace:GetServerTimeNow() or os.time())
    return stamp<d.expires and d.factor or 1
end
function C.income10(p)
    local sum=0
    for _,v in ipairs(p.pen) do sum+=C.rate10(v) end
    return sum*C.drinkFactor(p,"income")
end
function C.income(p) return C.income10(p)/10 end
function C.baseIncome(p)
    local n=0
    for _,v in ipairs(p.pen) do n+=v.rate end
    return n
end
return C

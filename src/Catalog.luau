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
    -- Launch strip on the field side of the safe hub. The lens travels down the
    -- unlocked rail while the avatar stays here, independent of sector count.
    deck={edge=6.35,height=11,tolerance=5},
    -- Percent of a drill, then quality in hundredths. A dodge counts once per lock.
    hunt={percent={25,34,35,42,43,44,45,46},dodge=2,cap=70,grade={C=100,B=110,A=125,S=150}},
    -- Required skill XP and longitudinal range, independent of equipment.
    skill={{0,92},{40,140},{220,194},{650,216},{1600,257},{3800,304},{8500,350},{18500,380},{39000,409},{80000,432}},
    drill={cooldown=1.1,poseSeconds=2.8,offset=10,reach=3.8},
    placementRadius=5.6, returnDelay=9, collectionRewards={120000,12000000}, questReward=45000, questGoal=3,
    -- Planning anchors only: representative pen per second and large goal (seconds of
    -- saving). These rows never create a sector, gate, camera, price or spawn pool.
    economy={
        {typical=250,seconds=720,baseFactor=1},
        {typical=280000,seconds=1200,baseFactor=1},
        {typical=90000000,seconds=1800,baseFactor=4},
        {typical=90000000000,seconds=2100,baseFactor=4},
        {typical="90000000000000",seconds=2400},
        {typical="90000000000000000",seconds=2700},
        {typical="90000000000000000000",seconds=3000},
        {typical="90000000000000000000000",seconds=3600},
    },
    rebirth={enabled=false},
    rarity={{"Обычный","E4E9F4"},{"Необычный","50F06B"},{"Редкий","31B6FF"},{"Элитный","FFD445"},
        {"Легенда","FF4857"},{"Мифический","CD76FF"},{"Теневой","383247"},{"Космический","8CE3FF"}},
    -- Name, price, luck dice, body finish, rarity. The shared radius is a fraction of viewport height.
    cameras={
        {"Искра",0,1,"FFBB20",1,focus=1.15,assist=0},
        {"Полярис",1200,2,"16E7AB",2,focus=.96,assist=.04,catches=4},
        {"Комета",34000,2,"309AFF",3,focus=.81,assist=.08},
        {"Квазар",285000,3,"E055FF",4,focus=.67,assist=.12},
        {"Солярис",2100000,4,"FF5732",4,focus=.56,assist=.16},
        {"Сириус",11500000,4,"54D4F0",5,focus=.46,assist=.20},
        {"Аврора",38000000,5,"FF72B7",5,focus=.36,assist=.25},
        {"Зенит",215000000,6,"A277FF",6,focus=.27,assist=.35},
        {"Затмение",1250000000,7,"53567D",7,focus=.19,assist=.48},
        {"Горизонт",7800000000,8,"8DFFDF",8,focus=.12,assist=.6},
    },
    dummy={{10,60,"B46C38"},{16,1150,"B8DBFF"},{24,66000,"FFD33C"},{36,840000,"B948FE"},
        {72,16000000,"74E7E7"},{160,96000000,"FF6980"},{360,20000000000,"5983FF"},{760,0,"FFFFFF"}},
    pens={{2,180},{4,14500},{6,3800000},{8,0}},
    photoTenths={C=10,B=11,A=13,S=16},
    -- Exact uniform d6: one integer draw in 1..6 for each die.
    -- Dice determine monetary Luck even when the collectible print is different.
    diceSides=6, faceLuck={2,2,3,4,5,6},
    frameLuck={
        tickets=1000000,minimum=.1,maximum=24,
        dice={base=.55,scale=1.45,product=.8,sixes=.2},
        camera={1,1.08,1.16,1.25,1.35,1.45,1.55,1.66,1.78,1.9},
        mastery=.35,sectorXP=.05,sector={1,1.15,1.35,1.60,1.90,2.20,2.50,2.80},
        grade={C=.85,B=1,A=1.15,S=1.35},
        rarity={1,1.02,1.05,1.08,1.12,1.16,1.20,1.25},
        event={fog=1.05,magnetic_storm=1.08,scp_surge=1.10},
    },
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
-- Frame IDs belong to saved photos. Only list position sets rank. Family is
-- an existing cinematic track, never a rarity or a monetary coefficient.
local function frame(id,name,b,key,family,style,icon,ink,body,accent)
    return {id=id,name=name,threshold=b,animationKey=key,family=family,style=style,
        icon=icon,ink=ink,body=body,accent=accent,geometry=style,finish=style}
end
C.frameList={
    frame(1,"Бумага",1,"PAPER",1,"paper","print","FFFCF2","CFD6DE","5A687F"),
    frame(2,"Дерево",.70,"WOOD",2,"wood","brace","FFCB77","854123","FFEDB1"),
    frame(7,"Сталь",.46,"WOOD",2,"steel","rivet","D2EDFF","4B6078","9EBBCC"),
    frame(3,"Серебро",.30,"SILVER",3,"silver","facet","FFFFFF","799ACB","AACFFF"),
    frame(8,"Титан",.17,"SILVER",3,"titanium","channel","9FEFFF","283249","E5FAFF"),
    frame(4,"Золото",.095,"GOLD",4,"gold","ingot","FFF691","EA8618","FFDB58"),
    frame(9,"Обсидиан",.045,"GOLD",4,"obsidian","shard","FF739D","191024","B442FF"),
    frame(5,"Кристалл",.020,"CRYSTAL",5,"crystal","prism","68FFFF","803DF6","CEAAFF"),
    frame(10,"Антиматерия",.006,"CRYSTAL",5,"antimatter","void","D6A0FF","100B21","9D4AFF"),
    frame(6,"Сингулярность",.0018,"SINGULARITY",6,"singularity","orbit","E285FF","211157","82FFFF"),
    frame(11,"Парадокс",.00045,"PARADOX",6,"paradox","hourglass","FFE69C","262735","FFFDE5"),
    frame(12,"Разлом реальности",.00010,"REALITY_RIFT",6,"rift","fracture","FFF1FC","220F27","FF2956"),
    frame(13,"Абсолют",.00002,"ABSOLUTE",6,"absolute","eclipse","E9FFFF","090E1B","8DE4FF"),
}
function C.indexFrames(list)
    local byId={}
    for rank,f in ipairs(list) do
        assert(f.id>0 and f.id%1==0 and not byId[f.id],"Duplicate/invalid frame id")
        assert(f.threshold>0 and (if rank==1 then f.threshold==1 else f.threshold<list[rank-1].threshold))
        assert(f.family and f.animationKey and f.geometry and f.icon and f.finish)
        f.rank=rank
        byId[f.id]=f
    end
    return byId
end
C.frameById=C.indexFrames(C.frameList)
-- Compatibility for old dice fixtures, offline bakes and the six authored tracks.
C.frames={}
for face,luck in ipairs(C.faceLuck) do
    local f=C.frameById[face]
    C.frames[face]={face,luck,f.name,f.ink,f.body}
end
function C.frameOf(item)
    return C.frameById[item.frameId or item.tier]
end
function C.rememberFrame(p,item)
    local f=C.frameOf(item)
    if not f or not item.kind then return end
    local key=tostring(item.kind)
    local owned=p.frameArchive[key]
    if type(owned)~="table" then owned={} p.frameArchive[key]=owned end
    owned[tostring(f.id)]=true
end
function C.frameDice(product,n,sixes)
    local d=C.frameLuck.dice
    local q=math.clamp((math.log(product)/n-math.log(2))/math.log(3),0,1)
    return d.base+d.scale*(d.product*q+d.sixes*sixes/n)
end
function C.frameFactors(camera,z,progress,grade,rarity,eventType)
    local c=C.frameLuck
    local x=1+c.mastery*math.clamp(progress,0,1)+c.sectorXP*(z-1)
    return c.camera[camera]*x*c.sector[z]*c.grade[grade]*c.rarity[rarity]*(c.event[eventType] or 1)
end
function C.frameMultiplier(dice,factors)
    local count=0
    for _,face in ipairs(dice) do if face==C.diceSides then count+=1 end end
    local d=C.frameDice(C.diceMultiplier(dice),#dice,count)
    return math.clamp(d*factors,C.frameLuck.minimum,C.frameLuck.maximum)
end
function C.frameThreshold(b,m)
    return b*m/(1-b+b*m)
end
function C.frameCutoff(def,m)
    return math.round(C.frameThreshold(def.threshold,m)*C.frameLuck.tickets)
end
function C.selectFrame(m,ticket,list)
    assert(m>=C.frameLuck.minimum and m<=C.frameLuck.maximum)
    assert(ticket%1==0 and ticket>=1 and ticket<=C.frameLuck.tickets)
    local entries=list or C.frameList
    for i=#entries,1,-1 do
        if ticket<=C.frameCutoff(entries[i],m) then return entries[i] end
    end
    error("Missing guaranteed frame")
end
function C.frameExposure(f,m)
    local steps={}
    local total=C.frameLuck.tickets
    -- Stages are the six existing tracks. The last stop is this print's
    -- cumulative threshold. Its final label uses the exact disjoint interval.
    for i=1,f.family do
        local stop=if i==f.family then f else C.frameById[i]
        steps[i]={oneIn=total/C.frameCutoff(stop,m)}
    end
    local nextFrame=C.frameList[f.rank+1]
    local exact=C.frameCutoff(f,m)-(nextFrame and C.frameCutoff(nextFrame,m) or 0)
    return {steps=steps,tickets=exact,total=total,oneIn=total/exact}
end
-- Legacy presentation for archived six-track fixtures only.
-- Presentation metadata only. Never used to draw or credit an item.
function C.exposure(item,m)
    if m then return C.frameExposure(C.frameOf(item),m) end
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
-- Use the same unlock milestones as range(), including shared spawn pools.
C.frameXP={}
for z,sector in ipairs(C.sectors) do
    local first
    for _,curve in {C.skill,extensions} do
        for _,row in ipairs(curve) do
            if row[2]>=sector[2] then first=row[1] break end
        end
        if first then break end
    end
    assert(first,"Missing sector unlock")
    if z>1 then C.frameXP[z-1].last=first end
    C.frameXP[z]={first=first}
end
C.frameXP[#C.sectors].last=(extensions[#extensions] or last)[1]
function C.frameProgress(xp,sector)
    local bounds=C.frameXP[sector]
    return math.clamp((xp-bounds.first)/(bounds.last-bounds.first),0,1)
end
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
    local band=C.optics.zones[zone] or C.optics.zones[2]
    local lens=C.optics.lens[p.cam] or 0
    local accessible=math.clamp((math.min(C.range(p),zone*C.length)-C.sectors[zone][2])/C.length,0,1)
    return band[1]+lens*C.optics.lensNear,band[2]+lens+accessible*C.optics.rangeGrowth,band
end
function C.recover(start,lost,now)
    return math.min(now,start+(now-lost)*(1+C.capture.decay))
end
function C.atDeck(pos)
    local d=C.deck
    return math.abs(pos.X)<=C.half and pos.Z>0 and pos.Z<=d.edge and math.abs(pos.Y-d.height)<d.tolerance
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
    return C.multiply(v.rate,v.quality and C.photoTenths[v.quality.rank] or 10)
end
function C.bonusText(v)
    return ("×%.2f"):format(C.photoBonus(v.quality))
end
function C.tier(face)
    return math.clamp(face,1,C.diceSides)
end
-- The server calculates the whole confirmed product; no client-supplied result.
function C.diceMultiplier(dice)
    local mult=1
    for _,number in ipairs(dice) do
        mult*=C.faceLuck[number]
    end
    return mult
end
-- Money and rates are nonnegative integers. Keep the existing JSON format:
-- small amounts are numbers, 10^12 and above are canonical decimal strings.
-- No carry, product or division step operates on more than 12 decimal digits.
local threshold,limb=1e12,1000000
local function small(n)
    return type(n)=="number" and n>=0 and n<threshold and n%1==0
end
local function digits(n)
    if type(n)=="string" then
        assert(n:match("^%d+$") and (#n==1 or n:sub(1,1)~="0"),"Invalid cash")
        return n
    end
    assert(type(n)=="number" and n>=0 and n<=9007199254740991 and n%1==0,"Invalid cash")
    return n==0 and "0" or string.format("%.0f",n)
end
local function compact(s)
    local v=s:match("^0*(%d+)$")
    return if #v<=12 then tonumber(v) else v
end
function C.balance(n)
    if small(n) then return n end
    return compact(digits(n))
end
function C.compare(a,b)
    if small(a) and small(b) then return math.sign(a-b) end
    local x,y=digits(a),digits(b)
    if #x~=#y then return math.sign(#x-#y) end
    return if x==y then 0 elseif x<y then -1 else 1
end
local function part(s,i)
    return if i<=0 then 0 else tonumber(s:sub(math.max(1,i-5),i))
end
local function add(a,b,sign)
    if small(a) and small(b) then
        local n=a+b*sign
        if n<0 then return nil end
        return C.balance(n)
    end
    local x,y=digits(a),digits(b)
    local carry,out=0,""
    for i=0,math.max(#x,#y)-1,6 do
        local v=part(x,#x-i)+sign*part(y,#y-i)+carry
        out=string.format("%06d",v%limb)..out
        carry=math.floor(v/limb)
    end
    if carry<0 then return nil end
    return compact(if carry>0 then "1"..out else out)
end
function C.subtract(a,b) return add(a,b,-1) end
function C.adjust(n,delta)
    if type(delta)=="number" and delta<0 then return C.subtract(n,-delta) end
    if type(delta)=="string" and delta:sub(1,1)=="-" then
        assert(delta~="-0","Invalid cash")
        return C.subtract(n,delta:sub(2))
    end
    return add(n,delta,1)
end
function C.multiply(a,b)
    if small(a) and small(b) and a*b<threshold then return a*b end
    local x,y=digits(a),digits(b)
    local z=table.create(math.ceil(#x/6)+math.ceil(#y/6),0)
    for i=#x,1,-6 do
        local k,carry,ai=1+(#x-i)/6,0,part(x,i)
        for j=#y,1,-6 do
            local v=z[k]+ai*part(y,j)+carry
            z[k]=v%limb
            carry=math.floor(v/limb)
            k+=1
        end
        z[k]=carry
    end
    local out=""
    for i=#z,1,-1 do out..=string.format("%06d",z[i]) end
    return compact(out)
end
-- Returns quotient and remainder. All game ratios have small denominators.
function C.divide(a,d)
    assert(small(d) and d>0 and d<=limb,"Invalid divisor")
    if small(a) then return math.floor(a/d),a%d end
    local x=digits(a)
    local r,out=0,""
    for i=(#x-1)%6+1,#x,6 do
        local v=r*limb+part(x,i)
        out..=string.format("%06d",math.floor(v/d))
        r=v%d
    end
    return compact(out),r
end
function C.roundRatio(a,n,d)
    local q,r=C.divide(C.multiply(a,n),d)
    return if 2*r>=d then C.adjust(q,1) else q
end
-- Only newly caught pets use the physical sector's calibration.
function C.newRate(species,sector,size100,mult)
    local base=C.roundRatio(C.multiply(species.rate,C.economy[sector].baseFactor),size100,100)
    if base==0 then base=1 end
    local rate=C.roundRatio(base,mult*2,2)
    return base,rate,C.multiply(rate,C.capture.sale)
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
-- Fixed point for UI only. Never feed these decimal labels back into a wallet.
local function decimal(n,scale)
    local whole,r=C.divide(n,scale)
    if r==0 then return whole end
    if type(whole)=="number" then return whole+r/scale end
    return whole.."."..string.format("%02d",r*(100/scale)):gsub("0$","")
end
function C.rateText(rate)
    if type(rate)=="string" then
        local whole=rate:match("^(%d+)%.%d+$")
        return C.money(whole or rate)
    end
    if rate>=1000 or rate%1==0 then return C.money(math.floor(rate)) end
    return (("$%.2f"):format(rate):gsub("0$",""))
end
function C.itemRateText(v)
    return C.rateText(decimal(C.rate10(v),10))
end
-- Sort a view only. Keep the saved list and placement IDs intact.
function C.byIncome(a,b,ascending)
    local order=C.compare(C.rate10(a),C.rate10(b))
    if order==0 then return a.id<b.id end
    return if ascending then order<0 else order>0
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
    local gain=C.subtract(C.rate10(candidate),C.rate10(resident))
    if gain and gain~=0 then return "+"..C.rateText(decimal(gain,10)).."/с" end
end
function C.drinkFactor(p,key,at)
    local d=p.coffee
    if not d or d.effect~=key then return 1 end
    local stamp=at or (workspace and workspace:GetServerTimeNow() or os.time())
    return stamp<d.expires and d.factor or 1
end
-- Carry fractions in 1/20000 XP units (basis points and the 3/2 drink).
-- This computes a quote only. Only a fresh, server-scored finish commits it.
function C.huntXP(p,rarity,rank,dodged,at)
    local h=C.hunt
    local percent=h.percent[rarity]+(dodged and rarity>=3 and h.dodge or 0)
    local points=math.min(h.cap*100,percent*h.grade[rank])
    local units=C.dummy[p.dummy][1]*points*(2*C.drinkFactor(p,"xp",at))
    local carry=p.huntCarry or 0
    if type(carry)~="number" or carry%1~=0 or carry<0 or carry>=20000 then carry=0 end
    local total=units+carry
    return math.floor(total/20000),total%20000
end
-- 1/20 coin covers every photo class and the temporary 3/2 drink exactly.
function C.income20(p,at)
    local sum=0
    for _,v in ipairs(p.pen) do sum=C.adjust(sum,C.rate10(v)) end
    return C.multiply(sum,2*C.drinkFactor(p,"income",at))
end
function C.income10(p) return decimal(C.income20(p),2) end
function C.income(p) return decimal(C.income20(p),20) end
function C.baseIncome(p)
    local n=0
    for _,v in ipairs(p.pen) do n=C.adjust(n,v.rate) end
    return n
end
return C

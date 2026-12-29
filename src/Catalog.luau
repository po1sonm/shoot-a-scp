-- Plain data shared by the build, game and deterministic tests.
local C = {
    seats=6, length=216, half=48, speed=58,
    capture={gap=.28,sample=.065,grace=.025,cooldown=.45,limit=80,sale=6,initial=100},
    zones={{"Лаймовый луг",0,"73E623",haze=.12},{"Янтарный каньон",243,"FFC63A",haze=.33}},
    showWildRarity=true, radius=.048, drillRadius=.092,
    -- Required practice XP and longitudinal range, independent of equipment.
    skill={{0,92},{40,140},{90,194},{150,216},{220,257},{330,304},{470,350},{660,380},{900,409},{1250,432}},
    drill={cooldown=1.1,poseSeconds=2.8,offset=10,reach=3.8},
    placementRadius=5.6, returnDelay=9, zoneReward=500, questReward=600, questGoal=3,
    rebirth={enabled=false},
    rarity={{"Обычный","E4E9F4"},{"Необычный","50F06B"},{"Редкий","31B6FF"},{"Элитный","FFD445"},
        {"Легенда","FF4857"},{"Мифический","CD76FF"},{"Теневой","383247"},{"Космический","8CE3FF"}},
    -- Name, price, luck dice, body finish, rarity. The shared radius is a fraction of viewport height.
    cameras={
        {"Искра",0,1,"FFBB20",1,focus=1.15,assist=0},
        {"Полярис",160,2,"16E7AB",2,focus=.96,assist=0},
        {"Комета",550,2,"309AFF",3,focus=.81,assist=0},
        {"Квазар",1400,3,"E055FF",4,focus=.67,assist=0},
        {"Солярис",3200,4,"FF5732",4,focus=.56,assist=0},
        {"Сириус",7200,4,"54D4F0",5,focus=.46,assist=0},
        {"Аврора",15500,5,"FF72B7",5,focus=.36,assist=.25},
        {"Зенит",35000,6,"A277FF",6,focus=.27,assist=.35},
        {"Затмение",86000,7,"53567D",7,focus=.19,assist=.48},
        {"Горизонт",190000,8,"8DFFDF",8,focus=.12,assist=.6},
    },
    dummy={{10,60,"B46C38"},{16,250,"B8DBFF"},{24,650,"FFD33C"},{35,1600,"B948FE"},
        {48,4100,"74E7E7"},{68,10500,"FF6980"},{92,24000,"5983FF"},{130,0,"FFFFFF"}},
    pens={{2,110},{4,380},{6,1150},{8,3100},{10,6600},{12,13600},{15,28500},{18,57000},{21,105000},{24,0}},
    -- Each d1000 upgrades the best roll so far. Thresholds are inclusive.
    frames={{1,1,"Бумага","FFFCF2","CFD6DE"},{641,2,"Дерево","FFCB77","854123"},
        {866,3,"Серебро","FFFFFF","799ACB"},{961,5,"Золото","FFF691","EA8618"},
        {992,8,"Кристалл","68FFFF","803DF6"},{1000,15,"Сингулярность","E285FF","211157"}},
    names={"Пиксель","Клякса","Бип","Пружок","Лимон","SCP-049","Глитч","Фантом",
        "Ирис","Кекс","Флюс","Огонёк","Дюна","Мираж","Магма","Солнце"},
    colors={"6EB5FF","FD6779","FFDB30","93F229","FF9521","FF8CD1","20EAD7","9F60FF",
        "CC8EFF","F68236","61EEFC","FF415C","FFE150","2B9DFF","FF558A","FFC311"},
    species={},
}
for i,name in ipairs(C.names) do
    local k=(i-1)%8+1
    local zone=math.ceil(i/8)
    C.species[i]={key=if i==6 then "SCP-049" else string.format("SCP-P%03d",i),name=name,zone=zone,
        rarity=if zone==1 then ({1,1,1,2,2,3,3,4})[k] else ({3,3,4,4,5,6,7,8})[k],rate=({4,5,6,8,10,14,18,28})[k]*zone,
        color=C.colors[i],shape=k}
end
function C.level(p)
    for i=#C.skill,1,-1 do if p.xp>=C.skill[i][1] then return i end end
    return 1
end
function C.range(p) return C.skill[C.level(p)][2] end
function C.zone(p)
    return if C.range(p)>=C.zones[2][2] then 2 else 1
end
function C.skillText(p)
    local i=C.level(p)
    local nextStep=C.skill[i+1]
    return C.range(p).." м"..(nextStep and " → "..nextStep[2].." м" or " • МАКС"),
        (nextStep and p.xp.." / "..nextStep[1].." XP" or p.xp.." XP"),
        if nextStep then (p.xp-C.skill[i][1])/(nextStep[1]-C.skill[i][1]) else 1
end
function C.carried(p)
    if p.hand then for _,v in p.bag do if v.id==p.hand then return v end end end
end
function C.layout(capacity,n)
    local count=C.pens[capacity][1]
    local cols=math.clamp(math.ceil(math.sqrt(count*1.25)),2,6)
    local rows=math.ceil(count/cols)
    local dx,dz=28/cols,23/rows
    return ((n-1)%cols-(cols-1)*.5)*dx,(math.floor((n-1)/cols)-(rows-1)*.5)*dz,math.min(dx,dz)
end
function C.empty(p,n)
    if type(n)~="number" or n%1~=0 or n<1 or n>C.pens[p.capacity][1] then return false end
    for _,v in p.pen do if v.slot==n then return false end end
    return true
end
function C.tier(face)
    for i=#C.frames,1,-1 do if face>=C.frames[i][1] then return i end end
    return 1
end
function C.money(n)
    for i,u in ipairs({"Qi","Qa","T","B","M","K"}) do
        local unit=1000^(7-i)
        if n>=unit then return "$"..string.gsub(string.format("%.1f",n/unit),"%.0$","")..u end
    end
    return "$"..math.floor(n)
end
function C.count(p,z)
    local n=0
    for i,v in ipairs(C.species) do if (not z or v.zone==z) and p.seen[tostring(i)] then n+=1 end end
    return n
end
function C.income(p)
    local n=0
    for _,v in ipairs(p.pen) do n+=v.rate end
    return n
end
return C

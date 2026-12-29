-- Plain data shared by the build, game and deterministic tests.
local C = {
    seats=6, length=216, half=48, speed=58, cooldown=.52,
    capture={gap=.28,sample=.065,grace=.025,cooldown=.45,limit=80,photoXP=5,sale=6,initial=100},
    zones={{"Лаймовый луг",0,"73E623",camera=1,haze=.12},{"Янтарный каньон",180,"FFC63A",camera=5,haze=.33}},
    rebirth={enabled=false},
    rarity={{"Обычный","E4E9F4"},{"Необычный","50F06B"},{"Редкий","31B6FF"},{"Элитный","FFD445"},
        {"Легенда","FF4857"},{"Мифический","CD76FF"},{"Теневой","383247"},{"Космический","8CE3FF"}},
    -- Name, price, luck dice, body finish, rarity. Radius is a fraction of viewport height.
    cameras={
        {"Искра",0,1,"FFBB20",1,focus=1.15,reach=92,radius=.048,assist=0,xp=0},
        {"Полярис",160,2,"16E7AB",2,focus=.96,reach=140,radius=.052,assist=0,xp=20},
        {"Комета",550,2,"309AFF",3,focus=.81,reach=194,radius=.056,assist=.03,xp=55},
        {"Квазар",1400,3,"E055FF",4,focus=.67,reach=216,radius=.059,assist=.07,xp=100},
        {"Солярис",3200,4,"FF5732",4,focus=.56,reach=257,radius=.061,assist=.13,xp=180},
        {"Сириус",7200,4,"54D4F0",5,focus=.46,reach=304,radius=.063,assist=.18,xp=270},
        {"Аврора",15500,5,"FF72B7",5,focus=.36,reach=340,radius=.065,assist=.25,xp=400},
        {"Зенит",35000,6,"A277FF",6,focus=.27,reach=367,radius=.068,assist=.35,xp=590},
        {"Затмение",86000,7,"53567D",7,focus=.19,reach=409,radius=.071,assist=.48,xp=850},
        {"Горизонт",190000,8,"8DFFDF",8,focus=.12,reach=432,radius=.075,assist=.6,xp=1250},
    },
    dummy={{10,60,"B46C38"},{16,250,"B8DBFF"},{24,650,"FFD33C"},{35,1600,"B948FE"},
        {48,4100,"74E7E7"},{68,10500,"FF6980"},{92,24000,"5983FF"},{130,0,"FFFFFF"}},
    pens={{2,110},{4,380},{6,1150},{8,3100},{10,6600},{12,13600},{15,28500},{18,57000},{21,105000},{24,0}},
    -- Each d1000 upgrades the best roll so far. Thresholds are inclusive.
    frames={{1,1,"Бумага","FFFCF2","CFD6DE"},{641,2,"Дерево","FFCB77","854123"},
        {866,3,"Серебро","FFFFFF","799ACB"},{961,5,"Золото","FFF691","EA8618"},
        {992,8,"Кристалл","68FFFF","803DF6"},{1000,15,"Сингулярность","E285FF","211157"}},
    names={"Пиксель","Клякса","Бип","Пружок","Лимон","Зефир","Глитч","Фантом",
        "Ирис","Кекс","Флюс","Огонёк","Дюна","Мираж","Магма","Солнце"},
    colors={"6EB5FF","FD6779","FFDB30","93F229","FF9521","FF8CD1","20EAD7","9F60FF",
        "CC8EFF","F68236","61EEFC","FF415C","FFE150","2B9DFF","FF558A","FFC311"},
    species={},
}
for i,name in ipairs(C.names) do
    local k=(i-1)%8+1
    local zone=math.ceil(i/8)
    C.species[i]={key=string.format("SCP-P%03d",i),name=name,zone=zone,
        rarity=if zone==1 then ({1,1,1,2,2,3,3,4})[k] else ({3,3,4,4,5,6,7,8})[k],rate=({4,5,6,8,10,14,18,28})[k]*zone,
        color=C.colors[i],shape=k}
end
function C.zone(p)
    for i=#C.zones,1,-1 do if p.xp>=C.zones[i][2] and p.cam>=C.zones[i].camera then return i end end
    return 1
end
function C.range(p)
    return math.min(C.length*C.zone(p),C.cameras[p.cam].reach)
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

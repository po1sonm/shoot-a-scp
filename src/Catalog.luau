-- Plain data shared by the build, game and deterministic tests.
local C = {
    seats=6, length=216, half=48, speed=58, cooldown=.52,
    zones={{"Лаймовый луг",0,"73E623"},{"Янтарный каньон",60,"FFC63A"}},
    rarity={{"Обычный","B6C8EA"},{"Необычный","50F06B"},{"Редкий","31B6FF"},{"Эпический","C074FF"},{"Легенда","FFBA2C"}},
    cameras={
        {"Искра",0,1,"FFBB20",1},
        {"Полярис",120,2,"16E7AB",2},
        {"Комета",450,3,"309AFF",3},
        {"Квазар",1200,5,"E055FF",4},
    },
    dummy={{10,60,"B46C38"},{20,180,"B8DBFF"},{40,400,"FFD33C"},{70,0,"B948FE"}},
    pens={{2,80},{4,240},{6,600},{8,0}},
    mutations={{"Базовый",1},{"Неон",1.6},{"Золото",2.5},{"Призма",4}},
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
        rarity=({1,1,1,2,2,3,3,4})[k]+zone-1,rate=({4,5,6,8,10,14,18,28})[k]*zone,
        color=C.colors[i],shape=k}
end
function C.zone(p)
    for i=#C.zones,1,-1 do if p.xp>=C.zones[i][2] then return i end end
    return 1
end
function C.range(p)
    return math.min(C.length*C.zone(p),92+math.floor(p.xp*2.55)+12*(p.cam-1))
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

-- Fixed number of catches isolates yield from walking speed and capture UI.
local C=require("../src/Catalog")
local serde=require("@lune/serde")
local function sample(seed,sector,current,nextLevel,before,after)
    math.randomseed(seed)
    local x,y={},{}
    for shot=1,24 do
        local species=C.species[C.spawnKind(sector,math.random)]
        local size=math.random(85,130)
        local dice={}
        for i=1,C.cameras[nextLevel][3] do dice[i]=math.random(1,C.diceSides) end
        local q=math.random(1,100)
        local quality={rank=if q<=40 then "C" elseif q<=72 then "B" elseif q<=97 then "A" else "S"}
        local function rate(cam)
            local _,v=C.newRate(species,sector,size,C.diceMultiplier({table.unpack(dice,1,C.cameras[cam][3])}))
            return C.rate10({rate=v,quality=quality})
        end
        x[shot]=rate(current)
        y[shot]=if shot<=12 then x[shot] else rate(nextLevel)
    end
    local function top(values,count)
        table.sort(values,function(a,b) return a>b end)
        local n=0
        for i=1,count do n+=values[i] end
        return n/10
    end
    return top(y,after)-top(x,before)
end
local function med(name,sector,prev,cam,n,m,cost)
    local diff={}
    for seed=1,300 do
        local gain=sample(seed,sector,prev,cam,n,m)
        assert(gain>=0)
        diff[seed]=gain
    end
    table.sort(diff)
    local v=diff[150]
    if n==m and C.cameras[prev][3]==C.cameras[cam][3] then assert(diff[300]==0)
    else assert(v>0) end
    print(serde.encode("json",{id=name,sector=sector,prev=prev,places=m,
        gain=math.round(v*10)/10,seconds=if v>0 then math.ceil(cost/v) else 0}))
end
for cam=2,#C.cameras do
    local slots=if cam==2 then 4 elseif cam<=5 then 6 else 8
    med("C"..cam,if cam<=3 then 1 else 2,cam-1,cam,slots,slots,C.cameras[cam][2])
end
for level,cam in {1,2,5} do
    local rule=C.pens[level]
    med("P"..C.pens[level+1][1],if level==3 then 2 else 1,cam,cam,rule[1],C.pens[level+1][1],rule[2])
end
for level=1,#C.dummy-1 do
    local xp=C.dummy[level][1]
    local improved=C.dummy[level+1][1]
    local saved=math.ceil(1600/xp)-math.ceil(1600/improved)
    assert(saved>0)
    print(serde.encode("json",{id="D"..(level+1),saved=saved,delta=improved-xp}))
end
-- Analytical, not live unlocks. A cohort of eight equally productive slots
-- turns over gradually. At most double a slot, up to the next reference rate.
assert(#C.sectors==4 and #C.economy==8 and #C.species==16 and #C.cameras==10)
assert(C.economy[4].baseFactor==C.economy[3].baseFactor)
local previous,goal=0,0
for id,stage in C.economy do
    local anchor=stage.typical
    local price=C.multiply(anchor,stage.seconds)
    assert(C.compare(price,goal)>0 and C.compare(anchor,previous)>0)
    if id>4 then assert(not C.sectors[id] and not stage.baseFactor) end
    local steps=0
    if id>1 then
        local current=previous
        while C.compare(current,anchor)<0 do
            local doubled=C.multiply(current,2)
            local target=if C.compare(doubled,anchor)>0 then anchor else doubled
            for replaced=1,8 do
                local retained=C.multiply(current,8-replaced)
                local total=C.adjust(retained,C.multiply(target,replaced))
                assert(C.compare(total,C.multiply(current,8))>0)
                if replaced<8 then assert(C.compare(retained,0)>0) end
            end
            current=target
            steps+=1
            assert(steps<=12)
        end
    end
    assert(C.multiply(anchor,stage.seconds)==price and C.subtract(price,price)==0)
    print(serde.encode("json",{id="Z"..id,rate=C.money(anchor),steps=steps,price=C.money(price),minutes=stage.seconds/60}))
    previous,goal=anchor,price
end
assert(C.compare(goal,"1000000000000000000000000")>=0)

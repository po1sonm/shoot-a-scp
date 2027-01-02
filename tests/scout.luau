-- Real Game transactions and JSON loads. No live players, DataStore, or test remotes.
local C=require("../src/Catalog")
local new=require("../src/Game")
local serde=require("@lune/serde")
local g=new(C,function() return 2 end)
local p=g.join(1)
local function restart()
    local raw=serde.encode("json",g.leave(1))
    p=assert(g.join(1,serde.decode("json",raw)))
end

-- A profile predating the quest should start with no credit.
p.quest=nil p.score=nil
restart()
assert(p.quest==0 and p.score==0 and not g.act(1,"quest",0,1))
p.xp=1600
assert(C.zone(p)==2)
local function snap(id,sector)
    local t=id*10
    local depth=if sector==1 then 27 else C.sectors[sector][2]
    g.live[id]={sector=sector,kind=if sector==1 then 1 else 9,size=1,depth=depth,expires=t+5}
    local duration=C.cameras[p.cam].focus
    assert(g.track(1,"begin",id,t,id,true))
    for j=1,math.ceil(duration*10)-1 do
        assert(g.track(1,"hold",id,t+j/10,id,true))
    end
    local ok,_,item=g.track(1,"finish",id,t+duration,id,true)
    assert(ok and item and g.returnPet(1,item.id))
    assert(not g.track(1,"finish",id,t+duration,id,true))
    assert(g.act(1,"stash",item.id,t+3))
end

snap(1,2)
assert(p.score==0 and g.act(1,"quest",0,14) and p.quest==1)
local before=p.cash
assert(not g.act(1,"quest",0,15) and p.cash==before)
snap(2,1)
assert(p.score==0)
p.xp=121000
snap(3,3) -- shared species pool, distinct sector
assert(p.score==0)
for i=1,C.questGoal do
    snap(3+i,2)
    assert(p.score==i)
    if i<C.questGoal then
        assert(not g.act(1,"quest",0,10*(3+i)+4))
        if i==1 then p.version=2 end
    end
    restart()
    assert(p.quest==1 and p.score==i and p.cash==before)
end
snap(10,2)
assert(p.score==C.questGoal and g.act(1,"quest",0,104))
local paid=C.adjust(before,C.questReward)
for _=1,10 do assert(not g.act(1,"quest",0,104) and p.cash==paid) end
restart()
assert(p.quest==2 and p.score==C.questGoal and p.cash==paid)
assert(not g.act(1,"quest",0,110) and p.cash==paid)
print("PASS: missing fields, locked, accepted, canyon only, pending, paid once, reload and replay")

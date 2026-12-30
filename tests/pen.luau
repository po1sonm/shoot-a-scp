-- Profiles, transactions, geometry and the actual server path planner.
local C=require("../src/Catalog")
local P=require("../src/Pen")
local make=require("../src/Game")
local serde=require("@lune/serde")
local function copy(t) return serde.decode("json",serde.encode("json",t)) end
local G=make(C,math.random)
local p=G.join(100)
p.capacity=4
for i=1,9 do
    local rank=({"C","B","A","S"})[(i-1)%4+1]
    local q={rank=rank,score=({35,65,84,98})[(i-1)%4+1]}
    table.insert(p.bag,{id=i,kind=1,rate=100,quality=q,photoMultiplier=C.photoBonus(q)})
end
p.bestShots["1"]={rank="S",score=98}
local layout={others={},r=2.15,w=30,h=26}
local function place(id,x,z,move,rev,seat,near)
    return G.place(100,seat or 1,id,{x=x,z=z,move=move,revision=rev or p.penRevision},near~=false,layout)
end
assert(G.act(100,"carry",1))
for _,x in {100,14,0/0,math.huge,"0"} do assert(not place(1,x,0)) end
assert(not place(1,1,1,false,nil,2))
assert(not place(1,1,1,false,nil,1,false))
assert(not place(2,1,1))
assert(G.act(100,"stash",1) and #p.bag==9)
for i=1,8 do
    local x,z=-9+(i-1)%4*6,if i<=4 then -4 else 4
    local rev=p.penRevision
    assert(G.act(100,"carry",i))
    if i>1 then assert(not place(i,-9,-4)) end
    assert(place(i,x,z))
    assert(not place(i,x,z,false,rev) and not place(i,x,z))
    layout.others[i]={x=x,z=z,r=layout.r}
    assert(#p.pen==i and #p.bag==9-i)
end
assert(C.baseIncome(p)==800 and C.income(p)==1000)
local before=p.cash
G.tick(p)
assert(p.cash-before==1000)
assert(G.act(100,"carry",9) and not place(9,0,0))
assert(G.act(100,"stash",9))
assert(not place(1,9,4,true))
local rev=p.penRevision
assert(not place(1,-10.25,-8.25,true) and not place(1,-5,-9,true,rev))
assert(C.income(p)==1000)
local saved=copy(G.leave(100))
saved.pen[1].photoMultiplier=500
p=G.join(100,saved)
assert(p.pen[1].position.x==-9 and p.pen[1].photoMultiplier==1)
assert(C.income(p)==1000 and p.bestShots["1"].score==98)
assert(G.act(100,"take",4) and not G.act(100,"take",4))
assert(C.income(p)==840 and #p.pen==7 and #p.bag==2)
local old=copy(G.leave(100))
old.version=2 old.capacity=10 old.bag={} old.pen={}
for i=1,24 do table.insert(old.pen,{id=i,rate=3,kind=3,slot=i}) end
for i=25,104 do table.insert(old.bag,{id=i,rate=3,kind=3}) end
p=G.join(100,old)
assert(#p.pen==8 and #p.bag==96 and p.legacyCapacity==10 and p.capacity==4)
assert(p.bestShots["1"].rank=="S" and C.income(p)==24)
local ids,occupied={},{}
for _,v in p.pen do
    local pt=assert(P.restore(v.position,2.15,30,26,occupied))
    assert(P.clear(pt.x,pt.z,2.15,occupied))
    occupied[v.id]={x=pt.x,z=pt.z,r=2.15}
end
for _,list in {p.pen,p.bag} do
    for _,v in list do assert(not ids[v.id]) ids[v.id]=true end
end
for i=1,104 do assert(ids[i]) end
-- Exact live-cap transition: nine placed plus a full 80-item album.
-- Keep the purchased legacy level as entitlement history, not an active ninth slot.
local legacy=make(C,math.random)
local prior=legacy.join(200)
prior.capacity=5 prior.cash="12345678901234567890" prior.xp=1600 prior.serial=89
prior.owned["2"]=true prior.cam=2
for i=1,9 do table.insert(prior.pen,{id=i,kind=3,rate=3,slot=i}) end
for i=10,89 do table.insert(prior.bag,{id=i,kind=3,rate=3}) end
prior.hand=10
local migrated=legacy.join(200,copy(legacy.leave(200)))
assert(migrated.capacity==4 and migrated.legacyCapacity==5 and #migrated.pen==8 and #migrated.bag==81)
assert(migrated.hand==10 and migrated.serial==89 and migrated.cam==2 and migrated.owned["2"] and migrated.xp==1600 and migrated.cash=="12345678901234567890")
local all={}
for _,list in {migrated.pen,migrated.bag} do for _,v in list do assert(not all[v.id]);all[v.id]=true end end
for i=1,89 do assert(all[i]) end
migrated=legacy.join(200,copy(legacy.leave(200)))
assert(migrated.legacyCapacity==5 and migrated.capacity==4 and #migrated.bag==81 and #migrated.pen==8 and migrated.hand==10)
print("PASS: legacy 9+80 conserved 89 pets, purchased capacity record, wallet, XP, camera and carried ID through rejoin")
local fractional={cash="10000000000000000",pen={{rate=1,quality={rank="B"}}}}
for i=1,10 do G.tick(fractional) fractional=copy(fractional) end
assert(fractional.cash=="10000000000000011" and fractional.incomeRemainder==0)

math.randomseed(893)
local size={X=30,Y=.12,Z=26}
assert(P.contains({X=0,Y=3,Z=0},size))
assert(not P.contains({X=0,Y=3,Z=-14},size))
local people={{x=0,z=0,r=2.3}}
assert(not P.pick(30,26,2,{},people,function() return .5 end))
for trial=1,500 do
    local others={}
    for i=1,8 do
        local pt=assert(P.pick(30,26,2.15,others,people,math.random))
        assert(P.inside(pt.x,pt.z,2.15,30,26) and P.clear(pt.x,pt.z,2.15,others) and P.clear(pt.x,pt.z,2.15,people))
        pt.r=2.15 others[i]=pt
    end
end
local minTravel=math.huge
for yard=1,6 do
    local pets={}
    for i,b in occupied do
        pets[i]={x=b.x,z=b.z,tx=b.x,tz=b.z,r=b.r,rig=i<=2,step=i<=2 and 1.6 or .55,
            speed=i<=2 and 2 or 1.26,route=P.rest(b.x,b.z,0,0,0),ready=0,dist=0}
    end
    for tick=1,1600 do
        local now=tick*.18
        for _,b in pets do
            local x,z=P.sample(b.route,now)
            local dist=math.sqrt((x-b.x)^2+(z-b.z)^2)
            assert(dist<=.37 and P.inside(x,z,b.r,30,26))
            b.dist+=dist b.x,b.z=x,z
        end
        for i,b in pets do
            assert(P.clear(b.x,b.z,b.r-.0001,pets,i))
            if now<b.ready then continue end
            local route=P.plan(b,pets,30,26,now,math.random)
            if route then
                b.tx,b.tz,b.route=route.tx,route.tz,route
                b.ready=route.at+route.turn+route.duration+.45+math.random()*1.8
            else b.ready=now+.35+math.random() end
        end
    end
    for _,b in pets do minTravel=math.min(minTravel,b.dist) end
end
assert(minTravel>30,"stuck walker")
print("PASS: 8/9, replay, ownership, automatic positions, take, $1000, tenths, 104 legacy, 6x8 paths; minimum travel",minTravel)

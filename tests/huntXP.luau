-- No Studio services, player accounts or live DataStore. Server finish is
-- exercised with actual Sight inputs and projection in tests/evasionFocus.
local C=require("../src/Catalog")
local gameNew=require("../src/Game")
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local V=require("@lune/roblox").Vector3.new
local function units(p,r,k,d,t)
    local gain,rest=C.huntXP(p,r,k,d,t or 1)
    assert(gain>=1 and gain%1==0 and rest%1==0 and rest>=0 and rest<20000)
    return gain*20000+rest
end
assert(C.atDeck(V(-48,11,6.35)) and C.atDeck(V(48,11,.1)))
for _,pos in {V(0,11,0),V(0,11,6.36),V(0,11,14),V(49,11,4),V(0,16,4),V(0,6,4)} do
    assert(not C.atDeck(pos))
end
for _,file in {"Sight","Photo.client","Server.server"} do
    local source=fs.readFile("src/"..file..".luau")
    for _,word in {'"Shoot"','"launch"','"Задания"',"sight.toggle"} do
        assert(not source:find(word,1,true),file.." reintroduced "..word)
    end
end
local factors={C=100,B=110,A=125,S=150}
for dummy,row in C.dummy do
    for rarity,percent in {25,34,35,42,43,44,45,46} do
        for _,evaded in {true,false} do
            local prior=0
            for _,rank in {"C","B","A","S"} do
                local p={dummy=dummy,cam=1}
                local raw=units(p,rarity,rank,evaded)
                local expected=2*row[1]*math.min(7000,(percent+(evaded and rarity>=3 and 2 or 0))*factors[rank])
                assert(raw==expected and raw>prior and raw<=row[1]*14000)
                prior=raw
                p.cam=10 p.cash="9999999999999999999999999"
                p.coffee={effect="luck",factor=1.5,expires=50}
                assert(units(p,rarity,rank,evaded)==raw)
                p.coffee.effect="xp"
                assert(units(p,rarity,rank,evaded,49)==raw*1.5)
                assert(units(p,rarity,rank,evaded,50)==raw)
            end
        end
    end
end
local g=gameNew(C,math.random)
local p=g.join(1)
local function reload()
    p=assert(g.join(1,serde.decode("json",serde.encode("json",g.leave(1)))))
end
p.xp=39
p.bag={{id=1,kind=1,quality={rank="S",score=100},rate=20}}
p.serial=1
reload()
assert(p.xp==39 and p.huntCarry==nil and not g.pending[1] and p.bag[1].quality.rank=="S")
for i=1,8 do
    local gain,carry=C.huntXP(p,1,"B",false,1)
    p.xp+=gain p.huntCarry=carry
    reload()
    assert(p.xp==39+math.floor(i*2.75) and p.huntCarry==carry and p.serial==1)
end
assert(p.xp==61 and p.huntCarry==0 and C.level(p)==2)
for i,sector in C.sectors do
    local t={kind=i==1 and 1 or 9,depth=if i==1 then 27 else sector[2],sector=i,expires=100}
    g.live[i]=t
    p.xp=({0,1599,120999,284999})[i]
    if i>1 then assert(not g.track(1,"begin",i,i,i,true)) p.xp+=1 end
    assert(C.zone(p)==i and g.track(1,"begin",i,i,i,true))
    local before=p.xp
    assert(not g.track(1,"finish",i,i+.1,i,false))
    assert(p.xp==before and not g.focus[1] and g.live[i]==t)
end
-- Future registered sectors use the same cap and discovery path.
local extra=table.clone(C.sectors)
for i=#C.sectors+1,8 do extra[i]={"fixture",C.length*(i-1)+27} end
local sectors,range=C.sectors,C.range
C.sectors=extra
C.range=function(q) return q.depth end
for i=#sectors+1,8 do
    p.depth=extra[i][2]-1
    assert(C.zone(p)==i-1)
    p.depth+=1
    assert(C.zone(p)==i and C.comfort(p,i)>0)
end
C.sectors,C.range=sectors,range
print("PASS: strip/hub, no shortcuts, 512 XP quotes, drink expiry, carry, reload, locks and 8-sector lookup")

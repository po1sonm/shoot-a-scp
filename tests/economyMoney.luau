-- Money tests use only independent in-memory profiles, including the legacy lease envelope.
local C=require("../src/Catalog")
local gameNew=require("../src/Game")
local lease=require("../src/Lease")
local serde=require("@lune/serde")
local function reload(p)
    local data=serde.encode("json",p)
    local rec=lease.acquire(data,"A",0)
    assert(not lease.acquire(rec,"B",1))
    local raw=lease.commit(rec,"A",2,data,true)
    local saved=serde.decode("json",lease.acquire(raw,"B",3).snapshot)
    local game=gameNew(C,math.random)
    return game,game.join(1,saved)
end
for i,k in {"K","M","B","T","Qa","Qi","Sx","Sp","Oc","No","Dc"} do
    local x="1"..string.rep("0",3*i)
    assert(C.money(x)=="$1"..k)
    local below=string.rep("9",3*i)
    assert(C.adjust(below,1)==C.balance(x))
    assert(C.adjust(x,-1)==C.balance(below))
    assert(C.compare(x,below)==1 and not C.subtract(below,x))
    assert(C.adjust(x,"-"..x)==0)
    if i>=4 then
        local g=gameNew(C,math.random)
        local p=g.join(1)
        p.cash=C.adjust(x,1)
        p.coffee={effect="income",factor=1.5,expires=os.time()+7200}
        p.pen={{id=1,kind=1,rate=p.cash,base=11,price=x,size=1.13,mult=3,quality={rank="B",score=69}}}
        p.cash=0
        g.tick(p)
        assert(p.incomeRemainder==6.5)
        g,p=reload(p)
        assert(p.incomeRemainder==6.5 and p.pen[1].price==x)
        assert(p.pen[1].base==11 and p.pen[1].size==1.13 and p.pen[1].mult==3 and p.pen[1].quality.score==69)
        for _=2,20 do g.tick(p) end
        assert(p.cash==C.adjust(C.multiply(x,33),33) and p.incomeRemainder==0)
        local initial=p.cash
        g,p=reload(p)
        assert(p.cash==initial and C.compare(p.cash,x)==1)
        p.bag={{id=2,price=x,kind=1},{id=3,price=x,kind=2},{id=4,price=x,kind=3}}
        assert(not g.act(1,"batch",{2,2},0))
        assert(g.act(1,"batch",{2,3},0) and not g.act(1,"batch",{2,3},0))
        assert(g.act(1,"sell",4,0) and not g.act(1,"sell",4,0))
        assert(p.cash==C.adjust(initial,C.multiply(x,3)) and #p.bag==0)
        for _,rule in {{"cameras","camera",2},{"pens","capacity",1},{"dummy","dummy",1}} do
            local field,op,id=table.unpack(rule)
            local cfg=table.clone(C)
            cfg[field]=table.clone(C[field])
            cfg[field][id]=table.clone(C[field][id])
            cfg[field][id][2]=x
            local shop=gameNew(cfg,math.random)
            local u=shop.join(1)
            u.serial=4 u.cash=C.balance(below)
            assert(not shop.act(1,op,id,1) and u.cash==C.balance(below))
            u.cash=x
            assert(shop.act(1,op,id,2) and u.cash==0)
            shop.act(1,op,id,3)
            assert(u.cash==0)
        end
    end
end
assert(C.money(12500000)=="$12.5M" and C.money("3240000000000000")=="$3.24Qa")
assert(C.money("84000000000000000000000")=="$84Sx" and C.money("1750000000000000000000000")=="$1.75Sp")
for _,bad in {"1e24","1.5","00","-0","-1",1.01,2^53,math.huge,0/0,false} do
    assert(not pcall(C.balance,bad))
end
local big="1000000000000000000000000"
local n=C.subtract(big,1)
assert(C.multiply(n,n)==string.rep("9",23).."8"..string.rep("0",23).."1")
for _,d in {2,3,7,10,20,99,240,999983,1000000} do
    local q,r=C.divide(n,d)
    assert(C.adjust(C.multiply(q,d),r)==n and r>=0 and r<d)
end
local a,b,c=C.newRate({rate=big},3,85,4.5)
assert(a=="3400000000000000000000000" and b=="15300000000000000000000000" and c=="91800000000000000000000000")
assert(C.newRate({rate=13},1,85,2)==11)
assert(C.newRate({rate=13},2,85,2)==11)
local g=gameNew(C,math.random)
local p=g.join(1)
p.capacity=4 p.cash=0
for i=1,8 do p.pen[i]={id=i,kind=1,rate=big,quality={rank=({"C","B","A","S"})[1+(i-1)%4]}} end
g.tick(p)
assert(p.cash==C.multiply(big,10))
assert(C.rateText(C.income(p))=="$10Sp" and C.itemRateText(p.pen[4])=="$1.6Sp")
assert(C.improvement(p.pen[4],p.pen[1])=="+$600Sx/с")
g,p=reload(p)
for i=1,#C.cameras do p.owned[tostring(i)]=true end
local D=require("../src/DailyRewards")(C,require("../src/DailyConfig"),function() return 1 end,function() return 100 end)
local grant=D.stage(p,"free",0)
assert(grant.result.cash==C.multiply(big,960))
assert(not D.stage(p,"free",0))
D.write(function() end,1,p,false)
g,p=reload(p)
assert(p.cash==C.multiply(big,970) and not D.stage(p,"free",1))
local coffee=table.clone(require("../src/DrinkConfig"))
coffee.unlock=big coffee.price=big
local order=require("../src/DrinkOrder")(C,coffee,math.random)
assert(order(p,"unlock",0,1,1) and order(p,"buy",1,2,1) and not order(p,"buy",1,2,1))
assert(p.cash==C.multiply(big,968))
local evt=require("../src/AnomalyConfig")
for id,name in {"fog","magnetic_storm"} do
    local s=require("../src/AnomalyService")(C,evt,0,math.random,function() return 1 end)
    assert(s:forceStart(name,1,0) and s:advance(evt.warning,{p}))
    local item={id=10+id,kind=1,rate=big}
    local before=p.cash
    p.bag={item} p.hand=item.id
    local gain=s:reward(p,item,item.id,0,9,1)
    assert(gain==C.multiply(big,id+1) and p.cash==C.adjust(before,gain))
    assert(s:reward(p,item,item.id,0,9,1)==0 and p.cash==C.adjust(before,gain))
end
local cfg=table.clone(C)
cfg.questReward=big cfg.collectionRewards={big,big}
g=gameNew(cfg,math.random)
p=g.join(1)
p.cash=0 p.xp=1600
for i=1,#C.species do p.seen[tostring(i)]=true end
for i=1,2 do assert(g.act(1,"collect",i,0) and not g.act(1,"collect",i,1)) end
p.quest=1 p.score=C.questGoal
assert(g.act(1,"quest",0,0) and not g.act(1,"quest",0,1) and p.cash==C.multiply(big,3))
print("Exact wallet, 8 pets, JSON/lease, ownership, sales, rewards and replay checks passed through 10^33.")

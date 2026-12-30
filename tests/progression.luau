local place=require("./place")
local C=require("../src/Catalog")
local new=require("../src/Game")
local serde=require("@lune/serde")
local lease=require("../src/Lease")

-- Fixed seed and exhaustive bucket boundaries guard against lost catalog entries.
math.randomseed(49001)
for z,row in C.spawnWeights do
    local totals={}
    local function draw(ticket)
        return C.spawnKind(z,function(lo,hi)
            assert(lo==1 and hi==10000)
            return ticket
        end)
    end
    for ticket=1,10000 do
        local id=draw(ticket)
        assert(C.species[id].zone==z)
        totals[id]=(totals[id] or 0)+1
    end
    for i,w in row do assert(totals[(z-1)*8+i]==w) end
    local n=500000
    local counts=table.create(8,0)
    local rarities=table.create(8,0)
    for _=1,n do
        local id=C.spawnKind(z,math.random)
        counts[id-(z-1)*8]+=1
        rarities[C.species[id].rarity]+=1
    end
    for i,w in row do
        local expected=n*w/10000
        assert(math.abs(counts[i]-expected)<5*math.sqrt(expected))
    end
    print("Zone",z,"rarity totals",table.concat(rarities,","))
end
for i,u in {"K","M","B","T","Qa","Qi","Sx"} do
    assert(C.money("1"..string.rep("000",i))=="$1"..u)
end
assert(C.money(999999)=="$999.99K" and C.money(1590000)=="$1.59M")
assert(C.adjust(0,-1)==nil and C.adjust(160,-160)==0)
assert(C.adjust(999999999999,1)=="1000000000000")
assert(C.adjust("1000000000000",-1)==999999999999)
assert(not pcall(C.balance,0/0) and not pcall(C.balance,"1e30"))
-- Progression unlocks without requiring a paid finish, and never regresses.
for i,skill in C.skill do
    assert(C.effect({xp=skill[1],dummy=1})==1+math.floor(i/2))
end
for i,expected in {1,2,3,3,4,5,5,6} do
    assert(C.effect({xp=0,dummy=i})==expected)
end
local G=new(C,math.random)
local p=G.join(1)
p.serial=4 p.skillCurve=nil p.xp=220
p.cash="999999999999999999999999"
p.pen={{id=1,rate=1,slot=1}}
G.tick(p)
assert(p.cash=="1000000000000000000000000")
assert(G.act(1,"camera",2,0) and p.cash=="999999999999999999998800")
local raw=serde.encode("json",G.leave(1))
local rec=lease.acquire(raw,"server",0)
local saved=lease.commit(rec,"server",1,raw,true)
local restored=G.join(1,serde.decode("json",saved))
assert(restored.cash==p.cash and C.range(restored)==257)
assert(not G.act(1,"camera",4,1) and restored.cash==p.cash)
assert(G.act(1,"dummy",1,2) and restored.cash=="999999999999999999998740")
assert(C.adjust("9007199254740993",1)=="9007199254740994")
local fresh=G.join(2)
fresh.cash=1200
for serial=0,3 do
    fresh.serial=serial
    assert(not G.act(2,"camera",2,3) and fresh.cash==1200 and not fresh.owned["2"])
end
fresh.serial=4
fresh.cash=1199
assert(not G.act(2,"camera",2,3) and fresh.cash==1199 and not fresh.owned["2"])
fresh.cash=1200
assert(G.act(2,"camera",2,4) and fresh.cash==0)
assert(G.act(2,"camera",2,5) and fresh.cash==0)
for i,xp in {0,40,90,150,220,330,470,660,900,1250} do
    local old=G.leave(2)
    old.xp=xp old.skillCurve=nil
    assert(C.level(G.join(2,old))==i)
    assert(C.level(G.join(2,G.leave(2)))==i)
end

-- Model active play: one timed outing per interval; every third outing
-- trains for up to 10 seconds. Keep the highest earning pets, sell spares.
-- No free items, quest bonuses, offline money or balance injection.
local function session(interval,seed,onlyFirst,graded)
    math.randomseed(seed)
    local g=new(C,math.random)
    local user=g.join(1)
    local token,sec,first,mid,late=0,0,nil,nil,nil
    local milestones={}
    local canyon,drills=0,0
    local function shot(id,t)
        token+=1
        local duration=C.cameras[user.cam].focus
        assert(g.track(1,"begin",id,t,token,true))
        for i=1,math.ceil(duration*10)-1 do
            assert(g.track(1,"hold",id,t+i/10,token,true))
        end
        local ok,reason,item=g.track(1,"finish",id,t+duration,token,true)
        assert(ok,reason)
        return item
    end
    for round=1,4000 do
        if round%3==0 and C.level(user)<#C.skill then
            g.drill(1,true)
            for i=0,4 do shot(-1,sec+i*2) end
            g.drill(1,false)
            drills+=5
            if canyon==0 and C.zone(user)>1 then canyon=sec+10 end
        else
            local zone=C.zone(user)
            local kind=C.spawnKind(zone,math.random)
            g.live[round]={depth=zone==1 and 27 or 243,kind=kind,size=math.random(85,130)/100,expires=sec+10}
            local item=shot(round,sec)
            if graded then
                -- Deterministic mix close to tests/mastery. Don't alter the spawn/dice stream.
                local roll=(item.id*37)%100
                item.quality={rank=if roll<40 then "C" elseif roll<72 then "B" elseif roll<97 then "A" else "S"}
            end
            assert(g.returnPet(1,item.id))
            local slot=#user.pen+1
            if slot>C.pens[user.capacity][1] then
                local worst=user.pen[1]
                for _,v in user.pen do if C.rate10(v)<C.rate10(worst) then worst=v end end
                if C.rate10(worst)<C.rate10(item) then
                    slot=1+(worst.position.x+9)/6+4*(worst.position.z+4)/7
                    assert(g.act(1,"take",worst.id,sec+5))
                    assert(g.act(1,"sell",worst.id,sec+6))
                else
                    assert(g.act(1,"stash",item.id,sec+5))
                    assert(g.act(1,"sell",item.id,sec+6))
                end
            end
            if user.hand then assert(place(g,1,1,item.id,slot,true)) end
        end
        for _=1,interval do g.tick(user) end
        sec+=interval
        local cost,op,id=math.huge
        local function offer(key,n,price)
            if price and price>0 and price<cost then cost,op,id=price,key,n end
        end
        if not onlyFirst then offer("capacity",1,C.pens[user.capacity][2]) end
        if not onlyFirst then offer("dummy",1,C.dummy[user.dummy][2]) end
        local nextCam=C.cameras[user.cam+1]
        if nextCam and user.serial>=(nextCam.catches or 0) then offer("camera",user.cam+1,nextCam[2]) end
        if cost<=user.cash then
            local before=user.cash
            assert(g.act(1,op,id,sec))
            assert(user.cash==before-cost)
            if op=="dummy" then table.insert(milestones,("D%d=%ds"):format(user.dummy,sec)) end
            if op=="camera" then
                table.insert(milestones,("%d:%ds @$%.1f/s"):format(id,sec,C.income(user)))
                if onlyFirst then
                    assert(user.serial>=4 and id==2)
                    return sec
                end
                if id==2 then first=sec elseif id==6 then mid=sec elseif id==10 then late=sec end
            end
        end
        if not op and C.level(user)==#C.skill then break end
    end
    assert(first and mid and late and user.capacity==#C.pens and user.dummy==#C.dummy and C.level(user)==#C.skill)
    assert(first>=90 and first<=420 and first<mid and mid<late and sec>=2*3600 and sec<=6*3600,"pace outside active-play target")
    assert(canyon>0)
    print(interval,seed,graded and "graded" or "base",table.concat(milestones," "),("canyon %ds drills %d total %.2fh"):format(canyon,drills,sec/3600))
    return sec
end
for i,interval in {14,24,36} do
    session(interval,4900+i)
    session(interval,4900+i,false,true)
    local times={}
    for seed=1,300 do times[seed]=session(interval,seed,true,true) end
    table.sort(times)
    print("Saving for Polaris, interval / P10 / median / P90 (s)",interval,times[30],times[150],times[270])
    assert(times[150]>=120 and times[150]<=300)
end

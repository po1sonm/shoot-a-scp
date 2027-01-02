-- Paired successful-photo routes. The separate tests/progression stays intact.
-- Run with Lune from the project root. Optional args: count, then one mode.
local args=require("@lune/process").args
local N=tonumber(args[1]) or 300
local C=require("../src/Catalog")
local old=require("./support/legacyEconomy")(C)
local gameNew=require("../src/Game")
local eventNew=require("../src/AnomalyService")
local eventCfg=require("../src/AnomalyConfig")
local wheelNew=require("../src/DailyRewards")
local wheelCfg=require("../src/DailyConfig")
local drinks=require("../src/DrinkConfig")
local orderNew=require("../src/DrinkOrder")
local timing=require("../src/CaptureTiming")
local function sideStream(seed)
    local n=seed
    return function(a,b)
        n=n*16807%2147483647
        return a+math.floor(n*(b-a+1)/2147483647)
    end
end
local function run(mode,period,seed)
    math.randomseed(seed)
    local cfg=if mode=="old" then old else C
    local game=gameNew(cfg,math.random)
    local p=game.join(1)
    -- Opt-in routes only. Preserve the old before/after economic diagnostics.
    local hunt=mode=="hunt" or mode=="mixed" or mode=="occasional"
    local lab=mode=="lab" or mode=="field" or hunt
    local field=mode=="field"
    local t,token,spins,misses=0,0,0,0
    local stats={bonus=0,daily=0,drinks=0,lateRush=0}
    local schedule=eventNew(cfg,eventCfg,0,sideStream(seed+713),function(z,length) return 1+math.floor(-z/length) end)
    local draw=sideStream(seed+109)
    local wheel=wheelNew(cfg,wheelCfg,function() return t end,function(a,b)
        return if mode=="jackpot" then 100 else draw(a,b)
    end)
    local cup=orderNew(cfg,drinks,function(a,b) return draw(a,b) end)
    local withEvents=field or mode=="events"
    local withClaims=mode=="claims" or field
    stats.claims=0
    local withDrinks=field or mode=="coffee"
    local withWheel=field or mode=="wheel" or mode=="jackpot"
    local clock=0
    -- Advance a private clock for the same effect rules as the live server.
    local function active(key)
        local d=p.coffee
        return if d and d.effect==key and t<d.expires then d.factor else 1
    end
    local function advance(seconds)
        if seconds<=0 then return end
        local base=0
        for _,v in p.pen do base+=C.rate10(v) end
        local boosted=if active("income")>1 then math.min(seconds,p.coffee.expires-t) else 0
        local amount=base*(seconds*2+boosted)+clock
        -- Only this finite experiment uses a fast aggregate. Sp fixtures test exact ticks.
        assert(amount<2^53 and amount%1==0)
        clock=amount%20
        p.cash=cfg.adjust(p.cash,math.floor(amount/20))
        t+=seconds
    end
    local function consume()
        local d=p.coffee
        if not d or not d.unlocked then
            if C.compare(p.cash,drinks.unlock+drinks.price)<0 then return end
            assert(cup(p,"unlock",0,t,1))
            d=p.coffee
        end
        if (d.nextAt or 0)>t or C.compare(p.cash,drinks.price)<0 then return end
        assert(cup(p,"buy",d.revision,t,1))
        advance(drinks.brew)
        assert(cup(p,"take",p.coffee.revision,t,1))
        advance(math.ceil(drinks.sip))
        assert(cup(p,"consume",p.coffee.revision,t,1,p.coffee.order.id))
        stats.drinks+=1
    end
    local sumLuck,rollCount=0,0
    local lastCam=1
    local recent=0
    local function milestones(at)
        if not stats.first and p.xp>=40 then stats.first=at end
        if not stats.canyon and p.xp>=1600 then stats.canyon=at stats.photos=p.serial end
        if not stats.x80 and p.xp>=80000 then stats.x80=at end
        if not stats.open and p.xp>=121000 then stats.open=at end
        if not stats.full and p.xp>=244000 then stats.full=at end
    end
    local function photo(zone)
        if withClaims and zone==2 and p.quest==0 then assert(game.act(1,"quest",0,t)) end
        local kind=schedule:spawnKind(zone,math.random,t)
        local size=math.random(85,130)
        local dice={}
        local tier=0
        for i=1,cfg.cameras[p.cam][3] do
            local face=math.random(1,C.diceSides)
            -- Stress fixtures only. Consume the same RNG stream; live D6 is untouched.
            if recent==0 and mode=="hot" then face=6 end
            if recent<5 and mode=="cold" then face=1 end
            dice[i]=face
            tier=math.max(tier,face)
            if recent<10 then
                sumLuck+=math.log(C.frames[face][2])
                rollCount+=1
            end
        end
        recent+=1
        local mult=C.diceMultiplier(dice)*active("luck")
        local base,rate,price=C.newRate(C.species[kind],zone,size,mult)
        p.serial+=1
        local q=(p.serial*37)%100
        local item={id=p.serial,kind=kind,base=base,rate=rate,price=price,
            quality={rank=if q<40 then "C" elseif q<72 then "B" elseif q<97 then "A" else "S"}}
        if hunt then
            local rarity=C.species[kind].rarity
            local gain,carry=C.huntXP(p,rarity,item.quality.rank,rarity>=3,t)
            p.xp+=gain p.huntCarry=carry
            milestones(t)
            -- Every full cinematic plus 5 s to return and handle the catch.
            advance(5+math.ceil(timing.timeline({tier=tier,dice=dice}).finish))
        end
        if withClaims then
            local before=p.cash
            local collection=C.species[kind].zone
            p.seen[tostring(kind)]=true
            if not p.claimed[tostring(collection)] and C.count(p,collection)==8 then
                assert(game.act(1,"collect",collection,t))
            end
            if zone==2 and p.quest==1 then
                p.score+=1
                if p.score==C.questGoal then assert(game.act(1,"quest",0,t)) end
            end
            stats.claims+=p.cash-before
        end
        if withEvents then
            p.hand=item.id
            p.bag[1]=item
            local bonus=schedule:reward(p,item,item.id,-(zone-1)*C.length-1,t,zone)
            stats.bonus+=bonus
            p.hand=nil p.bag[1]=nil
        end
        if field then
            local length=timing.timeline({tier=tier,dice=dice}).finish
            -- Every other print is skipped. Allow 5 s to walk back and interact.
            advance(5+math.ceil(if p.serial%2==0 then length else timing.readout))
        end
        if #p.pen>=cfg.pens[p.capacity][1] then
            local low=1
            for i,v in p.pen do if C.rate10(v)<C.rate10(p.pen[low]) then low=i end end
            local sell=item
            if C.rate10(item)>C.rate10(p.pen[low]) then
                sell=table.remove(p.pen,low)
            end
            p.bag[1]=sell
            assert(game.act(1,"sell",sell.id,t))
            if sell==item then return end
        end
        table.insert(p.pen,item)
    end
    local index=1
    local function purchase()
        local cost,key,num=math.huge
        local function offer(op,id,price)
            if not price or price==0 then return end
            local prefer=if mode=="alternate" then ({"capacity","camera","dummy"})[index] else mode
            local score=price*(if prefer==op then .15 else 1)
            if score<cost then cost,key,num=score,op,id end
        end
        offer("capacity",1,cfg.pens[p.capacity][2])
        offer("dummy",1,cfg.dummy[p.dummy][2])
        local nextCam=cfg.cameras[p.cam+1]
        if nextCam and p.serial>=(nextCam.catches or 0) then offer("camera",p.cam+1,nextCam[2]) end
        if not key then return true end
        if not game.act(1,key,num,t) then return false end
        local label=if key=="camera" then "C"..num elseif key=="dummy" then "D"..p.dummy else "P"..cfg.pens[p.capacity][1]
        stats[label]=t
        stats["r"..label]=C.income(p)
        if key=="camera" then
            if num>=4 and t-lastCam<=2*period then stats.lateRush+=1 end
            lastCam=t
            recent=0
        end
        index=index%3+1
        return false
    end
    local goal=if lab then 244000 else 80000
    stats.drills=0
    for round=1,4000 do
        if withEvents then
            while schedule.nextAt<=t do assert(schedule:advance(schedule.nextAt,game.profiles)) end
        end
        if withWheel and spins==0 and p.cam>=4 then
            local grant=assert(wheel.stage(p,"free",0))
            wheel.write(function() end,1,p,false)
            stats.daily=grant.result.cash
            spins+=1
        end
        if withDrinks and p.cam>=5 then consume() end
        local interval=if mode=="occasional" then 11 else 3
        if mode~="hunt" and round%interval==0 and p.xp<goal then
            for i=0,4 do
                local factor=if p.coffee and p.coffee.expires and t+i*2>=p.coffee.expires then 1 else active("xp")
                p.xp+=math.round(cfg.dummy[p.dummy][1]*factor)
            end
            stats.drills+=5
            if hunt then advance(10) milestones(t) end
        else
            if (field or hunt) and p.serial%5==4 then advance(6) misses+=1 end
            -- period includes looking for the next subject and completing focus.
            if hunt then advance(period) end
            photo(if lab then C.zone(p) else math.min(2,C.zone(p)))
        end
        if not hunt then milestones(t+10) advance(period) end
        if purchase() and p.xp>=80000 then
            stats.path=stats.path or t
            if p.xp>=goal then
                stats.done=t
                stats.luck=sumLuck/rollCount
                stats.rate=C.income(p)
                stats.misses=misses
                return stats
            end
        end
    end
    error("unreachable upgrade "..mode.." "..seed)
end

local function quantile(rows,key,fraction)
    local a={}
    for i,r in rows do a[i]=r[key] end
    table.sort(a)
    return a[math.ceil(#a*fraction)]
end
local encode=require("@lune/serde").encode
for _,mode in (if args[2] then {args[2]} else {"old","new","camera","capacity","dummy","alternate","wheel","jackpot","events","coffee","claims","lab","field","hot","cold"}) do
    for _,period in {14,24,36} do
        local rows={}
        local rush,bonus,daily,claims=0,0,0,0
        for seed=1,N do
            local s=run(mode,period,seed)
            if s.lateRush>0 then rush+=1 end
            bonus+=s.bonus daily+=s.daily claims+=s.claims
            rows[seed]=s
        end
        local out={mode=mode,period=period,n=N,rush=rush,avgBonus=math.round(bonus/N),avgDaily=math.round(daily/N),avgClaims=math.round(claims/N)}
        for k in rows[1] do out[k]=quantile(rows,k,.5) end
        for _,k in {"C2","C6","C10","done"} do
            out[k]={quantile(rows,k,.1),out[k],quantile(rows,k,.9)}
        end
        table.sort(rows,function(a,b) return a.luck<b.luck end)
        out.luck={}
        for _,start in {0,.45,.90} do
            local sub={}
            for i=math.floor(start*N)+1,math.min(N,math.floor(start*N)+math.ceil(N*.1)) do table.insert(sub,rows[i]) end
            table.insert(out.luck,{quantile(sub,"C6",.5),quantile(sub,"C10",.5),quantile(sub,"done",.5)})
        end
        if N>=100 and mode=="new" then
            assert(out.C6[2]>=1200 and out.C6[2]<=3000)
            assert(out.C10[2]>=5400 and out.C10[2]<=10800)
            assert(out.done[2]>=7200 and out.done[2]<=21600)
            assert(rush<N/10)
        end
        print(encode("json",out))
    end
end

local place=require("./place")
local C=require("../src/Catalog")
local new=require("../src/Game")
local serde=require("@lune/serde")
local checks=0
local function test(ok,msg) assert(ok,msg) checks+=1 end
local face=1
local G=new(C,function() return face end)
local p=G.join(1)
local function spawn(id,depth,kind)
    G.live[id]={depth=depth or 27,kind=kind or 1,size=1,expires=1e6}
end
local function act(op,id,t,expected)
    local ok,msg=G.act(1,op,id,t)
    test(ok==expected,op.." "..tostring(msg))
end
local time,token=0,0
local function focus(id)
    token+=1
    time+=1
    test(G.track(1,"begin",id,time,token,true),"begin "..id)
end
local function complete(id)
    local training=G.training[1]
    local xp,income,cash,bag=p.xp,C.income(p),p.cash,#p.bag
    local start=time
    local dur=C.cameras[p.cam].focus
    while time+.08<start+dur do
        time+=.08
        test(G.track(1,"hold",id,time,token,true),"hold")
    end
    time=start+dur
    local ok,msg,photo=G.track(1,"finish",id,time,token,true)
    test(ok,msg)
    if not training then
        test(photo and #p.bag==bag+1 and p.bag[#p.bag]==photo,"photo adds the SCP to inventory")
        test(p.xp==xp and C.income(p)==income and p.cash==cash,"unscored capture preserves XP, passive income and cash")
    end
    test(not G.track(1,"finish",id,time,token,true),"one shot")
    return photo
end
test(C.zone(p)==1 and p.cash==30 and C.range(p)==92,"initial")
spawn(1) spawn(2,243,9) spawn(3,135)
act("photo",1,0,false)
test(not G.track(1,"begin",2,0,1,true),"yellow")
test(not G.track(1,"begin",3,0,1,true),"range")
focus(1)
test(not G.track(1,"finish",1,time+.05,token,true),"early")
focus(1) G.cancel(1)
test(not G.track(1,"hold",1,time+.1,token,true),"release")
focus(1)
test(not G.track(1,"hold",1,time+.1,token,false),"miss")
focus(1)
test(not G.track(1,"hold",1,time+.4,token,true),"timeout")
focus(1)
test(not G.track(1,"hold",3,time+.1,token,true),"switch")
focus(1)
local one=complete(1)
test(one.tier==1 and one.mult==2 and one.rate==2,"base")
act("sell",0/0,time,false)
act("train",1,time,false)
act("train",2,time+1,false)
act("camera",5,time,false)
act("place",1,time,false)
test(p.xp==0 and p.hand==1 and C.income(p)==0,"held")
test(not place(G,1,1,1,1,true),"not developed")
test(not G.returnPet(1,2) and G.returnPet(1,1) and not G.returnPet(1,1),"delivery once")
act("sell",1,time,false)
test(not place(G,1,2,1,1,true) and not place(G,1,1,1,1,false),"ownership and distance")
test(not place(G,1,1,1,30,true) and place(G,1,1,1,1,true),"bounds")
test(not place(G,1,1,1,2,true) and C.income(p)==2,"income once")
act("sell",1,time,false)
act("batch",{1},time,false)
act("capacity",2,time,false)
act("all",0,time,false)
for i,n in {2,3,4,5,6} do
    spawn(i+5) face=n
    focus(i+5)
    local it=complete(i+5)
    test(G.returnPet(1,it.id),"return")
    if i==1 then
        test(place(G,1,1,it.id,2,true),"fill")
    elseif i==2 then
        test(not place(G,1,1,it.id,2,true) and p.hand==it.id,"full")
        act("take",2,time,true)
        test(place(G,1,1,it.id,2,true),"retry")
        act("take",it.id,time,true)
    else
        act("stash",it.id,time,true)
    end
    test(it.tier==i+1 and it.rate==it.base*it.mult and it.dice[1]==n and it.mult==C.diceMultiplier(it.dice),"tier")
end
act("favorite",2,time,true)
local before=p.cash
act("sell",2,time,false)
for _,ids in {{2,3},{3,3},{1,3},{3,99},{},{3,0/0}} do act("batch",ids,time,false) end
test(p.cash==before and #p.bag==5,"atomic")
local value=0
for _,v in p.bag do if v.id==3 or v.id==4 then value+=v.price end end
act("batch",{3,4},time,true)
act("batch",{3,4},time,false)
test(p.cash==before+value and #p.bag==3,"exact bulk")
for _=1,110 do G.tick(p) end
act("take",1,time,true)
act("sell",1,time,true)
act("sell",1,time,false)
act("favorite",2,time,true)
act("sell",2,time,true)
act("dummy",1,time,true)
act("capacity",1,time,true)
test(p.capacity==2 and p.dummy==2,"upgrades")
act("carry",5,time,true)
act("batch",{5},time,false)
local raw=serde.encode("json",G.leave(1))
local restored=new(C,math.random).join(1,serde.decode("json",raw))
test(restored.hand==5 and C.carried(restored).id==5 and restored.cash==p.cash and restored.serial==p.serial and restored.bag[1].mult==p.bag[1].mult,"save")
local function route(C,legacy)
    -- Progress through actual purchases from a fresh profile. No balance edits.
    G=new(C,function() return 2 end)
    p=G.join(1)
    time,token=0,0
    local ticks,photos,training=0,0,0
    for cam=2,5 do
        local spec=C.cameras[cam]
        while p.cash<spec[2] do
            test(ticks<4800,"excessive grind")
            local i=photos+1
            spawn(i,27,1+photos%8)
            focus(i)
            local it=complete(i)
            photos+=1
            test(G.returnPet(1,it.id),"delivery")
            if legacy then
                if photos<=2 then test(place(G,1,1,it.id,photos,true),"placed")
                else act("stash",it.id,time,true) act("sell",it.id,time,true) end
            else
                -- Same worst dice, schedule and time limit, but actually use the new pen.
                if p.capacity<3 and p.cash>=C.pens[p.capacity][2] then act("capacity",1,time,true) end
                local slot=#p.pen+1
                if slot>C.pens[p.capacity][1] then
                    local weakest=p.pen[1]
                    for _,v in p.pen do if v.rate<weakest.rate then weakest=v end end
                    if it.rate>weakest.rate then
                        slot=1+(weakest.position.x+9)/6+4*(weakest.position.z+4)/7
                        act("take",weakest.id,time,true)
                        act("sell",weakest.id,time,true)
                    else
                        act("stash",it.id,time,true)
                        act("sell",it.id,time,true)
                    end
                end
                if p.hand then test(place(G,1,1,it.id,slot,true),"placed") end
            end
            time+=1

            for _=1,4 do G.tick(p) ticks+=1 end
        end
        test(C.zone(p)==1 and p.xp==0,"no credit before server scoring")
        act("camera",cam,time,true)
    end
    test(C.zone(p)==1 and C.range(p)==92 and p.cam==5,"cameras never unlock")
    act("train",1,time,false)
    G.drill(1,true)
    test(not G.track(1,"begin",-2,time+1,token+1,true),"foreign")
    test(not G.track(1,"begin",-1,time+1,token+1,false),"invalid sample")
    while C.zone(p)==1 do
        time+=1.2
        focus(-1) complete(-1)
        training+=1
        test(training<=160 and p.xp==10*training,"isolated training route")
    end
    G.drill(1,false)
    test(not G.track(1,"begin",-1,time+1,token+1,true),"not in practice")
    test(C.zone(p)==2 and C.range(p)==257 and training==160,"unlocked")
    print("Conservative route:",photos,"captures,",training,"drills,",ticks,"income ticks,",p.xp,"XP, cash",p.cash)
    act("collect",1,time,true)
    act("collect",1,time,false)
    act("quest",0,time,true)
    for id=101,103 do
        spawn(id,243,9)
        focus(id)
        local item=complete(id)
        test(G.returnPet(1,item.id),"yellow delivery")
        act("stash",item.id,time,true)
        test(#item.dice==4,"dice")
    end
    act("quest",0,time,true) act("quest",0,time,false)
    act("camera",1,time,true)
    test(C.zone(p)==2 and C.range(p)==257,"downgrade")
    act("camera",5,time,true)
    -- Endgame boundary tests, separate from the economy simulation.
    p.cash=3e7 p.xp=80000
    if not legacy then
        p.cash=0
        for i=6,#C.cameras do p.cash=C.adjust(p.cash,C.cameras[i][2]) end
        for i=p.capacity,#C.pens-1 do p.cash=C.adjust(p.cash,C.pens[i][2]) end
        for i=1,#C.dummy-1 do p.cash=C.adjust(p.cash,C.dummy[i][2]) end
    end
    for i=6,#C.cameras do act("camera",i,time,true) end
    for i=p.capacity+1,#C.pens do act("capacity",1,time,true) end
    for i=2,#C.dummy do act("dummy",1,time,true) end
    act("capacity",1,time,false) act("dummy",1,time,false)
    test(C.pens[p.capacity][1]==8,"max")
    if not legacy then test(p.cash==0,"exact purchases") end
    spawn(5000,405,16) focus(5000) local last=complete(5000)
    test(#last.dice==8 and last.rate==last.base*last.mult,"final camera")
end
route(require("./support/legacyEconomy")(C),true)
route(C,false)
print(checks,"checks passed")

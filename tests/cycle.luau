local C=require("../src/Catalog")
local new=require("../src/Game")
local serde=require("@lune/serde")
local checks=0
local function test(ok,msg) assert(ok,msg) checks+=1 end
local face=.1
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
    local start=time
    local dur=C.cameras[p.cam].focus
    while time+.08<start+dur do
        time+=.08
        test(G.track(1,"hold",id,time,token,true),"hold")
    end
    time=start+dur
    local ok,msg,photo=G.track(1,"finish",id,time,token,true)
    test(ok,msg)
    test(not G.track(1,"finish",id,time,token,true),"one shot")
    return photo
end
test(C.zone(p)==1 and p.cash==100 and C.range(p)==92,"initial")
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
test(one.tier==1 and one.rate==4,"base")
act("sell",0/0,time,false)
act("train",1,time,false)
act("train",2,time+1,false)
act("camera",5,time,false)
act("place",1,time,true)
act("sell",1,time,false)
act("batch",{1},time,false)
act("capacity",2,time,false)
act("all",0,time,false)
for i,n in {641,866,961,992,1000} do
    spawn(i+5) face=(n-.5)/1000
    focus(i+5)
    local it=complete(i+5)
    test(it.tier==i+1 and it.rate==it.base*it.mult and it.dice[1]==n,"tier")
end
act("favorite",2,time,true)
local before=p.cash
act("sell",2,time,false)
for _,ids in {{2,3},{3,3},{1,3},{3,99},{},{3,0/0}} do act("batch",ids,time,false) end
test(p.cash==before and #p.bag==5,"atomic")
local value=p.bag[2].price+p.bag[3].price
act("batch",{3,4},time,true)
act("batch",{3,4},time,false)
test(p.cash==before+value and #p.bag==3,"exact bulk")
act("take",1,time,true)
act("sell",1,time,true)
act("sell",1,time,false)
act("favorite",2,time,true)
act("sell",2,time,true)
act("dummy",1,time,true)
act("capacity",1,time,true)
test(p.capacity==2 and p.dummy==2,"upgrades")
local raw=serde.encode("json",G.leave(1))
local restored=new(C,math.random).join(1,serde.decode("json",raw))
test(restored.cash==p.cash and restored.serial==p.serial and restored.bag[1].mult==p.bag[1].mult,"save")
-- Progress through actual purchases from a fresh profile. No balance edits.
G=new(C,function() return .25 end)
p=G.join(1)
time,token=0,0
local ticks,photos,training=0,0,0
for cam=2,5 do
    local spec=C.cameras[cam]
    while p.xp<spec.xp or p.cash<spec[2] do
        test(ticks<900,"excessive grind")
        local i=photos+1
        spawn(i,27,1+photos%8)
        focus(i)
        local it=complete(i)
        photos+=1
        if photos<=2 then act("place",it.id,time,true) else act("sell",it.id,time,true) end
        time+=1
        if p.xp<spec.xp then act("train",1,time,true) training+=1 end
        for _=1,4 do G.tick(p) ticks+=1 end
    end
    test(C.zone(p)==1,"locked until purchase")
    act("camera",cam,time,true)
end
test(C.zone(p)==2 and C.range(p)>=243,"unlocked")
print("Conservative route:",photos,"captures,",training,"drills,",ticks,"income ticks,",p.xp,"XP, cash",p.cash)
act("collect",1,time,true)
act("collect",1,time,false)
act("quest",0,time,true)
for id=101,103 do
    spawn(id,243,9)
    focus(id)
    local item=complete(id)
    test(#item.dice==4,"dice")
end
act("quest",0,time,true) act("quest",0,time,false)
act("camera",1,time,true)
test(C.zone(p)==1 and C.range(p)==92,"downgrade")
act("camera",5,time,true)
-- Endgame boundary tests, separate from the economy simulation.
p.cash=1e7 p.xp=5000
for i=6,#C.cameras do act("camera",i,time,true) end
for i=2,#C.pens do act("capacity",1,time,true) end
for i=2,#C.dummy do act("dummy",1,time,true) end
act("capacity",1,time,false) act("dummy",1,time,false)
test(C.pens[p.capacity][1]==24,"max")
spawn(500,405,16) focus(500) local last=complete(500)
test(#last.dice==8 and last.rate==last.base*last.mult,"final camera")
print(checks,"checks passed")

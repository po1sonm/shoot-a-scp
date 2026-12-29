local C=require("../src/Catalog")
local new=require("../src/Game")
local G=new(C,function() return .95 end)
local serde=require("@lune/serde")
local passed=0
local function check(b,why) assert(b,why) passed+=1 end
local function act(op,id,t,ok,who)
    local result,msg,item=G.act(who or 1,op,id,t)
    check(result==ok,op.." "..tostring(msg))
    return item
end
for i=1,6 do
    local p=G.join(i)
    check(p.seat==i and p.cash==100 and p.cam==1 and p.owned["1"],"first join")
end
check(not G.join(7) and not G.join(1),"full")
local p=G.profiles[1]
local function spawn(i,kind,depth) G.live[i]={kind=kind,depth=depth,size=1,expires=99} end
spawn(7,1,92)
spawn(8,9,220)
spawn(9,2,93)
act("photo",9,0,false)
act("photo",8,0,false)
local item=act("photo",7,0,true)
act("photo",7,0,false,2)
act("sell",item.id,0,false,2)
act("train",1,.2,false)
act("train",1,1,false,2)
act("place",item.id,0,true)
act("sell",item.id,0,false)
act("all",0,0,false)
G.tick(p)
check(p.cash==100+item.rate and item.mut==3,"passive")
act("dummy",2,0,false)
act("capacity",1,0,false,2)
act("camera",4,0,false)
act("camera",-5,0,false)
act("sell",0/0,0,false)
act("dummy",1,0,true)
check(p.cash==40+item.rate,"exact")
act("quest",0,1,false)
for i=1,3 do act("train",1,i,true) end
check(p.xp==65 and C.zone(p)==2,"progress")
act("quest",0,3,true)
for i=1,3 do spawn(i,9,225) act("photo",i,3+i,true) end
act("quest",0,7,true)
act("quest",0,7,false)
local money=p.cash
act("camera",2,8,true)
act("camera",1,8,true)
act("camera",2,8,true)
act("capacity",1,8,true)
check(p.cash==money-200 and p.cam==2,"equip and upgrade")
local total=0
for _,v in p.bag do total+=v.price end
money=p.cash
act("sell",2,8,true)
act("sell",2,8,false)
act("all",0,8,true)
check(#p.pen==1 and p.cash==money+total,"bulk")
act("take",1,8,true)
act("collect",1,8,false)
for i=1,8 do spawn(i,i,80) act("photo",i,8+i,true) end
act("collect",1,17,true)
act("collect",1,17,false)
for i=1,4 do act("place",4+i,17,true) end
act("place",9,17,false)
spawn(88,3,15) act("photo",88,100,false)
local json=serde.encode("json",G.leave(1))
check(G.join(7).seat==1,"reuse")
local fresh=new(C,math.random)
fresh.join(9)
local q=fresh.join(1,serde.decode("json",json))
check(q.seat==2 and q.xp==p.xp and q.cash==p.cash and q.quest==2 and q.owned["2"] and q.claimed["1"] and C.income(q)==C.income(p) and #q.bag==#p.bag,"reconnect")
print(passed,"checks passed")

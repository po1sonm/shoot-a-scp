local place=require("./place")
local C=require("../src/Catalog")
local G=require("../src/Game")(C,function() return .5 end)
local n=0
local function check(ok) assert(ok,tostring(n)) n+=1 end
for i=1,6 do check(G.join(i).seat==i) end
check(not G.join(7))
for round=1,60 do
    local t=round*3
    G.live[round]={kind=1,size=1,depth=27,expires=t+2}
    for uid=1,6 do
        check(G.track(uid,"begin",round,t,round,true))
        for step=1,11 do check(G.track(uid,"hold",round,t+step*.1,round,true)) end
    end
    for offset=0,5 do
        local uid=(round-1+offset)%6+1
        local ok=G.track(uid,"finish",round,t+1.15,round,true)
        check(ok==(offset==0))
        if ok then
            local item=G.profiles[uid].hand
            check(G.returnPet(uid,item))
            check(not place(G,uid,uid%6+1,item,1,true))
            check(G.act(uid,"stash",item,t+1.6))
        end
        check(not G.act(uid,"train",uid%6+1,t+1.7))
        check(not G.act(uid,"capacity",uid%6+1,t+1.8))
    end
end
for i=1,6 do
    local p=G.profiles[i]
    check(#p.bag==10 and p.xp==0)
    check(G.act(i,"carry",1,200))
    check(place(G,i,i,1,1,true))
    check(G.act(i,"batch",{2,3,4},201))
    check(not G.act(i,"batch",{2,3,4},202))
    local ticks=math.ceil((C.cameras[2][2]-p.cash)/C.income(p))
    for _=1,ticks do G.tick(p) end
    check(G.act(i,"camera",2,203+ticks))
    local before=p.cash
    G.tick(p)
    check(p.cash==before+p.pen[1].rate)
end
for i=1,6 do
    local seat=G.leave(i).seat
    local p=G.join(i+20)
    check(p.seat==seat and #p.bag==0 and p.cash==30)
end
print(n,"checks passed, six simulated players and sixty contested subjects")

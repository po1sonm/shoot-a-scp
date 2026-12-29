local C=require("../src/Catalog")
local G=require("../src/Game")(C,function() return .5 end)
local count=0
local function test(ok)
    assert(ok,"failed at "..count)
    count+=1
end
for i=1,6 do test(G.join(i).seat==i) end
test(G.join(7)==nil)
for round=1,60 do
    local id=round
    local first=(round-1)%6+1
    G.live[id]={depth=27,expires=round+1,size=1,kind=1}
    for shift=0,5 do
        local uid=(first-1+shift)%6+1
        local ok=G.act(uid,"photo",id,round)
        test(ok==(shift==0))
        test(not G.act(uid,"train",uid%6+1,round))
        test(not G.act(uid,"capacity",uid%6+1,round))
    end
end
for i=1,6 do
    local p=G.profiles[i]
    test(#p.bag==10 and p.xp==50)
    test(G.act(i,"place",1,62))
    test(G.act(i,"sell",2,63))
    test(not G.act(i,"sell",2,64))
    test(G.act(i,"camera",2,65))
    test(p.cam==2 and #p.pen==1)
    local before=p.cash
    G.tick(p)
    test(p.cash==before+p.pen[1].rate)
end
for i=1,6 do
    local seat=G.leave(i).seat
    test(G.join(i+20).seat==seat)
    test(#G.profiles[i+20].bag==0 and G.profiles[i+20].cash==100)
end
print(count,"assertions passed, six simulated players, sixty contested targets")

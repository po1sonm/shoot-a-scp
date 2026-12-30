-- Deterministic server/visual contract, no real commerce or DataStore.
local C=require("../src/Catalog")
local cfg=table.clone(require("../src/DailyConfig"))
local new=require("../src/DailyRewards")
local product=require("../src/DailyProduct")
local G=require("../src/Game")(C,math.random)
local serde=require("@lune/serde")
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local view=compiler.load(fs.readFile("src/DailyWheel.luau"),{environment={Color3=require("@lune/roblox").Color3},injectGlobals=true})()
local t,roll,draws=1900000000,1,0
local function clock() return t end
local function draw(a,b) assert(a==1 and b==100) draws+=1 return roll end
local D=new(C,cfg,clock,draw)
local p=G.join(7)
local offer=D.preview(p)
assert(offer.nextFree==0 and offer.revision==0)
local counts=table.create(8,0)
for i=1,100 do
    local prize=D.choose(offer.sectors,i)
    counts[prize.index]+=1
    assert(prize.cash>0 or prize.xp>0)
    assert(prize.cash<C.cameras[2][2] and prize.xp<C.skill[2][1])
    for _,reduce in {false,true} do
        local rotation=view.goal(prize.index,reduce)
        assert((rotation+45*(prize.index-1))%360==0)
        assert(view.ease(0)==0 and view.ease(1)==1)
        for k=1,90 do assert(view.ease(k/90)>=view.ease((k-1)/90)) end
    end
end
for i,n in {30,22,18,12,8,5,4,1} do assert(n==counts[i]) end
local saved
local function write(id,profile)
    assert(id==7)
    saved=serde.encode("json",profile)
end
local free=D.stage(p,"free",0)
assert(free.result.cash==20 and free.nextFree==t+86400)
assert(not D.stage(p,"free",0) and not D.stage(p,"reset") and draws==1)
local cash=p.cash
assert(not pcall(D.write,function() error("outage") end,7,p,false))
assert(p.cash==cash and D.pending(p) and not D.stage(p,"free",0))
D.write(function(id,copy)
    write(id,copy)
    p.cash+=2 -- overlapping income
    assert(not D.stage(p,"free",0))
end,7,p,false)
assert(p.cash==cash+22 and not D.pending(p))
D.write(write,7,p,true)
G.leave(7)
p=G.join(7,serde.decode("json",saved))
D=new(C,cfg,clock,draw)
assert(p.daily.last.index==1 and p.cash==cash+22 and not D.stage(p,"free",1))
t+=86399
assert(not D.stage(p,"free",1))
t+=1
assert(not D.stage(p,"free",0))
roll=100
assert(D.stage(p,"free",1).result.xp==30)
D.write(write,7,p,false)
t+=7*86400
assert(D.stage(p,"free",2).nextFree==t+86400)
D.write(write,7,p,false)
assert(not D.stage(p,"free",3) and p.xp==60)
local expires=p.daily.nextFree
local before=p.cash
for i=1,4 do assert(D.test(p).test and p.cash==before and p.daily.nextFree==expires) end
D.stage(p,"reset")
D.write(write,7,p,false)
assert(p.daily.nextFree==0 and p.cash==before and not D.stage(p,"free",3))
for i=1,#C.cameras do
    p.owned[tostring(i)]=true
    p.dummy=math.min(i,#C.dummy)
    local max=D.preview(p).sectors[8]
    assert(max.cash<=cfg.coinCap and max.xp<=cfg.xpCap)
    if C.cameras[i+1] then assert(max.cash<C.cameras[i+1][2]) end
    print(i,max.cash,max.xp)
end
p.cash="9876543211234567890123456789"
local rich=D.stage(p,"free",4)
D.write(write,7,p,false)
assert(p.cash=="9876543211234567890123976789" and rich.result.xp==390)
local pl={UserId=7}
local policy={}
local function commit(_,profile,mode,rev,id,quote)
    local grant=D.stage(profile,mode,rev,id,quote)
    if grant then D.write(write,7,profile,false) end
    return grant
end
local receipt={PlayerId=7,ProductId=42,PurchaseId="test-only"}
local off=product(cfg.paid,D,policy,G.profiles,commit)
assert(not off.offer(pl) and not off.process(pl,receipt))
cfg.paid={enabled=true,approvedPrice=1,productId=42} -- test double only
local mock=product(cfg.paid,D,policy,G.profiles,commit)
for _,answer in {"error","unknown","restricted","ok"} do
    function policy:GetPolicyInfoForPlayerAsync()
        if answer=="error" then error("offline") end
        if answer=="unknown" then return {} end
        return {ArePaidRandomItemsRestricted=answer=="restricted"}
    end
    local quote=mock.prepare(pl)
    if answer=="ok" then assert(quote and mock.canPrompt(pl) and not mock.prepare(pl))
    else assert(not quote and not mock.process(pl,receipt)) end
end
local deadline,oldXP=p.daily.nextFree,p.xp
local good=policy.GetPolicyInfoForPlayerAsync
policy.GetPolicyInfoForPlayerAsync=function() return {ArePaidRandomItemsRestricted=true} end
assert(not mock.canPrompt(pl) and not mock.process(pl,receipt) and p.xp==oldXP)
policy.GetPolicyInfoForPlayerAsync=good
assert(not mock.process({UserId=8},receipt))
assert(mock.process(pl,receipt) and p.xp==oldXP+390 and p.daily.nextFree==deadline)
G.leave(7)
p=G.join(7,serde.decode("json",saved))
assert(mock.process(pl,receipt) and p.xp==oldXP+390 and p.daily.nextFree==deadline)
print("PASS: odds, angles, progression, expiry, retry, rejoin, replay, policy and mock receipts")

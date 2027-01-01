-- Deterministic server/visual contract, no real commerce or DataStore.
local C=require("../src/Catalog")
local cfg=table.clone(require("../src/DailyConfig"))
local new=require("../src/DailyRewards")
local product=require("../src/DailyProduct")
local G=require("../src/Game")(C,math.random)
local serde=require("@lune/serde")
local fs=require("@lune/fs")
local compiler=require("@lune/luau")
local view=compiler.load(fs.readFile("src/DailyWheel.luau"),{environment={Color3=require("@lune/roblox").Color3,script={Parent={Catalog=C}},require=function(module) assert(module==C) return C end},injectGlobals=true})()
local t,roll,draws=1900000000,1,0
local function clock() return t end
local function draw(a,b) assert(a==1 and b==100) draws+=1 return roll end
local D=new(C,cfg,clock,draw)
local p=G.join(7)
local offer=D.preview(p)
assert(offer.nextFree==0 and offer.revision==0)
-- Opening and polling the wheel, including after the former 12-second delay,
-- must leave the entire profile untouched and never draw a reward.
local initial=serde.encode("json",p)
local startedAt=t
for _,elapsed in {0,4,8,12,16,30} do
    t=startedAt+elapsed
    local preview=D.preview(p)
    assert(not preview.result and not preview.pending and preview.nextFree==0)
    assert(serde.encode("json",p)==initial and draws==0)
end
t=startedAt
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
-- Grant each sector at different levels and incomes, including a player one XP
-- from the next level and a max-level player. Expectations are independent of cfg.
local function lenses(count)
    local owned={}
    for i=1,count do owned[tostring(i)]=true end
    return owned
end
-- Explicit purchase chains for the original uncapped fixtures. Test the ceiling separately.
local cases={
    {xp=0,pen={},cash={10,0,30,0,100,0,40,120},rewardXP={0,1,0,3,0,6,2,7}},
    {xp=219,pen={{rate=7},{rate=11}},cash={180,0,540,0,1800,0,720,2160},rewardXP={0,5,0,13,0,27,9,32}},
    {xp=1600,pen={{rate=100},{rate=42}},cash={1420,0,4260,0,14200,0,5680,17040},rewardXP={0,66,0,154,0,330,110,396}},
    {xp=90000,pen={{rate=2500}},cash={25000,0,75000,0,250000,0,100000,300000},rewardXP={0,1230,0,2870,0,6150,2050,7380}},
}
for _,case in ipairs(cases) do
    for i,ticket in ipairs({1,31,53,71,83,91,96,100}) do
        local profile={cash=30,xp=case.xp,pen=case.pen,owned=lenses(if case.xp==0 then 1 elseif case.xp<1600 then 2 elseif case.xp<80000 then 3 else 5)}
        local wheel=new(C,cfg,clock,function() return ticket end)
        local preview=wheel.preview(profile).sectors[i]
        assert(preview.cash==case.cash[i] and preview.xp==case.rewardXP[i],("preview sector %d at XP %d"):format(i,case.xp))
        local staged=assert(wheel.stage(profile,"free",0))
        assert(staged.result.index==i and staged.result.cash==preview.cash and staged.result.xp==preview.xp)
        wheel.write(function(_,snapshot)
            assert(snapshot.cash==30+case.cash[i] and snapshot.xp==case.xp+case.rewardXP[i])
        end,7,profile,false)
        assert(profile.cash==30+case.cash[i] and profile.xp==case.xp+case.rewardXP[i])
    end
end
-- Class bonuses are passive pen income only, not a second boost to wheel prizes.
-- Same eight actual embedded-sector payouts as the pre-class case above.
for _,rank in {"C","B","A","S"} do
    local profile={cash=30,xp=219,owned=lenses(2),pen={{rate=7,quality={rank=rank}},{rate=11,quality={rank=rank}}}}
    assert(C.baseIncome(profile)==18)
    if rank~="C" then assert(C.income(profile)>C.baseIncome(profile)) end
    local wheel=new(C,cfg,clock,function() return 100 end)
    for i,sector in wheel.preview(profile).sectors do
        assert(sector.cash==cases[2].cash[i] and sector.xp==cases[2].rewardXP[i],"class boosted wheel sector "..rank.."/"..i)
    end
end
print("PASS: identical daily cash/XP sector amounts for C/B/A/S at equal base income")
assert(view.amount({cash="1750000000000000000000000",xp=5})=="+$1.75Sp  +5 XP")
assert(view.amount({cash=720,xp=9})=="+$720  +9 XP")
assert(view.amount({cash=0,xp=13})=="+13 XP")
assert(view.amount({cash=180,xp=0})=="+$180")

local wheel=new(C,cfg,clock,function() return 100 end)
local changing={owned=lenses(2),cash=30,xp=39,pen={{rate=3}}}
local preview=wheel.preview(changing).sectors[8]
assert(preview.cash==360 and preview.xp==7)
changing.xp=40
changing.pen={{rate=12}}
local priced=assert(wheel.stage(changing,"free",0))
assert(priced.result.cash==1440 and priced.result.xp==32)
changing.xp=220
changing.pen={{rate=50}}
assert(not pcall(wheel.write,function() error("outage") end,7,changing,false))
assert(wheel.pending(changing) and changing.cash==30 and changing.xp==220)
wheel.write(function(_,snapshot)
    assert(snapshot.daily.last.cash==1440 and snapshot.daily.last.xp==32)
end,7,changing,false)
assert(changing.cash==1470 and changing.xp==252)
assert(wheel.preview(changing).sectors[8].cash==6000 and wheel.preview(changing).sectors[8].xp==77)

local saved
local function write(id,profile)
    assert(id==7)
    saved=serde.encode("json",profile)
end
local free=D.stage(p,"free",0)
assert(free.result.cash==10 and free.nextFree==t+86400)
assert(not D.stage(p,"free",0) and not D.stage(p,"reset") and draws==1)
local cash=p.cash
assert(not pcall(D.write,function() error("outage") end,7,p,false))
assert(p.cash==cash and D.pending(p) and not D.stage(p,"free",0))
D.write(function(id,copy)
    write(id,copy)
    p.cash+=2 -- overlapping income
    assert(not D.stage(p,"free",0))
end,7,p,false)
assert(p.cash==cash+12 and not D.pending(p))
D.write(write,7,p,true)
G.leave(7)
p=G.join(7,serde.decode("json",saved))
D=new(C,cfg,clock,draw)
assert(p.daily.last.index==1 and p.cash==cash+12 and not D.stage(p,"free",1))
t+=86399
assert(not D.stage(p,"free",1))
t+=1
assert(not D.stage(p,"free",0))
roll=100
assert(D.stage(p,"free",1).result.xp==7)
D.write(write,7,p,false)
t+=7*86400
assert(D.stage(p,"free",2).nextFree==t+86400)
D.write(write,7,p,false)
assert(not D.stage(p,"free",3) and p.xp==14)
local expires=p.daily.nextFree
local before=p.cash
local beforeXP,beforeIncome=p.xp,C.income(p)
for i=1,4 do
    assert(D.test(p).test and p.cash==before and p.xp==beforeXP and C.income(p)==beforeIncome and p.daily.nextFree==expires)
end
D.stage(p,"reset")
D.write(write,7,p,false)
assert(p.daily.nextFree==0 and p.cash==before and not D.stage(p,"free",3))
p.cash="9876543211234567890123456789"
p.xp=80000
p.pen={{rate=7},{rate=11}}
assert(D.preview(p).sectors[8].cash==600)
p.owned=lenses(2)
local rich=D.stage(p,"free",4)
D.write(write,7,p,false)
assert(p.cash=="9876543211234567890123458949" and rich.result.xp==7380)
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
local paidCash=C.adjust(p.cash,2160)
p.pen={{rate=90}}
assert(D.preview(p).sectors[8].cash==10800)
local good=policy.GetPolicyInfoForPlayerAsync
policy.GetPolicyInfoForPlayerAsync=function() return {ArePaidRandomItemsRestricted=true} end
assert(not mock.canPrompt(pl) and not mock.process(pl,receipt) and p.xp==oldXP)
policy.GetPolicyInfoForPlayerAsync=good
assert(not mock.process({UserId=8},receipt))
assert(mock.process(pl,receipt) and p.cash==paidCash and p.xp==oldXP+7380 and p.daily.nextFree==deadline)
G.leave(7)
p=G.join(7,serde.decode("json",saved))
assert(mock.process(pl,receipt) and p.cash==paidCash and p.xp==oldXP+7380 and p.daily.nextFree==deadline)
print("PASS: odds, angles, progression, expiry, retry, rejoin, replay, policy and mock receipts")

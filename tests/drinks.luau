local C=require("../src/Catalog")
local cfg=require("../src/DrinkConfig")
local new=require("../src/Game")
local daily=require("../src/DailyRewards")(C,require("../src/DailyConfig"),os.time,math.random)
local serde=require("@lune/serde")
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local map=rb.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local machine=map.Workspace.Patrol.SCP294
local cups=map.ReplicatedStorage.DrinkCups
assert(map.ReplicatedStorage.DrinkView.Source:find("badge.AnchorPoint=Vector2.new(1,.5) badge.Position=UDim2.new(1,-16,.5,0)",1,true),"buff HUD must be anchored right-middle")
-- A cup is Y-up on the dispenser tray and must keep that axis in the hand.
local source=map.ServerScriptService.DrinkService.Source
local gx,gy,gz=source:match("tool%.Grip=CFrame%.new%(([%d%.%-]+),([%d%.%-]+),([%d%.%-]+)%)\r?\n")
assert(gx and gy and gz,"resting cup grip must have no rotation")
local rest=rb.CFrame.new(tonumber(gx),tonumber(gy),tonumber(gz))
assert(rest.UpVector:Dot(rb.Vector3.new(0,1,0))>.999)
assert(source:find("tool.Grip=grip*CFrame.Angles(-.86*lift,0,0)",1,true) and source:find("tool.Grip=grip",1,true),"sip must tilt and restore grip")
assert(#cups:GetChildren()==3 and machine.Body.CanCollide)
local wall=map.Workspace.Patrol.Landscape.SafeZoneMonolithicPerimeter.EntryEast.Span_004.WallPanel
local gap=machine.Cabinet.CFrame.Z-machine.Cabinet.Size.Z/2-(wall.CFrame.Z+wall.Size.Z/2)
assert(math.abs(gap-.014)<.001 and machine.Cabinet.CFrame.X>map.Workspace.Patrol.Market.Seller.CFrame.X)
for _,s in map:GetDescendants() do
    if s:IsA("LuaSourceContainer") then
        assert(not s.Source:find("QA294") and not s.Source:find("p.cash=1100000"))
    end
end
assert(cfg.price==50000 and cfg.unlock==1000000 and cfg.duration==300 and cfg.cooldown==3600)
for i,v in cfg.items do
    assert(cups[v.model]:IsA("MeshPart") and v.weight==1)
    local draws=0
    local transact=require("../src/DrinkOrder")(C,cfg,function(a,b)
        assert(a==1 and b==3)
        draws+=1
        return i
    end)
    local G=new(C,function() return 3 end)
    local p=G.join(41)
    local stranger=G.join(42)
    local function rejoin()
        local snapshot=serde.decode("json",serde.encode("json",G.leave(41)))
        p=G.join(41,snapshot)
    end
    local start=os.time()
    assert(not transact(p,"unlock",0,start,2))
    p.cash=1100000
    assert(not transact(p,"unlock",0,start,20))
    assert(transact(p,"unlock",0,start,2) and p.cash==100000)
    assert(not transact(p,"unlock",0,start,2))
    stranger.cash=1100000
    assert(not transact(stranger,"buy",0,start,2))
    assert(not transact(stranger,"take",2,start,2))
    assert(not transact(p,"buy",1,start,20))
    p.cash=49999
    assert(not transact(p,"buy",1,start,2) and draws==0)
    p.cash=100000
    assert(transact(p,"buy",1,start,2) and p.cash==50000)
    assert(not transact(p,"buy",1,start,2))
    rejoin()
    assert(p.coffee.order.item==i and p.coffee.order.readyAt==start+4)
    assert(not transact(p,"take",2,start+3.99,2))
    assert(not transact(p,"buy",2,start+6,2))
    assert(not transact(p,"take",2,start+7,15))
    assert(transact(p,"take",2,start+7,2))
    rejoin()
    assert(not transact(p,"take",2,start+9,1))
    assert(not transact(p,"buy",3,start+5000,1))
    assert(not p.coffee.expires and not p.coffee.nextAt and p.coffee.order.held)
    assert(not transact(p,"consume",3,start+10,0,999))
    local stamp=start+10
    assert(transact(p,"consume",3,stamp,0,2))
    assert(not transact(p,"consume",3,stamp,0,2))
    rejoin()
    assert(not p.coffee.order and p.coffee.expires==stamp+300 and p.coffee.nextAt==stamp+3600)
    assert(C.drinkFactor(p,v.key,stamp+299.99)==1.5 and C.drinkFactor(p,v.key,stamp+300)==1)
    -- Admin adapter uses these transitions only after its actor-bound authorization.
    local cleared=table.clone(p)
    local reset=table.clone(p)
    local cash0=p.cash
    assert(transact(cleared,"drinkClear",4,stamp+1,0))
    assert(cleared.cash==cash0 and cleared.coffee.unlocked and not cleared.coffee.effect and not cleared.coffee.factor and not cleared.coffee.expires)
    assert(cleared.coffee.nextAt==stamp+3600 and C.drinkFactor(cleared,v.key,stamp+1)==1 and cleared.coffee.revision==5)
    assert(not transact(cleared,"drinkClear",5,stamp+1,0) and not transact(cleared,"buy",5,stamp+2,1))
    assert(transact(reset,"drinkReset",4,stamp+1,0))
    assert(reset.cash==cash0 and reset.coffee.unlocked and not reset.coffee.nextAt and reset.coffee.effect==v.key)
    assert(reset.coffee.expires==stamp+300 and C.drinkFactor(reset,v.key,stamp+1)==1.5 and reset.coffee.revision==5)
    assert(not transact(reset,"drinkReset",4,stamp+1,0))
    local withOrder=table.clone(p)
    withOrder.coffee=table.clone(p.coffee)
    local orderBefore={id=42,item=i,held=true,paidAt=start,readyAt=start+4}
    withOrder.coffee.order=orderBefore
    assert(transact(withOrder,"drinkReset",4,stamp+1,0) and withOrder.coffee.order==orderBefore)
    assert(transact(withOrder,"drinkClear",5,stamp+2,0) and withOrder.coffee.order==orderBefore)
    assert(withOrder.cash==cash0 and not transact(withOrder,"buy",6,stamp+3,1))
    assert(not transact(stranger,"drinkReset",0,stamp+1,0) and not transact(stranger,"drinkClear",0,stamp+1,0))
    assert(p.coffee.effect==v.key and p.coffee.nextAt==stamp+3600 and p.coffee.revision==4)
    assert(not transact(p,"buy",4,stamp+3599.99,1) and draws==1)
    local function focus(id,token)
        local at=token*5
        assert(G.track(41,"begin",id,at,token,true))
        for j=1,11 do assert(G.track(41,"hold",id,at+j*.1,token,true)) end
        local ok,err,item=G.track(41,"finish",id,at+1.16,token,true)
        assert(ok,err)
        return item
    end
    G.drill(41,true)
    focus(-p.seat,1)
    assert(p.xp==(i==2 and 15 or 10))
    local function xp(q) return daily.preview(q).sectors[4].xp end
    local normal=xp(stranger)
    assert(xp(p)==(i==2 and math.round(normal*1.5) or normal))
    G.drill(41,false)
    local old=p.xp
    G.live[3]={depth=27,kind=2,size=1,expires=100}
    local item=focus(3,2)
    assert(item.mult==(i==3 and 4.5 or 3) and item.dice[1]==3 and item.tier==3)
    assert(p.xp==old and p.cash==50000 and C.income(p)==0 and #p.bag==1)
    p.pen={{rate=7}}
    G.tick(p) G.tick(p)
    assert(p.cash==50000+(i==1 and 21 or 14))
    p.coffee.expires=start-1
    assert(C.income(p)==7 and xp(p)==normal and C.drinkFactor(p,"luck")==1)
    assert(transact(p,"buy",4,stamp+3600,1) and draws==2)
    print("PASS",v.key,"rejoin, single order, price, expiry, cooldown, capture, training, wheel and ticks")
end

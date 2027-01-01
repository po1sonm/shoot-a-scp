local r=require("@lune/roblox")
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local C=require("../src/Catalog")
local G=require("../src/Game")(C,function() return 1 end)
local p=G.join(7)
p.quest=1
local cash=p.cash
local map=r.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local w=map.Workspace.Patrol.Landscape
local sector=w.SectorThree
assert(#C.sectors==4 and #C.zones==2 and #C.skill==10 and #C.species==16)
assert(serde.encode("json",C.eventPool(2,{}))==serde.encode("json",C.eventPool(3,{})))
for i,d in {459,513,567,621} do
    local threshold=80000+41000*i
    p.xp=threshold-1
    assert(C.range(p)<d and C.nextRange(p)[1]==threshold)
    G.live[i]={depth=d,sector=3,kind=9,size=1,expires=1000}
    assert(not G.track(7,"begin",i,i*10,2*i-1,true))
    p.xp=threshold
    assert(C.range(p)==d and C.zone(p)==3 and C.level(p)==10)
    local start=i*10+1
    assert(G.track(7,"begin",i,start,2*i,true))
    local duration=C.cameras[1].focus
    for j=1,math.ceil(duration*10)-1 do assert(G.track(7,"hold",i,start+j/10,2*i,true)) end
    local ok,reason,item=G.track(7,"finish",i,start+duration,2*i,true)
    assert(ok and p.score==0 and p.cash==cash and p.xp==threshold,reason)
    assert(G.returnPet(7,item.id))
    assert(G.act(7,"stash",item.id,start+4))
end
assert(C.nextRange(p)[2]==675 and not G.act(7,"collect",3,60))
assert(w.End.CFrame.Z==-870 and not w.SectorTwo:FindFirstChild("EndFacing"))
assert(sector.Foundation.Size==r.Vector3.new(96,sector.Foundation.Size.Y,216))
local count,physical,vessels,garage=0,0,0,0
for _,o in sector:GetDescendants() do
    if o:IsA("BasePart") then
        if o.CanCollide then
            physical+=1
            assert(o.Name=="Foundation" or o.Name=="Boundary")
        else assert(not o.CanQuery and not o.CanTouch,o.Name) end
        if o.Name=="Vessel" then vessels+=1 end
        if o.Name=="Head" then assert(math.abs(o.CFrame.Y+o.Size.Y/2-41.76)<.001) end
        if not o:IsDescendantOf(w.SectorFour.EndFacing) and not o:IsDescendantOf(sector.Deck)
            and not o:IsDescendantOf(sector.Portals) and o.Name~="Foundation" then
            local cf=o.CFrame
            local width=math.abs(cf.XVector.X)*o.Size.X+math.abs(cf.YVector.X)*o.Size.Y+math.abs(cf.ZVector.X)*o.Size.Z
            assert(math.abs(cf.X)-width/2>=47.999,o:GetFullName())
        end
    end
end
for _,portal in sector.Portals:GetChildren() do
    local g=portal.Gate
    local id=g:GetAttribute("Facade")
    local a,b=w.SectorTwo[id],sector[id]
    assert(a~=b and a:GetAttribute("Depth")+216==b:GetAttribute("Depth"))
    assert(b:GetAttribute("Depth")==-g.CFrame.Z and b:GetAttribute("Side")==math.sign(g.CFrame.X))
    assert(a:GetAttribute("Garage")==b:GetAttribute("Garage"))
    if b:GetAttribute("Garage") then garage+=1 assert(b.Shutter.PrimaryPart) else assert(b.Left.PrimaryPart and b.Right.PrimaryPart) end
    count+=1
end
assert(count==8 and garage==4 and physical==3 and vessels==16)
local file=require("@lune/process").args[1]
if file then
    local base=r.deserializePlace(fs.readFile(file))
    local land=base.Workspace.Patrol.Landscape
    for _,obj in land:GetChildren() do
        if obj.Name=="Foundation" and obj.CFrame.Z==-324 then
            assert(obj.Size==sector.Foundation.Size and obj.CFrame.Position+r.Vector3.new(0,0,-216)==sector.Foundation.CFrame.Position)
        end
    end
    require("../sector-three-build")(land)
    require("../sector-four-build")(land)
    assert(r.serializeModel({base.Workspace})==r.serializeModel({map.Workspace}),"unrelated workspace edits")
    for _,n in {"AdminCore","AdminService","Profiles","DailyRewards","Evasion","Sight","Staff"} do
        assert(map:FindFirstChild(n,true).Source==base:FindFirstChild(n,true).Source,n)
    end
end
print("PASS: range steps, access and captures, shared odds, rewards, isolated exits, clearance, colliders and doors")
-- Scheduled events use the physical sector. The collection species remains from Sector 02.
local config=require("../src/AnomalyConfig")
local feed=require("../src/AnomalyFeed")
local service=require("../src/AnomalyService")(C,config,0,function(low,high)
    if low==1 and high==3 then return 3 end
    return low
end,feed.zoneAt)
local now=service.nextAt
assert(service:advance(now,{p}) and service.state.location==3)
now=service.nextAt
assert(service:advance(now,{p}) and service:active(3,now) and not service:active(2,now))
local function total(id)
    local tickets
    service:spawnKind(id,function(low,high) tickets=high return low end,now)
    return tickets
end
assert(total(2)*100==C.eventPool(2,{}).total and total(3)==service.pool.total)
local it=p.bag[#p.bag]
p.hand=it.id
assert(service:reward(p,it,it.id,-557,now,3)==it.rate*service.state.rewardSeconds)
assert(service:reward(p,it,it.id,-557,now,3)==0)
assert(feed.zoneAt(-431.99,C.length)==2 and feed.zoneAt(-432,C.length)==3)
print("PASS: scheduled lab event, location-specific rolls, one award per shot")

local r=require("@lune/roblox")
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local map=r.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local w=map.Workspace.Patrol.Landscape
local four=w.SectorFour
local three=w.SectorThree
local delta=r.Vector3.new(0,0,-216)
assert(w.End.CFrame.Z==-870 and four.EndFacing and not three:FindFirstChild("EndFacing"))
assert(four.Foundation.Size==three.Foundation.Size and four.Foundation.CFrame==three.Foundation.CFrame+delta)
for _,n in {"East","West"} do
    assert(four[n].Boundary.CFrame==three[n].Boundary.CFrame+delta)
    assert(four[n].Boundary.Size==three[n].Boundary.Size)
end
local hits,signs,warnings,tiles=0,0,0,0
for _,o in four:GetDescendants() do
    if o:IsA("BasePart") then
        if o.CanCollide then
            assert(o.Name=="Foundation" or o.Name=="Boundary")
            hits+=1
        else assert(not o.CanQuery and not o.CanTouch) end
        local f=o.CFrame
        local h=(f.XVector:Abs()*o.Size.X+f.YVector:Abs()*o.Size.Y+f.ZVector:Abs()*o.Size.Z)*.5
        if o:IsDescendantOf(four.Deck) then
            assert(f.Y+h.Y<=.0001)
            if o.Name=="Tread" then tiles+=1 end
        elseif o.Name~="Foundation" and not o:IsDescendantOf(four.Portals) and not o:IsDescendantOf(four.EndFacing) then
            assert(math.abs(f.X)-h.X>=47.999,o:GetFullName())
            assert(f.Z+h.Z<=-647.999 and f.Z-h.Z>=-864.001,o:GetFullName())
        end
        if o.Name=="Head" then assert(math.abs(f.Y+h.Y-41.76)<.001) end
        if o.Name=="Status" then signs+=1 end
        if o.Name=="WarningIcon" then warnings+=1 end
    end
end
assert(hits==3 and signs==8 and warnings==2 and tiles==144)
for _,o in four.Portals:GetChildren() do
    local id=o.Gate:GetAttribute("Facade")
    assert(four[id]:GetAttribute("Depth")==three[id]:GetAttribute("Depth")+216)
    assert(four[id]:GetAttribute("Garage")==three[id]:GetAttribute("Garage"))
    assert(four[id]:GetAttribute("Side")==three[id]:GetAttribute("Side"))
end
local base=require("@lune/process").args[1]
if base then
    local old=r.deserializePlace(fs.readFile(base))
    local land=old.Workspace.Patrol.Landscape
    land.SectorThree.EndFacing:Destroy()
    land.End.CFrame+=delta
    local restored=map.Workspace:Clone()
    restored.Patrol.Landscape.SectorFour:Destroy()
    assert(r.serializeModel({old.Workspace})==r.serializeModel({restored}),"unrelated workspace edits")
    assert(r.serializeModel({old.Lighting})==r.serializeModel({map.Lighting}))
    assert(r.serializeModel({old.ReplicatedStorage.Specimens})==r.serializeModel({map.ReplicatedStorage.Specimens}))
end
local scripts=0
for _,o in map:GetDescendants() do
    if o:IsA("LuaSourceContainer") then
        local ext=o:IsA("LocalScript") and ".client" or o:IsA("Script") and ".server" or ""
        local function norm(s) return (s:gsub("^\239\187\191",""):gsub("\r",""):gsub("%s+$","")) end
        assert(norm(o.Source)==norm(fs.readFile("src/"..o.Name..ext..".luau")),o.Name)
        scripts+=1
    end
end
assert(scripts==64 and map.ReplicatedStorage.EventHorizon:IsA("ModuleScript"))
local C=require("../src/Catalog")
local G=require("../src/Game")(C,function() return 1 end)
local p=G.join(7)
assert(serde.encode("json",C.eventPool(3,{}))==serde.encode("json",C.eventPool(4,{})))
for i,d in {675,729,783,837} do
    local xp=80000+41000*(i+4)
    p.xp=xp-1
    G.live[i]={depth=d,kind=9,sector=4,start=0,expires=1000,size=1}
    assert(C.range(p)<d and C.nextRange(p)[1]==xp)
    assert(not G.track(7,"begin",i,i*10,2*i-1,true))
    p.xp=xp
    assert(C.zone(p)==4 and C.range(p)==d and C.level(p)==10)
    local low,hi=C.comfort(p,4)
    assert(hi>low)
    local t=i*10+1
    assert(G.track(7,"begin",i,t,2*i,true))
    local duration=C.cameras[1].focus
    for j=1,math.ceil(duration*10)-1 do assert(G.track(7,"hold",i,t+j/10,2*i,true)) end
    local ok,reason,item=G.track(7,"finish",i,t+duration,2*i,true)
    assert(ok and p.xp==xp,reason)
    assert(G.returnPet(7,item.id) and G.act(7,"stash",item.id,t+4))
end
assert(not C.nextRange(p))
local feed=require("../src/AnomalyFeed")
local service=require("../src/AnomalyService")(C,require("../src/AnomalyConfig"),0,function(lo,hi)
    return if lo==1 and hi==4 then 4 else lo
end,feed.zoneAt)
assert(service:advance(service.nextAt,{p}))
local now=service.nextAt
assert(service:advance(now,{p}) and service:active(4,now) and not service:active(3,now))
assert(feed.zoneAt(-648,C.length)==4 and feed.zoneAt(-647.999,C.length)==3)
print("PASS: quarantine, 64 sources, colliders, gates, events, access and four captures")
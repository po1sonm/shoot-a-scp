local r=require("@lune/roblox")
local fs=require("@lune/fs")
local args=require("@lune/process").args
local map=r.deserializePlace(fs.readFile(args[1] or "SCPPhoto_Cinematic.rbxl"))
local w=map.Workspace.Patrol.Landscape
local lab=w.SectorThree
local V=r.Vector3.new
local function bounds(p,delta)
    local f=p.CFrame
    local h=(f.XVector:Abs()*p.Size.X+f.YVector:Abs()*p.Size.Y+f.ZVector:Abs()*p.Size.Z)*.5
    local q=f.Position+delta*.5
    h+=delta:Abs()*.5
    return q,h
end
local function overlap(a,b)
    local gap=a[2]+b[2]-(a[1]-b[1]):Abs()
    return math.min(gap.X,gap.Y,gap.Z)>.0002
end
local n,shutters=0,0
for _,portal in lab.Portals:GetChildren() do
    local g=portal.Gate
    local d=lab[g:GetAttribute("Facade")]
    local depth=d:GetAttribute("Depth")
    local s=d:GetAttribute("Side")
    assert(d:GetAttribute("LabDoor") and depth==-g.CFrame.Z and math.sign(g.CFrame.X)==s)
    local moving,static={},{}
    local function add(p,v)
        local b={bounds(p,v)}
        b.name=p:GetFullName()
        table.insert(v.Magnitude>0 and moving or static,b)
    end
    local posts=0
    for _,p in d:GetDescendants() do
        if not p:IsA("BasePart") then continue end
        assert(p.ClassName=="Part" and p.Anchored and not p.CanQuery and not p.CanTouch and not p.CanCollide)
        local v=V(0,0,0)
        if p.Parent.Name=="Shutter" then v=V(0,13.63,0)
        elseif p.Parent.Name=="Left" or p.Parent.Name=="Right" then
            v=p.Parent.PrimaryPart.CFrame.XVector*(p.Parent.Name=="Left" and 6.7 or -6.7)
        end
        add(p,v)
        if p.Name=="Post" then
            posts+=1
            assert(math.abs(math.abs(p.CFrame.Z+depth)-p.Size.X/2-5.75)<.0002)
        end
    end
    assert(posts==2 and math.abs(d.Lintel.CFrame.Y-d.Lintel.Size.Y/2-13.5)<.0002)
    if d:GetAttribute("Garage") then shutters+=1 assert(d.Shutter.PrimaryPart==d.Shutter.Curtain)
    else assert(d.Left.PrimaryPart==d.Left.Insignia and d.Right.PrimaryPart==d.Right.Insignia) end
    for _,p in lab:GetDescendants() do
        if p:IsA("BasePart") and not p:IsDescendantOf(d) and p.Transparency<1 and
            p.CFrame.X*s>0 and math.abs(p.CFrame.Z+depth)<32 then add(p,V(0,0,0)) end
    end
    for _,a in moving do
        for _,b in static do assert(not overlap(a,b),a.name.." hits "..b.name) end
    end
    n+=1
end
assert(n==8 and shutters==4)
if args[2] then
    local old=r.deserializePlace(fs.readFile(args[2]))
    local original=old.Workspace.Patrol.Landscape.SectorThree
    for _,m in original:GetChildren() do
        if m:GetAttribute("Depth") then m:Destroy() end
    end
    require("../lab-doors")(original)
    assert(#map:GetChildren()==#old:GetChildren())
    for i,service in old:GetChildren() do
        assert(r.serializeModel({service})==r.serializeModel({map:GetChildren()[i]}),service.Name)
    end
end
print("PASS eight apertures, pivots, full swept volumes and scene isolation")

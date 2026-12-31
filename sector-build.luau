local r=require("@lune/roblox")
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local V,F,I=r.Vector3.new,r.CFrame.new,r.Instance.new
local path="assets/SectorOne/"
return function(w)
local scene=r.deserializeModel(fs.readFile(path.."Modules.rbxm"))[1]
local centers=serde.decode("json",fs.readFile(path.."centers.json"))
local wall=w.SafeZoneMonolithicPerimeter
local floor=w.SafeZoneAnthracite
assert(not w:FindFirstChild("SectorOne"))
local function model(parent,name)
 local p=I("Model") p.Name=name p.Parent=parent return p
end
local group=model(w,"SectorOne")
local deck=model(group,"Surface")
local counts={}
local remove={Cliff=36,Turf=108,Terrace=36,Stem=24,Cap=24,Dot=24,Canopy=26}
local anchors={}
for _,o in w:GetChildren() do
 local k=o.Name
 local part=if k=="Canopy" then o.Wood elseif k=="Portal" then o.Gate elseif o:IsA("BasePart") then o else nil
 if part and part.CFrame.Z<0 and part.CFrame.Z> -216 then
    counts[k]=(counts[k] or 0)+1
    if remove[k] then o:Destroy()
    elseif k=="Tile" or k=="Zone1" then
        assert(not o.CanCollide)
        o.Transparency=1
    elseif k=="Portal" then
        for _,child in o:GetChildren() do if child~=part then child:Destroy() end end
        assert(not part.CanCollide)
        part.Transparency=1
        anchors[-part.CFrame.Z*math.sign(part.CFrame.X)]=part
    end
 end
end
print(counts)
for k,n in remove do assert(counts[k]==n,k) end
assert(counts.Tile==576 and counts.Portal==8)
local panel=wall.EntryEast.Span_004.WallPanel
local function place(parent,src,cf,name)
 local o=src:Clone()
 o.Anchored=true o.CanCollide=false o.CanQuery=false o.CanTouch=false
 o.CFrame=cf o.PivotOffset=F()
 if name then o.Name=name end
 o.Color=panel.Color
 o.Parent=parent
 return o
end
local function block(parent,name,cf,size,color)
 local p=I("Part")
 p.Name=name p.Anchored=true p.Size=size p.CFrame=cf
 p.CanTouch=false p.CanCollide=not color p.CanQuery=not color
 p.Transparency=color and 0 or 1
 if color then p.Color=color p.Material=r.Enum.Material.SmoothPlastic end
 p.Parent=parent
 return p
end
-- The plate's upper edge is at |X|=47.888 (47.598 at the clipped corners).
-- Run beneath those cuts, meeting Y=0 at the inner face of the plinth.
-- An inclined top avoids a second horizontal surface at deck elevation.
local function sealEdges(deck)
 local inward,outward,slope,thickness=.48,.25,.055,.12
 local width=(inward+outward)*math.sqrt(1+slope*slope)
 for _,s in {-1,1} do
    local pivot=F(s*48,0,-108)*r.CFrame.Angles(0,0,s*math.atan(slope))
    local pose=pivot*F(s*(outward-inward)*math.sqrt(1+slope*slope)/2,-thickness/2,0)
    local strip=block(deck,s<0 and "EdgeWest" or "EdgeEast",pose,V(width,thickness,216),r.Color3.fromRGB(53,54,59))
    -- At the start the plinth stops 1.684 studs short of Z=0.
    -- Close only the exposed side below the elevated safe-zone wall.
    local endCap=block(deck,s<0 and "ReturnWest" or "ReturnEast",
        F(s*49.24,2.965,-.85),V(2.2,6.01,1.7),r.Color3.fromRGB(49,50,54))
    endCap.CastShadow=false
    endCap.TopSurface=r.Enum.SurfaceType.Smooth
    endCap.BottomSurface=r.Enum.SurfaceType.Smooth
    strip.CastShadow=false
    strip.TopSurface=r.Enum.SurfaceType.Smooth
    strip.BottomSurface=r.Enum.SurfaceType.Smooth
 end
end
sealEdges(deck)

block(deck,"Underlay",F(0,-.066,-108),V(96,.04,216),r.Color3.fromRGB(28,29,33))
block(deck,"Line",F(0,.001,-.8),V(96,.002,.45),r.Color3.fromRGB(166,169,175))
for j=0,4 do
 local z=-21-42*j
 place(deck,floor.Deck_01_01,F(-30,-.0225,z))
 place(deck,scene.Deck24,F(0,-.0225,z))
 place(deck,floor.Deck_02_01,F(30,-.0225,z))
end
place(deck,scene.DeckEnd,F(0,-.0225,-213))
local function native(k) return assert(wall:FindFirstChild(k,true),k) end
local beam=wall.EntryEast.Span_004.TopBeam
assert(math.abs(beam.Size.X-12)<.001 and math.abs(panel.Size.X-12)<.001)
for _,s in {-1,1} do
 local side=model(group,s<0 and "West" or "East")
 local function frame(d) return F(s*49.69,0,-d)*r.CFrame.Angles(0,s*math.pi/2,0) end
 -- Side plinth starts at the old cliff line, entirely outside the floor.
 local curb=block(side,"Plinth",frame(108.842)*F(0,.14,-.47),V(214.316,.28,2.44),r.Color3.fromRGB(53,54,59))
 curb.CanQuery=true curb.CanCollide=true
 local function module(k,d,y,parent)
    local c=centers[k]
    place(parent or side,scene[k],frame(d)*F(-c[1],y+c[3],c[2]))
 end
 local function crown(d)
    place(side,beam,frame(d)*F(0,39.985,.65))
 end
 local function full(d)
    place(side,panel,frame(d)*F(0,22.485,.705))
    module("Base12",d,0)
    crown(d)
 end
 local function solid(d,w,y,h,z,t)
    block(side,"Solid",frame(d)*F(0,y+h/2,z),V(w,h,t))
 end
 require("./sector-corner")(side,s,panel)
 solid(108.887,214.226,39.01,1.95,.65,2.42)
 full(12)
 -- Retain the 1.684 start. Lap the jamb by .001 for float-safe raycasts.
 solid(9.8425,16.317,0,39.01,.71,2.07)
 for j=0,3 do
    local d=27+54*j
    local id=1+j+(s>0 and 4 or 0)
    local door=model(group,string.format("Airlock%03d",id))
    door:SetAttribute("Depth",d) door:SetAttribute("Side",s)
    anchors[d*s]:SetAttribute("Facade",door.Name)
    module("RailFrame",d,0,door)
    module("Lintel",d,0,door)
    solid(d,18,18.84,20.17,.71,2.07)
    solid(d,14.6,0,18.84,.57,.68)
    solid(d,14.6,16.52,2.32,-.28,1.5)
    crown(d-3)
    module("HalfBeam",d+6,5.96)
    for _,q in {-1,1} do
        local k="Leaf"..id..(q<0 and "L" or "R")
        local leaf=place(door,scene[k],frame(d)*F(-q*3.65,8.255,-.6955),q<0 and "Left" or "Right")
        leaf.Color=r.Color3.new(1,1,1)
        leaf.CanCollide=true leaf.CanQuery=true
        solid(d+q*8.15,1.7,0,18.84,.42,2.4)
        solid(d+q*7.68,.93,0,17.34,-1.13,.67)
        local p=block(door,"Status",frame(d)*F(q*7.8,5.94,-1.56),V(.23,1.02,.04),r.Color3.fromRGB(221,224,230))
        p.Material=r.Enum.Material.Neon
        local lamp=frame(d+q*11)*F(0,10,0)
        place(side,native("LampHousing"),lamp*F(0,0,-.375))
        local lens=place(side,native("LampLens"),lamp*F(0,0,-.6))
        lens.Color=native("LampLens").Color
    end
    full(d+15)
    if j<3 then full(d+27) full(d+39) end
    solid(d+(j<3 and 27 or 18),j<3 and 36 or 18,0,39.01,.71,2.07)
 end
 module("HalfPanel",213,5.96) module("HalfBeam",213,5.96) module("Base6",213,0)
 for j=0,4 do
    local d=3.55+j*52.225
    place(side,native("SupportPier"),frame(d)*F(0,23.86,-.4375))
    module("Foot",d,0)
    solid(d,3.55,0,8.14,-.44,2.50)
    solid(d,2.87,8.14,32.42,-.398,2.03)
    solid(d,3.36,40.56,1.2,-.38,2.39)
 end
end
end
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local original=fs.readFile("github-main-current/SCPPhoto_Cinematic.rbxl")
assert(serde.hash("sha256",original):upper()=="CC192A2D410A27C1DB0F6713B783799E4E5A696507D5BC8B73B173D3BF3BF8D5")
local map=rb.deserializePlace(original)
local staging=rb.deserializePlace(fs.readFile("CoffeeQA/Import294.rbxl")).Workspace.Scene
local function new(kind,name,parent)
    local q=rb.Instance.new(kind)
    q.Name=name q.Parent=parent return q
end
local world=map.Workspace.Patrol
local R=map.ReplicatedStorage
local F,V=rb.CFrame.new,rb.Vector3.new
local rot=rb.CFrame.Angles(0,math.pi,0)
local roof=world.Kiosk:FindFirstChild("RoofGeometry",true)
local walls=world.Landscape.SafeZoneMonolithicPerimeter
local function front(obj) return obj.CFrame.Z+obj.Size.Z/2 end
local gap=roof.CFrame.Z-roof.Size.Z/2-front(walls.EntryWest.Span_004.WallPanel)
local wall=walls.EntryEast.Span_004.WallPanel
local z=front(wall)+gap+2.12
local edge=-math.huge
for _,p in world.Market:GetDescendants() do if p:IsA("BasePart") then
    edge=math.max(edge,p.CFrame.X+math.abs(p.CFrame:VectorToWorldSpace(p.Size).X)/2)
end end
local pier=walls.EntryEast:FindFirstChild("SupportPier",true)
for _,p in walls.EntryEast:GetDescendants() do if p.Name=="SupportPier" and p.CFrame.X>edge then pier=p end end
local x=(edge+pier.CFrame.X-pier.Size.X/2)/2
assert(x>80 and x<84)
print("GAP",gap,"SITE",x,z,edge,pier.CFrame.X)
local function at(dx,y,dz) return F(x+dx,6+y,z+dz)*rot end
local machine=new("Model","SCP294",world)
local cups=new("Folder","DrinkCups",R)
local function visual(q)
    q.Anchored=true q.CanCollide=false q.CanQuery=false q.CanTouch=false q.PivotOffset=F()
    return q
end
for _,name in {"Cabinet","CupIncome","CupXP","CupLuck"} do
    local q=visual(staging:FindFirstChild(name,true):Clone())
    q.Color=rb.Color3.new(1,1,1)
    if name=="Cabinet" then q.CFrame=at(0,5.455,.14025) q.Parent=machine
    else q.CFrame=F() q.Parent=cups end
end
local function part(n,a,b,c,w,h,d)
    local q=visual(new("Part",n,machine))
    q.CFrame=at(a,b,c) q.Size=V(w,h,d) q.Transparency=1 q.CastShadow=false
    return q
end
local body=part("Body",0,5.45,.025,5.62,10.9,4.14)
body.CanQuery=true body.CanCollide=true
machine.PrimaryPart=body
part("Screen",-.59,7.45,2.38,2.78,2.115,.02)
part("Button",-.19,5.37,2.409,4,.622,.016)
part("Header",.874,9.97,2.155,3.32,1.31,.016)
part("Tray",-.53,2.808,1.57,.79,.9,.79)
local pad=part("Access",0,.028,4.33,5.85,.05,3.8)
pad.Material=rb.Enum.Material.Metal pad.Transparency=.05 pad.Color=rb.Color3.fromHex("262B30")
new("RemoteEvent","Drink294",R)
for _,n in {"DrinkConfig","DrinkService","DrinkOrder","DrinkView"} do
    new("ModuleScript",n,(n=="DrinkOrder" or n=="DrinkService") and map.ServerScriptService or R)
end
local changes={Server="Server.server",Photo="Photo.client",Game="Game",Catalog="Catalog",DailyRewards="DailyRewards",SCPFontPreview="SCPFontPreview.client",DrinkConfig="DrinkConfig",DrinkService="DrinkService",DrinkOrder="DrinkOrder",DrinkView="DrinkView"}
local count=0
for _,s in map:GetDescendants() do
    if changes[s.Name] and s:IsA("LuaSourceContainer") then
        local source=fs.readFile("Coffee/src/"..changes[s.Name]..".luau")
        if not s.Name:match("^Drink") then
            local old=fs.readFile("github-main-current/src/"..changes[s.Name]..".luau")
            assert(old:gsub("\r","")==s.Source:gsub("\r",""),s.Name)
        end
        require("@lune/luau").compile(source)
        s.Source=source
        count+=1
    end
end
assert(count==10,count)
local cam=new("Camera","Camera",map.Workspace)
map.Workspace.CurrentCamera=cam
cam.Focus=F(x,11.45,z) cam.CFrame=rb.CFrame.lookAt(V(x+6,12.4,z+15),cam.Focus.Position) cam.FieldOfView=47
local final=rb.serializePlace(map)
local before=rb.deserializePlace(original)
local verify=rb.deserializePlace(final)
for _,s in before.Workspace.Patrol:GetChildren() do
 assert(rb.serializeModel({s})==rb.serializeModel({verify.Workspace.Patrol[s.Name]}),s.Name)
end
fs.writeFile("Coffee/assets/SCP294/Dispenser.rbxm",rb.serializeModel({machine,cups}))
fs.writeFile("Coffee/SCPPhoto_Cinematic.rbxl",final)
print("PASS",#final)

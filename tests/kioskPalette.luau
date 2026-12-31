local r=require('@lune/roblox') local fs=require('@lune/fs')
local serde=require('@lune/serde') local process=require('@lune/process')
local p=r.deserializePlace(fs.readFile('SCPPhoto_Cinematic.rbxl'))
local k=p.Workspace.Patrol.Kiosk local w=p.Workspace.RewardWheelTerminal
local function hash(o) return serde.hash('sha256',r.serializeModel({o})) end
local function verifyTint(model,expected)
 local n=0 for _,o in model:GetDescendants() do
  if o:IsA('SurfaceAppearance') and o.Name=='GraphiteTint' then
   assert(tostring(o.ColorMapContent)==tostring(o.Parent.TextureContent)) n+=1
  end
 end
 assert(n==expected,'unexpected tint count: '..n)
end
verifyTint(k,10) verifyTint(w,3)
local ka=r.deserializeModel(fs.readFile('assets/FoundationCameraShop/Kiosk.rbxm'))[1]
local wa=r.deserializeModel(fs.readFile('assets/RewardWheelTerminal/RewardWheelTerminal.rbxm'))[1]
verifyTint(ka,10) verifyTint(wa,3)
for _,pair in {{k,ka},{w,wa}} do for _,o in pair[1]:GetDescendants() do if o:IsA('SurfaceAppearance') and o.Name=='GraphiteTint' then local mesh=pair[2]:FindFirstChild(o.Parent.Name,true) if mesh:IsA('Model') then mesh=mesh:FindFirstChild(o.Parent.Name) end assert(mesh.GraphiteTint.Color==o.Color,'asset/map tint mismatch') end end end
local lights=w:FindFirstChild('Lights',true) if lights:IsA('Model') then lights=lights:FindFirstChild('Lights') end
assert(lights.Color==r.Color3.fromRGB(100,239,222) and lights.Material==r.Enum.Material.Neon)
local glow=w:FindFirstChild('IdleGlow',true) assert(glow.Color==r.Color3.fromRGB(88,224,205) and math.abs(glow.Brightness-.18)<1e-5)
if process.args[1] then
 local old=r.deserializePlace(fs.readFile(process.args[1])) local orig=old.Workspace.Patrol.Kiosk local oldw=old.Workspace.RewardWheelTerminal
 assert(hash(k:FindFirstChild('MonitorScreenGeometry',true))==hash(orig:FindFirstChild('MonitorScreenGeometry',true)))
 for _,key in {'ReplicatedStorage','ServerScriptService','StarterPlayer','StarterGui'} do local a,b=p:FindFirstChild(key),old:FindFirstChild(key) if a and b then assert(hash(a)==hash(b),key) end end
 for _,key in {'Landscape','Pens'} do assert(hash(p.Workspace.Patrol[key])==hash(old.Workspace.Patrol[key]),key) end
 for _,key in {'TerminalScreen','Shop','Collision'} do assert(hash(k[key])==hash(orig[key]),key) end
 for _,key in {'Lights','IdleGlow','Pointer','InteractionAnchor','BaseCollision','StandCollision','HousingCollision'} do assert(hash(w:FindFirstChild(key,true))==hash(oldw:FindFirstChild(key,true)),key) end
end
print('PASS: palettes match saved assets; wheel lights unchanged; optional baseline checks screen, scripts, sector and collision')

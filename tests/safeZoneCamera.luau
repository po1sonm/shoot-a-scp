local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local src=fs.readFile("src/SafeZoneCamera.client.luau")
local V,CF=rb.Vector3,rb.CFrame
local char={}
local subject={IsDescendantOf=function(_,c) return c==char end}
local cam={CameraType=rb.Enum.CameraType.Custom,CameraSubject=subject,Focus=CF.new(0,0,0),CFrame=CF.new(0,0,10)}
local model={GetChildren=function() return {} end,DescendantAdded={Connect=function() end}}
function model:WaitForChild() return self end
local calls,callback,hit,rhit=0,nil,nil,nil
local world={CurrentCamera=cam,WaitForChild=function() return model end}
function world:Spherecast(origin,radius,delta,params)
 assert(radius==.55 and params.FilterDescendantsInstances[1]==model and params.RespectCanCollide)
 calls+=1
 return hit
end
function world:Raycast(origin,delta,params) return rhit end
local cleanup
local run={BindToRenderStep=function(_,name,priority,fn) assert(name=="SafeZoneWallCamera" and priority==rb.Enum.RenderPriority.Camera.Value+1);callback=fn end,UnbindFromRenderStep=function(_,name) assert(name=="SafeZoneWallCamera"); cleanup=true end}
local destroying
luau.load(src,{environment={game={GetService=function(_,n) return if n=="Players" then {LocalPlayer={Character=char}} else run end},workspace=world,Enum=rb.Enum,RaycastParams={new=function() return {} end},script={Destroying={Connect=function(_,f) destroying=f end}}},injectGlobals=true})()
assert(callback)
callback() assert(cam.CFrame.Position==V.new(0,0,10))
hit={Distance=4};callback(); assert(math.abs(cam.CFrame.Position.Z-3.92)<.001)
cam.CFrame=CF.new(0,0,10);hit=nil;rhit={Distance=6};callback();assert(math.abs(cam.CFrame.Position.Z-5.92)<.001)
cam.CFrame=CF.new(0,0,10);cam.CameraType=rb.Enum.CameraType.Scriptable;local before=calls;callback();assert(calls==before and cam.CFrame.Position.Z==10)
cam.CameraType=rb.Enum.CameraType.Custom;cam.CameraSubject={IsDescendantOf=function() return false end};callback();assert(calls==before)
destroying(); assert(cleanup)
print("PASS: normal zoom constrained, clear path unchanged, fallback ray, scriptable and non-player cameras untouched, cleanup.")

-- Offline geometry and reaction-safety checks for the training mannequin.
-- Tween calls are captured instead of played: Studio rendering/audio is a separate check.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local C=require("../src/Catalog")
local calls={}
local R={Catalog={}}
local tween={}
function tween:Create(v,info,goal)
    table.insert(calls,{v=v,info=info,goal=goal})
    return {Play=function() end}
end
local game={}
function game:GetService(n)
    if n=="ReplicatedStorage" then return R end
    if n=="TweenService" then return tween end
    error(n)
end
local env={
    game=game,
    require=function() return C end,
    Instance=rb.Instance,Vector3=rb.Vector3,CFrame=rb.CFrame,Color3=rb.Color3,Enum=rb.Enum,
    TweenInfo={new=function(a,b,c,d,e,f) return {duration=a,reverses=e} end},
}
local A=luau.load(fs.readFile("src/Models.luau"),{environment=env,injectGlobals=true})()
assert(A.poseCount==9)
local checks=0
local function check(ok,msg)
    assert(ok,msg)
    checks+=1
end
for t=1,#C.dummy do
    local m=A.dummy(t)
    local torso=m.PrimaryPart
    local c0=torso.CFrame
    check(torso.Name=="Torso","capture target unchanged")
    check(torso.Size==rb.Vector3.new(2,2,1),"capture target size")
    check(m.FocusLamp:GetAttribute("IdleColor")==m.FocusLamp.Color,"lamp restores idle")
    local armN,neckN,pivotN=0,0,0
    for _,v in m:GetChildren() do
        if not v:IsA("BasePart") then continue end
        check(not v.CanCollide and not v.CanQuery and not v.CanTouch,"non-interfering geometry")
        if v:GetAttribute("Arm") then armN+=1 end
        if v:GetAttribute("NeckOffset") then neckN+=1 end
        if v.Name=="ShoulderPivot" then pivotN+=1 end
    end
    check(pivotN==2,"two shoulder hinges")
    check(m.Head:GetAttribute("NeckOffset")==rb.CFrame.identity,"head offset")
    for i=1,A.poseCount do
        table.clear(calls)
        A.pose(m,i)
        check(#calls==armN,"all arm parts animate")
        for _,call in calls do
            check(call.v:GetAttribute("Arm")~=nil and call.v~=torso,"pose does not move target")
        end
    end
    table.clear(calls)
    local viewer=rb.Vector3.new(2,1,-7)
    A.glance(m,viewer,.24)
    check(#calls==neckN,"head and accessories animate together")
    local head=false
    local neck=c0*rb.CFrame.new(0,1.5,0)
    local target=rb.CFrame.lookAt(neck.Position,viewer)*rb.CFrame.Angles(0,0,.24)
    for _,call in calls do
        local offset=call.v:GetAttribute("NeckOffset")
        check(offset~=nil and call.info.reverses and call.v~=torso,"glance returns to rest")
        check(call.goal.CFrame==target*offset,"consistent neck accessory offsets")
        if call.v.Name=="Head" then head=true end
    end
    check(head and torso.CFrame==c0,"head turns without moving torso")
end
local wild=fs.readFile("src/Wild.luau")
local sight=fs.readFile("src/Sight.luau")
check(not wild:find("local trainers",1,true),"no competing automatic trainer animation")
check(sight:find("function S.trained()",1,true) and sight:find("react(m,viewer)",1,true),"confirmed-photo reaction hook")
for _,name in {"Models","Sight","Wild"} do
    luau.compile(fs.readFile("src/"..name..".luau"))
end
print(checks,"checks passed: eight levels, nine poses, stable target, reversible head and accessories")

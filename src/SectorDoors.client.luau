-- Visual only. Read the actual replicated position, including evasion.
local patrol=workspace:WaitForChild("Patrol")
local sector=patrol:WaitForChild("Landscape"):WaitForChild("SectorOne",15)
if not sector then return end
local targets=patrol:WaitForChild("Targets")
local doors={}
for _,door in sector:GetChildren() do
    local depth=door:GetAttribute("Depth")
    if depth then
        local left,right=door:WaitForChild("Left"),door:WaitForChild("Right")
        table.insert(doors,{depth=depth,side=door:GetAttribute("Side"),left=left,right=right,
            a=left.CFrame,b=right.CFrame,amount=0})
    end
end
local transit=patrol:WaitForChild("Transit")
local Evasion=require(game.ReplicatedStorage:WaitForChild("Evasion"))
local bays=doors
for _,b in doors do b.single=true end
for _,name in {"SectorTwo","SectorThree","SectorFour"} do
    local logistics=patrol.Landscape:WaitForChild(name,10)
    if not logistics then continue end
    for _,door in logistics:GetChildren() do
        local depth=door:GetAttribute("Depth")
        if not depth then continue end
        local b={depth=depth,side=door:GetAttribute("Side"),amount=0,hold=0}
        if door:GetAttribute("Garage") then
            b.shutter=door:WaitForChild("Shutter")
            b.shutter:WaitForChild("Curtain")
            b.base=b.shutter:GetPivot()
        else
            b.left=door:WaitForChild("Left")
            b.right=door:WaitForChild("Right")
            b.left:WaitForChild("Insignia") b.right:WaitForChild("Insignia")
            b.a,b.b=b.left:GetPivot(),b.right:GetPivot()
        end
        table.insert(bays,b)
    end
end
-- Both travel directions can request the same aperture at once.
local function updateBay(b,active,dt,now)
    local goal=0
    local seconds=b.single and .25 or .72
    for _,m in active do
        if m:GetAttribute("Depth")~=b.depth then continue end
        local born,start,duration=m:GetAttribute("Born"),m:GetAttribute("Start"),m:GetAttribute("Duration")
        local route,side=m:GetAttribute("Route"),m:GetAttribute("Side")
        if not (born and start and duration and route and side) then continue end
        local x=m:GetPivot().X*b.side
        goal=math.max(goal,Evasion.opening(now,born,start,duration,side==b.side,seconds,x,route.Y))
    end
    if b.amount==goal then return end
    local t=b.amount+math.clamp(goal-b.amount,-dt/(b.single and .5 or .94),dt/seconds)
    if goal>t then
        for _,m in active do
            if m:GetAttribute("Depth")==b.depth and m:GetAttribute("Route")
                and m:GetPivot().X*b.side>=m:GetAttribute("Route").Y then t=goal break end
        end
    end
    b.amount=t
    local smooth=t*t*(3-2*t)
    if b.single then
        b.left.CFrame=b.a*CFrame.new(6.7*smooth,0,0)
        b.right.CFrame=b.b*CFrame.new(-6.7*smooth,0,0)
    elseif b.shutter then
        b.shutter:PivotTo(b.base+Vector3.new(0,13.63*smooth,0))
    else
        b.left:PivotTo(b.a*CFrame.new(6.7*smooth,0,0))
        b.right:PivotTo(b.b*CFrame.new(-6.7*smooth,0,0))
    end
end


-- Evaluate after replicated positions update.
local run=game:GetService("RunService")
run:BindToRenderStep("LogisticsDoors",Enum.RenderPriority.Last.Value-1,function(dt)
    local active=targets:GetChildren()
    for _,m in transit:GetChildren() do table.insert(active,m) end
    local now=workspace:GetServerTimeNow()
    for _,bay in bays do updateBay(bay,active,math.min(dt,.1),now) end
end)
script.Destroying:Connect(function() run:UnbindFromRenderStep("LogisticsDoors") end)

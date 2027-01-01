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
local elapsed=0
local connection=game:GetService("RunService").Heartbeat:Connect(function(dt)
    elapsed+=dt
    if elapsed<1/30 then return end
    local active=targets:GetChildren()
    for _,door in doors do
        local goal=0
        for _,target in active do
            if target:GetAttribute("Depth")==door.depth and target.PrimaryPart then
                goal=math.max(goal,math.clamp((door.side*target.PrimaryPart.Position.X-29)/10,0,1))
            end
        end
        if goal~=door.amount then
            local t=door.amount+math.clamp(goal-door.amount,-elapsed*2,elapsed*4)
            local offset=6.7*t*t*(3-2*t)
            door.left.CFrame=door.a*CFrame.new(offset,0,0)
            door.right.CFrame=door.b*CFrame.new(-offset,0,0)
            door.amount=t
        end
    end
    elapsed=0
end)
script.Destroying:Connect(function() connection:Disconnect() end)
-- Sector 02 uses the same replicated lanes. Do not assign routes or retime targets.
local logistics=patrol.Landscape:WaitForChild("SectorTwo",10)
local bays={}
if logistics then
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
local radii=setmetatable({},{__mode="k"})
local function updateBay(b,active,dt)
    local request,occupied=false,false
    for _,target in active do
        if target:GetAttribute("Depth")~=b.depth or not target.PrimaryPart then continue end
        local radius=radii[target]
        if not radius then
            local size=target:GetExtentsSize()
            radius=math.max(size.X,size.Z)*.5
            radii[target]=radius
        end
        local x=target.PrimaryPart.Position.X*b.side
        -- 682 uses a half-length path with an intentional 10.5-stud lateral offset.
        local short=target:GetAttribute("WalkRig")=="SCP-682"
        local limit=short and 23 or 46
        local clearance=limit-x
        local margin=math.min(radius,limit*.42)
        local approach=clearance-margin
        if approach<= (short and 6 or 13) then request=true end
        if approach<=3 then occupied=true end
    end
    b.hold=request and .38 or math.max(0,b.hold-dt)
    local goal=b.hold>0 and 1 or 0
    if b.amount==goal then return end
    -- A new target can first replicate at the plane of an already occupied gate.
    local t=occupied and 1 or b.amount+math.clamp(goal-b.amount,-dt/.94,dt/.72)
    b.amount=t
    local smooth=t*t*(3-2*t)
    if b.shutter then
        b.shutter:PivotTo(b.base+Vector3.new(0,13.63*smooth,0))
    else
        b.left:PivotTo(b.a*CFrame.new(6.7*smooth,0,0))
        b.right:PivotTo(b.b*CFrame.new(-6.7*smooth,0,0))
    end
end


-- Evaluate after replicated positions update. No change to Sector 01's heartbeat.
local run=game:GetService("RunService")
run:BindToRenderStep("LogisticsDoors",Enum.RenderPriority.Last.Value-1,function(dt)
    local active=targets:GetChildren()
    for _,bay in bays do updateBay(bay,active,math.min(dt,.1)) end
end)
script.Destroying:Connect(function() run:UnbindFromRenderStep("LogisticsDoors") end)

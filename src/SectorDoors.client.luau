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
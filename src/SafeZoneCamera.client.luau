-- Camera-only occlusion for the transparent colliders of the safe-zone walls.
-- Runs after Roblox's normal camera; never changes the scripted photo/shop camera.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local walls=workspace:WaitForChild("Patrol"):WaitForChild("Landscape"):WaitForChild("SafeZoneMonolithicPerimeter",10)
if not walls then return end
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
local pens=workspace:WaitForChild("Patrol"):WaitForChild("Pens")
local sector=workspace:WaitForChild("Patrol"):WaitForChild("Landscape"):WaitForChild("SectorOne",5)
local function refresh()
    local included={walls,sector}
    for _,pen in pens:GetChildren() do
        local shell=pen:FindFirstChild("Architecture")
        if shell then table.insert(included,shell) end
    end
    params.FilterDescendantsInstances=included
end
pens.DescendantAdded:Connect(function(p)
    if p.Name=="Architecture" then refresh() end
end)
refresh()
params.RespectCanCollide=true
params.IgnoreWater=true
local function constrain()
    local cam=workspace.CurrentCamera
    local character=player.Character
    local subject=cam and cam.CameraSubject
    if not cam or cam.CameraType~=Enum.CameraType.Custom or not character or not subject
        or not subject:IsDescendantOf(character) then return end
    local desired=cam.CFrame
    local origin=cam.Focus.Position
    local move=desired.Position-origin
    local distance=move.Magnitude
    if distance<.1 then return end
    local hit=workspace:Spherecast(origin,.55,move,params)
    -- Spherecasts do not report an initially overlapping volume; keep the ray fallback.
    if not hit then hit=workspace:Raycast(origin,move,params) end
    if not hit then return end
    local limit=math.max(0,math.min(distance,hit.Distance-.08))
    cam.CFrame=desired-move.Unit*(distance-limit)
end
RunService:BindToRenderStep("SafeZoneWallCamera",Enum.RenderPriority.Camera.Value+1,constrain)
script.Destroying:Connect(function()
    RunService:UnbindFromRenderStep("SafeZoneWallCamera")
end)

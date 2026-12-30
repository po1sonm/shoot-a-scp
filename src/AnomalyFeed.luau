-- Shared boundary for the server-validated final ray and the local viewfinder.
local F={}
function F.zoneAt(z,length)
    return 1+math.floor(math.max(0,-z)/length)
end

-- ReplicatedStorage.AnomalyState is a single atomic snapshot, also for late joiners.
-- endsAt is the deadline of THIS phase, on the GetServerTimeNow clock.
local raw,snapshot
function F.current(now)
    local value=game:GetService("ReplicatedStorage"):GetAttribute("AnomalyState")
    if value~=raw then
        raw=value
        snapshot=if value then table.freeze(game:GetService("HttpService"):JSONDecode(value)) else nil
    end
    if snapshot and now>=snapshot.startsAt and now<snapshot.endsAt then return snapshot end
end
function F.inside(event,pl,C)
    if not event or pl:GetAttribute("Practice") then return false end
    local gui=pl:FindFirstChildOfClass("PlayerGui")
    local scope=gui and gui:FindFirstChild("Viewfinder")
    local cam=workspace.CurrentCamera
    local char=pl.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    return cam~=nil and hum~=nil and hum.Health>0 and scope~=nil and scope.Enabled
        and not gui:FindFirstChild("Exposure")
        and F.zoneAt(cam.CFrame.Position.Z,C.length)==event.location
end
return F

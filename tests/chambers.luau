local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local map=rb.deserializePlace(fs.readFile("SCPPhoto_Cinematic.rbxl"))
local patrol=map.Workspace.Patrol
local wall=patrol.Landscape.SafeZoneMonolithicPerimeter:FindFirstChild("SupportPier",true)
local scripts={Server="Server.server",Photo="Photo.client",CameraTerminal="CameraTerminal",SafeZoneCamera="SafeZoneCamera.client",SCPFontPreview="SCPFontPreview.client"}
local count,piers=0,0
for _,s in map:GetDescendants() do
    if s:IsA("LuaSourceContainer") then
        assert(not s.Source:find("CHAMBER_") and not s.Source:find("TestBeforeCollision"))
        if scripts[s.Name] then
            local file=fs.readFile("src/"..scripts[s.Name]..".luau")
            assert(s.Source:gsub("\r","")==file:gsub("\r",""),s.Name)
            count+=1
        end
    end
end
assert(count==5 and #patrol.Pens:GetChildren()==6)
for i=1,6 do
    local pen=patrol.Pens["Pen"..i]
    local x=(i-3.5)*34
    assert(pen.Pad.Size.X==30 and pen.Pad.Size.Z==26 and pen.Pad.CFrame.X==x and pen.Pad.CFrame.Z==65)
    assert(pen.Base.CFrame.X==x-9 and pen.Base.CFrame.Z==41)
    for _,v in pen:GetChildren() do
        if v:IsA("BasePart") and v.CanCollide then assert(v.Name=="Base") end
    end
    local arch=pen.Architecture
    assert(arch.Title.ContainmentDisplay.Heading.Text=="КАМЕРА\nСОДЕРЖАНИЯ 0"..i)
    for _,q in arch:GetChildren() do
        if q:IsA("MeshPart") then assert(not q.CanCollide and not q.CanQuery and q.Anchored) end
        if q.Name=="SupportPier" then
            assert(q.Size==wall.Size and q.Color==wall.Color and q.Material==wall.Material)
            assert(tostring(q.MeshContent)==tostring(wall.MeshContent) and tostring(q.TextureContent)==tostring(wall.TextureContent))
            piers+=1
        end
    end
    for _,part in arch.Colliders:GetChildren() do
        assert(part.CanCollide and part.CanQuery and part.Anchored)
        local pos=part.CFrame.Position
        local left=math.abs(pos.X-x)-part.Size.X/2
        local low=pos.Y-part.Size.Y/2
        if low<16.6 then
            assert(left>=14.999 or math.abs(pos.Z-65)-part.Size.Z/2>=12.999,part.Name)
            assert(left>=3.999 or pos.Z>78,part.Name)
        end
    end
end
assert(piers==7)
print("PASS: 6 pads, 7 matching piers, collision-free entrances and walk areas, canonical source sync")

-- Build-time only: install the authored safe-zone assets, leaving both field zones untouched.
return function(world,rb,fs)
    local landscape=world.Landscape
    local V=rb.Vector3
    local deck,tiles
    tiles=0
    local function oldPerimeter(item)
        if not item:IsA("BasePart") then return false end
        local x,y,z=item.CFrame.X,item.CFrame.Y,item.CFrame.Z
        local ax=math.abs(x)
        local n=item.Name
        return (n=="Rear" and x==0 and z==90)
            or (n=="Crest" and math.abs(z-89)<.01 and ax<=102)
            or (n=="Cliff" and ax==114 and z>0 and z<84)
            or (n=="Terrace" and ax==118 and z>0 and z<84)
            or (n=="Turf" and math.abs(ax-113.7)<.02 and y>=28 and z>0 and z<84)
            or (n=="Return" and math.abs(z+5.96)<.02 and ax>=54 and ax<=102)
            or (n=="Edge" and z==-5 and ax>=54 and ax<=102)
    end
    for _,item in landscape:GetChildren() do
        if item:IsA("BasePart") then
            local at=item.CFrame.Position
            if item.Name=="Foundation" and at==V.new(0,5,42) then deck=item
            elseif item.Name=="Tile" and at.Y>5.9 and at.Y<6 and at.Z>0 then
                assert(not item.CanCollide and not item.CanQuery and not item.CanTouch)
                item:Destroy()
                tiles+=1
            elseif oldPerimeter(item) then item:Destroy() end
        elseif item:IsA("Model") and item.Name=="Canopy" then
            local trunk=assert(item:FindFirstChildWhichIsA("BasePart",true))
            if trunk.CFrame.Z>0 then item:Destroy() end
        end
    end
    assert(deck and deck.Size.X==216 and deck.Size.Z==84 and tiles==504)
    deck.Color=rb.Color3.fromRGB(17,19,23)
    for _,face in {"TopSurface","BottomSurface","LeftSurface","RightSurface","FrontSurface","BackSurface"} do
        deck[face]=rb.Enum.SurfaceType.Smooth
    end
    for _,asset in {"SafeZoneFloor/SafeZoneFloor.rbxm","SafeZoneWalls/SafeZoneWallPerimeter.rbxm"} do
        local model=assert(rb.deserializeModel(fs.readFile("assets/"..asset))[1])
        assert(model:IsA("Model"))
        model.Parent=landscape
    end
    assert(#landscape.SafeZoneAnthracite:GetDescendants()==12)
    assert(#landscape.SafeZoneMonolithicPerimeter:GetDescendants()==429)
end

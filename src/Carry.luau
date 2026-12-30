-- Local markers are hints only. The server repeats all slot and distance checks.
return function(gui,K,C,send,anchor,profile,sight,menu,close)
    local pl=game.Players.LocalPlayer
    local input=game:GetService("UserInputService")
    local run=game:GetService("RunService")
    local world=workspace.Patrol
    local dock=anchor(.5,1)
    local card=K.panel(dock,-316,-153,632,78,"413A62","19172B",16)
    K.icon(card,"Pen",7,7,63)
    local title=K.label(card,73,4,270,33,"",22,"FFEC86",true)
    local hint=K.label(card,73,39,272,30,"",15,nil,true)
    local nearest
    local function place()
        local p=profile()
        if not dock.Visible or not p or not p.hand then return end
        if #p.pen>=C.pens[p.capacity][1] then return end
        if nearest then send("place",p.hand,{slot=nearest,seat=p.seat}) end
    end
    local action=K.button(card,350,13,142,52,"lime","E • Поставить",place,17)
    K.button(card,502,13,120,52,"blue","В альбом",function()
        local p=profile()
        if p and p.hand then send("stash",p.hand) end
    end,17)
    dock.Visible=false
    local markers={}
    local current,capacity,signature
    local function clear()
        for _,marker in markers do marker:Destroy() end
        table.clear(markers)
        nearest=nil
    end
    local function mark(n,at)
        local m=Instance.new("Part")
        m.Name="Place"..n
        m.Size=Vector3.new(3.35,.13,3.35)
        m.Position=at m.Anchored=true m.CanCollide=false m.CanQuery=false m.CanTouch=false
        m.Material=Enum.Material.Neon m.CastShadow=false m.Transparency=.45
        local bb=Instance.new("BillboardGui",m)
        bb.Size=UDim2.fromOffset(48,48) bb.StudsOffsetWorldSpace=Vector3.yAxis*1.35
        bb.AlwaysOnTop=true bb.MaxDistance=46
        K.label(bb,0,0,48,48,"+",34,"EBFF89")
        m.Parent=workspace
        markers[n]=m
    end
    input.InputBegan:Connect(function(i,used)
        if not used and i.KeyCode==Enum.KeyCode.E and dock.Visible then place() end
    end)
    -- Only personal stations should compete for the interaction key.
    local function filterStation(obj)
        local p=profile()
        if not p or not obj:IsA("ProximityPrompt") then return end
        local pen=obj.Parent
        while pen and pen.Parent~=world.Pens do pen=pen.Parent end
        if pen then obj.Enabled=pen.Name=="Pen"..p.seat end
    end
    world.Pens.DescendantAdded:Connect(filterStation)
    local seat
    local time=0
    run.Heartbeat:Connect(function(dt)
        time+=dt
        if time<.075 then return end
        time=0
        local p=profile()
        local char=pl.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if p and seat~=p.seat then
            seat=p.seat
            for _,obj in world.Pens:GetDescendants() do filterStation(obj) end
        end
        local page=menu()
        if page=="Загон" or page=="Манекен" then
            local pen=seat and world.Pens:FindFirstChild("Pen"..seat)
            local sign=pen and pen:FindFirstChild(page=="Загон" and "PenSign" or "DummySign")
            local station=sign and sign:FindFirstChildOfClass("ProximityPrompt")
            if not root or not station or (root.Position-sign.Position).Magnitude>station.MaxActivationDistance+1 then close() end
        end
        local v=p and C.carried(p)
        local held=char and char:FindFirstChild("HeldSCP")
        game:GetService("ProximityPromptService").Enabled=not (held or menu() or sight.active or sight.busy)
        local visible=v and held and held:GetAttribute("Item")==v.id and not sight.busy and not menu() and root~=nil
        dock.Visible=visible==true
        if not visible then
            if next(markers) then clear() end
            signature=nil
            if not v then current=nil end
            return
        end
        local pen=world.Pens["Pen"..p.seat]
        local center=pen.Pad.Position
        if current~=held and math.abs(root.Position.Z-42)<3 then
            current=held
            local camera=workspace.CurrentCamera
            camera.CFrame=CFrame.lookAt(root.Position+Vector3.new(0,7,-12),center)
        end
        local sig=tostring(p.capacity)..":"..#p.pen..":"..v.id
        if sig~=signature then
            clear()
            signature=sig
            capacity=C.pens[p.capacity][1]
            for i=1,capacity do
                if C.empty(p,i) then
                    local x,z=C.layout(p.capacity,i)
                    mark(i,center+Vector3.new(x,.19,z))
                end
            end
        end
        local best=C.placementRadius
        nearest=nil
        for n,m in markers do
            local dist=(root.Position-m.Position-Vector3.new(0,2.81,0)).Magnitude
            if dist<=best then best=dist nearest=n end
        end
        for n,m in markers do
            m.Color=Color3.fromHex(n==nearest and "67FF5F" or "FFF079")
            m.BillboardGui.TextLabel.Text=n==nearest and "E" or "+"
        end
        local full=#p.pen>=capacity
        title.Text=C.species[v.kind].name.." в руках"
        hint.Text=if full then "Полон • убери SCP и иди к табличке" elseif nearest then "Место "..nearest.." свободно" else "Иди к плюсу в своём загоне"
        action.TextLabel.Text="E • Поставить"
        action.Visible=not full and nearest~=nil
        action.UIGradient.Color=ColorSequence.new(Color3.fromHex((full or nearest) and "BDFF64" or "AFB4C9"),Color3.fromHex((full or nearest) and "38CA36" or "666080"))
    end)
end

-- Carrying is independent of placement. Only the server chooses a point.
return function(gui,K,C,send,anchor,profile,sight,menu,close,stationExitHeld)
    local pl=game.Players.LocalPlayer
    local run=game:GetService("RunService")
    local world=workspace.Patrol
    local Pen=require(game.ReplicatedStorage.Pen)
    local dock=anchor(.5,1)
    local card=K.panel(dock,-310,-155,620,84,"413A62","19172B",16)
    K.icon(card,"Pen",9,10,64)
    local hint=K.label(card,80,5,378,74,"",22,"FFEC86")
    local pending
    local function inside(p)
        local char=pl.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local pad=world.Pens["Pen"..p.seat].Pad
        return root and Pen.contains(pad.CFrame:PointToObjectSpace(root.Position),pad.Size)
    end
    local put=K.button(card,79,6,378,72,"lime","Поместить в загон",function()
        local p=profile()
        if pending or not dock.Visible or not p or not p.hand or not inside(p)
            or #p.pen>=C.pens[p.capacity][1] then return end
        pending=os.clock()
        send("place",p.hand,{seat=p.seat,revision=p.penRevision})
    end,29)
    K.button(card,467,10,143,64,"blue","В альбом",function()
        local p=profile()
        if not pending and p and p.hand then send("stash",p.hand) end
    end,20)
    dock.Visible=false
    local control={}
    function control.reply() pending=nil end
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
        game:GetService("ProximityPromptService").Enabled=not (held or menu() or sight.active or sight.busy or (stationExitHeld and stationExitHeld()))
        local visible=v and held and held:GetAttribute("Item")==v.id and not sight.busy and not menu() and root~=nil
        dock.Visible=visible==true
        if pending and (not visible or os.clock()-pending>2) then pending=nil end
        if not visible then return end
        local cap=C.pens[p.capacity][1]
        local full=#p.pen>=cap
        put.Visible=not pending and not full and inside(p)==true
        hint.Visible=not put.Visible
        hint.Text=if full then "Загон заполнен: "..cap.."/"..cap.."\nВ альбом → Забрать у таблички"
            elseif pending then "Размещение…" else "Войди в свой загон"
    end)
    return control
end

-- Local preview. Only the server can commit a point on the owner's pad.
return function(gui,K,C,send,anchor,profile,sight,menu,close,begin,notice)
    local pl=game.Players.LocalPlayer
    local input=game:GetService("UserInputService")
    local run=game:GetService("RunService")
    local world=workspace.Patrol
    local dock=anchor(.5,1)
    local card=K.panel(dock,-316,-153,632,78,"413A62","19172B",16)
    K.icon(card,"Pen",7,7,63)
    local title=K.label(card,73,4,270,33,"",22,"FFEC86",true)
    local hint=K.label(card,73,39,272,30,"",15,nil,true)
    local Pen=require(game.ReplicatedStorage.Pen)
    local models=require(game.ReplicatedStorage.Models)
    local control={}
    local active
    local edit=anchor(.5,1)
    edit.Visible=false
    local panel=K.panel(edit,-310,-84,620,74,"274558","10192B",16)
    local msg=K.label(panel,10,5,280,64,"",19)
    local function finish(cancel)
        local a=active
        if not a then return end
        active=nil
        edit.Visible=false
        a.m:Destroy()
        for plate in a.plates do
            if plate.Parent then plate.Enabled=true end
        end
        if a.cam==workspace.CurrentCamera then
            a.cam.FieldOfView=a.fov a.cam.CFrame=a.cf a.cam.CameraType=a.mode
        end
        close()
        if cancel and not a.move and profile().hand==a.id then send("stash",a.id) end
    end
    function control.reply(ok)
        if ok then finish(false) elseif active then active.sent=nil end
    end
    local function confirm()
        local a=active
        if not a or a.sent or not a.valid then return end
        a.sent=os.clock()
        send("place",a.id,{seat=a.seat,x=a.x,z=a.z,move=a.move,revision=a.revision})
    end
    local ok=K.button(panel,300,10,171,54,"lime","Поставить",confirm,19)
    K.button(panel,480,10,130,54,"red","Отмена",function() if active and not active.sent then finish(true) end end,18)
    local function touch() return input.PreferredInput==Enum.PreferredInput.Touch end
    local function update(a,xy)
        local pad=a.pad
        local ray=a.cam:ViewportPointToRay(xy.X,xy.Y)
        local o=pad.CFrame:PointToObjectSpace(ray.Origin)
        local d=pad.CFrame:VectorToObjectSpace(ray.Direction)
        if d.Y>=-.001 then a.valid=false return end
        local point=o+d*((pad.Size.Y/2-o.Y)/d.Y)
        a.x,a.z=point.X,point.Z
        local valid=Pen.inside(a.x,a.z,a.r,pad.Size.X,pad.Size.Z)
        local stock=pad.Parent:FindFirstChild("Stock")
        if valid and stock then
            for _,m in stock:GetChildren() do
                local id=m:GetAttribute("PetId")
                if not id or id==a.id then continue end
                local at=pad.CFrame:PointToObjectSpace(m:GetPivot().Position)
                if Vector2.new(at.X-a.x,at.Z-a.z).Magnitude<a.r+m:GetAttribute("Radius")+Pen.gap then valid=false break end
            end
        end
        a.m:PivotTo(pad.CFrame*CFrame.new(a.x,a.foot+pad.Size.Y/2,a.z))
        a.valid=valid
        local tint=Color3.fromHex(valid and "64FF99" or "FF4559")
        a.ring.Color=tint
        a.light.FillColor=tint a.light.OutlineColor=tint msg.TextColor3=tint
        msg.Text=if a.sent then "Размещение…" elseif not valid then "Место недоступно"
            elseif touch() then "Коснись места и подтверди" else "ЛКМ • поставить   /   Q • отмена"
        ok.UIGradient.Enabled=valid and not a.sent
        ok.BackgroundColor3=valid and Color3.new(1,1,1) or Color3.fromHex("574454")
    end
    function control.start(v,move)
        local p=profile()
        if active or not v or sight.active or sight.busy then return end
        if not move and #p.pen>=C.pens[p.capacity][1] then
            notice((#p.pen==8 and "8/8 — " or "").."Загон заполнен • забери одного SCP")
            return
        end
        begin()
        local pad=world.Pens["Pen"..p.seat].Pad
        local cam=workspace.CurrentCamera
        local m=models.creature(v.kind,v.mut)
        local r,foot=Pen.fit(m,v)
        for _,part in m:GetDescendants() do
            if part:IsA("BasePart") then
                part.Anchored=true part.CanCollide=false part.CanQuery=false part.CanTouch=false
                part.Transparency=math.max(.48,part.Transparency)
            elseif part:IsA("Highlight") then part:Destroy() end
        end
        -- Show the actual footprint even on mobile renderers without Highlight.
        local function disc(radius,dy,color)
            local part=Instance.new("Part")
            part.Name="PreviewRadius" part.Shape=Enum.PartType.Cylinder
            part.Anchored=true part.CanCollide=false part.CanQuery=false part.CanTouch=false
            part.CastShadow=false part.Material=Enum.Material.SmoothPlastic part.Color=color
            part.Size=Vector3.new(.022,radius*2,radius*2)
            part.CFrame=m:GetPivot()*CFrame.new(0,-foot+dy,0)*CFrame.Angles(0,0,math.pi/2)
            part.Parent=m
            return part
        end
        local dark=Color3.fromHex("151D30")
        disc(r,.036,dark)
        local ring=disc(r*.93,.06,dark)
        disc(r*.76,.084,dark).Transparency=.28
        local light=Instance.new("Highlight",m)
        light.FillTransparency=.55 light.OutlineTransparency=.03
        light.Adornee=m
        m.Name="PlacementPreview" m.Parent=workspace
        -- The overhead owner boards otherwise cover the centre of the pad on phones.
        local plates={}
        for _,plot in world.Pens:GetChildren() do
            local owner=plot:FindFirstChild("Owner")
            local plate=owner and owner:FindFirstChild("PenOwnerPlate")
            if plate and plate.Enabled then plates[plate]=true plate.Enabled=false end
        end
        active={ring=ring,plates=plates,cam=cam,mode=cam.CameraType,cf=cam.CFrame,fov=cam.FieldOfView,pad=pad,seat=p.seat,
            revision=p.penRevision,id=v.id,move=move,r=r,foot=foot,m=m,light=light,xy=cam.ViewportSize*.5}
        cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=45
        dock.Visible=false edit.Visible=true
    end
    local function start() if dock.Visible then control.start(C.carried(profile()),false) end end
    K.button(card,350,13,142,52,"lime","Разместить",start,17)
    K.button(card,502,13,120,52,"blue","В альбом",function()
        local p=profile()
        if p and p.hand then send("stash",p.hand) end
    end,17)
    dock.Visible=false
    run.RenderStepped:Connect(function()
        local a=active
        if not a then return end
        if not a.pad.Parent or a.cam~=workspace.CurrentCamera or menu()~="Размещение" then finish(false) return end
        local size=a.cam.ViewportSize
        local h=math.max(49,50*size.Y/size.X)
        local center=a.pad.Position
        a.cam.CFrame=CFrame.lookAt(center+Vector3.new(0,h,-h*.32),center)
        if not touch() and not a.sent then a.xy=input:GetMouseLocation() end
        if a.sent and os.clock()-a.sent>2 then a.sent=nil send("sync") end
        update(a,a.xy)
    end)
    pl.CharacterRemoving:Connect(function() finish(false) end)
    input.InputBegan:Connect(function(i,used)
        if used then return end
        if not active then if i.KeyCode==Enum.KeyCode.E then start() end return end
        if active.sent then return end
        if i.KeyCode==Enum.KeyCode.Q or i.KeyCode==Enum.KeyCode.ButtonB then finish(true)
        elseif i.UserInputType==Enum.UserInputType.MouseButton1 then
            update(active,input:GetMouseLocation()) confirm()
        elseif i.UserInputType==Enum.UserInputType.Touch then
            active.xy=Vector2.new(i.Position.X,i.Position.Y)+game:GetService("GuiService"):GetGuiInset()
            update(active,active.xy)
        end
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
        if active and (not root or active.revision~=p.penRevision or (not active.move and p.hand~=active.id)) then finish(false) end
        if not visible then return end
        title.Text=C.species[v.kind].name.." в руках"
        hint.Text=if #p.pen>=C.pens[p.capacity][1] then "Загон полон • убери SCP в альбом" else "Выбери место в своём загоне"
    end)
    return control
end

return function(gui,K,C,send,anchor,profile,menu,hud,notice)
    local Players=game:GetService("Players")
    local pl=Players.LocalPlayer
    local cam=workspace.CurrentCamera
    local input=game:GetService("UserInputService")
    local tween=game:GetService("TweenService")
    local actions=game:GetService("ContextActionService")
    local run=game:GetService("RunService")
    local S={active=false,busy=false}
    local developing=require(game.ReplicatedStorage.Develop)(gui,K,C)
    local wild=require(game.ReplicatedStorage.Wild)(K,C,profile)
    local token,lockedTarget,start,lastSample,pending=0,nil,0,0,false
    local touch,pressed,consumed=nil,false,false
    local V=Vector2.new
    local function cancel()
        if lockedTarget then send("cancel") end
        lockedTarget=nil
    end
    local function release()
        cancel()
        pressed=false consumed=false touch=nil
    end
    local root=anchor(0,.5)
    local top=anchor(.5,0)
    local exit=anchor(1,0)
    local aim=K.new(gui,"Frame",0,0,0,0)
    local training=false
    local distance,axis,side,blend,retreat=0,0,0,0,false
    local init=true
    local old,oldFov,limit,beam,wall,locked,previous
    local overlay=K.new(gui,"Frame",0,0,0,0)
    overlay.Size=UDim2.fromScale(1,1)
    overlay.ZIndex=0
    local function line(parent,x,y,w,h)
        local b=K.new(parent,"Frame",0,0,0,0)
        b.BackgroundTransparency=.06 b.BackgroundColor3=Color3.new(1,1,1)
        b.Position=x b.Size=y
        K.round(b,2) K.line(b,1.5)
        return b
    end
    for i=0,3 do
        local x,y=i%2,math.floor(i/2)
        line(overlay,UDim2.new(x,x==0 and 21 or -71,y,y==0 and 19 or -22),UDim2.fromOffset(50,3))
        line(overlay,UDim2.new(x,x==0 and 21 or -24,y,y==0 and 19 or -69),UDim2.fromOffset(3,50))
        local shade=K.new(overlay,"Frame",0,0,0,0)
        shade.Size=i%2==0 and UDim2.fromScale(.11,1) or UDim2.fromScale(1,.13)
        shade.Position=UDim2.fromScale(i==2 and .89 or 0,i==3 and .87 or 0)
        shade.BackgroundColor3=Color3.fromRGB(12,18,44) shade.BackgroundTransparency=.69
        local grad=Instance.new("UIGradient",shade) grad.Rotation=i*90 grad.Transparency=NumberSequence.new(0,1)
    end
    local frame=K.new(aim,"Frame",0,0,0,0)
    frame.AnchorPoint=V(.5,.5)
    local brackets={}
    for i=0,3 do
        local x,y=i%2,math.floor(i/2)
        table.insert(brackets,line(frame,UDim2.new(x,-x*21,y,-y*3),UDim2.fromOffset(21,3)))
        table.insert(brackets,line(frame,UDim2.new(x,-x*3,y,-y*21),UDim2.fromOffset(3,21)))
    end
    local strip=K.panel(frame,0,0,120,10,"191D30",nil,5,nil,true)
    strip.Position=UDim2.new(0,0,1,12)
    strip.Size=UDim2.new(1,0,0,10)
    local fill=K.panel(strip,0,0,0,10,"EDFF7D","4CF97B",4,false,true)
    local info=K.label(frame,0,0,218,31,"",19)
    info.Position=UDim2.new(.5,-109,1,28)
    local function visible(v)
        overlay.Visible=v
        for _,b in {root,top,exit,aim} do b.Visible=v end
    end
    visible(false)
    local title=K.label(top,-400,23,800,59,"Зажми ЛКМ и веди SCP",35)
    local practiceInfo=K.label(top,-360,86,720,43,"",25,"9FFF7A")
    local track=K.panel(root,66,-146,23,292,"FFB372","DD1416",12)
    local dot=K.icon(track,"Camera",-13,264,50)
    local count=K.label(root,6,222,148,35,"",22)
    local function key(y,k,dir)
        local b=K.button(root,48,y,59,58,"gray",k,function() end,32)
        b.TextButton.InputBegan:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then axis=dir end
        end)
        b.TextButton.InputEnded:Connect(function(i)
            if i.UserInputType~=Enum.UserInputType.MouseMovement then axis=0 end
        end)
    end
    key(-221,"W",1) key(160,"S",-1)
    local function leave(back)
        if not S.active then return end
        release()
        S.active=false
        retreat=true axis=0
        visible(false) hud(true)
        actions:UnbindAction("PhotoHold")
        if wall then wall:Destroy() beam:Destroy() end
        input.MouseIconEnabled=previous
        if locked and locked.Parent then locked.AutoRotate=true end
        cam.CameraType=Enum.CameraType.Custom
        cam.FieldOfView=oldFov or 70
        if training then send("endPractice") elseif back then send("back") end
        training=false
    end
    K.button(exit,-137,16,124,44,"gray","E   Уйти",function() leave(true) end,21)
    for i=1,4 do
        local a=math.pi*i/2
        K.panel(aim,math.cos(a)*10-(i%2==0 and 4 or 1),math.sin(a)*10-(i%2==0 and 1 or 4),i%2==0 and 8 or 2,i%2==0 and 2 or 8,"FFFFFF",nil,1,nil,true).UIStroke.Thickness=1
    end
    local function plane(y,h,alpha)
        local b=Instance.new("Part")
        b.Name="PhotoLimit" b.Size=Vector3.new(96,h,.35) b.Position=Vector3.new(0,y,-limit)
        b.Anchored=true b.CanCollide=false b.CanTouch=false b.CanQuery=false b.CastShadow=false
        b.Color=Color3.fromRGB(255,48,48) b.Material=Enum.Material.Neon b.Transparency=alpha b.Parent=workspace
        return b
    end
    local function boundary()
        limit=C.range(profile())
        if wall then wall:Destroy() beam:Destroy() end
        wall=plane(19,38,.9) beam=plane(.4,.7,.1)
        local bb=Instance.new("BillboardGui")
        bb.Size=UDim2.fromOffset(420,36) bb.StudsOffsetWorldSpace=Vector3.new(0,-4,0)
        bb.AlwaysOnTop=false bb.Parent=wall
        K.label(bb,0,0,420,36,"Максимальная дальность • "..limit.." м",23,"FF4844")
    end
    local function enter(hum,isTraining)
        training=isTraining
        title.Text=training and "Зажми ЛКМ на манекене" or "Зажми ЛКМ и веди SCP"
        practiceInfo.Visible=training
        old=cam.CFrame oldFov=cam.FieldOfView
        previous=input.MouseIconEnabled
        distance=0 side=0 blend=0
        locked=hum locked.AutoRotate=false
        S.active=true hud(false) visible(true)
        cam.CameraType=Enum.CameraType.Scriptable
        actions:BindActionAtPriority("PhotoHold",function() return Enum.ContextActionResult.Sink end,false,3100,unpack(Enum.PlayerActions:GetEnumItems()))
        input.MouseIconEnabled=false
        consumed=false
        if training then limit=C.range(profile()) root.Visible=false else boundary() end
    end
    local function nearest(xy,r,trainer)
        local best,score=nil,math.huge
        for _,m in (if training then {trainer} else workspace.Patrol.Targets:GetChildren()) do
            if not m.PrimaryPart or (not training and (m:GetAttribute("Depth") or math.huge)>limit) then continue end
            local point,on=cam:WorldToViewportPoint(m.PrimaryPart.Position)
            local err=(V(point.X,point.Y)-xy).Magnitude
            if on and err<=math.min(r,cam.ViewportSize.Y*7/math.max(point.Z,1)) and err<score then best=m score=err end
        end
        return best
    end
    local function sample(op,xy)
        local ray=cam:ViewportPointToRay(xy.X,xy.Y)
        send(op,if training then -profile().seat else tonumber(lockedTarget.Name),{token=token,origin=cam.CFrame.Position,direction=ray.Direction})
    end
    local function follow(xy,trainer)
        local spec=C.cameras[profile().cam]
        local radius=cam.ViewportSize.Y*(training and C.drillRadius or C.radius)
        local now=os.clock()
        if lockedTarget and (not lockedTarget.Parent or not lockedTarget.PrimaryPart) then
            cancel() consumed=true
        end
        local m=lockedTarget or nearest(xy,radius,trainer)
        if m then
            local pt,on=cam:WorldToViewportPoint(m.PrimaryPart.Position)
            local projected=V(pt.X,pt.Y)
            if pressed then xy=xy:Lerp(projected,spec.assist) end
            if not on or (projected-xy).Magnitude>math.min(radius,cam.ViewportSize.Y*7/math.max(pt.Z,1)) then
                cancel() consumed=true m=nil
            end
        end
        local progress=0
        if pressed and not consumed and not pending and m and blend>=.99 then
            if not lockedTarget then
                token+=1 lockedTarget=m start=now lastSample=now
                sample("begin",xy)
            end
            progress=math.clamp((now-start)/spec.focus,0,1)
            if progress>=1 then
                pending=true consumed=true
                sample("finish",xy)
                lockedTarget=nil
                local sent=token
                task.delay(3,function() if pending and token==sent then pending=false notice("Повторите снимок") end end)
            elseif now-lastSample>=C.capture.sample then
                lastSample=now sample("hold",xy)
            end
        end
        local tint=if lockedTarget or pending then "66FF82" elseif m then "FFEB50" else "FFFFFF"
        for _,b in brackets do b.BackgroundColor3=Color3.fromHex(tint) end
        info.Text=if pending then "100%" elseif consumed then "Отпусти ЛКМ" elseif lockedTarget then math.floor(progress*100).."%" elseif m then "В кадре" else "Готово"
        fill.Size=UDim2.fromScale(if pending then 1 else progress,1)
        frame.Size=UDim2.fromOffset(radius*2,radius*2)
        local rel=xy-game:GetService("GuiService"):GetGuiInset()
        aim.Position=UDim2.fromOffset(rel.X,rel.Y)
    end
    input.InputBegan:Connect(function(i,used)
        if used or not S.active or S.busy then return end
        if i.KeyCode==Enum.KeyCode.E then leave(true)
        elseif not pressed and (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) then
            pressed=true consumed=false
            if i.UserInputType==Enum.UserInputType.Touch then touch=i end
        end
    end)
    input.InputEnded:Connect(function(i)
        if i==touch or i.UserInputType==Enum.UserInputType.MouseButton1 then release() end
    end)
    input.WindowFocusReleased:Connect(release)
    local function held(k) return input:IsKeyDown(Enum.KeyCode[k]) and 1 or 0 end
    run.RenderStepped:Connect(function(dt)
        if not gui.Enabled or S.busy then return end
        cam=workspace.CurrentCamera
        if not cam then return end
        local char=pl.Character
        local body=char and char:FindFirstChild("HumanoidRootPart")
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if not body or not hum or hum.Health<=0 or not profile() then leave(false) return end
        local pos=body.Position
        if init and pos.Z>24 and pos.Z<40 and math.abs(pos.X)>10 then
            init=false
            cam.CFrame=CFrame.lookAt(pos+(pos-Vector3.new(0,pos.Y,4)).Unit*13+Vector3.new(0,5,0),pos+Vector3.new(0,1,0))
        end
        local drill=pl:GetAttribute("Practice")==profile().seat
        local trainer
        if drill then
            local pen=workspace.Patrol.Pens["Pen"..profile().seat]
            local stock=pen:FindFirstChild("Stock")
            trainer=stock and stock:FindFirstChild("Training")
            if not trainer or not trainer.PrimaryPart then return end
        end
        local inside=drill or pos.Z>0 and pos.Z<=6.35 and math.abs(pos.X)<=48 and math.abs(pos.Y-11)<5
        if not inside or profile().hand or (S.active and training~=drill) then leave(false) retreat=false return end
        if not S.active and not retreat and not menu() and not S.busy then enter(hum,drill) end
        if not S.active or S.busy then return end
        if not drill and C.range(profile())~=limit then boundary() end
        distance=math.clamp(distance+(axis+held("W")-held("S"))*C.speed*dt,0,math.max(0,limit-27))
        side=math.clamp(side+(held("D")-held("A"))*dt*24,-26,26)
        blend=math.min(1,blend+dt*2.45)
        local ease=1-(1-blend)^3
        local eye=Vector3.new(side,14,6-distance)
        local goal=CFrame.lookAt(eye,eye+Vector3.new(0,-.155,-1))
        if drill then
            local center=trainer.PrimaryPart.Position
            goal=CFrame.lookAt(center+Vector3.new(0,1.1,-7),center)
            local range,xp=C.skillText(profile())
            practiceInfo.Text=range.."   •   "..xp.."   •   +"..C.dummy[profile().dummy][1].." XP"
        end
        cam.CFrame=old:Lerp(goal,ease)
        cam.FieldOfView=oldFov+(68-oldFov)*ease
        dot.Position=UDim2.fromOffset(-13,264-264*distance/math.max(1,limit-27))
        count.Text=math.floor(distance).." / "..limit.." м"
        local xy=if touch then V(touch.Position.X,touch.Position.Y) elseif input.MouseEnabled then input:GetMouseLocation() else cam.ViewportSize/2
        if blend<1 or xy.X<=1 or xy.Y<=1 or xy.X>=cam.ViewportSize.X-1 or xy.Y>=cam.ViewportSize.Y-1 then xy=cam.ViewportSize/2 end
        follow(xy,trainer)
    end)
    function S.miss(msg,n)
        if n~=token then return end
        lockedTarget=nil pending=false consumed=pressed
        notice(msg)
    end
    local models=require(game.ReplicatedStorage.Models)
    local rng=Random.new()
    local nextMove=0
    local function currentTrainer()
        local p=profile()
        if not p or not training or not S.active then return nil end
        local pen=workspace.Patrol.Pens:FindFirstChild("Pen"..p.seat)
        local stock=pen and pen:FindFirstChild("Stock")
        local m=stock and stock:FindFirstChild("Training")
        if m and m.PrimaryPart and m:GetAttribute("Trainer")==p.seat then return m end
    end
    local function react(m,viewer)
        if currentTrainer()~=m then return end
        local lamp=m:FindFirstChild("FocusLamp")
        local idle=lamp and lamp:GetAttribute("IdleColor")
        if lamp and typeof(idle)=="Color3" then
            lamp.Color=Color3.fromRGB(166,246,216)
            tween:Create(lamp,TweenInfo.new(.48,Enum.EasingStyle.Sine,Enum.EasingDirection.Out),{Color=idle}):Play()
        end
        -- Only a successful practice photo can trigger these rare reactions.
        if os.clock()<nextMove or rng:NextNumber()>.27 then return end
        nextMove=os.clock()+C.drill.poseSeconds
        local pose=((m:GetAttribute("LastPose") or 1)-1+rng:NextInteger(1,models.poseCount-1))%models.poseCount+1
        m:SetAttribute("LastPose",pose)
        models.pose(m,pose)
        local tickSound=Instance.new("Sound",m.PrimaryPart)
        tickSound.SoundId="rbxasset://sounds/volume_slider.ogg"
        tickSound.Volume=.13
        tickSound.PlaybackSpeed=rng:NextNumber(.52,.68)
        tickSound.RollOffMaxDistance=22
        tickSound:Play()
        game:GetService("Debris"):AddItem(tickSound,2)
        if rng:NextNumber()<=.22 then
            models.glance(m,viewer,if rng:NextNumber()<.5 then -.24 else .24)
        end
    end
    function S.trained()
        local m=currentTrainer()
        if m then
            local viewer=cam.CFrame.Position
            task.delay(.14,function() react(m,viewer) end)
        end
        pending=false
        if developing.option("flash") then
            local b=K.new(gui,"Frame",0,0,0,0)
            b.Size=UDim2.fromScale(1,1) b.BackgroundColor3=Color3.new(1,1,1)
            b.BackgroundTransparency=.63
            tween:Create(b,TweenInfo.new(.24),{BackgroundTransparency=1}):Play()
            game:GetService("Debris"):AddItem(b,.3)
        end
        if not developing.option("sound") then return end
        local click=Instance.new("Sound",gui)
        click.SoundId="rbxasset://sounds/volume_slider.ogg" click.PlaybackSpeed=1.8 click:Play()
        game:GetService("Debris"):AddItem(click,1)
    end
    local highestShown=0
    function S.accept(id)
        if id<=highestShown then return false end
        highestShown=id
        return true
    end
    function S.flash(item,refresh,impact)
        developing.cancel()
        pending=false
        S.busy=true
        leave(false)
        visible(false)
        hud(false)
        if old then cam.CFrame=old end
        developing.show(item,impact,profile().cam,function()
            S.busy=false
            send("developed",item.id)
            if gui.Parent then hud(true) refresh() end
        end)
    end
    S.option=developing.option
    return S
end

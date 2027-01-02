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
    require(game.ReplicatedStorage.Wild)(K,C,profile,function() return S.active end)
    local pulse=require(game.ReplicatedStorage.TrainingFX)(gui,function() return developing.option("flash") end)
    local guiService=game:GetService("GuiService")
    local touchUI=input.TouchEnabled
    local confirmed=-math.huge
    local hidden={}
    local priorControls,priorType,priorRotate
    local nextToggle=0
    local equipmentWatcher
    local function maskPart(part)
        if part:IsA("BasePart") and hidden[part]==nil then
            hidden[part]=part.LocalTransparencyModifier
            part.LocalTransparencyModifier=1
        end
    end
    -- The physical camera is still visible to other players and to the exposure rig.
    local function hideCamera(character)
        local prop=character:FindFirstChild("Camera")
        if prop then for _,part in prop:GetDescendants() do maskPart(part) end end
        equipmentWatcher=character.DescendantAdded:Connect(function(part)
            if part.Parent==character:FindFirstChild("Camera") then maskPart(part) end
        end)
        if touchUI then
            priorControls=guiService.TouchControlsEnabled
            guiService.TouchControlsEnabled=false
        end
    end
    local function restoreCamera()
        if equipmentWatcher then equipmentWatcher:Disconnect() equipmentWatcher=nil end
        if priorControls~=nil then guiService.TouchControlsEnabled=priorControls priorControls=nil end
        for part,value in hidden do
            if part.Parent then part.LocalTransparencyModifier=value end
        end
        table.clear(hidden)
    end
    local Evasion=require(game.ReplicatedStorage.Evasion)
    local required,offSince,evading
    local token,lockedTarget,start,lastSample,pending=0,nil,0,0,false
    local touch,pressed,consumed=nil,false,false
    local V=Vector2.new
    local function cancel()
        if lockedTarget then send("cancel") end
        lockedTarget=nil offSince=nil
    end
    local function release()
        cancel()
        pressed=false consumed=false touch=nil
    end
    local root=anchor(0,.5)
    local top=anchor(.5,0)
    local lateral=anchor(1,.5)
    local strafe=0
    local exit=anchor(1,0)
    local aim=K.new(gui,"Frame",0,0,0,0)
    local training=false
    local distance,axis,side,blend,retreat=0,0,0,0,false
    local init=true
    local old,oldFov,limit,beam,wall,locked,previous
    -- Full bleed artwork only. Input and text stay in the safe GUI.
    local glass=Instance.new("ScreenGui")
    glass.Name="Viewfinder"
    glass.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    glass.DisplayOrder=gui.DisplayOrder-1
    glass.ResetOnSpawn=false
    glass.ScreenInsets=Enum.ScreenInsets.None
    glass.ClipToDeviceSafeArea=false
    glass.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
    glass.Parent=gui.Parent
    local overlay=K.new(glass,"Frame",0,0,0,0)
    overlay.Size=UDim2.fromScale(1,1)
    overlay.ZIndex=0
    top.Parent=overlay
    top.Position=UDim2.fromScale(.5,.018)
    top.ZIndex=3
    local function line(parent,x,y,w,h)
        local b=K.new(parent,"Frame",0,0,0,0)
        b.BackgroundTransparency=.06 b.BackgroundColor3=Color3.new(1,1,1)
        b.Position=x b.Size=y
        K.round(b,2) K.line(b,1.5)
        return b
    end
    for i=0,3 do
        local x,y=i%2,math.floor(i/2)
        local shade=K.new(overlay,"Frame",0,0,0,0)
        shade.Size=i%2==0 and UDim2.fromScale(.14,1) or UDim2.fromScale(1,.18)
        shade.Position=UDim2.fromScale(i==2 and .86 or 0,i==3 and .82 or 0)
        shade.BackgroundColor3=Color3.fromHex("09122B") shade.BackgroundTransparency=.45
        local grad=Instance.new("UIGradient",shade)
        grad.Rotation=i*90 grad.Transparency=NumberSequence.new(0,1)
        local dx,dy=1-2*x,1-2*y
        for _,size in {Vector2.new(32,2),Vector2.new(2,32)} do
            local mark=line(overlay,UDim2.new(x,dx*13-x*size.X,y,dy*13-y*size.Y),UDim2.fromOffset(size.X,size.Y))
            mark.BackgroundColor3=Color3.fromHex("AAFCFF")
            mark.ZIndex=2
        end
    end
    local frame=K.new(aim,"Frame",0,0,0,0)
    frame.AnchorPoint=V(.5,.5)
    local brackets={}
    local arm=touchUI and 13 or 19
    for i=0,3 do
        local x,y=i%2,math.floor(i/2)
        table.insert(brackets,line(frame,UDim2.new(x,-x*arm,y,-y*3),UDim2.fromOffset(arm,3)))
        table.insert(brackets,line(frame,UDim2.new(x,-x*3,y,-y*arm),UDim2.fromOffset(3,arm)))
    end
    local bottom=anchor(.5,1)
    local plate=K.panel(bottom,-168,-83,336,62,"263353","10172C",17,"799DC2",true)
    local status=K.label(plate,7,3,322,35,"",22)
    status.Name="FocusStatus"
    local strip=K.panel(plate,16,42,304,9,"101424",nil,5,false,true)
    local fill=K.panel(strip,0,0,0,9,"C0FFAA","50FFC6",4,false,true)
    local header=K.panel(top,-249,10,498,52,"273857","111932",15,"82DBEA",true)
    local title=K.label(header,10,4,478,43,"",23)
    local practiceInfo=K.label(header,8,35,482,29,"",18,"ADFFB7")
    local function visible(v)
        glass.Enabled=v
        lateral.Visible=v and touchUI and not training
        for _,b in {root,top,exit,aim,bottom} do b.Visible=v end
    end
    visible(false)
    local track=K.panel(root,66,-146,23,292,"FFB372","DD1416",12)
    local dot=K.icon(track,"Camera",-13,264,50)
    local count=K.label(root,6,222,148,35,"",22)
    local function key(parent,x,y,k,dir)
        local b=K.button(parent,x,y,76,68,"blue",k,function() end,30)
        local down
        local function set(value)
            if parent==root then axis=value else strafe=value end
        end
        b.TextButton.InputBegan:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
                down=i set(dir)
            end
        end)
        b.TextButton.InputEnded:Connect(function(i)
            if down==i then down=nil set(0) end
        end)
    end
    key(root,39,-228,touchUI and "▲" or "W",1)
    key(root,39,160,touchUI and "▼" or "S",-1)
    if touchUI then
        key(lateral,-184,105,"◀",-1)
        key(lateral,-96,105,"▶",1)
    end
    local function leave(back)
        if not S.active then return end
        release()
        S.active=false
        retreat=true axis=0 strafe=0
        visible(false) hud(true) restoreCamera()
        actions:UnbindAction("PhotoHold")
        if wall then wall:Destroy() beam:Destroy() wall=nil beam=nil end
        input.MouseIconEnabled=previous
        if locked and locked.Parent then locked.AutoRotate=priorRotate end
        locked=nil
        cam.CameraType=priorType or Enum.CameraType.Custom
        cam.FieldOfView=oldFov or 70
        if training then send("endPractice") elseif back then send("back") end
        training=false
    end
    -- The same hotbar button stays available inside the lens. It never presses the shutter.
    local function exitLens()
        if S.busy or lockedTarget or pending then return end
        nextToggle=os.clock()+.25
        leave(true)
    end
    function S.toggle()
        if S.busy or pending or lockedTarget or menu() or os.clock()<nextToggle then return end
        if S.active then exitLens() return end
        if not profile() or pl:GetAttribute("Practice") then return end
        nextToggle=os.clock()+.3
        send("launch")
    end
    K.button(exit,-164,10,145,60,"gray",touchUI and "Выйти" or "E  Выйти",exitLens,22)
    pl.CharacterRemoving:Connect(function()
        leave(false)
        retreat=false pending=false nextToggle=0
    end)
    gui.Destroying:Connect(function()
        leave(false)
        restoreCamera()
        glass:Destroy()
    end)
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
        -- The range readout lives on the rail; leave the central sight line clear.
    end
    local function enter(hum,isTraining)
        training=isTraining
        confirmed=-math.huge
        header.Visible=training
        header.Size=UDim2.fromOffset(498,68)
        title.Size=UDim2.fromOffset(478,31)
        plate.Position=UDim2.fromOffset(-168,training and -83 or (touchUI and -165 or -136))
        hideCamera(hum.Parent)
        practiceInfo.Visible=training
        old=cam.CFrame oldFov=cam.FieldOfView
        previous=input.MouseIconEnabled
        distance=0 side=0 blend=0
        priorType,priorRotate=cam.CameraType,hum.AutoRotate
        locked=hum locked.AutoRotate=false
        S.active=true hud(false,not training) visible(true)
        cam.CameraType=Enum.CameraType.Scriptable
        actions:BindActionAtPriority("PhotoHold",function() return Enum.ContextActionResult.Sink end,false,3100,unpack(Enum.PlayerActions:GetEnumItems()))
        input.MouseIconEnabled=false
        consumed=false
        if training then limit=C.range(profile()) root.Visible=false else boundary() end
    end
    local reptile=require(game.ReplicatedStorage.Reptile)
    local function aimPoint(m,xy)
        local p=m.PrimaryPart
        if m:GetAttribute("WalkRig")=="SCP-682" then
            local ray=cam:ViewportPointToRay(xy.X,xy.Y)
            return cam:WorldToViewportPoint(reptile.aim(p,cam.CFrame.Position,ray.Direction,m:GetAttribute("Side") or 1))
        end
        if m:GetAttribute("WalkRig")~="SCP-096" then return cam:WorldToViewportPoint(p.Position) end
        local offset=Vector3.new(0,p.Size.Y*.46,0)
        local a=cam:WorldToViewportPoint(p.Position-offset)
        local b=cam:WorldToViewportPoint(p.Position+offset)
        local axis=V(b.X-a.X,b.Y-a.Y)
        local t=math.clamp((xy-V(a.X,a.Y)):Dot(axis)/math.max(axis:Dot(axis),.001),0,1)
        local q=a:Lerp(b,t)
        return q,q.Z>0 and q.X>=0 and q.X<=cam.ViewportSize.X and q.Y>=0 and q.Y<=cam.ViewportSize.Y
    end
    local function nearest(xy,trainer)
        local best,score,far=nil,math.huge,false
        for _,m in (if training then {trainer} else workspace.Patrol.Targets:GetChildren()) do
            if not m.PrimaryPart then continue end
            local point,on=aimPoint(m,xy)
            local err=(V(point.X,point.Y)-xy).Magnitude
            if on and err<=cam.ViewportSize.Y*C.focusRadius(point.Z,training) and err<score then
                if not training and (m:GetAttribute("Depth") or math.huge)>limit then far=true
                else best=m score=err end
            end
        end
        return best,far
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
        local correcting=false
        local m,far=lockedTarget,false
        if not m then m,far=nearest(xy,trainer) end
        local comfort
        local resumed=false
        if m then
            local pt,on=aimPoint(m,xy)
            local projected=V(pt.X,pt.Y)
            local threshold=cam.ViewportSize.Y*C.focusRadius(pt.Z,training)
            if pressed and lockedTarget and not training then
                local ratio=(projected-xy).Magnitude/threshold
                xy=xy:Lerp(projected,C.assistance(spec,ratio,evading))
            end
            if not on or (projected-xy).Magnitude>threshold then
                if not on or training or not lockedTarget or nearest(xy,trainer)
                    or (offSince and now-offSince>C.capture.recovery) then
                    cancel() consumed=true m=nil
                else
                    if not offSince then
                        offSince=now
                        send("lost",tonumber(m.Name),{token=token})
                    end
                    correcting=true
                end
            elseif offSince then
                if now-offSince>C.capture.recovery then cancel() consumed=true m=nil
                else
                    start=C.recover(start,offSince,now)
                    offSince=nil resumed=true lastSample=now
                    sample("hold",xy)
                end
            end
            if m and not training then
                local zone=math.ceil(m:GetAttribute("Depth")/C.length)
                local lo,hi=C.comfort(profile(),zone)
                local range=(m.PrimaryPart.Position-cam.CFrame.Position).Magnitude
                comfort=if range>hi then "Ближе" elseif range<lo then "Дальше" else "Дистанция ✓"
            end
        end
        local progress=0
        if pressed and not consumed and not pending and m and blend>=.99 then
            if not lockedTarget then
                token+=1 lockedTarget=m start=now lastSample=now
                required=spec.focus
                evading=not training and Evasion.tuning[m:GetAttribute("Tone")]~=nil
                sample("begin",xy)
            end
            local origin=if correcting then C.recover(start,offSince,now) else start
            progress=math.clamp((now-origin)/required,0,1)
            if not correcting and not resumed and progress>=1 then
                pending=true consumed=true
                sample("finish",xy)
                lockedTarget=nil
                local sent=token
                task.delay(3,function() if pending and token==sent then pending=false notice("Повторите снимок") end end)
            elseif not correcting and now-lastSample>=C.capture.sample then
                lastSample=now sample("hold",xy)
            end
        end
        local success=now-confirmed<.54 and not lockedTarget
        local tint=if correcting then "FFBA65" elseif success or lockedTarget or pending then "79FFAD" elseif m then "FFE679" else "BAF5FF"
        local ink=Color3.fromHex(tint)
        for _,b in brackets do b.BackgroundColor3=ink end
        status.TextColor3=ink
        status.Text=if success then "КАДР ПРИНЯТ" elseif pending then "ОБРАБОТКА"
            elseif consumed then (touchUI and "Отпусти палец" or "Отпусти ЛКМ")
            elseif correcting then "Верни цель в кадр"
            elseif lockedTarget then (training and "Фокус" or "Веди цель").." "..math.floor(progress*100).."%"..(comfort and " · "..comfort or "")
            elseif m then (training and "МАНЕКЕН" or "SCP · "..comfort) elseif far then "Слишком далеко" else "ГОТОВО"
        fill.Size=UDim2.fromScale(if success or pending then 1 else progress,1)
        local diameter=math.max(44,radius*2)
        frame.Size=UDim2.fromOffset(diameter,diameter)
        local rel=xy-guiService:GetGuiInset()
        aim.Position=UDim2.fromOffset(rel.X,rel.Y)
    end
    input.InputBegan:Connect(function(i,used)
        if used or not S.active or S.busy then return end
        if i.KeyCode==Enum.KeyCode.E then exitLens()
        elseif not pressed and (i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) then
            pressed=true consumed=false
            if i.UserInputType==Enum.UserInputType.Touch then touch=i end
        end
    end)
    input.InputEnded:Connect(function(i)
        if i==touch or i.UserInputType==Enum.UserInputType.MouseButton1 then release() end
    end)
    input.WindowFocusReleased:Connect(function() release() axis=0 strafe=0 end)
    local function held(k) return input:IsKeyDown(Enum.KeyCode[k]) and 1 or 0 end
    run.RenderStepped:Connect(function(dt)
        if S.busy then return end
        if not gui.Enabled then leave(false) return end
        cam=workspace.CurrentCamera
        if not cam then return end
        local char=pl.Character
        local body=char and char:FindFirstChild("HumanoidRootPart")
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if not body or not hum or hum.Health<=0 or not profile() or (S.active and locked~=hum) then
            leave(false) retreat=false
            return
        end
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
        side=math.clamp(side+math.clamp(strafe+held("D")-held("A"),-1,1)*dt*24,-26,26)
        blend=math.min(1,blend+dt*2.45)
        local ease=1-(1-blend)^3
        local eye=Vector3.new(side,14,6-distance)
        local goal=CFrame.lookAt(eye,eye+Vector3.new(0,-C.optics.tilt,-1))
        if drill then
            local center=trainer.PrimaryPart.Position
            goal=CFrame.lookAt(center+Vector3.new(0,1.1,-7),center)
            local range,xp=C.skillText(profile())
            local p=profile()
            title.Text="Ур. "..C.level(p).."   •   "..C.effects[C.effect(p)].."   •   +"..C.dummy[p.dummy][1].." XP"
            practiceInfo.Text=range.."   •   "..xp
        end
        cam.CFrame=old:Lerp(goal,ease)
        cam.FieldOfView=oldFov+(C.optics.fov-oldFov)*ease
        dot.Position=UDim2.fromOffset(-13,264-264*distance/math.max(1,limit-27))
        count.Text=math.floor(distance).." / "..limit.." м"
        local xy=if touch then V(touch.Position.X,touch.Position.Y)+guiService:GetGuiInset() elseif input.MouseEnabled and input.PreferredInput~=Enum.PreferredInput.Touch then input:GetMouseLocation() else cam.ViewportSize/2
        if blend<1 or xy.X<=1 or xy.Y<=1 or xy.X>=cam.ViewportSize.X-1 or xy.Y>=cam.ViewportSize.Y-1 then xy=cam.ViewportSize/2 end
        follow(xy,trainer)
    end)
    function S.miss(msg,n)
        if n~=token then return end
        lockedTarget=nil offSince=nil pending=false consumed=pressed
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
        tickSound.Volume=developing.option("sound") and .13 or 0
        tickSound.PlaybackSpeed=rng:NextNumber(.52,.68)
        tickSound.RollOffMaxDistance=22
        tickSound:Play()
        game:GetService("Debris"):AddItem(tickSound,2)
        if rng:NextNumber()<=.22 then
            models.glance(m,viewer,if rng:NextNumber()<.5 then -.24 else .24)
        end
    end
    function S.trained()
        confirmed=os.clock()
        local m=currentTrainer()
        if m then
            pulse(m,C.effect(profile()))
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
        local entry={cf=cam.CFrame,fov=cam.FieldOfView}
        leave(false)
        visible(false)
        hud(false)
        if old then cam.CFrame=old end
        developing.show(item,impact,profile().cam,function()
            S.busy=false
            send("developed",item.id)
            if gui.Parent then hud(true) refresh() end
        end,entry)
    end
    S.option=developing.option
    return S
end

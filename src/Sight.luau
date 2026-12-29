return function(gui,K,C,send,anchor,profile,menu,hud,notice)
    local Players=game:GetService("Players")
    local pl=Players.LocalPlayer
    local cam=workspace.CurrentCamera
    local input=game:GetService("UserInputService")
    local tween=game:GetService("TweenService")
    local actions=game:GetService("ContextActionService")
    local run=game:GetService("RunService")
    local S={active=false}
    local root=anchor(0,.5)
    local top=anchor(.5,0)
    local exit=anchor(1,0)
    local aim=K.new(gui,"Frame",0,0,0,0)
    local distance,axis,side,blend,retreat=0,0,0,0,false
    local init=true
    local old,oldFov,limit,beam,wall,locked,previous
    local function visible(v)
        for _,b in {root,top,exit,aim} do b.Visible=v end
    end
    visible(false)
    local title=K.label(top,-400,32,800,68,"Снимайте SCP!",46)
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
        S.active=false
        retreat=true axis=0
        visible(false) hud(true)
        actions:UnbindAction("PhotoHold")
        if wall then wall:Destroy() beam:Destroy() end
        input.MouseIconEnabled=previous
        if locked and locked.Parent then locked.AutoRotate=true end
        cam.CameraType=Enum.CameraType.Custom
        cam.FieldOfView=oldFov or 70
        if back then send("back") end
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
        bb.Size=UDim2.fromOffset(420,36) bb.StudsOffsetWorldSpace=Vector3.new(0,-11,0)
        bb.AlwaysOnTop=false bb.Parent=wall
        K.label(bb,0,0,420,36,"Максимальная дальность • "..limit.." м",23,"FF4844")
    end
    local function enter(hum)
        old=cam.CFrame oldFov=cam.FieldOfView
        previous=input.MouseIconEnabled
        distance=0 side=0 blend=0
        locked=hum locked.AutoRotate=false
        S.active=true hud(false) visible(true)
        cam.CameraType=Enum.CameraType.Scriptable
        actions:BindActionAtPriority("PhotoHold",function() return Enum.ContextActionResult.Sink end,false,3100,unpack(Enum.PlayerActions:GetEnumItems()))
        input.MouseIconEnabled=false
        boundary()
    end
    local function target(point)
        local ray=cam:ScreenPointToRay(point.X,point.Y)
        local best,score,hit=nil,math.huge,nil
        for _,m in workspace.Patrol.Targets:GetChildren() do
            local core=m.PrimaryPart
            if not core then continue end
            local along=(core.Position-ray.Origin):Dot(ray.Direction)
            if along<=0 then continue end
            local q=ray.Origin+ray.Direction*along
            local d=(core.Position-q).Magnitude
            local ratio=d/math.clamp(core.Size.Magnitude*.52,2.3,4.2)
            if ratio<1 and ratio<score then best=m hit=q score=ratio end
        end
        return best,hit
    end
    local function fire(pt)
        if not S.active then return end
        local m,q=target(pt)
        if not m then notice("Промах") return end
        if m:GetAttribute("Depth")>limit then notice("Вне дальности") return end
        send("photo",tonumber(m.Name),q)
    end
    input.InputBegan:Connect(function(i,used)
        if used or not S.active then return end
        if i.KeyCode==Enum.KeyCode.E then leave(true)
        elseif i.UserInputType==Enum.UserInputType.MouseButton1 then fire(i.Position)
        elseif i.KeyCode==Enum.KeyCode.Space then fire(cam.ViewportSize/2) end
    end)
    input.TouchTap:Connect(function(pts,used) if not used then fire(pts[1]) end end)
    local function held(k) return input:IsKeyDown(Enum.KeyCode[k]) and 1 or 0 end
    run.RenderStepped:Connect(function(dt)
        if not gui.Enabled then return end
        local char=pl.Character
        local body=char and char:FindFirstChild("HumanoidRootPart")
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if not body or not hum or hum.Health<=0 or not profile() then leave(false) return end
        local pos=body.Position
        if init and pos.Z>24 and pos.Z<40 and math.abs(pos.X)>10 then
            init=false
            cam.CFrame=CFrame.lookAt(pos+(pos-Vector3.new(0,pos.Y,4)).Unit*13+Vector3.new(0,5,0),pos+Vector3.new(0,1,0))
        end
        local inside=pos.Z>0 and pos.Z<=6.35 and math.abs(pos.X)<=48 and math.abs(pos.Y-11)<5
        if not inside then leave(false) retreat=false return end
        if not S.active and not retreat and not menu() then enter(hum) end
        if not S.active then return end
        if C.range(profile())~=limit then boundary() end
        distance=math.clamp(distance+(axis+held("W")-held("S"))*C.speed*dt,0,math.max(0,limit-27))
        side=math.clamp(side+(held("D")-held("A"))*dt*24,-26,26)
        blend=math.min(1,blend+dt*2.45)
        local ease=1-(1-blend)^3
        local eye=Vector3.new(side,14,6-distance)
        cam.CFrame=old:Lerp(CFrame.lookAt(eye,eye+Vector3.new(0,-.155,-1)),ease)
        cam.FieldOfView=oldFov+(68-oldFov)*ease
        dot.Position=UDim2.fromOffset(-13,264-264*distance/math.max(1,limit-27))
        count.Text=math.floor(distance).." / "..limit.." м"
        local xy=if input.MouseEnabled then input:GetMouseLocation() else cam.ViewportSize/2
        if blend<1 or xy.X<=1 or xy.Y<=1 or xy.X>=cam.ViewportSize.X-1 or xy.Y>=cam.ViewportSize.Y-1 then xy=cam.ViewportSize/2 end
        local rel=xy-game:GetService("GuiService"):GetGuiInset()
        aim.Position=UDim2.fromOffset(rel.X,rel.Y)
    end)
    function S.flash(item)
        local f=K.new(gui,"Frame",0,0,0,0)
        f.Size=UDim2.fromScale(1,1) f.BackgroundTransparency=.12 f.BackgroundColor3=Color3.new(1,1,1) f.ZIndex=15
        tween:Create(f,TweenInfo.new(.25),{BackgroundTransparency=1}):Play()
        game:GetService("Debris"):AddItem(f,.3)
        local s=C.species[item.kind]
        local t=s.name.."   •   "..C.mutations[item.mut][1].."   +"..C.money(item.rate).."/с"
        if S.active then
            title.Text=t title.TextColor3=Color3.fromHex("B3FF60")
            task.delay(1.4,function() if title.Text==t then title.Text="Снимайте SCP!" title.TextColor3=Color3.new(1,1,1) end end)
        else notice(t) end
    end
    return S
end

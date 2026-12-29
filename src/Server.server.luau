local R=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local C=require(R.Catalog)
local A=require(R.Models)
local P=require(script.Parent.Profiles)
local G=require(script.Parent.Game)(C,math.random)
local event=R.Action
local world=workspace.Patrol
local function tag(part,title)
    local b=Instance.new("BillboardGui")
    b.Size=UDim2.fromOffset(175,34)
    b.StudsOffset=Vector3.new(0,2,0)
    b.MaxDistance=90
    b.Parent=part
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1)
    label.BackgroundTransparency=1
    label.Font=Enum.Font.FredokaOne
    label.TextColor3=Color3.new(1,1,1)
    label.TextStrokeTransparency=0
    label.TextSize=18
    label.Text=title
    label.Parent=b
    return label
end
local function prompt(part,text,fn)
    local q=Instance.new("ProximityPrompt")
    q.ActionText=text
    q.MaxActivationDistance=13
    q.RequiresLineOfSight=false
    q.Parent=part
    q.Triggered:Connect(fn)
end
local owners={}
local function state(pl,msg,item,menu)
    event:FireClient(pl,G.profiles[pl.UserId],msg,item,menu)
end
tag(world.Kiosk.Shop,"МАГАЗИН")
prompt(world.Kiosk.Shop,"Выбрать камеру",function(pl) state(pl,nil,nil,"Камеры") end)
tag(world.Scout.Hunter,"★ Следопыт")
prompt(world.Scout.Hunter,"Задание",function(pl) state(pl,nil,nil,"Задание") end)
for i,pen in world.Pens:GetChildren() do
    owners[pen.Name]=tag(pen.Owner,"Свободно")
    for _,sign in {pen.PenSign,pen.DummySign} do
        prompt(sign,"Улучшения",function(pl)
            local p=G.profiles[pl.UserId]
            if p and "Pen"..p.seat==pen.Name then state(pl,nil,nil,"Загон") end
        end)
    end
end
local function board(part,caption)
    local face=part:FindFirstChildOfClass("SurfaceGui")
    if not face then
        face=Instance.new("SurfaceGui")
        face.CanvasSize=Vector2.new(440,220)
        face.Face=Enum.NormalId.Front
        face.Parent=part
        local l=Instance.new("TextLabel")
        l.Size=UDim2.fromScale(1,1) l.BackgroundTransparency=1 l.Font=Enum.Font.GothamBlack
        l.TextSize=54 l.TextColor3=Color3.fromHex("FFF085") l.TextStrokeTransparency=0
        l.Parent=face
    end
    face.TextLabel.Text=caption
end
local function garden(pl,p)
    local pen=world.Pens["Pen"..p.seat]
    board(pen.DummySign,"МАНЕКЕН\n+"..C.dummy[p.dummy][1].." XP")
    board(pen.PenSign,"ЗАГОН\n"..#p.pen.." / "..C.pens[p.capacity][1])
    owners[pen.Name].Text=pl.DisplayName.."  •  +"..C.money(C.income(p)).."/с"
    if pen:FindFirstChild("Stock") then pen.Stock:Destroy() end
    local stock=Instance.new("Folder")
    stock.Name="Stock"
    stock.Parent=pen
    local dummy=A.dummy(p.dummy)
    dummy:PivotTo(pen.Base.CFrame*CFrame.new(0,2.65,0))
    dummy.Parent=stock
    prompt(dummy.PrimaryPart,"Тренировка",function(who)
        if who==pl then state(pl,nil,nil,"Загон") end
    end)
    for j,v in p.pen do
        local m=A.creature(v.kind,v.mut)
        m:ScaleTo(v.size)
        m:PivotTo(pen.Pad.CFrame*CFrame.new((j-1)%4*7-10.5,2,math.floor((j-1)/4)*10-5)*CFrame.Angles(0,math.pi,0))
        m.Parent=stock
        tag(m.PrimaryPart,"+"..C.money(v.rate).."/с")
    end
end
local function lift(char,on)
    local camera=char:FindFirstChild("Camera")
    local chest=char:FindFirstChild("UpperTorso")
    local hand=char:FindFirstChild("RightHand")
    if not camera or not chest or not hand then return end
    local mount=camera:FindFirstChild("Mount")
    if not mount then return end
    local target=if on then chest else hand
    local goal=if on then CFrame.new(0,.65,-1.34) else CFrame.new(0,-.35,-.34)
    local cf=target.CFrame:ToObjectSpace(camera.PrimaryPart.CFrame)
    mount.Part0=target
    mount.C0=cf
    local t=TweenInfo.new(.28,Enum.EasingStyle.Quad)
    game:GetService("TweenService"):Create(mount,t,{C0=goal}):Play()
    for _,side in {"Left","Right"} do
        local hum=char:FindFirstChildOfClass("Humanoid")
        local ik=hum:FindFirstChild("Photo"..side)
        if not ik then
            local aim=Instance.new("Attachment")
            aim.Name="Grip"..side
            aim.Position=Vector3.new((side=="Right" and .72 or -.72),.57,-1.32)
            aim.Parent=chest
            ik=Instance.new("IKControl")
            ik.Name="Photo"..side
            ik.Type=Enum.IKControlType.Position
            ik.ChainRoot=char[side.."UpperArm"]
            ik.EndEffector=char[side.."Hand"]
            ik.Target=aim ik.SmoothTime=.045 ik.Weight=0 ik.Parent=hum
        end
        game:GetService("TweenService"):Create(ik,t,{Weight=on and 1 or 0}):Play()
    end
end
local function equip(char,p)
    local hand=char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    if not hand then return end
    if char:FindFirstChild("Camera") then char.Camera:Destroy() end
    local m=A.camera(p.cam)
    m:ScaleTo(.65)
    m:PivotTo(hand.CFrame*CFrame.new(0,-.45,-.45))
    for _,part in m:GetChildren() do
        part.Massless=true
        part.Anchored=false
        if part~=m.PrimaryPart then
            local w=Instance.new("WeldConstraint")
            w.Part0=m.PrimaryPart w.Part1=part w.Parent=part
        end
    end
    local mount=Instance.new("Weld")
    mount.Name="Mount" mount.C0=CFrame.new(0,-.45,-.45)
    mount.Part0=hand mount.Part1=m.PrimaryPart mount.Parent=m
    m.Parent=char
    lift(char,false)
end
local last,busy,saving={},{},{}
local function join(pl)
    local id=pl.UserId
    if busy[id] or G.profiles[id] then return end
    while saving[id] do task.wait() end
    busy[id]=true
    local ok,data=pcall(P.read,id)
    busy[id]=nil
    if pl.Parent~=Players then return end
    if not ok then pl:Kick("Не удалось загрузить профиль") return end
    local p=G.join(id,data)
    if not p then pl:Kick("Все шесть загонов заняты") return end
    garden(pl,p)
    local function spawnChar(char)
        local root=char:WaitForChild("HumanoidRootPart",10)
        if not root then return end
        if not char:IsDescendantOf(workspace) then char.AncestryChanged:Wait() end
        task.wait(.15)
        if char~=pl.Character then return end
        char:PivotTo(CFrame.lookAt(Vector3.new((p.seat-3.5)*34,10,32),Vector3.new(0,10,4)))
        char:WaitForChild("Humanoid",5)
        equip(char,p)
    end
    pl.CharacterAdded:Connect(spawnChar)
    if pl.Character then task.spawn(spawnChar,pl.Character) end
    state(pl)
end
Players.PlayerAdded:Connect(join)
for _,pl in Players:GetPlayers() do task.spawn(join,pl) end

local function save(id,p)
    while saving[id] do task.wait() end
    saving[id]=true
    local ok,err=pcall(P.write,id,p)
    saving[id]=nil
    if not ok then warn(err) end
end
Players.PlayerRemoving:Connect(function(pl)
    last[pl]=nil
    local p=G.leave(pl.UserId)
    if p then
        local pen=world.Pens["Pen"..p.seat]
        if pen:FindFirstChild("Stock") then pen.Stock:Destroy() end
        board(pen.DummySign,"МАНЕКЕН") board(pen.PenSign,"ЗАГОН")
        owners[pen.Name].Text="Свободно"
        save(pl.UserId,p)
    end
end)
game:BindToClose(function()
    for id,p in G.profiles do task.spawn(save,id,p) end
    while next(saving) do task.wait() end
end)
local targets=Instance.new("Folder")
targets.Name="Targets"
targets.Parent=world
local serial=0
local function spawnTarget(lane)
    serial+=1
    local k=(lane-1)%8
    local zone=math.floor((lane-1)/8)
    local depth=27+54*math.floor(k/2)+216*zone
    local side=if k%2==0 then 1 else -1
    local kind=zone*8+math.random(8)
    local model=A.creature(kind,1)
    local size=math.random(85,130)/100
    model:ScaleTo(size*1.5)
    
    model.Name=tostring(serial)
    model:SetAttribute("Depth",depth)
    model:SetAttribute("Kind",kind)
    local duration=math.random(10,16)
    local start=workspace:GetServerTimeNow()-math.random()*duration*.45
    model:SetAttribute("Start",start)
    model:SetAttribute("Duration",duration)
    model:SetAttribute("Side",side)
    model:PivotTo(CFrame.new(46*side,3,-depth))
    model.Parent=targets
    G.live[serial]={kind=kind,depth=depth,size=size,expires=start+duration,lane=lane,model=model}
end
for i=1,16 do spawnTarget(i) end
event.OnServerEvent:Connect(function(pl,op,id,aim)
    local p=G.profiles[pl.UserId]
    local now=workspace:GetServerTimeNow()
    if not p or now-(last[pl] or 0)<.09 or type(op)~="string" then return end
    last[pl]=now
    if op=='sync' then state(pl) return end
    local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
    if not root then return end
    if op=="quest" and (root.Position-world.Scout.Stand.Position).Magnitude>16 then state(pl,"Подойди к следопыту") return end
    if op=="back" or op=="home" or op=="launch" or op=="scout" then
        local pos=if op=="back" then Vector3.new(math.clamp(root.Position.X,-46,46),10,14) elseif op=="home" then Vector3.new((p.seat-3.5)*34,10,34) elseif op=="scout" then Vector3.new(42,10,18) else Vector3.new((p.seat-3.5)*6,11,4)
        pl.Character:PivotTo(if op=="home" then CFrame.lookAt(pos,pos+Vector3.zAxis) else CFrame.new(pos))
        return
    end
    local target=type(id)=="number" and G.live[id]
    if op=="photo" then
        if not target or typeof(aim)~="Vector3" or not ((aim-target.model.PrimaryPart.Position).Magnitude<=4.6) then state(pl,"Промах") return end
        if math.abs(root.Position.X)>48 or root.Position.Z>6.35 or root.Position.Z<0 or math.abs(root.Position.Y-11)>6 then state(pl,"Встань на старт") return end
    end
    local ok,msg,item=G.act(pl.UserId,op,id,now)
    if ok then
        if op=="photo" then
            local camera=pl.Character:FindFirstChild("Camera")
            if camera and camera:FindFirstChild("Flash") then
                local light=Instance.new("PointLight")
                light.Brightness=7 light.Range=10 light.Parent=camera.Flash
                game:GetService("Debris"):AddItem(light,.14)
            end
            target.model:Destroy() task.delay(1,spawnTarget,target.lane)
        elseif op=="place" or op=="take" or op=="dummy" or op=="capacity" then garden(pl,p)
        elseif op=="camera" then equip(pl.Character,p) end
    end
    state(pl,msg,item)
end)
local poses={}
local function pose(pl)
    local char=pl.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not root or not char:FindFirstChild("Camera") then return end
    local v=root.Position
    local on=v.Z>0 and v.Z<=6.35 and math.abs(v.X)<=48 and math.abs(v.Y-11)<5
    if poses[char]==on then return end
    poses[char]=on
    if on then root.CFrame=CFrame.new(v) end
    if char:FindFirstChild("UpperTorso") then lift(char,on) return end
    for _,joint in char:GetDescendants() do
        if not joint:IsA("Motor6D") then continue end
        local name=joint.Name:gsub(" ","")
        if name~="LeftShoulder" and name~="RightShoulder" then continue end
        local rest=joint:GetAttribute("PhotoRest") or joint.C0
        joint:SetAttribute("PhotoRest",rest)
        local sign=name=="RightShoulder" and 1 or -1
        local raised=CFrame.new(rest.Position)*CFrame.Angles(1.96,sign*.48,0)*rest.Rotation
        game:GetService("TweenService"):Create(joint,TweenInfo.new(.24),{C0=on and raised or rest}):Play()
    end
end
setmetatable(poses,{__mode="k"})
local seconds=0
task.spawn(function()
    while task.wait(1) do
        seconds+=1
        for id,p in G.profiles do
            G.tick(p)
            local pl=Players:GetPlayerByUserId(id)
            if pl then event:FireClient(pl,p.cash) end
            if seconds%60==0 then task.spawn(save,id,p) end
        end
    end
end)
while task.wait(.05) do
    local now=workspace:GetServerTimeNow()
    for _,pl in Players:GetPlayers() do pose(pl) end
    for id,t in G.live do
        local m=t.model
        if now>=t.expires then
            G.live[id]=nil
            m:Destroy()
            task.defer(spawnTarget,t.lane)
        else
            local u=(now-m:GetAttribute("Start"))/m:GetAttribute("Duration")
            local side=m:GetAttribute("Side")
            m:PivotTo(CFrame.new(side*(46-92*u),3+math.abs(math.sin(now*5+id))*.7,-t.depth)*CFrame.Angles(0,math.pi-side*.65,0))
        end
    end
end

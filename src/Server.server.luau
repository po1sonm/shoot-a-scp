local R=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local C=require(R.Catalog)
local Exposure=require(R.CaptureTiming)
local A=require(R.Models)
local P=require(script.Parent.Profiles)
local G=require(script.Parent.Game)(C,math.random)
local event=R.Action
local dailyConfig=require(script.Parent.DailyConfig)
local rng=Random.new()
local frameRandom=Random.new()
local function frameTicket(lo,hi) return frameRandom:NextInteger(lo,hi) end
local daily=require(script.Parent.DailyRewards)(C,dailyConfig,os.time,function(lo,hi) return rng:NextInteger(lo,hi) end)
local lastTest,requests={},{}
local world=workspace.Patrol
local Quality=require(script.Parent.PhotoQuality)(C,require(script.Parent.QualityConfig))
-- Photograph through the transparent camera rail, never through solid scenery.
-- The scoring ray does not change hit eligibility.
local obstructions=RaycastParams.new()
obstructions.FilterType=Enum.RaycastFilterType.Include
local walls={}
for _,part in world.Landscape:GetDescendants() do
    if part:IsA("BasePart") and part.CanQuery and part.Transparency<.95 then table.insert(walls,part) end
end
obstructions.FilterDescendantsInstances=walls
local function visible(origin,delta)
    return workspace:Raycast(origin,delta,obstructions)==nil
end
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
-- Fixed displays on the chamber facade. Only replicate changes to the text.
local function display(part,rows,w,h)
    local face=part:FindFirstChildOfClass("SurfaceGui")
    if face then return face end
    face=Instance.new("SurfaceGui")
    face.Name="ContainmentDisplay"
    face.Face=Enum.NormalId.Front
    face.CanvasSize=Vector2.new(w,h)
    face.LightInfluence=0
    face.MaxDistance=145
    for i=1,rows do
        local line=Instance.new("TextLabel")
        line.Name="Row"..i
        line.Size=UDim2.fromScale(.96,.88/rows)
        line.Position=UDim2.fromScale(.02,(i-.94)/rows)
        line.BackgroundTransparency=1
        line.Font=Enum.Font.Code
        line.TextScaled=true
        line.TextColor3=Color3.fromHex(i==1 and "E4EBEE" or "A5D1CF")
        line.Text=""
        line.Parent=face
    end
    face.Parent=part
    return face
end
local function ownerTag(part)
    local face=display(part,2,1140,188)
    return {owner=face.Row1,amount=face.Row2}
end
local function updateOwnerTag(plate,name,rate)
    plate.owner.Text=name and "ОПЕРАТОР  "..name or "СВОБОДНО"
    plate.amount.Text="ДОХОД  +"..C.rateText(rate or 0).."/с"
end
-- End pen owner plates.
local function prompt(part,text,fn)
    local q=Instance.new("ProximityPrompt")
    q.ActionText=text
    if part.Name=="PenSign" or part.Name=="DummySign" then q.UIOffset=Vector2.new(0,-95) end
    q.MaxActivationDistance=if part.Name=="Torso" then 5 else 7
    q:SetAttribute("Station",true)
    q.RequiresLineOfSight=false
    q.Parent=part
    q.Triggered:Connect(fn)
end
local owners={}
local function public(p)
    if not p or not p.daily then return p end
    local view=table.clone(p)
    view.daily={nextFree=p.daily.nextFree,last=p.daily.last}
    return view
end
local function state(pl,msg,item,menu)
    event:FireClient(pl,public(G.profiles[pl.UserId]),msg,item,menu)
end
require(R.Staff)(world)
if not world.Kiosk:FindFirstChild("TerminalScreen") then tag(world.Kiosk.Shop,"Мира  •  Камеры") end
tag(world.Market.Seller,"Феликс  •  Продажа")
prompt(world.Market.Seller,"Продать SCP",function(pl) state(pl,nil,nil,"Альбом") end)
prompt(world.Kiosk.Shop,"Выбрать камеру",function(pl) state(pl,nil,nil,"Камеры") end)
tag(world.Scout.Hunter,"Рэй  •  Следопыт")
prompt(world.Scout.Hunter,"Поговорить с Рэем",function(pl)
    local p=G.profiles[pl.UserId]
    if p and not G.pending[pl.UserId] and not G.training[pl.UserId] then
        state(pl,nil,nil,"Следопыт")
    end
end)
local function atStation(p,root,sign)
    local part=world.Pens["Pen"..p.seat][sign]
    local station=part:FindFirstChildOfClass("ProximityPrompt")
    return root and station and (root.Position-part.Position).Magnitude<=station.MaxActivationDistance+1
end
for i,pen in world.Pens:GetChildren() do
    local plate=ownerTag(pen.Owner)
    owners[pen.Name]=plate
    updateOwnerTag(plate,nil,nil)
    for sign,menu in {PenSign="Загон",DummySign="Манекен"} do
        prompt(pen[sign],menu=="Загон" and "Управлять загоном" or "Меню манекена",function(pl)
            local p=G.profiles[pl.UserId]
            local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
            if p and not p.hand and not G.training[pl.UserId] and "Pen"..p.seat==pen.Name and atStation(p,root,sign) then
                state(pl,nil,nil,menu)
            end
        end)
    end
end
local function board(part,caption,level,list,used)
    local face=display(part,3,480,306)
    face.Row1.Text=caption..(level and "  /  "..level or "")
    face.Row2.Text="СВОБОДНО"
    face.Row3.Text=""
    if not level then return end
    local current,nextRow=list[level],list[level+1]
    face.Row2.Text=used and ("МЕСТА  "..used.."/"..current[1]) or ("+"..current[1].." XP")
    face.Row3.Text=nextRow and ("УЛУЧШИТЬ  "..C.money(current[2])) or "МАКСИМУМ"
end
for _,pen in world.Pens:GetChildren() do
    board(pen.PenSign,"КАМЕРА")
    board(pen.DummySign,"МАНЕКЕН")
end
local yards=require(script.Parent.PenService)(C,G,A,tag)
local practice
local function garden(pl,p)
    local pen=world.Pens["Pen"..p.seat]
    board(pen.DummySign,"Манекен",p.dummy,C.dummy)
    board(pen.PenSign,"КАМЕРА",p.capacity,C.pens,#p.pen)
    updateOwnerTag(owners[pen.Name],pl.DisplayName,C.income(p))
    local stock=pen:FindFirstChild("Stock") or Instance.new("Folder")
    stock.Name="Stock"
    stock.Parent=pen
    if stock:FindFirstChild("Training") then stock.Training:Destroy() end
    local dummy=A.dummy(p.dummy)
    dummy:PivotTo(pen.Base.CFrame*CFrame.new(0,3.45,0))
    dummy:SetAttribute("Trainer",p.seat)
    dummy:SetAttribute("EffectStage",C.effect(p))
    dummy.Parent=stock
    prompt(dummy.PrimaryPart,"Тренировка",function(who)
        local root=who.Character and who.Character:FindFirstChild("HumanoidRootPart")
        if who==pl and root and G.profiles[who.UserId]==p and not p.hand and (root.Position-pen.Base.Position).Magnitude<=10 then practice(pl,p,true) end
    end)
    yards.refresh(p,pen.Pad,stock)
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
        ik.Target.Position=Vector3.new((side=="Right" and .72 or -.72),.57,-1.32)
        game:GetService("TweenService"):Create(ik,t,{Weight=on and 1 or 0}):Play()
    end
end
local function equip(char,p)
    local hand=char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
    local carried=char:FindFirstChild("HeldSCP")
    if carried then carried:Destroy() end
    local hum=char:FindFirstChildOfClass("Humanoid")
    if hum then
        for _,side in {"Left","Right"} do
            local ik=hum:FindFirstChild("Photo"..side)
            if ik then ik.Weight=0 end
        end
    end
    if not hand then return end
    if char:FindFirstChild("Camera") then char.Camera:Destroy() end
    if C.carried(p) then
        local v=C.carried(p)
        local body=char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
        if not body then return end
        local m=A.creature(v.kind,v.mut)
        m.Name="HeldSCP" m:SetAttribute("Item",v.id)
        local _,extent=m:GetBoundingBox()
        m:ScaleTo(m:GetScale()*2.2/math.max(extent.X,extent.Y,extent.Z))
        m:PivotTo(body.CFrame*CFrame.new(0,-.17,-1.62))
        for _,b in m:GetDescendants() do
            if b:IsA("BasePart") then
                b.CanCollide=false b.CanTouch=false b.CanQuery=false b.Massless=true
                local weld=Instance.new("WeldConstraint")
                weld.Part0=body weld.Part1=b weld.Parent=b b.Anchored=false
            end
        end
        m.Parent=char
        for _,side in {"Left","Right"} do
            local ik=hum:FindFirstChild("Photo"..side)
            if not ik and char:FindFirstChild(side.."UpperArm") then
                local aim=Instance.new("Attachment",body)
                aim.Name="Grip"..side
                ik=Instance.new("IKControl")
                ik.Name="Photo"..side ik.Type=Enum.IKControlType.Position
                ik.ChainRoot=char[side.."UpperArm"] ik.EndEffector=char[side.."Hand"]
                ik.Target=aim ik.Parent=hum
            end
            if ik then
                ik.Target.Position=Vector3.new(side=="Right" and .76 or -.76,-.55,-1.68)
                game:GetService("TweenService"):Create(ik,TweenInfo.new(.15),{Weight=1}):Play()
            end
        end
        return
    end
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
practice=function(pl,p,on)
    G.drill(pl.UserId,on)
    pl:SetAttribute("Practice",G.training[pl.UserId])
    if on then
        local base=world.Pens["Pen"..p.seat].Base.Position
        local at=base+Vector3.new(0,3.5,-C.drill.offset)
        pl.Character:PivotTo(CFrame.lookAt(at,at+Vector3.zAxis))
    end
end
local function home(pl,p)
    local at=world.Pens["Pen"..p.seat].Pad.Position+Vector3.new(0,3.7,-23)
    pl.Character:PivotTo(CFrame.lookAt(at,at+Vector3.new(.78,0,-.62)))
end
local function deliver(pl,p,id)
    if G.profiles[pl.UserId]~=p or not G.returnPet(pl.UserId,id) then return end
    if pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") then
        home(pl,p)
        equip(pl.Character,p)
    end
    state(pl)
end
local last,busy,saving={},{},{}
local joinDrinks,adminDrink,drinkStatus
local function join(pl)
    local id=pl.UserId
    if busy[id] or G.profiles[id] then return end
    while saving[id] do task.wait() end
    busy[id]=true
    local ok,data=pcall(P.read,id)
    busy[id]=nil
    if pl.Parent~=Players then pcall(P.release,id) return end
    if not ok then pcall(P.release,id) pl:Kick("Профиль занят или временно недоступен") return end
    local p=G.join(id,data)
    if not p then pcall(P.release,id) pl:Kick("Все шесть загонов заняты") return end
    joinDrinks(pl,p)
    garden(pl,p)
    local function spawnChar(char)
        local root=char:WaitForChild("HumanoidRootPart",10)
        if not root then return end
        if not char:IsDescendantOf(workspace) then char.AncestryChanged:Wait() end
        task.wait(.15)
        if char~=pl.Character then return end
        char:PivotTo(CFrame.lookAt(Vector3.new((p.seat-3.5)*34,10,32),Vector3.new(0,10,4)))
        char:WaitForChild("Humanoid",5)
        practice(pl,p,false)
        if p.hand then G.pending[id]=nil home(pl,p) end
        equip(char,p)
        state(pl)
    end
    pl.CharacterAdded:Connect(spawnChar)
    if pl.Character then task.spawn(spawnChar,pl.Character) end
    state(pl)
end

local function save(id,p,final)
    while saving[id] do task.wait() end
    saving[id]=true
    local ok,applied=pcall(daily.write,P.write,id,p,final)
    saving[id]=nil
    if not ok then warn(applied) return false end
    if applied and not final and G.profiles[id]==p then
        local pl=Players:GetPlayerByUserId(id)
        if pl then
            local stock=world.Pens["Pen"..p.seat]:FindFirstChild("Stock")
            local dummy=stock and stock:FindFirstChild("Training")
            if dummy then dummy:SetAttribute("EffectStage",C.effect(p)) end
            state(pl)
        end
    end
    return true
end
joinDrinks,adminDrink,drinkStatus=require(script.Parent.DrinkService)(G,saving,save,state)
Players.PlayerAdded:Connect(join)
for _,pl in Players:GetPlayers() do task.spawn(join,pl) end
Players.PlayerRemoving:Connect(function(pl)
    last[pl],lastTest[pl],requests[pl]=nil,nil,nil
    local p=G.leave(pl.UserId)
    if p then
        yards.clear(p)
        local pen=world.Pens["Pen"..p.seat]
        if pen:FindFirstChild("Stock") then pen.Stock:Destroy() end
        board(pen.DummySign,"МАНЕКЕН") board(pen.PenSign,"КАМЕРА")
        updateOwnerTag(owners[pen.Name],nil,nil)
        save(pl.UserId,p,true)
    end
end)
game:BindToClose(function()
    for id,p in G.profiles do task.spawn(save,id,p,true) end
    while next(saving) do task.wait() end
end)
local function commitReward(pl,p,mode,revision,id,quote)
    local uid=pl.UserId
    if saving[uid] or G.profiles[uid]~=p then return nil,"Сохранение профиля" end
    -- stage and acquire the existing save lock before the first yield.
    local offer,err=daily.stage(p,mode,revision,id,quote)
    if not offer then return nil,err end
    if not save(uid,p,false) then return nil,"Ожидание сохранения" end
    return offer
end
-- No product is live. A future unified receipt router can call product.receipt.
local product=require(script.Parent.DailyProduct)(dailyConfig.paid,daily,game:GetService("PolicyService"),G.profiles,commitReward)
local function terminal(pl,p,op,revision)
    local t=os.clock()
    local limits=requests[pl] or {}
    if limits[op] and t-limits[op]<.15 then return end
    limits[op]=t requests[pl]=limits
    local offer,err
    if op=="spin" then
        offer,err=commitReward(pl,p,"free",revision)
    end
    if G.profiles[pl.UserId]~=p then return end
    offer=offer or daily.preview(p)
    offer.message=err
    event:FireClient(pl,"daily",offer)
end
local targets=Instance.new("Folder")
targets.Name="Targets"
targets.Parent=world
local serial=0
local Evasion=require(R.Evasion)
local dodgeRng=Random.new()
local function dodgeRoll() return dodgeRng:NextNumber() end
local spawnRng=Random.new()
local scheduleRng=Random.new()
local anomalies=require(script.Parent.AnomalyService)(C,require(script.Parent.AnomalyConfig),
    workspace:GetServerTimeNow(),function(lo,hi) return scheduleRng:NextInteger(lo,hi) end,
    require(R.AnomalyFeed).zoneAt)
local http=game:GetService("HttpService")
local function ticket(lo,hi) return spawnRng:NextInteger(lo,hi) end
local reptile=require(R.Reptile)
local transit=Instance.new("Folder")
transit.Name="Transit"
transit.Parent=world
local gates={}
for _,p in world.Landscape:GetDescendants() do
    if p.Name=="Gate" and p:IsA("BasePart") and p.Parent.Name=="Portal" then
        gates[math.sign(p.Position.X)*math.round(-p.Position.Z)]=p
    end
end
local interval=Random.new()
local pending=Evasion.queue(function(a,b) return interval:NextNumber(a,b) end)
local function geometry(model,side,yaw,entry,exit)
    local pivot=model:GetPivot()
    local rotation=CFrame.Angles(0,yaw,0)
    local front,back,bottom=0,0,0
    for _,p in model:GetDescendants() do
        if p:IsA("BasePart") and p.Transparency<1 then
            local cf=rotation*pivot:ToObjectSpace(p.CFrame)
            local h=p.Size*.5
            local radius=math.abs(cf.XVector.X)*h.X+math.abs(cf.YVector.X)*h.Y+math.abs(cf.ZVector.X)*h.Z
            local low=cf.Y-math.abs(cf.XVector.Y)*h.X-math.abs(cf.YVector.Y)*h.Y-math.abs(cf.ZVector.Y)*h.Z
            front=math.max(front,radius-side*cf.X)
            back=math.max(back,radius+side*cf.X)
            bottom=math.min(bottom,low)
        end
    end
    -- Rear liners end at |X| <= 52.1. Include animation travel beyond bind pose.
    local a,b=math.abs(entry.Position.X),math.abs(exit.Position.X)
    return Vector3.new(a+6.5+front,b-.4-math.max(front,back),b+6.5+back),
        entry.Position.Y-entry.Size.Y*.5-bottom
end
local function place(t,now,id)
    local x,z,turn=Evasion.route(now-t.start,t.duration,t.side,t.depth,t.rarity,t.move,t.route,t.long)
    local y=t.floor+(t.doctor and 0 or math.abs(math.sin(now*5+id))*.7)
    t.model:PivotTo(CFrame.new(x,y,z)*CFrame.Angles(0,t.yaw+turn,0))
end
local function spawnTarget(lane,forcedKind)
    serial+=1
    local k=(lane-1)%8
    local zone=math.floor((lane-1)/8)
    local depth=27+54*math.floor(k/2)+C.length*zone
    local side=if k%2==0 then 1 else -1
    local kind=forcedKind or anomalies:spawnKind(zone+1,ticket,workspace:GetServerTimeNow())
    local model=A.creature(kind,1)
    local size=math.random(85,130)/100
    local rig=model:GetAttribute("WalkRig")
    local small=(rig=="SCP-999" or rig=="SCP-2295") and model.PrimaryPart:IsA("MeshPart") and model:FindFirstChild("Root",true)~=nil
    local doctor=((kind==6 or kind==13) and model.PrimaryPart:IsA("MeshPart") and model:FindFirstChild("Pelvis",true)~=nil) or small
    local is682=kind==C.reptile and rig=="SCP-682"
    if is682 then doctor=true end
    model:ScaleTo(if is682 then reptile.fieldScale(size) elseif doctor then size else size*1.5)
    if doctor then
        model:SetAttribute("Walk049",true)
        model:SetAttribute("WalkRig",C.species[kind].key)
    end
    
    model.Name=tostring(serial)
    model:SetAttribute("Tone",C.species[kind].rarity)
    local duration=math.random(10,16)
    local entry,exit=assert(gates[side*depth]),assert(gates[-side*depth])
    assert(math.abs(entry.Position.Z-exit.Position.Z)<.001)
    depth=-entry.Position.Z
    model:SetAttribute("Depth",depth)
    local yaw=if doctor then side*math.pi/2 else math.pi-side*.65
    local route,floor=geometry(model,side,yaw,entry,exit)
    if not doctor then floor=math.max(3,floor) end
    local born=workspace:GetServerTimeNow()
    local start,removeAt=Evasion.schedule(born,duration,route,is682)
    model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
    model:SetAttribute("Born",born)
    model:SetAttribute("Route",route)
    model:SetAttribute("Floor",floor)
    model:SetAttribute("Start",start)
    model:SetAttribute("Duration",duration)
    model:SetAttribute("Side",side)
    local t={sector=zone+1,kind=kind,depth=depth,size=size,expires=start+duration,lane=lane,model=model,
        start=start,duration=duration,side=side,rarity=C.species[kind].rarity,doctor=doctor,
        route=route,removeAt=removeAt,long=is682 and reptile,yaw=yaw,floor=floor}
    place(t,born,serial)
    pending.cancel(lane)
    G.live[serial]=t
    model.Parent=transit
end
for i=1,8*#C.sectors do pending.wait(i,workspace:GetServerTimeNow()) end
local function retire(t)
    t.model:Destroy()
    pending.wait(t.lane,workspace:GetServerTimeNow())
end
local function atDeck(pos)
    return C.atDeck(pos)
end
local function bodyPoint(t,delta,d)
    if t.kind==13 then
        local up=Vector3.yAxis
        local normal=up-d*d.Y
        local h=t.model.PrimaryPart.Size.Y*.46
        delta+=up*math.clamp(-delta:Dot(normal)/math.max(normal:Dot(normal),.001),-h,h)
    end
    return delta
end
-- Project onto the same plane and aperture as Sight, independent of resolution.
local forward=Vector3.new(0,-C.optics.tilt,-1).Unit
local aperture=2*math.tan(math.rad(C.optics.fov)*.5)
local function inFrame(point,d,slack)
    local depth=point:Dot(forward)
    if depth<=0 then return false end
    local offset=point-d*(depth/d:Dot(forward))
    return offset.Magnitude<=depth*aperture*C.focusRadius(depth,false)+slack
end
local function checkSample(p,t,sample,root,stamp,id,finish)
    if not t or not atDeck(root.Position) or not root.Parent:FindFirstChild("Camera") then return false end
    local o,d=sample.origin,sample.direction
    if typeof(o)~="Vector3" or typeof(d)~="Vector3" then return false end
    if not (math.abs(o.X)<=26.1 and math.abs(o.Y-14)<.2 and o.Z<=6.1 and o.Z>=6-C.range(p)+26.9
        and d.Z<-.28 and math.abs(d.Magnitude-1)<.01) then return false end
    d=d.Unit
    local part=t.model.PrimaryPart
    local is682=t.kind==C.reptile
    local delta=if is682 then reptile.aim(part,o,d,t.side)-o
        else bodyPoint(t,part.Position-o,d)
    -- Bounded server rewind follows Wild. Preserve SCP-682's body/animated tail
    -- ray and separated shortened lane while enforcing the new focus aperture.
    local u,v=Evasion.sample(math.max(0,stamp-t.start),t.duration,t.side,t.depth,t.rarity,t.move)
    local y=if t.doctor then t.floor or part.Size.Y/2 else (t.floor or 3)+math.abs(math.sin(stamp*5+id))*.7
    local view
    if is682 then
        u,v=reptile.laneX(u,stamp-t.start,t.duration,t.side),reptile.laneZ(v,t.side)
        local shift=Vector3.new(u,y,v)-part.Position
        view=reptile.aim(part,o-shift,d,t.side)+shift-o
    else
        local center=Vector3.new(u,y,v)
        if part.PivotOffset then
            local yaw=t.yaw or t.side*math.pi/2
            center+=CFrame.Angles(0,yaw,0):VectorToWorldSpace(part.PivotOffset:Inverse().Position)
        end
        view=bodyPoint(t,center-o,d)
    end
    local slack=if finish then 0 else C.optics.sampleSlack
    if not inFrame(delta,d,slack) and not inFrame(view,d,slack) then return false end
    if not visible(o,delta) or (finish and not visible(o,view)) then return false end
    return true,view
end
local function validDrill(p,root)
    local pen=world.Pens["Pen"..p.seat]
    local point=pen.Base.Position+Vector3.new(0,3,-C.drill.offset)
    return (root.Position-point).Magnitude<=C.drill.reach and root.Parent:FindFirstChild("Camera")~=nil
end
local function drillSample(p,sample,root)
    if not validDrill(p,root) then return false end
    local pen=world.Pens["Pen"..p.seat]
    local trainer=pen.Stock:FindFirstChild("Training")
    if not trainer or trainer:GetAttribute("Trainer")~=p.seat then return false end
    local o,d=sample.origin,sample.direction
    if typeof(o)~="Vector3" or typeof(d)~="Vector3" then return false end
    local target=trainer.PrimaryPart.Position
    local eye=target+Vector3.new(0,1.1,-7)
    return (o-eye).Magnitude<.25 and math.abs(d.Magnitude-1)<.01 and d:Dot((target-eye).Unit)>.989
end
local function award(target)
    retire(target)
end
-- Isolated admin adapter uses the existing profile, HUD and lane lifecycle.
require(script.Parent.AdminService)(C,G,{
    eventStatus=function() return anomalies:adminStatus() end,
    adminEvent=function(spec)
        local now=workspace:GetServerTimeNow()
        local ok,msg
        if spec.op=="eventStart" then
            ok,msg=anomalies:forceStart(spec.eventType,spec.location,now)
        elseif spec.op=="eventStop" then
            ok,msg=anomalies:forceStop(spec.eventId,now)
        else return false,"Неверная команда" end
        if ok then
            local state=anomalies.state
            R:SetAttribute("AnomalyState",if state then http:JSONEncode(state) else nil)
        end
        return ok,msg
    end,
    adminDrink=adminDrink,drinkStatus=drinkStatus,
    dailyStatus=function(pl)
        local p=G.profiles[pl.UserId]
        if p then return {nextFree=p.daily and p.daily.nextFree or 0,lastTest=lastTest[pl],pending=daily.pending(p)} end
    end,
    daily=function(pl,op)
        local p=G.profiles[pl.UserId]
        local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
        if not p or G.pending[pl.UserId] or G.training[pl.UserId] or (root and atDeck(root.Position)) then
            return false,"Выйди из режима съёмки"
        end
        if op=="dailyReset" then
            local saved,err=commitReward(pl,p,"reset")
            if not saved then return false,err end
            event:FireClient(pl,"daily",saved)
            return true,"Таймер сброшен"
        end
        local offer=if op=="dailyTest" then daily.test(p) else daily.preview(p)
        if offer.test then lastTest[pl]=offer.result end
        event:FireClient(pl,"dailyAdmin",offer)
        return true,"Терминал открыт"
    end,
    sync=function(pl,p,op)
        if op=="xp" then
            local pen=world.Pens["Pen"..p.seat]
            local stock=pen and pen:FindFirstChild("Stock")
            local trainer=stock and stock:FindFirstChild("Training")
            if trainer then trainer:SetAttribute("EffectStage",C.effect(p)) end
        end
        state(pl,"Админ • данные обновлены")
    end,
    cancel=function(pl)
        practice(pl,G.profiles[pl.UserId],false)
        G.cancel(pl.UserId)
    end,
    home=function(pl,p)
        practice(pl,p,false)
        G.cancel(pl.UserId)
        if not pl.Character then return false,"Персонаж недоступен" end
        home(pl,p)
        return true,"Игрок перемещён домой"
    end,
    spawn=function(kind)
        local species=C.species[kind]
        if not species then return false,"Неизвестный SCP" end
        local lane=(species.zone-1)*8+1
        local id,old
        for key,t in G.live do
            if t.lane==lane then id,old=key,t break end
        end
        spawnTarget(lane,kind)
        if old then
            G.live[id]=nil
            old.model:Destroy()
        end
        return true,"SCP появился в зоне "..species.zone
    end,
})
local limits={}
Players.PlayerRemoving:Connect(function(pl) limits[pl]=nil end)
event.OnServerEvent:Connect(function(pl,op,id,aim)
    local uid=pl.UserId
    local p=G.profiles[uid]
    local now=workspace:GetServerTimeNow()
    if not p or type(op)~="string" then return end
    local q=limits[pl] or {since=now,n=0}
    if now-q.since>=1 then q={since=now,n=0} end
    limits[pl]=q q.n+=1
    if q.n>40 then G.cancel(uid) return end
    if op=="cancel" then G.cancel(uid) return end
    if op=="sync" then
        if now-(last[pl] or 0)>.25 then state(pl) last[pl]=now end
        return
    end
    local root=pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
    local hum=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health<=0 then G.cancel(uid) return end
    if op=="developed" then deliver(pl,p,id) return end
    if G.pending[uid] then return end
    if op=="endPractice" then practice(pl,p,false) return end
    if op=="daily" or op=="spin" then
        if not G.training[uid] and not G.focus[uid] and type(id)=="number" and aim==nil then terminal(pl,p,op,id) end
        return
    end
    if op=="begin" or op=="hold" or op=="finish" or op=="lost" then
        if type(aim)~="table" or type(id)~="number" or id%1~=0 then G.cancel(uid) return end
        for key in aim do
            if key~="origin" and key~="direction" and key~="token" then G.cancel(uid) return end
        end
        local t=G.live[id]
        if t and (t.model.Parent~=targets or now<t.start or now>=t.expires) then t=nil end
        local valid,view
        local attempt=G.focus[uid]
        if op=="lost" then
            valid=false -- A loss can only suspend an existing lock.
        elseif G.training[uid] then valid=drillSample(p,aim,root)
        else
            valid,view=checkSample(p,t,aim,root,Quality.viewTime(now,pl:GetNetworkPing()),id,op=="finish")
        end
        local ok,msg,item,drilled=G.track(uid,op,id,now,aim.token,valid)
        if ok and t and (op=="begin" or op=="hold") and Evasion.tuning[t.rarity] then
            local at,dx,dz=Evasion.plan(t,t.rarity,now,dodgeRoll)
            if at then
                t.move=Vector3.new(at,dx,dz)
                if not t.model:GetAttribute("DodgeUntil") then t.model:SetAttribute("DodgeUntil",t.evadeUntil) end
                t.model:SetAttribute("Dodge",t.move)
            end
        end
        local xpBefore=p.xp
        local record,xpGain
        if ok and op=="lost" then
            local q=attempt.quality
            if q then Quality.observe(attempt,now,q.x,q.y,0,false) end
        elseif ok and t and view then
            local f=G.focus[uid] or attempt
            local x,y,composition=Quality.measure(t.model.PrimaryPart,view,aim.direction.Unit,t.kind==6)
            Quality.observe(f,now,x,y,composition,valid)
            -- Only a validated sample during a real maneuver counts. A previous
            -- player's expired dodge or a cancelled focus gives no bonus.
            local spec=Evasion.tuning[t.rarity]
            if spec and t.move then
                local age=now-t.start-t.move.X
                if age>=0 and age<spec.duration then f.dodged=true end
            end
            if item then
                record=Quality.finish(p,f,item,view.Magnitude,valid,t.sector)
                -- false means a valid non-record. nil means no fresh score.
                if record~=nil then
                    xpGain,p.huntCarry=C.huntXP(p,t.rarity,item.quality.rank,f.dodged,now)
                    p.xp+=xpGain
                end
            end
        end
        if item then
            local impact=t.model:GetPivot()
            local active=anomalies:active(t.sector,now)
            local multiplier=G.confirmFrame(uid,item,record,xpBefore,active and active.type,frameTicket)
            local bonus=anomalies:reward(p,item,G.pending[uid],aim.origin.Z,now,t.sector)
            award(t)
            -- Presentation data is not part of the player's saved inventory.
            local shown=table.clone(item)
            shown.exposure=C.exposure(item,multiplier)
            shown.captureDepth=t.depth
            shown.newRecord=record
            shown.xpGain=xpGain
            local watchdog=math.max(C.returnDelay,Exposure.timeline(shown).finish+1.5)
            task.delay(watchdog,deliver,pl,p,item.id)
            event:FireClient(pl,public(p),msg,shown,nil,impact,bonus)
        elseif drilled then
            local trainer=world.Pens["Pen"..p.seat].Stock.Training
            trainer:SetAttribute("EffectStage",C.effect(p))
            state(pl,msg,nil,"PracticeXP")
        elseif not ok and (op~="hold" or not q.failed) then
            q.failed=true event:FireClient(pl,"miss",msg,aim.token)
        elseif ok then q.failed=false end
        return
    end
    if now-(last[pl] or 0)<.08 or op=="photo" or G.training[uid] then return end
    last[pl]=now
    if (op=="practice" or op=="dummy") and not atStation(p,root,"DummySign") then
        state(pl,"Подойди к табличке своего манекена")
        return
    end
    if (op=="take" or op=="capacity") and not atStation(p,root,"PenSign") then
        state(pl,"Подойди к табличке своего загона")
        return
    end
    -- A double-click carries the same quoted level. Only one request can spend.
    if (op=="dummy" or op=="capacity") and aim~=p[op] then
        state(pl,"Уровень изменился, проверь цену")
        return
    end
    if op=="practice" then
        if id~=p.seat or p.hand then state(pl,"Сначала освободи руки") return end
        practice(pl,p,true)
        return
    end
    if op=="place" then
        local ok,msg=yards.place(uid,p,id,aim,root)
        if ok then garden(pl,p) equip(pl.Character,p) end
        state(pl,msg,nil,ok and "Placed" or "RetryPlace")
        return
    end
    if op=="quest" and (id~=0 or aim~=nil) then return end
    if op=="quest" and (root.Position-world.Scout.Stand.Position).Magnitude>16 then state(pl,"Подойди к следопыту") return end
    if op=="back" or op=="home" then
        G.cancel(uid)
        local pos=if op=="back" then Vector3.new(math.clamp(root.Position.X,-46,46),10,14) else Vector3.new((p.seat-3.5)*34,10,34)
        pl.Character:PivotTo(if op=="home" then CFrame.lookAt(pos,pos+Vector3.zAxis) else CFrame.new(pos))
        return
    end
    if type(id)~="number" and op~="batch" then return end
    local ok,msg,item=G.act(uid,op,id,now)
    if ok then
        if op=="carry" or op=="stash" then
            if op=="carry" then home(pl,p) end
            equip(pl.Character,p)
        elseif op=="take" or op=="dummy" or op=="capacity" then garden(pl,p)
        elseif op=="camera" then equip(pl.Character,p) if atDeck(root.Position) then lift(pl.Character,true) end end
    end
    state(pl,msg,item)
end)
local poses={}
local function pose(pl)
    local char=pl.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local p=G.profiles[pl.UserId]
    if not p then return end
    local v=root.Position
    if G.training[pl.UserId] and not validDrill(p,root) then practice(pl,p,false) end
    local on=(atDeck(v) and not p.hand) or G.training[pl.UserId]~=nil
    if not on then G.cancel(pl.UserId) end
    if v.Z<-.5 or v.Y < -6 or math.abs(v.X)>110 or v.Z>86 then
        char:PivotTo(CFrame.new(0,10,19))
        G.cancel(pl.UserId)
    end
    -- Keep the existing raised camera grip until the confirmed exposure closes.
    if G.pending[pl.UserId] then return end
    local mode=if p.hand then "carry" elseif on then "focus" else "walk"
    if poses[char]==mode then return end
    poses[char]=mode
    if on and not G.training[pl.UserId] then root.CFrame=CFrame.new(v) end
    if p.hand and not char:FindFirstChild("UpperTorso") then on=true end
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
            if pl then
                updateOwnerTag(owners["Pen"..p.seat],pl.DisplayName,C.income(p))
                event:FireClient(pl,p.cash)
            end
            if seconds%60==0 then task.spawn(save,id,p) end
        end
    end
end)
game:GetService("RunService").Heartbeat:Connect(function()
    pending.tick(workspace:GetServerTimeNow(),spawnTarget)
end)
local nextRoute=0
while task.wait(.05) do
    local now=workspace:GetServerTimeNow()
    if now>=nextRoute then yards.update(now) nextRoute=now+.18 end
    if now>=anomalies.nextAt and anomalies:advance(now,G.profiles) then
        local state=anomalies.state
        R:SetAttribute("AnomalyState",if state then http:JSONEncode(state) else nil)
    end
    for _,pl in Players:GetPlayers() do pose(pl) end
    for uid,f in G.focus do
        if f.id>0 and (now-f.last>C.capture.gap or (f.lost and now-f.lost>C.capture.recovery) or not G.live[f.id] or now>=G.live[f.id].expires) then
            G.cancel(uid)
        end
    end
    for id,t in G.live do
        if now>=t.removeAt then
            G.live[id]=nil
            retire(t)
        else
            place(t,now,id)
            local folder=if now>=t.start and now<t.expires then targets else transit
            if t.model.Parent~=folder then t.model.Parent=folder end
        end
    end
end

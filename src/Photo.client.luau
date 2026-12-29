local R=game:GetService("ReplicatedStorage")
local pl=game:GetService("Players").LocalPlayer
local C=require(R:WaitForChild("Catalog"))
local remote=R:WaitForChild("Action")
local cam=workspace.CurrentCamera
local gui=Instance.new("ScreenGui")
gui.Name="SCPPhoto"
gui.ResetOnSpawn=false
gui.Parent=pl:WaitForChild("PlayerGui")
local hex=Color3.fromHex
local ink="162240"
local function box(parent,class,x,y,w,h,color,caption)
    local b=Instance.new(class)
    b.Size=UDim2.fromOffset(w,h)
    b.Position=UDim2.fromOffset(x,y)
    b.BackgroundColor3=hex(color or ink)
    b.BorderSizePixel=0
    if caption then
        b.Text=caption
        b.TextSize=20
        b.Font=Enum.Font.GothamBlack
        b.TextColor3=Color3.new(1,1,1)
        local outline=Instance.new("UIStroke")
        outline.Thickness=2
        outline.Color=hex(ink)
        outline.Parent=b
    end
    local edge=Instance.new("UIStroke")
    edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    edge.Thickness=3
    edge.Color=hex(ink)
    edge.Parent=b
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,13)
    local grad=Instance.new("UIGradient")
    grad.Rotation=90
    grad.Color=ColorSequence.new(hex("FFFFFF"),hex("C5D2F2"))
    grad.Parent=b
    b.Parent=parent
    return b
end
local function button(parent,x,y,w,h,c,title,fn)
    local b=box(parent,"TextButton",x,y,w,h,c,title)
    b.Activated:Connect(fn)
    return b
end
local function send(op,id,aim) remote:FireServer(op,id or 0,aim) end
local function anchor(x,y)
    local frame=Instance.new("Frame")
    frame.BackgroundTransparency=1
    frame.Position=UDim2.fromScale(x,y)
    frame.Size=UDim2.fromOffset(0,0)
    frame.Parent=gui
    local scale=Instance.new("UIScale",frame)
    local function size() scale.Scale=math.clamp(math.min(cam.ViewportSize.X/1270,cam.ViewportSize.Y/780),.42,1.5) end
    size()
    cam:GetPropertyChangedSignal("ViewportSize"):Connect(size)
    return frame
end
local left,center,bottom,top=anchor(0,.5),anchor(.5,.5),anchor(.5,1),anchor(.5,0)
local money=box(anchor(1,0),"TextLabel",-280,18,258,46,"39D965","$100")
local xp=box(top,"TextLabel",-222,16,444,42,"27BAFF","SCP PHOTO")
local toast=box(top,"TextLabel",-288,74,576,44,"FFAD21","Сними объект или тренируйся в загоне")
local p,window,page,scope
local lane=1
local controls=game:GetService("ContextActionService")
local function notice(text)
    toast.Text=text toast.Visible=true
    task.delay(2.5,function() if toast.Text==text then toast.Visible=false end end)
end
local function close()
    if window then window:Destroy() end
    window=nil page=nil
end
local function normal()
    if scope then
        scope:Destroy() scope=nil controls:UnbindAction("HoldPose")
        cam.CameraType=Enum.CameraType.Custom cam.FieldOfView=70
        local hum=pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
        if hum then cam.CameraSubject=hum end
    end
    left.Visible=true bottom.Visible=true
end
local function open(name)
    if not p then return end
    normal() close()
    page=name
    window=box(center,"Frame",-348,-257,696,514,"E8F7FF")
    box(window,"TextLabel",14,12,604,48,"20B7FA",string.upper(name).."   •   SCP PHOTO")
    button(window,630,12,50,48,"FF4363","×",close)
    local scroll=Instance.new("ScrollingFrame")
    scroll.Position=UDim2.fromOffset(12,74)
    scroll.Size=UDim2.fromOffset(674,425)
    scroll.BackgroundTransparency=1 scroll.BorderSizePixel=0
    scroll.ScrollBarThickness=6 scroll.Parent=window
    local y=4
    local function row(text,col,a,fn,b,fn2)
        local label=box(scroll,"TextLabel",5,y,652,62,col,text)
        label.TextSize=17
        label.TextXAlignment=Enum.TextXAlignment.Left
        local pad=Instance.new("UIPadding",label)
        pad.PaddingLeft=UDim.new(0,12)
        if a then button(scroll,481,y+7,168,48,"4CE76B",a,fn).TextSize=17 end
        if b then button(scroll,320,y+7,151,48,"FF9B29",b,fn2).TextSize=16 end
        y+=73
    end
    if name=="Камеры" then
        for i,c in C.cameras do
            row(c[1].."   •   Удача ×"..c[3].."   •   +"..(i-1)*12 .." м",c[4],if p.cam==i then "В руках" elseif p.owned[tostring(i)] then "Взять" else C.money(c[2]),function() send("camera",i) end)
        end
    elseif name=="Индекс" then
        for z,v in C.zones do
            row(v[1].."   "..C.count(p,z).."/8",v[3],p.claimed[tostring(z)] and "Получено" or "+"..C.money(z*500),function() send("collect",z) end)
            for i,s in C.species do
                if s.zone~=z then continue end
                local found=p.seen[tostring(i)]
                row(s.key.."   •   "..(found and s.name.."   /   "..C.rarity[s.rarity][1] or "???"),found and s.color or "72829D")
            end
        end
    elseif name=="Альбом" then
        local sum=0
        for _,v in p.bag do sum+=v.price end
        row("Свободные снимки   "..#p.bag.."/80","A77AFF","Все "..C.money(sum),function() open("Продажа") end)
        for j=#p.bag,1,-1 do
            local v=p.bag[j]
            local s=C.species[v.kind]
            row(s.name.." • "..C.mutations[v.mut][1].." • +"..C.money(v.rate).."/с",s.color,"В загон",function() send("place",v.id) end,"Продать "..C.money(v.price),function() send("sell",v.id) end)
        end
    elseif name=="Продажа" then
        row("Продать все свободные снимки?","FF755A","Подтвердить",function() send("all") open("Альбом") end)
    elseif name=="Загон" then
        row("Манекен   •   +"..C.dummy[p.dummy][1].." XP","18BFFA","Тренировка",function() send("train",p.seat) end)
        for _,v in {{"dummy","Манекен",C.dummy},{"capacity","Вместимость",C.pens}} do
            local n=p[v[1]]
            row(v[2].."   •   Ур. "..n,"FFAE32",n==#v[3] and "Максимум" or "↑ "..C.money(v[3][n][2]),function() send(v[1],p.seat) end)
        end
        row("Мой загон   "..#p.pen.."/"..C.pens[p.capacity][1].."   •   +"..C.money(C.income(p)).."/с","42DD86","К загону",function() close() send("home") end)
        for _,v in p.pen do row(C.species[v.kind].name.."   +"..C.money(v.rate).."/с",C.species[v.kind].color,"Забрать",function() send("take",v.id) end) end
    elseif name=="Задание" then
        row("Янтарный каньон   •   от 60 XP","FFA634","К следопыту",function() close() send("scout") end)
        row("Сними 3 объекта в каньоне   "..p.score.."/3","B26FFF",({"Принять","Забрать $600","Выполнено"})[p.quest+1],function() send("quest") end)
    end
    scroll.CanvasSize=UDim2.fromOffset(0,y+4)
end
for i,t in {{"Альбом","FF9C28"},{"Загон","4FE567"},{"Камеры","23BCFF"},{"Индекс","AC71FF"},{"Задание","FF567E"}} do
    button(left,18,(i-3)*62-26,146,51,t[2],t[1],function() open(t[1]) end)
end
local function shootMode()
    if not p then return end
    close() normal() send("launch")
    left.Visible=false bottom.Visible=false
    scope=anchor(.5,1) controls:BindActionAtPriority("HoldPose",function() return Enum.ContextActionResult.Sink end,false,3000,unpack(Enum.PlayerActions:GetEnumItems()))
    cam.CameraType=Enum.CameraType.Scriptable
    local info=box(scope,"TextLabel",-190,-80,380,52,"20B7FF","")
    local function move(delta)
        local nextLane=math.clamp(lane+delta,1,8)
        local d=27+(nextLane-1)*54
        if d>C.range(p) then notice("Нужно "..d.." м • тренируйся в загоне") return end
        lane=nextLane
        cam.FieldOfView=math.clamp(math.deg(2*math.atan(1.04*cam.ViewportSize.Y/cam.ViewportSize.X)),60,95)
        cam.CFrame=CFrame.lookAt(Vector3.new(0,16,48-d),Vector3.new(0,3,-d))
        info.Text=C.zones[math.ceil(lane/4)][1].."   •   "..d.." м"
    end
    move(0)
    button(scope,-321,-80,119,52,"FFAF26","Ближе",function() move(-1) end)
    button(scope,202,-80,119,52,"FFAF26","Дальше",function() move(1) end)
    button(scope,340,-80,120,52,"FF4261","Выход",normal)
    notice("Нажми на объект, чтобы сделать снимок")
end
button(bottom,-145,-84,290,61,"FFAE1A","СНИМАТЬ",shootMode).TextSize=26
game:GetService("UserInputService").InputBegan:Connect(function(input,used)
    if used or not scope then return end
    if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
    local ray=cam:ScreenPointToRay(input.Position.X,input.Position.Y)
    local depth=27+(lane-1)*54
    local point=ray.Origin+ray.Direction*((-depth-ray.Origin.Z)/ray.Direction.Z)
    local best,dist=nil,5
    for _,m in workspace.Patrol.Targets:GetChildren() do
        if m.PrimaryPart and m:GetAttribute("Depth")==depth then
            local d=(point-m.PrimaryPart.Position).Magnitude
            if d<dist then best=m dist=d end
        end
    end
    if best then send("photo",tonumber(best.Name),point) else notice("Промах") end
end)
local function refresh()
    money.Text=C.money(p.cash).."   +"..C.money(C.income(p)).."/с"
    xp.Text=C.cameras[p.cam][1].."   •   "..p.xp.." XP   •   "..C.range(p).." м"
end
remote.OnClientEvent:Connect(function(data,msg,item,menu)
    if type(data)=="number" then if p then p.cash=data refresh() end return end
    if not data then return end
    p=data refresh()
    if item then
        notice(C.species[item.kind].name.."   •   "..C.mutations[item.mut][1].."   ×"..item.size.."   +"..C.money(item.rate).."/с")
        local flash=Instance.new("Frame")
        flash.Size=UDim2.fromScale(1,1) flash.BackgroundColor3=Color3.new(1,1,1)
        flash.Parent=gui
        game:GetService("TweenService"):Create(flash,TweenInfo.new(.24),{BackgroundTransparency=1}):Play()
        game:GetService("Debris"):AddItem(flash,.3)
    elseif msg then notice(msg) end
    if menu or page then open(menu or page) end
end)
pl.CharacterAdded:Connect(normal)
repeat send("sync") task.wait(.5) until p

-- Presentation only. The server sends both the priced legend and the selected index.
local Wheel={}
local C=require(script.Parent.Catalog)
local H=Color3.fromHex
local size=384
local surface
local function disc(sectors)
    if surface then return surface end
    local pixels=buffer.create(size*size*4)
    local colors={}
    for i,s in ipairs(sectors) do colors[i]=H(s.tint) end
    for y=0,size-1 do
        for x=0,size-1 do
            local dx,dy=x+.5-size/2,y+.5-size/2
            local radius=math.sqrt(dx*dx+dy*dy)
            if radius>192 or radius<41 then continue end
            local a=(math.deg(math.atan2(dx,-dy))+22.5)%360
            local c=colors[math.floor(a/45)+1]
            local edge=math.min(a%45,45-a%45)*radius*.017453
            local gain=.24+.37*(radius/192)^2
            if radius>184 or radius<53 then gain=.98
            elseif radius>179 or radius<57 then gain=.14
            elseif edge<4 then gain=.72 end
            if edge<1.6 then gain=.05 end
            local offset=4*(y*size+x)
            buffer.writeu8(pixels,offset,math.floor(c.R*gain*245))
            buffer.writeu8(pixels,offset+1,math.floor(c.G*gain*245))
            buffer.writeu8(pixels,offset+2,math.floor(c.B*gain*245))
            buffer.writeu8(pixels,offset+3,255)
        end
    end
    local img=game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(size,size)})
    img:WritePixelsBuffer(Vector2.zero,img.Size,pixels)
    surface=img
    return img
end
function Wheel.goal(index,reduced)
    return (reduced and 2 or 4)*360+(-(index-1)*45)%360
end
function Wheel.ease(u)
    return 1-(1-u)^4*(1+4*u)
end
function Wheel.amount(r)
    if r.cash==0 then return "+"..r.xp.." XP" end
    local amount=C.money(r.cash)
    return "+"..amount..(r.xp>0 and ("  +"..r.xp.." XP") or "")
end
function Wheel.mount(gui,K,send,close,option)
    local audio=require(script.Parent.CaptureAudio)
    local root=K.panel(gui,0,0,1024,620,"152D39","09121F",24,"48DBC9",true)
    root.Name="Window" root.ZIndex=9 root.AnchorPoint=Vector2.new(.5,.5)
    root.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale",root)
    local label=K.label
    label(root,27,9,425,48,"Колесо наград",34,"EBFFFD",true)
    local sub=label(root,465,13,455,39,"SCP    /    ТЕРМИНАЛ СНАБЖЕНИЯ",16,"77EBDD")
    local exit=K.button(root,950,10,52,48,"red","×",close,35)
    local left=K.new(root,"Frame",12,70,480,530)
    local right=K.new(root,"Frame",494,75,510,532)
    local function resize()
        local v=gui.AbsoluteSize
        local portrait=v.X<v.Y*.86
        local w,h=if portrait then 548 else 1024,if portrait then 1148 else 620
        root.Size=UDim2.fromOffset(w,h)
        scale.Scale=math.clamp(math.min((v.X-20)/w,(v.Y-18)/h),.15,1.55)
        sub.Visible=not portrait
        exit.Position=UDim2.fromOffset(w-72,10)
        left.Position=UDim2.fromOffset(portrait and 34 or 12,70)
        right.Position=if portrait then UDim2.fromOffset(19,600) else UDim2.fromOffset(494,75)
    end
    resize()
    local layout=gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    local function ring(parent,x,y,d,c,c2,line)
        return K.panel(parent,x,y,d,d,c,c2,d/2,line,true)
    end
    ring(left,17,11,446,"577488","182B39","09111C")
    ring(left,22,16,436,"111C2C","08101D","50D7D1")
    for j=0,63 do
        local a=math.rad(j*360/64)
        local tick=K.new(left,"Frame",238+205*math.sin(a),228-205*math.cos(a),4,12)
        tick.Rotation=math.deg(a)
        tick.BackgroundTransparency=0 tick.BackgroundColor3=H(j%8==0 and "FFE77C" or "548293")
    end
    local rotor=K.new(left,"Frame",48,42,384,384)
    rotor.Name="Rotor"
    local hub=ring(left,190,184,100,"264152","091722","9DF6DF")
    label(hub,0,12,100,47,"SCP",30,"DBFFFA")
    local code=label(hub,2,55,96,26,"24 H",17,"5CEADC")
    local pin=label(left,205,-14,70,72,"▼",55,"FFD74C")
    pin.ZIndex=5
    local status=label(left,4,471,472,48,"Связь с сервером…",23,"80FFDB")
    status.Name="DailyTimer"
    label(right,4,0,288,32,"РЕСУРСЫ",18,"89AFBF",true)
    label(right,275,0,132,32,"КОЛИЧЕСТВО",16,"89AFBF")
    label(right,419,0,86,32,"ШАНС",16,"89AFBF")
    local rows,badges,sectorAmounts={},{},{}
    local function icons(parent,r,x,y,d)
        if r.cash~=0 and r.xp>0 then
            K.icon(parent,"Coins",x-d*.16,y,d*.85)
            K.icon(parent,"XP",x+d*.34,y+d*.18,d*.81)
        else K.icon(parent,r.cash~=0 and "Coins" or "XP",x,y,d) end
    end
    local function populate(sectors)
        if #rows>0 then return end
        local ok,img=pcall(disc,sectors)
        if ok then
            local pic=K.new(rotor,"ImageLabel",0,0,384,384)
            pic.ImageContent=Content.fromObject(img)
        end
        for i,r in ipairs(sectors) do
            local a=math.rad(45*(i-1))
            local x,y=192+122*math.sin(a),192-122*math.cos(a)
            if not ok then
                local segment=K.panel(rotor,x-39,y-62,78,124,"193044","0C1C29",22,r.tint,true)
                segment.Rotation=45*(i-1)
            end
            local group=K.new(rotor,"Frame",x-40,y-37,80,74)
            icons(group,r,18,0,44)
            label(group,0,43,80,30,r.weight.."%",21,"FFFFFF")
            badges[i]=group
            local row=K.panel(right,4,36+(i-1)*51,500,45,"203848","142736",10,false,true)
            row.Name="Sector"..i
            K.panel(row,0,4,5,37,r.tint,nil,3,false,true)
            icons(row,r,17,6,33)
            label(row,60,2,165,41,r.name,18,r.tint,true)
            sectorAmounts[i]=label(row,222,2,196,41,"",19)
            label(row,420,2,75,41,r.weight.."%",20,r.tint)
            rows[i]=row
        end
    end
    local info,started,goal,waiting,requesting,lastTick,reduce
    local sentAt=os.clock()
    local spin=K.button(right,4,455,500,69,"lime","Запрос…",function()
        if not info or started or waiting or requesting or info.test or info.pending or workspace:GetServerTimeNow()<info.nextFree then return end
        waiting=true sentAt=os.clock()
        send("spin",info.revision)
    end,25)
    spin.Name="DailySpin"
    local resultBox=K.panel(right,4,455,500,69,"225A62","0C303A",13,"8BFFE1",true)
    resultBox.Name="DailyResult" resultBox.Visible=false
    local resultText=label(resultBox,5,0,490,30,"",17,"87FFDD")
    local amount=label(resultBox,4,26,492,41,"",28)
    local function sound(name)
        if option("sound") then audio.play(root,name,.58,1) end
    end
    local function turn(angle)
        rotor.Rotation=angle
        for _,badge in badges do badge.Rotation=-angle end
    end
    local function finish()
        local r=info.result
        started=nil
        turn(goal)
        pin.Rotation=0
        code.Text="0"..r.index
        K.line(rows[r.index],3,r.tint)
        spin.Visible=false resultBox.Visible=true
        hub.UIStroke.Color=H(r.tint)
        resultText.Text=info.test and "ТЕСТ • БЕЗ НАЧИСЛЕНИЯ" or "РЕСУРСЫ ПОЛУЧЕНЫ"
        amount.Text=Wheel.amount(r)
        if not reduce then
            hub.UIStroke.Thickness=5
            game:GetService("TweenService"):Create(hub.UIStroke,TweenInfo.new(.5),{Thickness=2}):Play()
            local k=Instance.new("UIScale",resultBox)
            k.Scale=.88
            game:GetService("TweenService"):Create(k,TweenInfo.new(.3,Enum.EasingStyle.Back),{Scale=1}):Play()
        end
        sound("lock")
    end
    local function timer()
        if not info then return end
        local leftTime=math.max(0,math.ceil(info.nextFree-workspace:GetServerTimeNow()))
        if started then
            status.Text=info.test and "Тестовая прокрутка" or "Распределение ресурсов…"
        elseif info.pending then status.Text="Ожидание сохранения"
        elseif leftTime>0 then
            status.Text=("До попытки   %02d:%02d:%02d"):format(math.floor(leftTime/3600),math.floor(leftTime/60)%60,leftTime%60)
        else status.Text="Бесплатная попытка доступна!" end
        if not started and not info.test and not info.pending and leftTime==0 and not spin.Visible then
            resultBox.Visible=false spin.Visible=true info.result=nil
        end
        local ready=not waiting and not started and not info.pending and leftTime==0
        spin.TextLabel.Text=if info.pending then "Сохранение…" elseif waiting then "Подтверждение…" elseif started then "Вращение…" elseif ready then "Крутить бесплатно" else "Попытка использована"
        spin.UIGradient.Enabled=ready
        spin.BackgroundColor3=H(ready and "FFFFFF" or "324759")
    end
    local refresh=0
    local step=game:GetService("RunService").RenderStepped:Connect(function(dt)
        local now=os.clock()
        if started then
            local u=math.min(1,(now-started)/3.6)
            local angle=goal*Wheel.ease(u)
            turn(angle)
            if not reduce then hub.UIStroke.Thickness=2+1.6*math.sin(math.pi*u) end
            local sector=math.floor((angle+22.5)/45)
            if lastTick~=sector then
                lastTick=sector
                if not reduce then pin.Rotation=-11 end
                if not reduce or u>.6 then sound("tick") end
            end
            pin.Rotation*=math.max(0,1-dt*18)
            if u>=1 then finish() timer() end
        elseif now>=refresh then
            refresh=now+.2
            if (not info or not info.test) and now-sentAt>4 then
                sentAt=now requesting=true send("daily")
            end
            timer()
        end
    end)
    root.Destroying:Connect(function() step:Disconnect() layout:Disconnect() end)
    local function receive(data)
        if started or (info and data.revision<info.revision) then return end
        waiting=false requesting=false sentAt=os.clock() info=data
        populate(data.sectors)
        for i,reward in ipairs(data.sectors) do sectorAmounts[i].Text=Wheel.amount(reward) end
        if data.result then
            spin.Visible=true resultBox.Visible=false
            reduce=not option("flash") or not option("shake")
            started=os.clock() lastTick=0
            goal=Wheel.goal(data.result.index,reduce)
            sound("spin")
        elseif data.last and data.nextFree>workspace:GetServerTimeNow() then
            resultText.Text="ПОСЛЕДНЯЯ ВЫДАЧА"
            amount.Text=Wheel.amount(data.last)
            spin.Visible=false resultBox.Visible=true
            turn(Wheel.goal(data.last.index,true))
        end
        timer()
    end
    return root,receive
end
return Wheel

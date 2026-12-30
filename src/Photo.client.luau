local R=game:GetService("ReplicatedStorage")
local pl=game:GetService("Players").LocalPlayer
local C=require(R:WaitForChild("Catalog"))
local A=require(R:WaitForChild("Models"))
local K=require(R:WaitForChild("Kit"))
local remote=R:WaitForChild("Action")
local cam=workspace.CurrentCamera
local gui=Instance.new("ScreenGui")
-- The built-in roster consumes clicks over Quest / Exit even while translucent.
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
gui.DisplayOrder=10
gui.Name="SCPPhoto" gui.ResetOnSpawn=false gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Parent=pl:WaitForChild("PlayerGui")
local label,button,box,icon,preview=K.label,K.button,K.panel,K.icon,K.preview
local function send(op,id,aim) remote:FireServer(op,id or 0,aim) end
local function anchor(x,y)
    local frame=Instance.new("Frame")
    frame.BackgroundTransparency=1
    frame.Position=UDim2.fromScale(x,y)
    frame.Size=UDim2.fromOffset(0,0)
    frame.Parent=gui
    local scale=Instance.new("UIScale",frame)
    local function size() scale.Scale=math.clamp(math.min(cam.ViewportSize.X/1270,cam.ViewportSize.Y/780),.42,1.85) end
    size()
    cam:GetPropertyChangedSignal("ViewportSize"):Connect(size)
    return frame
end

local left,right,cash,top,hot=anchor(0,.5),anchor(1,.5),anchor(0,1),anchor(1,0),anchor(.5,1)
local center,tip=anchor(.5,.5),anchor(.5,0)
center.ZIndex=8 tip.ZIndex=10
local p,win,page,sight
local selected,zone,slot=1,1,nil
local money=label(cash,57,-59,235,44,"$100",34,"80FF4C",true)
local xp=label(cash,56,-103,310,40,"0 XP",21,"FF6254",true)
local skill=box(cash,14,-144,271,34,"322956","151027",12)
local gauge=box(skill,2,2,5,30,"6FE1FF","1C82FF",10,false,true)
local meters=label(skill,2,0,267,34,"",18)
icon(cash,"Coins",9,-62,46) icon(cash,"XP",9,-106,46)
local toast=label(tip,-370,1,740,53,"",33)
local serial=0
local function notice(s)
    serial+=1 local n=serial
    tip.Position=UDim2.fromScale(.5,sight and sight.active and .8 or 0)
    toast.Text=s
    task.delay(2,function() if n==serial then toast.Text="" end end)
end
if game:GetService("UserInputService").TouchEnabled then
    -- Keep counters above the left menu and clear of the mobile jump/move area.
    local function layout()
        cash.Position=UDim2.new(0,0,0,math.ceil(153*cash.UIScale.Scale))
    end
    cash.UIScale:GetPropertyChangedSignal("Scale"):Connect(layout)
    layout()
end
local function hud(show)
    for _,v in {left,right,top,hot,cash} do v.Visible=show end
end
local function close()
    if win then win:Destroy() end
    win=nil page=nil slot=nil
    cash.Visible=true hud(true)
end
local function progress(parent,x,y,w,h,f,txt)
    local track=box(parent,x,y,w,h,"343440","16131B",12)
    if f>0 then box(track,0,0,math.max(10,w*f),h,"FBFF71","6FEE12",12,false) end
    label(track,0,0,w,h,txt,23)
    return track
end
local function rarity(i) return C.rarity[C.species[i].rarity] end
local function card(parent,x,y,w,h,i,mut,hidden)
    local col=rarity(i)[2]
    local b=box(parent,x,y,w,h,col,Color3.fromHex(col):Lerp(Color3.fromHex("241451"),.36):ToHex(),15,"555266")
    preview(b,A.creature(i,mut or 1),0,0,w,h,hidden)
    return b
end
local open
local Strip=require(R:WaitForChild("CameraStrip"))
local cameraOffset=0
local function shop()
    win=K.window(center,1020,594,"Магазин камер",false,close)
    local window=win
    local scroll=Strip.new(#C.cameras,cameraOffset)
    local viewport=K.new(window,"Frame",10,95,Strip.width,410)
    viewport.Name="CameraViewport" viewport.ClipsDescendants=true viewport.Active=true
    local strip=K.new(viewport,"Frame",0,0,scroll.content,410)
    strip.Name="CameraStrip"
    local track=box(window,14,508,992,7,"393542","272330",3,false,true)
    local thumbWidth=992*Strip.width/scroll.content
    local thumb=box(track,0,0,thumbWidth,7,"FFF2AC","FFC446",3,false,true)
    track.Visible=scroll.max>0
    local input=game:GetService("UserInputService")
    local playerGui=gui.Parent
    local active,mouseGesture=nil,nil
    local gestures=setmetatable({},{__mode="k"})
    local dead=false
    local links={}
    local function connect(signal,fn) table.insert(links,signal:Connect(fn)) end
    local function render()
        cameraOffset=scroll.offset
        strip.Position=UDim2.fromOffset(-scroll.offset,0)
        thumb.Position=UDim2.fromOffset(scroll.max>0 and (992-thumbWidth)*scroll.offset/scroll.max or 0,0)
    end
    local function overViewport(position)
        -- Hit-test in Roblox input coordinates, so the scaled UI and safe inset agree.
        for _,object in playerGui:GetGuiObjectsAtPosition(position.X,position.Y) do
            if object==viewport then return true end
        end
        return false
    end
    local function pointer(kind)
        return kind==Enum.UserInputType.MouseButton1 or kind==Enum.UserInputType.Touch
    end
    local function choose(i)
        if dead or win~=window or not p then return end
        if i~=p.cam and Strip.revealed(p,i) then send("camera",i) end
    end
    local function activate(i,activation)
        if not activation then return end
        if not pointer(activation.UserInputType) then
            -- Keyboard/gamepad keep native GuiButton activation; pointer gestures are checked below.
            choose(i)
            return
        end
        local g=gestures[activation]
        if not g and activation.UserInputType==Enum.UserInputType.MouseButton1 then g=mouseGesture end
        if not g then return end
        if g.finished then
            if g.click and not g.used then g.used=true choose(i) end
        else
            -- Activated and InputEnded may arrive in either order. Never buy until
            -- the complete pointer trajectory is known to have been a click.
            g.pending=i
        end
    end
    for i,c in ipairs(C.cameras) do
        local x=scroll.firstX+(i-1)*Strip.pitch
        if not Strip.revealed(p,i) then
            -- All locked slots look identical. Never construct their actual camera
            -- model, display its color/rarity, or create a purchase control.
            local a=box(strip,x,4,235,400,"45414F","211D2B",17,"665F73")
            a.Name="CameraCard"..i
            label(a,0,8,235,37,"???",28,"DAD4E4")
            label(a,0,44,235,26,"ЗАСЕКРЕЧЕНО",18,"BCC1D0")
            local silhouette=icon(a,"Camera",51,77,133)
            silhouette.ImageColor3=Color3.fromHex("15131D")
            label(a,0,103,235,85,"?",48,"777183")
            label(a,0,226,235,36,"???",26,"9D97AA")
            label(a,10,273,215,37,"Открой предыдущую камеру",18,"B6ABC9")
            local closed=box(a,11,328,213,58,"56515F","35323E",14)
            label(closed,4,2,205,54,"Закрыто",26,"C8C2D3")
            continue
        end
        local owned=p.owned[tostring(i)]
        local a=box(strip,x,4,235,400,c[4],Color3.fromHex(c[4]):Lerp(Color3.fromHex("141127"),.56):ToHex(),17)
        a.Name="CameraCard"..i
        label(a,0,8,235,37,c[1],28)
        label(a,0,44,235,26,C.rarity[c[5]][1],18)
        preview(a,A.camera(i),0,61,235,157)
        icon(a,"Dice",15,205,45)
        label(a,62,209,64,40,"×"..c[3],26,nil,true)
        label(a,110,209,115,40,"Удача",19)
        label(a,0,250,235,35,string.format("Фокус  %.2f с",c.focus),20)
        local detail=c.assist>0 and ("Помощь  "..math.round(c.assist*100).."%") or "Ручное наведение"
        if not owned and c.catches and p.serial<c.catches then
            detail=("Сними SCP • %d / %d"):format(p.serial,c.catches)
        end
        label(a,2,286,231,31,detail,17,"FFEF86")
        button(a,11,328,213,58,p.cam==i and "gray" or owned and "blue" or "lime",
            p.cam==i and "В руках" or owned and "Взять" or C.money(c[2]),function(activation) activate(i,activation) end,26)
    end
    local function finish(ev,cancelled)
        if not active then return end
        local kind=active.input.UserInputType
        if ev and ev~=active.input and not (kind==Enum.UserInputType.MouseButton1 and ev.UserInputType==kind) then return end
        local g=active
        active=nil
        if cancelled then scroll:cancel() g.click=false
        else
            local pos=ev.Position
            g.click=scroll:finish(pos.X,pos.Y) and overViewport(pos)
        end
        g.finished=true
        render()
        if g.pending and g.click and not g.used then g.used=true choose(g.pending) end
    end
    connect(input.InputBegan,function(ev)
        if ev.UserInputType==Enum.UserInputType.MouseButton1 and not active then mouseGesture=nil end
        if dead or active or not pointer(ev.UserInputType) or not overViewport(ev.Position) then return end
        if input:GetFocusedTextBox() then return end
        if not scroll:begin(ev.Position.X,ev.Position.Y,viewport.AbsoluteSize.X/Strip.width) then return end
        local g={input=ev}
        active=g gestures[ev]=g
        if ev.UserInputType==Enum.UserInputType.MouseButton1 then mouseGesture=g end
    end)
    connect(input.InputChanged,function(ev)
        if dead then return end
        local kind=ev.UserInputType
        if kind==Enum.UserInputType.MouseWheel then
            if not active and not input:GetFocusedTextBox() and overViewport(input:GetMouseLocation()) then scroll:wheel(ev.Position.Z) end
        elseif active and (ev==active.input or (active.input.UserInputType==Enum.UserInputType.MouseButton1 and kind==Enum.UserInputType.MouseMovement)) then
            scroll:move(ev.Position.X,ev.Position.Y)
            render()
        end
    end)
    connect(input.InputEnded,function(ev)
        if active and pointer(ev.UserInputType) then finish(ev,ev.UserInputState==Enum.UserInputState.Cancel) end
    end)
    connect(input.WindowFocusReleased,function() if active then finish(nil,true) end end)
    connect(game:GetService("RunService").RenderStepped,function(dt)
        if not dead and scroll.offset~=scroll.target then scroll:step(dt) render() end
    end)
    window.Destroying:Connect(function()
        dead=true scroll:cancel() active=nil
        for _,link in links do link:Disconnect() end
        table.clear(links)
    end)
    render()
    icon(window,"Coins",35,526,47)
    label(window,94,526,220,51,C.money(p.cash),24,"87FF54",true)
    label(window,323,519,401,65,"Колёсико • тяни влево и вправо",19)
    label(window,731,519,254,65,"Дальность растёт\nу манекена",17,"FFD74D")
end
local function index()
    win=K.window(center,1000,620,"Индекс SCP",false,close)
    label(win,16,98,694,49,C.zones[zone][1].."  •  "..C.count(p,zone).."/8",27)
    local n=C.count(p,zone)
    for z,def in C.zones do
        local a=box(win,17,165+(z-1)*170,146,157,z==1 and "BFFF51" or "FFEA67",z==1 and "2FA737" or "CA6816",16,z==zone and "FFFFFF" or "241F26")
        preview(a,A.biome(z),6,24,134,111)
        label(a,3,4,140,32,def[1],17)
        label(a,0,118,146,35,C.count(p,z).."/8",24)
        K.hit(a,function() zone=z selected=(z-1)*8+1 open("Индекс") end)
    end
    local j=0
    for i,s in C.species do
        local seen=p.seen[tostring(i)]
        if s.zone~=zone then continue end
        local b=card(win,177+(j%4)*133,166+math.floor(j/4)*147,122,134,i,1,not seen)
        if selected==i then b.UIStroke.Color=Color3.new(1,1,1) b.UIStroke.Thickness=3 end
        label(b,2,2,118,27,seen and s.name or "???",18)
        label(b,1,107,120,24,seen and rarity(i)[1] or "???",16)
        K.hit(b,function() selected=i open("Индекс") end)
        j+=1
    end
    if j==0 then label(win,182,201,510,125,"Пока нет снимков",28) end
    progress(win,177,463,521,31,n/8,n.."/8")
    progress(win,16,535,681,59,C.count(p)/16,"Открыто  "..C.count(p).."/16")
    icon(win,"Index",29,525,71)
    local detail=box(win,716,98,268,278,"383544","131019",17,"484554")
    local known=p.seen[tostring(selected)]
    card(detail,8,8,252,144,selected,1,not known)
    label(detail,0,152,268,40,known and C.species[selected].name or "???",30)
    label(detail,0,191,268,28,known and (rarity(selected)[1].."  •  "..C.money(C.species[selected].rate).."/с ×1") or "???",20,known and rarity(selected)[2] or "A5A4B5")
    if known then
        require(R.QualityUI).best(K,detail,p.bestShots and p.bestShots[tostring(selected)])
    end
    local bonus=box(win,716,389,268,205,"373641","15121B",17,"484554")
    icon(bonus,"Coins",12,11,82)
    label(bonus,108,11,151,37,"За зону",21)
    label(bonus,106,48,151,45,"+"..C.money(zone*C.zoneReward),31,"8EFF61")
    label(bonus,0,92,268,35,C.zones[zone][1],23)
    local claimed=p.claimed[tostring(zone)]
    button(bonus,10,131,248,64,n==8 and not claimed and "lime" or "gray",claimed and "Получено" or n==8 and "Забрать" or "Закрыто",function() if n==8 and not claimed then send("collect",zone) end end)
end
local petList=require(R:WaitForChild("Pets"))(K,C,card,send,notice,function(name) open(name) end)
local penPage=1
local function garden()
    win=K.window(center,835,577,"Мой загон",false,close)
    local a=box(win,16,99,280,459,"48BDFF","4634A4")
    label(a,0,5,280,43,"Манекен  "..p.dummy,27)
    preview(a,A.dummy(p.dummy),0,44,280,153)
    local range,points,f=C.skillText(p)
    label(a,5,193,270,34,range,22)
    progress(a,15,230,250,36,f,points)
    button(a,12,280,256,62,"lime","Тренировка • +"..C.dummy[p.dummy][1].." XP",function()
        if p.hand then notice("Убери SCP в альбом") return end
        close() send("practice",p.seat)
    end,18)
    local nextDummy=C.dummy[p.dummy+1]
    label(a,8,343,264,34,nextDummy and "Дальше +"..nextDummy[1].." XP за кадр" or "Навык на практике",17,"FFE678")
    button(a,12,380,256,61,"gold",p.dummy==#C.dummy and "Максимум" or "Улучшить "..C.money(C.dummy[p.dummy][2]),function() send("dummy",p.seat) end)
    local m=C.pens[p.capacity]
    label(win,310,97,501,48,#p.pen.." / "..m[1].."     +"..C.money(C.income(p)).."/с",32,"98FF3F")
    local pages=math.ceil(m[1]/8)
    penPage=math.min(penPage,pages)
    if pages>1 then
        button(win,316,96,65,46,"blue","‹",function() penPage=(penPage-2)%pages+1 open("Загон") end)
        button(win,742,96,65,46,"blue","›",function() penPage=penPage%pages+1 open("Загон") end)
    end
    for j=1,8 do
        local i=j+8*(penPage-1)
        local x,y=316+(j-1)%4*126,157+math.floor((j-1)/4)*154
        local v
        for _,pet in p.pen do if pet.slot==i then v=pet break end end
        if v then
            local b=card(win,x,y,115,137,v.kind,v.mut)
            label(b,0,0,115,32,C.money(v.rate).."/с",18,"8FFF56")
            button(b,5,99,105,33,"red","Забрать",function() send("take",v.id) end,16)
        else
            local b=box(win,x,y,115,137,"524F63","262435")
            label(b,0,0,115,137,i>m[1] and "×" or "+",50,i>m[1] and "827F98" or "ADFF61")
            K.hit(b,function() if i>m[1] then notice("Нажми «Расширить»") elseif p.hand then close() send("home") else open("Альбом") end end)
        end
    end
    button(win,316,479,256,64,"gold",p.capacity==#C.pens and "Максимум" or "Расширить "..C.money(m[2]),function() send("capacity",p.seat) end)
    button(win,588,479,219,64,"blue","К загону",function() close() send("home") end)
end
function open(name)
    if not p or sight.active or sight.busy then return end
    if win then win:Destroy() end
    hud(false) cash.Visible=false page=name
    if name=="Камеры" then shop()
    elseif name=="Индекс" then index()
    elseif name=="Альбом" then win=K.window(center,920,644,"Питомцы и продажа",true,close) petList(win,p,slot) slot=nil
    elseif name=="Загон" then garden()
    else
        win=K.window(center,660,431,"Следопыт",false,close)
        icon(win,"Quest",22,110,200)
        label(win,234,109,409,51,C.zones[2][1],30)
        label(win,234,165,409,38,C.questGoal.." SCP  •  Дальность от "..C.zones[2][2].." м",21)
        progress(win,243,222,390,39,p.score/C.questGoal,p.score.."/"..C.questGoal)
        label(win,234,271,409,52,"+"..C.money(C.questReward),34,"84FF46")
        button(win,18,342,300,65,"blue","К следопыту",function() close() send("scout") end)
        button(win,335,342,306,65,p.quest==2 and "gray" or "lime",({"Принять","Забрать","Выполнено"})[p.quest+1],function() send("quest") end)
    end
end
for i,t in {{"Sell","Питомцы","Альбом"},{"Shop","Магазин","Камеры"},{"Index","Индекс","Индекс"}} do
    local a=box(left,13,(i-2)*77-30,68,68,"524B64","1D1824",13)
    a.Name=t[1] a.BackgroundTransparency=.24
    icon(a,t[1],3,-5,62)
    label(a,-4,46,76,25,t[2],16)
    K.hit(a,function() open(t[3]) end)
end
local pen=button(right,-74,-32,60,60,"gold","",function() open("Загон") end)
icon(pen,"Pen",4,4,52)
pen.Name="Garden"
local quest=button(top,-198,15,175,48,"purple","     Задание",function() open("Задание") end,21)
quest.Name="Quest"
icon(quest,"Quest",-18,-7,59)
local function bar()
    for _,child in hot:GetChildren() do if child:IsA('GuiObject') then child:Destroy() end end
    local n=math.min(7,#p.bag)
    local x=-(n+1)*26
    local start=box(hot,x,-61,49,49,"62D8FF","3064BB",9,"FFFFFF")
    icon(start,"Camera",1,1,47)
    start.Name="Shoot"
    K.hit(start,function() send("launch") end)
    for i=1,n do
        local v=p.bag[#p.bag-i+1]
        local b=card(hot,x+i*53,-61,48,49,v.kind,v.mut)
        label(b,0,-5,48,17,v.id==p.hand and "В руках" or C.money(v.rate).."/с",12,"92FF63")
        K.hit(b,function() slot=v.id open("Альбом") end)
    end
end
sight=require(R:WaitForChild("Sight"))(gui,K,C,send,anchor,function() return p end,function() return page end,hud,notice)
require(R:WaitForChild("Carry"))(gui,K,C,send,anchor,function() return p end,sight,function() return page end,open)
for i,setting in ipairs({{"flash","Вспышка"},{"shake","Тряска"},{"sound","Звук"}}) do
    local key=setting[1]
    local function title(change)
        return setting[2].." • "..(sight.option(key,change) and "вкл" or "выкл")
    end
    local control
    control=button(top,-198,77+(i-1)*43,175,35,"gray",title(false),function()
        control.TextLabel.Text=title(true)
    end,16)
end
require(R:WaitForChild("AnomalyHUD"))(gui,K,C,sight,function() return p end,function() return page end,notice)
remote.OnClientEvent:Connect(function(data,msg,item,menu,impact)
    if data=="miss" then sight.miss(msg,item) return end
    if type(data)=="number" or (type(data)=="string" and data:match("^%d+$")) then if p then p.cash=data end
    elseif data then
        if item and not sight.accept(item.id) then return end
        if page and p and not p.hand and data.hand and not item then close() end
        local previousEffect=p and C.effect(p)
        p=data
        if previousEffect and C.effect(p)>previousEffect then
            msg="Манекен • "..C.effects[C.effect(p)]
        end
        if not item then bar() end
        if menu=="PracticeXP" then sight.trained() menu=nil end
        if item then
            selected=item.kind zone=C.species[item.kind].zone
            sight.flash(item,bar,impact)
        elseif msg then notice(msg) end
        if menu or page then open(menu or page) end
    end
    if p then
        money.Text=C.money(p.cash).."   +"..C.money(C.income(p)).."/с"
        local range,points,f=C.skillText(p)
        xp.Text=points
        meters.Text="Навык "..C.level(p).."  •  "..range
        gauge.Size=UDim2.fromOffset(math.max(5,267*f),30)
    end
end)
repeat send("sync") task.wait(.5) until p

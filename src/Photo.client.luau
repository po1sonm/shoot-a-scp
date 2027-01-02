local R=game:GetService("ReplicatedStorage")
local pl=game:GetService("Players").LocalPlayer
local C=require(R:WaitForChild("Catalog"))
local A=require(R:WaitForChild("Models"))
local K=require(R:WaitForChild("Kit"))
local QualityUI=require(R:WaitForChild("QualityUI"))
local remote=R:WaitForChild("Action")
local cam=workspace.CurrentCamera
local gui=Instance.new("ScreenGui")
-- The built-in roster consumes clicks over settings / Exit even while translucent.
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

local left,cash,top,hot=anchor(0,.5),anchor(0,1),anchor(1,0),anchor(.5,1)
local center,tip=anchor(.5,.5),anchor(.5,0)
center.ZIndex=8 tip.ZIndex=10
local p,win,page,sight,receiveWheel,refreshScout
local terminal,terminalBalance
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
    if terminal and terminal.session then terminal:notify(s) return end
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
    for _,v in {left,top,cash,hot} do v.Visible=show end
end
local function close()
    if terminal then terminal:stop() end
    terminalBalance=nil
    if win then win:Destroy() end
    win=nil page=nil slot=nil receiveWheel=nil refreshScout=nil
    pl:SetAttribute("DailyWindow",false)
    cash.Visible=true hud(true)
end
-- Station menu shortcut: consume the closing press through release so it cannot
-- reopen a nearby ProximityPrompt in the same keypress.
local stationExitPages={['Камеры']=true,['Загон']=true,['Манекен']=true,['Следопыт']=true}
local stationExitHeld=false
local stationInput=game:GetService("UserInputService")
local function stationExitKey(_,state)
    if state==Enum.UserInputState.Begin then
        if stationExitHeld then return Enum.ContextActionResult.Sink end
        if not stationExitPages[page] or stationInput:GetFocusedTextBox() then
            return Enum.ContextActionResult.Pass
        end
        stationExitHeld=true
        close()
        return Enum.ContextActionResult.Sink
    end
    if not stationExitHeld then return Enum.ContextActionResult.Pass end
    if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then stationExitHeld=false end
    return Enum.ContextActionResult.Sink
end
game:GetService("ContextActionService"):BindActionAtPriority("CloseStationMenu",stationExitKey,false,3200,Enum.KeyCode.E)
stationInput.WindowFocusReleased:Connect(function() stationExitHeld=false end)
-- End station menu shortcut.
local function progress(parent,x,y,w,h,f,txt)
    local track=box(parent,x,y,w,h,"343440","16131B",12)
    if f>0 then box(track,0,0,math.max(10,w*f),h,"FBFF71","6FEE12",12,false) end
    label(track,0,0,w,h,txt,23)
    return track
end
local function rarity(i) return C.rarity[C.species[i].rarity] end
local function card(parent,x,y,w,h,i,mut,hidden)
    local col=hidden and "524F63" or rarity(i)[2]
    local b=box(parent,x,y,w,h,col,Color3.fromHex(col):Lerp(Color3.fromHex("241451"),.36):ToHex(),15,"555266")
    preview(b,A.creature(i,mut or 1),0,0,w,h,hidden)
    return b
end
local open
local Strip=require(R:WaitForChild("CameraStrip"))
local cameraOffset=0
local function shop()
    local live=terminal and terminal.session
    local Theme=live and getmetatable(terminal)
    local label=Theme and Theme.label or label
    local button=Theme and Theme.button or button
    local box=Theme and Theme.panel or box
    local themeWidth=live and terminal:width() or 1020
    local viewWidth=themeWidth-20
    if live then win=terminal:window(close,themeWidth)
    else win=K.window(center,1020,594,"Магазин камер",false,close) end
    local window=win
    local scroll=Strip.new(#C.cameras,cameraOffset,viewWidth)
    local viewport=K.new(window,"Frame",10,95,viewWidth,410)
    viewport.Name="CameraViewport" viewport.ClipsDescendants=true viewport.Active=true
    local strip=K.new(viewport,"Frame",0,0,scroll.content,410)
    strip.Name="CameraStrip"
    local trackWidth=themeWidth-28
    local track=box(window,14,508,trackWidth,7,live and "273A3D" or "393542","272330",3,false,true)
    local thumbWidth=trackWidth*viewWidth/scroll.content
    local thumb=box(track,0,0,thumbWidth,7,live and "69ABA3" or "FFF2AC","FFC446",3,false,true)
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
        thumb.Position=UDim2.fromOffset(scroll.max>0 and (trackWidth-thumbWidth)*scroll.offset/scroll.max or 0,0)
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
            local a=box(strip,x,4,235,400,live and "202D31" or "45414F","211D2B",17,"665F73")
            a.Name="CameraCard"..i
            if live then Theme.card(a) end
            label(a,0,8,235,37,"???",28,"DAD4E4")
            label(a,0,44,235,26,"ЗАСЕКРЕЧЕНО",18,"BCC1D0")
            if not live then
                local silhouette=icon(a,"Camera",51,77,133)
                silhouette.ImageColor3=Color3.fromHex("15131D")
            end
            label(a,0,103,235,85,"?",48,"777183")
            label(a,0,226,235,36,"???",26,"9D97AA")
            label(a,10,273,215,37,"Открой предыдущую камеру",18,"B6ABC9")
            local closed=box(a,11,328,213,58,live and "29383D" or "56515F","35323E",14)
            label(closed,4,2,205,54,"Закрыто",26,"C8C2D3")
            continue
        end
        local owned=p.owned[tostring(i)]
        local a=box(strip,x,4,235,400,live and "203135" or c[4],Color3.fromHex(c[4]):Lerp(Color3.fromHex("141127"),.56):ToHex(),17)
        a.Name="CameraCard"..i
        if live then Theme.card(a) end
        label(a,0,8,235,37,c[1],28)
        label(a,0,44,235,26,C.rarity[c[5]][1],18)
        preview(a,A.camera(i),0,61,235,157)
        if not live then icon(a,"Dice",15,205,45) end
        label(a,62,209,64,40,"×"..c[3],26,nil,true)
        label(a,110,209,115,40,"Удача",19)
        label(a,0,250,235,35,string.format("Фокус  %.2f с",c.focus),20)
        local detail=c.assist>0 and ("Помощь  "..math.round(c.assist*100).."%") or "Ручное наведение"
        if not owned and c.catches and p.serial<c.catches then
            detail=("%s · SCP %d/%d"):format(detail,p.serial,c.catches)
        end
        label(a,2,286,231,31,detail,17,live and "A9DAD2" or "FFEF86")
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
        if not scroll:begin(ev.Position.X,ev.Position.Y,viewport.AbsoluteSize.X/viewWidth) then return end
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
    local from,to=C.cameras[p.cam],C.cameras[p.cam+1]
    if live then
        -- Keep the CRT's status line (y=559) and the close button untouched.
        -- Its portrait catalog is half as wide; compact labels remain in bounds.
        local compact=themeWidth<650
        local left=if compact then 170 else 232
        local width=themeWidth-left-16
        terminalBalance=label(window,20,517,left-34,42,"БАЛАНС  "..C.money(p.cash),compact and 16 or 21,"A9DAD2",true)
        if to and Strip.revealed(p,p.cam+1) then
            local price=if p.owned[tostring(p.cam+1)] then "Куплена" else C.money(to[2])
            label(window,left,517,width,21,from[1].."  →  "..to[1].."  ·  "..price,compact and 16 or 20,"CCEBE7",true)
            local detail=if compact then ("Фокус %.2f→%.2fс · куб. %d→%d · помощь %d→%d%%")
                else ("Фокус %.2f → %.2f с    •    Кубики %d → %d    •    Помощь %d%% → %d%%")
            label(window,left,538,width,21,detail:format(from.focus,to.focus,from[3],to[3],
                math.round(from.assist*100),math.round(to.assist*100)),compact and 13 or 17,"A9DAD2",true)
        else
            label(window,left,517,width,21,"Лучшая камера  •  Дальность растёт у манекена",compact and 14 or 17,"CCEBE7",true)
            label(window,left,538,width,21,"Прокрутите или потяните каталог",compact and 14 or 17,"86ACA9",true)
        end
        return
    end
    icon(window,"Coins",35,526,47)
    label(window,94,526,158,51,C.money(p.cash),24,"87FF54",true)
    -- Leave the lower-right corner clear of F4 on narrow landscape screens.
    local left,width=258,650
    if to and Strip.revealed(p,p.cam+1) then
        local price=if p.owned[tostring(p.cam+1)] then "Куплена" else C.money(to[2])
        label(window,left,519,width,32,from[1].."  →  "..to[1].."    •    "..price,21,"FFEC86")
        label(window,left,550,width,30,("Фокус %.2f → %.2f с  •  Кубики %d → %d  •  Помощь %d%% → %d%%"):format(
            from.focus,to.focus,from[3],to[3],math.round(from.assist*100),math.round(to.assist*100)),18)
    else
        label(window,left,525,width,48,"Лучшая камера  •  Дальность растёт у манекена",20,"FFEC86")
    end
end
-- A frame found on any copy survives selling it. The best photo still
-- describes one particular exposure and may have a different frame.
local function frameArchive()
    local counts={}
    local distinct=0
    for key,owned in p.frameArchive or {} do
        if not p.seen[key] or type(owned)~="table" then continue end
        for id,got in owned do
            if got and C.frameById[tonumber(id)] then
                if not counts[id] then distinct+=1 end
                counts[id]=(counts[id] or 0)+1
            end
        end
    end
    local function back() open("Досье SCP") end
    win=K.window(center,938,624,"Рамки  •  "..distinct.."/"..#C.frameList,false,back)
    local grid=K.new(win,"ScrollingFrame",13,94,912,448)
    grid.ScrollBarThickness=5 grid.ScrollBarImageColor3=Color3.fromHex("8CEBFF")
    grid.CanvasSize=UDim2.fromOffset(0,math.ceil(#C.frameList/5)*148)
    for i,f in ipairs(C.frameList) do
        local count=counts[tostring(f.id)] or 0
        local unlocked=count>0
        local cell=box(grid,6+((i-1)%5)*180,5+math.floor((i-1)/5)*148,168,136,
            unlocked and "394362" or "262837","10121E",14,unlocked and f.ink or "4D5368",true)
        label(cell,7,4,48,23,("#%02d"):format(i),15,"AEC2DB",true)
        K.frameStamp(cell,f,52,10,64)
        label(cell,4,79,160,29,f.name,19,f.ink)
        label(cell,4,107,160,22,unlocked and ("Видов  "..count) or "Не получена",15,unlocked and "92FFB6" or "A2AEC7")
    end
    local cells=#C.frameList
    local free=(5-cells%5)%5
    if free>=2 then
        local inf=box(grid,6+(cells%5)*180,5+math.floor(cells/5)*148,180*free-12,136,
            "222C44","111827",14,"536A8C",true)
        label(inf,12,17,180*free-36,33,"Коллекция Фонда",21,"A1E7FF")
        label(inf,12,56,180*free-36,27,"Рамка не влияет на доход",17,"F0F6FF")
        label(inf,12,86,180*free-36,27,"и класс фотографии",17,"F0F6FF")
    end
    button(win,20,553,225,52,"blue","‹  Досье SCP",back,21)
    label(win,261,553,628,52,"Рамка остаётся в коллекции после продажи SCP",18,"C9DAF9")
end
local function index()
    win=K.window(center,1000,620,"Досье SCP",false,close)
    button(win,472,99,224,48,"purple","Рамки  ›",function() open("Рамки") end,22)
    label(win,16,98,440,49,C.zones[zone][1].."  •  "..C.count(p,zone).."/8",27)
    local n=C.count(p,zone)
    for z,def in C.zones do
        local a=box(win,17,165+(z-1)*170,146,157,z==1 and "BFFF51" or "FFEA67",z==1 and "2FA737" or "CA6816",16,z==zone and "FFFFFF" or "241F26")
        preview(a,A.biome(z),6,24,134,111)
        label(a,3,4,140,32,def[1],17)
        label(a,0,118,146,35,C.count(p,z).."/8",24)
        K.hit(a,function() zone=z selected=(z-1)*8+1 open("Досье SCP") end)
    end
    local j=0
    for i,s in C.species do
        local seen=p.seen[tostring(i)]
        if s.zone~=zone then continue end
        local b=card(win,177+(j%4)*133,166+math.floor(j/4)*147,122,134,i,1,not seen)
        if seen then QualityUI.badge(K,b,QualityUI.record(p,i)) end
        if selected==i then b.UIStroke.Color=Color3.new(1,1,1) b.UIStroke.Thickness=3 end
        label(b,2,2,118,27,seen and s.name or "???",18)
        label(b,1,107,120,24,seen and rarity(i)[1] or "???",16)
        K.hit(b,function() selected=i open("Досье SCP") end)
        j+=1
    end
    if j==0 then label(win,182,201,510,125,"Пока нет снимков",28) end
    local total=#C.species
    local perfect=QualityUI.perfect(p,C.species)
    progress(win,177,462,521,38,C.count(p)/total,"Открыто видов  "..C.count(p).."/"..total)
    local mastery=box(win,16,517,682,77,"4C3A6B","211934",16,"FFD55D")
    icon(mastery,"Index",12,5,65)
    label(mastery,80,5,323,66,"Класс S  •  "..perfect.."/"..total,30,"FFDA57")
    label(mastery,405,5,266,66,perfect==total and "Коллекция собрана!" or "Сними каждый вид на S",19)
    local detail=box(win,716,98,268,291,"383544","131019",17,"484554")
    local known=p.seen[tostring(selected)]
    local best=QualityUI.record(p,selected)
    local f=best and C.frameById[best.frameId]
    local owned=p.frameArchive and p.frameArchive[tostring(selected)]
    local rarest
    if known and type(owned)=="table" then
        for _,def in ipairs(C.frameList) do if owned[tostring(def.id)] then rarest=def end end
    end
    local shown=f or rarest
    card(detail,8,8,252,shown and 99 or 133,selected,1,not known)
    if shown then
        K.frameStamp(detail,shown,10,109,30)
        label(detail,44,109,214,31,(f and "Рекорд · " or "Редчайшая · ")..shown.name,17,shown.ink)
    end
    label(detail,0,141,268,40,known and C.species[selected].name or "???",30)
    local rate=C.species[selected].rate
    local lab=C.zone(p)>=3 and C.species[selected].zone==C.sectors[3].pool
    local extra=lab and ("  ·  БЛ "..C.money(C.multiply(rate,C.economy[3].baseFactor))) or ""
    label(detail,0,181,268,28,known and (rarity(selected)[1].."  •  "..C.money(rate).."/с"..extra) or "???",lab and 16 or 20,known and rarity(selected)[2] or "A5A4B5")
    if known then
        QualityUI.best(K,detail,QualityUI.record(p,selected))
    else
        label(detail,8,220,252,48,"Поймай SCP, чтобы открыть",18,"CFD1E2")
    end
    local bonus=box(win,716,401,268,193,"373641","15121B",17,"484554")
    icon(bonus,"Coins",12,11,82)
    label(bonus,108,11,151,37,"За зону",21)
    label(bonus,106,48,151,45,"+"..C.money(C.collectionRewards[zone]),31,"8EFF61")
    label(bonus,0,92,268,35,C.zones[zone][1],23)
    local claimed=p.claimed[tostring(zone)]
    button(bonus,10,127,248,56,n==8 and not claimed and "lime" or "gray",claimed and "Получено" or n==8 and "Забрать" or "Закрыто",function() if n==8 and not claimed then send("collect",zone) end end)
end
local petList=require(R:WaitForChild("Pets"))(K,C,card,send,notice,function(name) open(name) end)
local placement
local function training()
    win=K.window(center,566,478,"Манекен",false,close)
    local a=box(win,16,99,212,358,"48BDFF","4634A4")
    label(a,6,9,200,40,"Уровень "..p.dummy,26)
    preview(a,A.dummy(p.dummy),4,56,204,240)
    label(a,5,302,202,40,C.effects[C.effect(p)],21,"FFE678")
    local range,points,f=C.skillText(p)
    icon(win,"XP",247,106,52)
    label(win,300,109,245,40,"Навык "..C.level(p),27,"96EDFF")
    label(win,246,162,302,32,"Дальность  "..range,20)
    progress(win,247,205,300,36,f,points)
    local nextSkill=C.nextRange(p)
    local perShot=C.dummy[p.dummy][1]
    label(win,241,243,312,27,nextSkill and ("До повышения  "..(nextSkill[1]-p.xp).." XP") or "Максимальная дальность",17,"B8F4FF")
    button(win,247,277,300,54,"lime","Тренировка • +"..perShot.." XP/кадр",function()
        if p.hand then notice("Убери SCP в альбом") return end
        close() send("practice",p.seat)
    end,21)
    local quoted=p.dummy
    local nextDummy=C.dummy[quoted+1]
    label(win,244,339,306,39,nextDummy and ("После улучшения "..nextDummy[1].." XP  (+"..(nextDummy[1]-perShot)..")") or "Манекен улучшен полностью",18,"FFE678")
    button(win,247,395,300,62,nextDummy and "gold" or "gray",nextDummy and "Улучшить "..C.money(C.dummy[p.dummy][2]) or "Максимум",function()
        if nextDummy then send("dummy",p.seat,quoted) end
    end)
end
local lowFirst=false
local function garden()
    win=K.window(center,856,621,"Мой загон",false,close)
    local m=C.pens[p.capacity]
    icon(win,"Pen",19,91,55)
    local rows,weak,best=C.penView(p,lowFirst)
    local full=#rows==m[1]
    label(win,79,89,145,54,"Места "..#rows.."/"..m[1],22)
    label(win,225,89,161,54,"+"..C.rateText(C.income(p)).."/с",24,"98FF3F")
    button(win,391,95,148,42,"blue",lowFirst and "Доход ↑" or "Доход ↓",function()
        lowFirst=not lowFirst open("Слоты")
    end,18)
    if full then
        local gain=C.improvement(best,weak)
        label(win,544,88,296,29,gain and ("№"..weak.id.." → №"..best.id.."  "..gain) or "Загон заполнен",19,"FFD27A")
        label(win,544,118,296,28,#p.bag>=C.capture.limit and "Сначала освободи место в альбоме" or "«Забрать» освободит место",16)
    elseif best and not p.hand then
        button(win,553,93,280,49,"lime","В руки  №"..best.id.."  ·  "..C.species[best.kind].name.."  "..C.itemRateText(best).."/с",function()
            send("carry",best.id)
        end,16)
    end
    for i=1,8 do
        local x,y=17+(i-1)%4*208,154+math.floor((i-1)/4)*193
        local v=rows[i]
        if v then
            local b=box(win,x,y,198,181,"46405C","211C31")
            card(b,6,7,80,78,v.kind,v.mut)
            label(b,88,4,106,22,(v.favorite and "★ " or "").."№"..v.id,15,"FFDD8B")
            label(b,88,25,106,30,C.species[v.kind].name,17)
            label(b,90,55,104,42,C.itemRateText(v).."/с",19,"8FFF56")
            QualityUI.instance(K,b,v.quality,C.bonusText(v))
            button(b,7,124,184,46,"red","Забрать",function() send("take",v.id) end,16)
        else
            local locked=i>m[1]
            local b=box(win,x,y,198,181,"524F63","262435")
            label(b,0,28,198,77,locked and "×" or "+",50,locked and "827F98" or "ADFF61")
            label(b,5,108,188,42,locked and "Закрыто" or "Из альбома",20)
            K.hit(b,function() if locked then notice("Нажми «Расширить»") else open("Альбом") end end)
        end
    end
    local quoted=p.capacity
    local more=quoted<#C.pens
    button(win,17,544,350,60,more and "gold" or "gray",more and "Расширить "..C.money(m[2]) or "Максимум",function()
        if more then send("capacity",p.seat,quoted) end
    end)
    button(win,380,544,218,60,"blue","Питомцы",function() open("Альбом") end)
    button(win,611,544,228,60,"blue","К загону",function() close() send("home") end)
end
local function chamber()
    local t=getmetatable(terminal)
    local quoted=p.capacity
    local current,upgrade=C.pens[quoted],C.pens[quoted+1]
    win=terminal:window(close,760)
    local function line(y,caption,value)
        t.label(win,30,y,355,44,caption,22,"90BBB8",true)
        t.label(win,395,y,336,44,value,26,"E4F6F4")
    end
    line(107,"УРОВЕНЬ",p.capacity.." / "..#C.pens)
    line(164,"ЗАНЯТО МЕСТ",#p.pen.." / "..current[1])
    line(221,"ДОХОД","+"..C.rateText(C.income(p)).."/с")
    line(278,"ВМЕСТИМОСТЬ",upgrade and ("С "..current[1].." ДО "..upgrade[1]) or current[1].."  МАКС.")
    t.panel(win,23,340,714,2,"40605F")
    terminalBalance=t.label(win,30,360,338,44,"БАЛАНС  "..C.money(p.cash),21,"A9DAD2",true)
    t.label(win,381,360,341,44,upgrade and ("ЦЕНА  "..C.money(current[2])) or "МАКСИМАЛЬНЫЙ УРОВЕНЬ",21,"D4E7E5")
    t.button(win,26,441,338,78,"blue","УПРАВЛЕНИЕ SCP",function() open("Слоты") end,23)
    t.button(win,385,441,349,78,upgrade and "gold" or "gray",upgrade and "УЛУЧШИТЬ" or "МАКСИМУМ",function()
        if upgrade then send("capacity",p.seat,quoted) end
    end,24)
end
function open(name,offer)
    if not p or sight.active or sight.busy or (stationExitHeld and stationExitPages[name]) then return end
    if name=="Камеры" and page==name and terminal.session then return end
    if terminal then terminal:stop() end
    if win then win:Destroy() win=nil end
    terminalBalance=nil
    refreshScout=nil
    hud(false) cash.Visible=false page=name
    receiveWheel=nil
    pl:SetAttribute("DailyWindow",name=="Награды")
    if name=="Награды" then
        win,receiveWheel=require(R.DailyWheel).mount(gui,K,send,close,sight.option)
        if offer then receiveWheel(offer) else send("daily") end
    elseif name=="Камеры" then
        local patrol=workspace:FindFirstChild("Patrol")
        local kiosk=patrol and patrol:FindFirstChild("Kiosk")
        terminal:start(kiosk and kiosk:FindFirstChild("TerminalScreen"),shop)
    elseif name=="Магазин" then
        win=K.window(center,568,321,"Магазин — скоро",false,close)
        icon(win,"Shop",232,98,104)
        label(win,18,211,532,45,"Раздел в разработке",30,"FFE678")
        label(win,18,262,532,39,"Камеры доступны у терминала «КАМЕРЫ»",20,"B6EAFF")
    elseif name=="Манекен" then training()
    elseif name=="Досье SCP" then index()
    elseif name=="Рамки" then frameArchive()
    elseif name=="Альбом" then win=K.window(center,920,644,"Питомцы и продажа",true,close) petList(win,p,slot) slot=nil
    elseif name=="Загон" then
        terminal:start(workspace.Patrol.Pens["Pen"..p.seat].PenSign,chamber,p.seat)
    elseif name=="Слоты" then page="Загон" garden()
    elseif name=="Следопыт" then
        win=K.window(center,704,444,"Рэй  •  Следопыт",false,close)
        local panel=win
        local badge=box(panel,22,101,193,221,"493C79","24213F",18,"8571BE")
        icon(badge,"Quest",28,9,137)
        local status=label(badge,6,150,181,54,"",23)
        label(panel,232,99,448,48,C.zones[2][1],32)
        label(panel,232,150,448,37,"Сделай "..C.questGoal.." снимка SCP в каньоне",22,"C5DBFF")
        local reward=label(panel,232,251,448,56,"",30,"99FF7D")
        local footer=box(panel,22,341,660,80,"302D49","1A192C",15,"544976")
        local step=label(footer,15,7,385,66,"",21,"FFFFFF",true)
        local meter,enabled
        local action
        action=button(footer,409,9,241,62,"lime","Принять",function()
            if not enabled or win~=panel then return end
            enabled=false
            send("quest")
            -- A throttled request has no reply. Allow retry without predicting success.
            task.delay(1,function() if win==panel and not enabled and action.Visible then refreshScout() end end)
        end,23)
        local note=label(footer,406,9,244,62,"",22,"B7C7E4")
        refreshScout=function()
            local taken=p.quest==1
            local paid=p.quest==2
            local ready=taken and p.score==C.questGoal
            local available=C.zone(p)>=2
            local score=math.clamp(p.score,0,C.questGoal)
            if meter then meter:Destroy() end
            meter=progress(panel,244,198,424,39,score/C.questGoal,score.." / "..C.questGoal)
            enabled=available and (p.quest==0 or ready)
            action.Visible=enabled
            note.Visible=not enabled
            reward.Text=(paid and "Получено  " or "Награда  +")..C.money(C.questReward)
            if paid then
                status.Text="Завершено"
                step.Text="Все снимки переданы Рэю"
                note.Text="Награда получена"
            elseif ready then
                status.Text="Готово к сдаче"
                step.Text="Передай снимки Рэю"
                action.TextLabel.Text="Забрать награду"
            elseif taken then
                status.Text="В процессе"
                step.Text="Снимай SCP в каньоне. Осталось "..(C.questGoal-score)
                note.Text="Вернись к Рэю"
            elseif available then
                status.Text="Доступно"
                step.Text="Прими задание перед съёмкой"
                action.TextLabel.Text="Принять"
            else
                status.Text="Закрыто"
                step.Text="Тренируйся на манекене до дальности "..C.zones[2][2].." м"
                note.Text="Сейчас "..C.range(p).." м"
            end
            status.TextColor3=Color3.fromHex(paid and "A9DFFF" or ready and "FFDB66" or taken and "79EAFF" or available and "AEFF80" or "C1BCD6")
        end
        refreshScout()
    else
        close()
    end
end
for i,t in {{"Sell","Питомцы","Альбом"},{"Shop","Магазин","Магазин"},{"Index","Досье SCP","Досье SCP"}} do
    local a=box(left,13,(i-2)*77-69,68,68,"524B64","1D1824",13)
    a.Name=t[1] a.BackgroundTransparency=.24
    icon(a,t[1],3,-5,62)
    label(a,-8,46,90,25,t[2],16)
    K.hit(a,function() open(t[3]) end)
end
local rewards=box(left,13,85,68,68,"247887","10364C",13,"71FBE7")
rewards.Name="DailyRewards"
icon(rewards,"Coins",3,1,44)
icon(rewards,"XP",29,11,34)
label(rewards,-8,46,87,25,"Награды",16,"9FFFF0")
K.hit(rewards,function() open("Награды") end)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,player)
    if player~=pl or page or prompt.Name~="RewardWheelPrompt" then return end
    local anchor=prompt.Parent
    local terminal=anchor and anchor.Parent
    if terminal and terminal.Name=="RewardWheelTerminal" and terminal:IsDescendantOf(workspace) then
        open("Награды")
    end
end)
local terminalTags=game:GetService("CollectionService")
local idleTweens={}
local function stopTerminalIdle(light)
    local tween=idleTweens[light]
    if tween then
        tween:Cancel()
        idleTweens[light]=nil
    end
end
local function startTerminalIdle(light)
    if not light:IsA("PointLight") or idleTweens[light] then return end
    local tween=game:GetService("TweenService"):Create(light,TweenInfo.new(2.4,Enum.EasingStyle.Sine,
        Enum.EasingDirection.InOut,-1,true),{Brightness=.34})
    idleTweens[light]=tween
    tween:Play()
end
terminalTags:GetInstanceAddedSignal("RewardWheelIdle"):Connect(startTerminalIdle)
terminalTags:GetInstanceRemovedSignal("RewardWheelIdle"):Connect(stopTerminalIdle)
for _,light in terminalTags:GetTagged("RewardWheelIdle") do startTerminalIdle(light) end
pl.CharacterRemoving:Connect(function()
    if page=="Следопыт" then close() end
end)
local function bar()
    for _,child in hot:GetChildren() do if child:IsA('GuiObject') then child:Destroy() end end
    local n=math.min(7,#p.bag)
    local x=-24-(n-1)*53/2
    for i=1,n do
        local v=p.bag[#p.bag-i+1]
        local b=card(hot,x+(i-1)*53,-61,48,49,v.kind,v.mut)
        label(b,0,-5,48,17,v.id==p.hand and "В руках" or C.itemRateText(v).."/с",12,"92FF63")
        K.hit(b,function() slot=v.id open("Альбом") end)
    end
end
sight=require(R:WaitForChild("Sight"))(gui,K,C,send,anchor,function() return p end,function() return page end,hud,notice)
task.spawn(function()
    require(R:WaitForChild("DrinkView"))(gui,hot,sight,function() return page end,notice)
end)
terminal=require(R:WaitForChild("CameraTerminal")).new(pl,close,sight.option)
placement=require(R:WaitForChild("Carry"))(gui,K,C,send,anchor,function() return p end,sight,function() return page end,close,function() return stationExitHeld end)
for i,setting in ipairs({{"flash","Вспышка"},{"shake","Тряска"},{"sound","Звук"}}) do
    local key=setting[1]
    local function title(change)
        return setting[2].." • "..(sight.option(key,change) and "вкл" or "выкл")
    end
    local control
    control=button(top,-198,15+(i-1)*43,175,35,"gray",title(false),function()
        control.TextLabel.Text=title(true)
    end,16)
end
require(R:WaitForChild("AnomalyHUD"))(gui,K,C,sight,function() return p end,function() return page end,notice)
remote.OnClientEvent:Connect(function(data,msg,item,menu,impact)
    if data=="dailyAdmin" then open("Награды",msg) return end
    if data=="daily" then
        if page=="Награды" and receiveWheel then receiveWheel(msg) end
        return
    end
    if data=="miss" then sight.miss(msg,item) return end
    if type(data)=="number" or (type(data)=="string" and data:match("^%d+$")) then if p then p.cash=data end
    elseif data then
        if item and not sight.accept(item.id) then return end
        if page and p and not p.hand and data.hand and not item then close() end
        local previous=p
        local previousEffect=p and C.effect(p)
        p=data
        if previousEffect and C.effect(p)>previousEffect then
            msg="Манекен • "..C.effects[C.effect(p)]
        end
        if not item then bar() end
        if menu=="Placed" or menu=="RetryPlace" then placement.reply() menu=nil end
        if menu=="PracticeXP" then sight.trained() menu=nil end
        if item then
            selected=item.kind zone=C.species[item.kind].zone
            local promotion
            if previous and C.range(p)>C.range(previous) then
                promotion=if C.zone(p)>C.zone(previous) then "Открыт "..C.sectors[C.zone(p)][1]
                    else "Навык "..C.level(p).."  •  "..C.range(p).." м"
            end
            sight.flash(item,function()
                bar()
                if promotion then notice(promotion) end
            end,impact)
        elseif msg then notice(msg) end
        if menu then open(menu)
        elseif page=="Следопыт" and refreshScout then refreshScout()
        elseif page=="Камеры" and win then
            local changed=not previous or p.cam~=previous.cam or p.serial~=previous.serial
            if not changed then
                for i in ipairs(C.cameras) do
                    local key=tostring(i)
                    if p.owned[key]~=previous.owned[key] then changed=true break end
                end
            end
            if changed then shop() end
        elseif page=="Загон" and terminal.session then
            if terminal.session.revealed and (p.capacity~=previous.capacity or #p.pen~=#previous.pen
                or C.income(p)~=C.income(previous)) then chamber() end
        elseif page and page~="Камеры" and page~="Награды" then
            open(page=="Загон" and "Слоты" or page)
        end
    end
    if p then
        if terminalBalance then terminalBalance.Text="БАЛАНС  "..C.money(p.cash) end
        money.Text=C.money(p.cash).."   +"..C.rateText(C.income(p)).."/с"
        local range,points,f=C.skillText(p)
        xp.Text=points
        meters.Text="Навык "..C.level(p).."  •  "..range
        gauge.Size=UDim2.fromOffset(math.max(5,267*f),30)
    end
end)
repeat send("sync") task.wait(.5) until p

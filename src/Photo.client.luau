local R=game:GetService("ReplicatedStorage")
local pl=game:GetService("Players").LocalPlayer
local C=require(R:WaitForChild("Catalog"))
local A=require(R:WaitForChild("Models"))
local K=require(R:WaitForChild("Kit"))
local remote=R:WaitForChild("Action")
local cam=workspace.CurrentCamera
local gui=Instance.new("ScreenGui")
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
local selected,zone,filter,slot=1,1,1,nil
local money=label(cash,57,-59,235,44,"$100",34,"80FF4C",true)
local xp=label(cash,56,-103,255,40,"0 XP",28,"FF6254",true)
icon(cash,"Coins",9,-62,46) icon(cash,"XP",9,-106,46)
local toast=label(tip,-370,1,740,53,"",33)
local serial=0
local function notice(s)
    serial+=1 local n=serial
    toast.Text=s
    task.delay(2,function() if n==serial then toast.Text="" end end)
end
if game:GetService("UserInputService").TouchEnabled then cash.Position=UDim2.new(0,0,1,-145) end
local function hud(show)
    for _,v in {left,right,top,hot} do v.Visible=show end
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
local function shop()
    win=K.window(center,980,506,"Магазин камер",false,close)
    for i,c in C.cameras do
        local owned=p.owned[tostring(i)]
        local a=box(win,17+(i-1)*240,101,226,383,c[4],({"E56719","009877","2E4CD3","7E19CD"})[i],17)
        label(a,0,7,226,42,c[1],31)
        label(a,0,46,226,27,C.rarity[i][1],20)
        preview(a,A.camera(i),0,68,226,171)
        icon(a,"Dice",39,232,52)
        label(a,95,235,99,46,"×"..c[3],32,nil,true)
        label(a,0,282,226,30,"+"..(i-1)*12 .." м",21)
        button(a,10,316,206,56,p.cam==i and "gray" or owned and "blue" or "lime",p.cam==i and "В руках" or owned and "Взять" or C.money(c[2]),function() if i~=p.cam then send("camera",i) end end,28)
    end
end
local function index()
    win=K.window(center,1000,620,"Индекс SCP",false,close)
    for i,v in {"Все","Открытые","Редкие"} do
        local tab=button(win,16+(i-1)*233,98,220,49,filter==i and "blue" or "gray",v,function() filter=i open("Индекс") end,21)
        icon(tab,({"Index","Camera","XP"})[i],3,3,41)
    end
    local n=C.count(p,zone)
    for z,def in C.zones do
        local a=box(win,17,165+(z-1)*170,146,157,z==1 and "BFFF51" or "FFEA67",z==1 and "2FA737" or "CA6816",16,z==zone and "FFFFFF" or "241F26")
        preview(a,A.biome(z),6,24,134,111)
        label(a,3,4,140,32,def[1],17)
        label(a,0,118,146,35,math.floor(C.count(p,z)*12.5).."%",24)
        K.hit(a,function() zone=z selected=(z-1)*8+1 open("Индекс") end)
    end
    local j=0
    for i,s in C.species do
        local seen=p.seen[tostring(i)]
        if s.zone~=zone or (filter==2 and not seen) or (filter==3 and s.rarity<3) then continue end
        local b=card(win,177+(j%4)*133,166+math.floor(j/4)*147,122,134,i,1,not seen)
        if selected==i then b.UIStroke.Color=Color3.new(1,1,1) b.UIStroke.Thickness=3 end
        label(b,2,2,118,27,seen and s.name or "???",18)
        label(b,1,107,120,24,rarity(i)[1],16)
        K.hit(b,function() selected=i open("Индекс") end)
        j+=1
    end
    if j==0 then label(win,182,201,510,125,"Пока нет снимков",28) end
    progress(win,177,463,521,31,n/8,n.."/8")
    progress(win,16,535,681,59,C.count(p)/16,"Открыто  "..C.count(p).."/16")
    icon(win,"Index",29,525,71)
    local detail=box(win,716,98,268,242,"383544","131019",17,"484554")
    local known=p.seen[tostring(selected)]
    card(detail,8,8,252,144,selected,1,not known)
    label(detail,0,154,268,46,known and C.species[selected].name or "???",30)
    label(detail,0,200,268,30,rarity(selected)[1],23,rarity(selected)[2])
    local bonus=box(win,716,355,268,239,"373641","15121B",17,"484554")
    icon(bonus,"Coins",9,15,97)
    label(bonus,108,22,151,40,"За зону",21)
    label(bonus,106,61,151,48,"+"..C.money(zone*500),31,"8EFF61")
    label(bonus,0,114,268,40,C.zones[zone][1],23)
    local claimed=p.claimed[tostring(zone)]
    button(bonus,10,164,248,64,n==8 and not claimed and "lime" or "gray",claimed and "Получено" or n==8 and "Забрать" or "Закрыто",function() if n==8 and not claimed then send("collect",zone) end end)
end
local function list(parent,x,y,w,h)
    local sc=K.new(parent,"ScrollingFrame",x,y,w,h)
    sc.ScrollBarThickness=7 sc.ScrollBarImageColor3=Color3.fromRGB(210,213,230)
    sc.CanvasSize=UDim2.new() sc.AutomaticCanvasSize=Enum.AutomaticSize.Y
    return sc
end
local function sell()
    local scrollTo=0
    win=K.window(center,736,626,"Продать снимки",true,close)
    local total=0
    for _,v in p.bag do total+=v.price end
    local head=box(win,17,97,702,117,"36343D","100D13",16,"FFFFFF",true)
    label(head,21,9,330,36,"Стоимость альбома",22,nil,true)
    icon(head,"Sell",17,49,57) label(head,82,43,258,65,C.money(total),35,"84FF42",true)
    button(head,373,16,311,84,total>0 and "lime" or "gray","Продать все ("..#p.bag..")",function() if total>0 then open("Подтвердить") end end,27)
    label(win,26,224,420,42,"Альбом  "..#p.bag.." / 80",23,nil,true)
    local sc=list(win,12,270,716,341)
    if #p.bag==0 then
        icon(sc,"Camera",280,15,144)
        label(sc,0,165,700,45,"В альбоме пока пусто",28)
        button(sc,230,230,246,60,"gold","К съёмке",function() close() send("launch") end)
    end
    for j=#p.bag,1,-1 do
        local v=p.bag[j]
        if slot==v.id then scrollTo=(#p.bag-j)*134 end
        local a=box(sc,6,5+(#p.bag-j)*134,692,124,"37353D","0D0C11",17,slot==v.id and "FFD927" or "FFFFFF",true)
        card(a,10,9,106,106,v.kind,v.mut)
        label(a,127,5,260,26,string.upper(C.mutations[v.mut][1]),15,"FFD673",true)
        label(a,127,29,245,37,C.species[v.kind].name,26,rarity(v.kind)[2],true)
        label(a,127,63,240,24,"×"..v.size,18,nil,true)
        label(a,127,86,236,32,C.money(v.rate).."/с",23,"80FF56",true)
        label(a,526,9,158,47,C.money(v.price),29,"8AFF55")
        button(a,524,62,157,49,"red","Продать",function() send("sell",v.id) end,23)
        button(a,363,62,147,49,"lime","В загон",function() send("place",v.id) end,21)
    end
    if scrollTo>0 then task.defer(function() if sc.Parent then sc.CanvasPosition=Vector2.new(0,scrollTo) end end) end
end
local function garden()
    win=K.window(center,835,577,"Мой загон",false,close)
    local a=box(win,16,99,280,459,"48BDFF","4634A4")
    label(a,0,5,280,43,"Манекен  "..p.dummy,27)
    preview(a,A.dummy(p.dummy),0,48,280,235)
    button(a,12,288,256,70,"lime","+"..C.dummy[p.dummy][1].." XP",function() send("train",p.seat) end,32)
    button(a,12,380,256,61,"gold",p.dummy==4 and "Максимум" or "Улучшить "..C.money(C.dummy[p.dummy][2]),function() send("dummy",p.seat) end)
    local m=C.pens[p.capacity]
    label(win,310,97,501,48,#p.pen.." / "..m[1].."     +"..C.money(C.income(p)).."/с",32,"98FF3F")
    for i=1,8 do
        local x,y=316+(i-1)%4*126,157+math.floor((i-1)/4)*154
        local v=p.pen[i]
        if v then
            local b=card(win,x,y,115,137,v.kind,v.mut)
            label(b,0,0,115,32,C.money(v.rate).."/с",18,"8FFF56")
            button(b,5,99,105,33,"red","Забрать",function() send("take",v.id) end,16)
        else
            local b=box(win,x,y,115,137,"524F63","262435")
            label(b,0,0,115,137,i>m[1] and "×" or "+",50,i>m[1] and "827F98" or "ADFF61")
            K.hit(b,function() if i>m[1] then notice("Нажми «Расширить»") else open("Альбом") end end)
        end
    end
    button(win,316,479,256,64,"gold",p.capacity==4 and "Максимум" or "Расширить "..C.money(m[2]),function() send("capacity",p.seat) end)
    button(win,588,479,219,64,"blue","К загону",function() close() send("home") end)
end
function open(name)
    if not p or sight.active then return end
    if win then win:Destroy() end
    hud(false) cash.Visible=false page=name
    if name=="Камеры" then shop()
    elseif name=="Индекс" then index()
    elseif name=="Альбом" then sell()
    elseif name=="Загон" then garden()
    elseif name=="Подтвердить" then
        win=K.window(center,542,254,"Продать все?",true,close)
        label(win,12,95,518,43,"Снимки в загоне останутся",24)
        button(win,21,162,240,64,"gray","Назад",function() open("Альбом") end)
        button(win,280,162,240,64,"red","Продать",function() send("all") open("Альбом") end)
    else
        win=K.window(center,660,431,"Следопыт",false,close)
        icon(win,"Quest",22,110,200)
        label(win,234,109,409,51,"Янтарный каньон",30)
        label(win,234,165,409,38,"Сними 3 SCP   •   от 60 XP",23)
        progress(win,243,222,390,39,p.score/3,p.score.."/3")
        label(win,234,271,409,52,"+$600",34,"84FF46")
        button(win,18,342,300,65,"blue","К следопыту",function() close() send("scout") end)
        button(win,335,342,306,65,p.quest==2 and "gray" or "lime",({"Принять","Забрать","Выполнено"})[p.quest+1],function() send("quest") end)
    end
end
for i,t in {{"Sell","Продать","Альбом"},{"Shop","Магазин","Камеры"},{"Index","Индекс","Индекс"}} do
    local a=box(left,13,(i-2)*69-30,61,61,"524B64","1D1824",13)
    a.Name=t[1] a.BackgroundTransparency=.24
    icon(a,t[1],1,-6,59)
    label(a,-5,41,71,25,t[2],15)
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
        label(b,0,-5,48,17,C.money(v.rate).."/с",12,"92FF63")
        K.hit(b,function() slot=v.id open("Альбом") end)
    end
end
sight=require(R:WaitForChild("Sight"))(gui,K,C,send,anchor,function() return p end,function() return page end,hud,notice)
remote.OnClientEvent:Connect(function(data,msg,item,menu)
    if type(data)=="number" then if p then p.cash=data end
    elseif data then
        p=data bar()
        if item then
            selected=item.kind zone=C.species[item.kind].zone
            sight.flash(item)
        elseif msg then notice(msg) end
        if menu or page then open(menu or page) end
    end
    if p then
        money.Text=C.money(p.cash).."   +"..C.money(C.income(p)).."/с"
        xp.Text=p.xp.." XP"
    end
end)
repeat send("sync") task.wait(.5) until p

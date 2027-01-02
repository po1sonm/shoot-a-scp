-- SCP admin panel: presentation only; the server validates every operation.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local R=game:GetService("ReplicatedStorage")
local Tween=game:GetService("TweenService")
local player=Players.LocalPlayer
local C=require(R.Catalog)
local remote=R:WaitForChild("AdminControl",15)
if not remote then return end
local themes={
    {name="Фиолетовый",accent="B995FF",background="21172F",card="36284A",highlight="D1BAFF"},
    {name="Бирюзовый",accent="64E0D4",background="132B2C",card="224043",highlight="A7F4EC"},
    {name="Чёрный",accent="E8E9EA",background="0F1012",card="242527",highlight="FFFFFF"},
    {name="Белый",accent="2469C8",background="F5F7FA",card="FFFFFF",highlight="174A8B"},
}
local default={accent="E7B463",background="181C21",card="23292E",highlight="F3C574"}
local hex=table.clone(default)
local function rgb(s) return Color3.fromHex(s) end
local function lum(c)
    local function f(v) return if v<=.04045 then v/12.92 else ((v+.055)/1.055)^2.4 end
    return .2126*f(c.R)+.7152*f(c.G)+.0722*f(c.B)
end
local light,dark=rgb("F2F4F7"),rgb("17202C")
local function ink(c)
    local l=lum(c)
    return if (1.05/(l+.05))>((l+.05)/.05) then light else dark
end
local function colors()
    local bg,card,accent,highlight=rgb(hex.background),rgb(hex.card),rgb(hex.accent),rgb(hex.highlight)
    local t,ct,at=ink(bg),ink(card),ink(accent)
    local soft=bg:Lerp(t,.65)
    local cardsoft=card:Lerp(ct,.66)
    local isLight=lum(bg)>.35
    return {bg=bg,card=card,accent=accent,highlight=highlight,text=t,cardtext=ct,accenttext=at,
        subtle=soft,cardsoft=cardsoft,border=card:Lerp(ct,.19),header=bg:Lerp(t,.045),
        field=bg:Lerp(t,.035),selected=card:Lerp(accent,.24),
        danger=if isLight then rgb("A7273C") else rgb("F2A5AA"),
        ok=if isLight then rgb("21713C") else rgb("9AD9AF")}
end
local p=colors()
local gui,root,body,sidebar,header,footer,status,scale,launch
local active=false
local page=1
local roster={players={},species={},frames={},wild={},logs={}}
local selected=nil
local query=""
local action="cash"
local speciesID=1
local tier=1
local amount="1000"
local working=false
local modal
local lastMsg=""
local tabs={"Игроки","Ресурсы","Мир","Журнал","Цвета","Колесо наград","События","SCP-294"}
local eventNames={fog="Аномальный туман",magnetic_storm="Магнитная буря",scp_surge="Всплеск SCP"}
local eventType="fog"
local eventZone=1
local eventAction="eventStart"
local drinkAction="drinkReset"
local names={drinkReset="Сбросить свой таймер SCP-294",drinkClear="Снять свой эффект напитка",eventStart="Запустить событие",eventStop="Остановить событие",dailyReset="Сбросить свой таймер бесплатной попытки",cash="Выдать деньги",xp="Выдать опыт",grant="Выдать SCP",heal="Лечение",
    respawn="Возрождение",home="Домой",bring="Призвать ко мне",gotoPlayer="К игроку",spawn="Создать SCP"}
local function pos(o,x,y,w,h)
    o.Position=UDim2.fromOffset(x,y) o.Size=UDim2.fromOffset(w,h)
end
local function frame(parent,x,y,w,h,color,rad,border)
    local o=Instance.new("Frame")
    o.BorderSizePixel=0 o.BackgroundColor3=color
    pos(o,x,y,w,h) o.Parent=parent
    if rad and rad>0 then local c=Instance.new("UICorner",o) c.CornerRadius=UDim.new(0,rad) end
    if border then local s=Instance.new("UIStroke",o) s.Color=border s.Thickness=1 end
    return o
end
local function txt(parent,x,y,w,h,value,size,col,bold,center)
    local o=Instance.new("TextLabel")
    o.BackgroundTransparency=1 o.BorderSizePixel=0 o.Text=value
    o.TextColor3=col o.TextSize=size o.Font=if bold then Enum.Font.GothamBold else Enum.Font.Gotham
    o.TextXAlignment=if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
    o.TextYAlignment=Enum.TextYAlignment.Center o.TextTruncate=Enum.TextTruncate.AtEnd
    pos(o,x,y,w,h) o.Parent=parent return o
end
local function button(parent,x,y,w,h,value,fill,textcol,fn,outline)
    local b=Instance.new("TextButton")
    b.BorderSizePixel=0 b.BackgroundColor3=fill b.TextColor3=textcol b.TextSize=14
    b.Text=value b.Font=Enum.Font.GothamBold b.AutoButtonColor=true
    pos(b,x,y,w,h) b.Parent=parent
    local c=Instance.new("UICorner",b) c.CornerRadius=UDim.new(0,7)
    if outline then local s=Instance.new("UIStroke",b) s.Color=outline s.Thickness=1 end
    b.Activated:Connect(fn) return b
end
local function input(parent,x,y,w,h,value,placeholder,change)
    local b=Instance.new("TextBox")
    b.ClearTextOnFocus=false b.Text=value b.PlaceholderText=placeholder or ""
    b.TextColor3=ink(p.field) b.PlaceholderColor3=p.subtle b.TextSize=14 b.Font=Enum.Font.Gotham
    b.BackgroundColor3=p.field b.BorderSizePixel=0 b.TextXAlignment=Enum.TextXAlignment.Left
    pos(b,x,y,w,h) b.Parent=parent
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,7)
    local s=Instance.new("UIStroke",b) s.Color=p.border
    local pad=Instance.new("UIPadding",b) pad.PaddingLeft=UDim.new(0,10) pad.PaddingRight=UDim.new(0,10)
    b.FocusLost:Connect(function() change(b.Text) end)
    return b
end
local function scroll(parent,x,y,w,h,content)
    local o=Instance.new("ScrollingFrame")
    o.BackgroundTransparency=1 o.BorderSizePixel=0 o.ScrollBarThickness=4
    o.ScrollBarImageColor3=p.accent o.CanvasSize=UDim2.fromOffset(0,content)
    pos(o,x,y,w,h) o.Parent=parent return o
end
local render
local function request(data)
    local ok,res=pcall(function() return remote:InvokeServer(data) end)
    if not ok or type(res)~="table" then return {ok=false,message="Сервер недоступен"} end
    return res
end
local function say(msg,good)
    lastMsg=tostring(msg or "")
    if status then status.Text=lastMsg status.TextColor3=good and p.ok or p.danger end
end
local function getPlayer()
    for _,v in ipairs(roster.players or {}) do if v.id==selected then return v end end
end
local function refresh(quiet)
    if working then return end
    working=true
    local result=request({op="snapshot"})
    working=false
    if result.ok then
        roster=result
        if not getPlayer() then selected=roster.players[1] and roster.players[1].id or nil end
        if not quiet and active then render() end
    else say(result.message,false) end
end
local function parseAmount(raw)
    if type(raw)~="string" then return nil end
    local digits=raw:gsub("%s","")
    if not digits:match("^%d+$") then return nil end
    local n=tonumber(digits)
    if not n or n<1 or n>1000000000 or n%1~=0 then return nil end
    return n
end
local function actionSpec()
    if page==8 then return {op=drinkAction} end
    if page==6 then return {op="dailyReset"} end
    if page==7 then
        if eventAction=="eventStart" then return {op="eventStart",eventType=eventType,location=eventZone} end
        local e=roster.events and roster.events.state
        if not e then return nil,"Нет активного события" end
        return {op="eventStop",eventId=e.eventId}
    end
    if action=="spawn" then return {op=action,kind=speciesID} end
    if not getPlayer() then return nil end
    local raw={op=action,target=selected}
    if action=="cash" or action=="xp" then
        raw.amount=parseAmount(amount)
        if not raw.amount then return nil,"Введите целую положительную сумму" end
    elseif action=="grant" then raw.kind=speciesID raw.tier=roster.frames[tier] and roster.frames[tier].id end
    return raw
end
local function confirm()
    if working or modal then return end
    local spec,err=actionSpec()
    if not spec then say(err or "Выбери игрока",false) return end
    working=true
    local r=request({op="prepare",action=spec})
    working=false
    if not r.ok then say(r.message,false) return end
    if not active then request({op="cancel"}) return end
    modal=frame(root,0,0,1240,708,Color3.new(0,0,0),12)
    modal.BackgroundTransparency=.22 modal.ZIndex=30 modal.Active=true
    local card=frame(modal,375,235,490,220,p.card,12,p.border) card.ZIndex=31
    local title=txt(card,22,18,446,34,"Подтверди действие",22,p.cardtext,true) title.ZIndex=32
    local target=getPlayer()
    local detail=names[spec.op] or spec.op
    if spec.target and target then detail=detail.." → @"..target.name end
    if spec.amount then detail=detail.."  /  "..spec.amount end
    if spec.eventType then detail=detail.." / "..(eventNames[spec.eventType] or spec.eventType).." / Зона "..spec.location end
    if spec.eventId and roster.events and roster.events.state then
        local e=roster.events.state
        detail=detail.." / "..(eventNames[e.type] or e.type).." / Зона "..e.location
    end
    if spec.kind and roster.species[spec.kind] then detail=detail.."  /  "..roster.species[spec.kind].name end
    local l=txt(card,22,62,446,47,detail,15,p.cardtext,true) l.TextWrapped=true l.ZIndex=32
    local note=txt(card,22,119,446,25,"Подтверждение действует 15 секунд.",12,p.cardsoft,false) note.ZIndex=32
    local function dismiss()
        if modal then modal:Destroy() modal=nil end
    end
    local cancel=button(card,22,158,195,40,"Отмена",p.bg,p.text,function() dismiss() task.spawn(request,{op="cancel"}) end,p.border)
    cancel.ZIndex=32
    local commit=button(card,230,158,238,40,"Подтвердить",p.accent,p.accenttext,function()
        if working then return end
        dismiss() working=true
        local res=request({op="commit",token=r.token}) working=false
        refresh(false) say(res.message,res.ok)
    end)
    commit.ZIndex=32
end
local function selectAction(op)
    action=op render()
end
local function speciesSelector(parent,x,y,w,h)
    local a=roster.species[speciesID]
    txt(parent,x,y,w,23,"Объект SCP",12,p.cardsoft,true)
    button(parent,x,y+26,37,35,"‹",p.bg,p.text,function() speciesID=math.max(1,speciesID-1) render() end,p.border)
    local name=if a then (a.key.." / "..a.name) else "Нет объектов"
    txt(parent,x+46,y+26,w-92,35,name,14,p.cardtext,true,true)
    button(parent,x+w-37,y+26,37,35,"›",p.bg,p.text,function() speciesID=math.min(math.max(1,#roster.species),speciesID+1) render() end,p.border)
end
local function themePage()
    txt(body,24,16,930,35,"Цвет панели",26,p.text,true)
    txt(body,24,56,930,24,"Выбери цвет всей панели или укажи свой. Настройки личные.",14,p.subtle)
    for i,theme in ipairs(themes) do
        local x=24+(i-1)*238
        local card=frame(body,x,98,220,82,rgb(theme.card),10,rgb(theme.accent))
        frame(card,12,16,36,36,rgb(theme.accent),6)
        txt(card,58,14,148,30,theme.name,14,ink(rgb(theme.card)),true)
        local b=button(card,58,45,145,25,"Выбрать",rgb(theme.accent),ink(rgb(theme.accent)),function()
            hex={accent=theme.accent,background=theme.background,card=theme.card,highlight=theme.highlight}
            render()
        end)
        b.TextSize=11
    end
    local fields={{"accent","Акцент"},{"background","Фон"},{"card","Карточки"},{"highlight","Подсветка"}}
    local custom=frame(body,24,202,450,310,p.card,10,p.border)
    txt(custom,16,10,410,27,"Своя палитра  /  HEX",17,p.cardtext,true)
    for i,field in ipairs(fields) do
        local y=45+(i-1)*61
        frame(custom,16,y+7,35,35,rgb(hex[field[1]]),6,p.border)
        txt(custom,62,y,220,48,field[2],14,p.cardtext,true)
        input(custom,290,y+6,143,36,"#"..hex[field[1]],"",function(v)
            v=v:gsub("^#",""):upper()
            if #v==6 and v:match("^%x%x%x%x%x%x$") then hex[field[1]]=v render() else say("Укажи шесть HEX-символов",false) end
        end)
    end
    local preview=frame(body,489,202,465,310,p.card,10,p.border)
    txt(preview,16,8,425,30,"Предпросмотр",17,p.cardtext,true)
    local card=frame(preview,16,53,433,235,p.bg,8,p.border)
    txt(card,15,12,403,30,"SCP / ADMIN CONTROL",20,p.text,true)
    local selectedColor=p.selected
    local nav=frame(card,15,58,145,50,selectedColor,7,p.border)
    txt(nav,10,0,125,50,"Игроки",15,ink(selectedColor),true)
    local metric=frame(card,173,58,245,80,p.card,7,p.border)
    txt(metric,12,10,200,20,"БАЛАНС",11,p.cardsoft,true)
    txt(metric,12,32,220,35,"12 450",24,p.cardtext,true)
    local bar=frame(card,173,153,245,43,p.accent,7)
    txt(bar,0,0,245,43,"ПРИМЕНИТЬ",15,p.accenttext,true,true)
    button(body,24,531,145,41,"Сбросить",p.card,p.cardtext,function() hex=table.clone(default) render() end,p.border)
    button(body,713,531,241,41,"Сохранить цвет",p.accent,p.accenttext,function()
        if working then return end
        working=true local r=request({op="theme",palette=hex}) working=false
        say(r.message,r.ok)
    end)
end
local function rewardPage()
    local d=roster.daily
    txt(body,32,28,900,42,"Колесо наград",28,p.text,true)
    txt(body,32,80,900,35,"Личный терминал   /   Тестовые выдачи не меняют баланс или таймер.",17,p.subtle)
    if not d then return end
    local card=frame(body,32,145,954,150,p.card,12,p.border)
    local timer=txt(card,24,17,910,52,"",24,p.cardtext,true)
    task.spawn(function()
        while timer.Parent and active and page==6 do
            local seconds=math.max(0,math.ceil(d.nextFree-workspace:GetServerTimeNow()))
            timer.Text=if d.pending then "Сохранение…" elseif seconds==0 then "Бесплатная попытка доступна!"
                else ("До попытки   %02d:%02d:%02d"):format(math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
            task.wait(.5)
        end
    end)
    local r=d.lastTest
    txt(card,24,78,910,52,"Последний тест   /   "..(r and (r.name.."    "..C.money(r.cash).."    "..r.xp.." XP") or "Нет результатов"),19,p.cardtext)
    local function launchWheel(op)
        if working then return end
        working=true
        local res=request({op=op})
        working=false
        if res.ok then active=false root.Visible=false else say(res.message,false) end
    end
    button(body,32,330,295,58,"Открыть колесо",p.card,p.cardtext,function() launchWheel("dailyOpen") end,p.border)
    button(body,345,330,310,58,"Тестовая прокрутка",p.accent,p.accenttext,function() launchWheel("dailyTest") end)
    button(body,673,330,313,58,"Сбросить таймер",p.card,p.danger,confirm,p.border)
    txt(body,32,418,932,42,"Сброс требует подтверждения и действует только на ваш профиль.",16,p.subtle)
end
local function eventsPage()
    txt(body,32,28,954,42,"События",28,p.text,true)
    txt(body,32,80,954,30,"Управление существующими событиями текущего сервера.",16,p.subtle)
    local data=roster.events
    if not data then txt(body,32,145,954,32,"Система событий недоступна.",16,p.danger,true) return end
    local card=frame(body,32,130,954,116,p.card,12,p.border)
    local e=data.state
    local phases={warning="Предупреждение",active="Активно",ending="Завершение"}
    txt(card,20,10,910,31,e and ((eventNames[e.type] or e.type).."  /  Зона "..e.location) or "Активного события нет",21,p.cardtext,true)
    local timer=txt(card,20,53,910,43,"",18,p.cardsoft,true)
    task.spawn(function()
        while timer.Parent and active and page==7 do
            local now=workspace:GetServerTimeNow()
            if e then timer.Text=(phases[e.phase] or e.phase).."  /  "..math.max(0,math.ceil(e.endsAt-now)).." сек."
            else timer.Text="Следующая проверка расписания через: "..math.max(0,math.ceil((data.nextAt or now)-now)).." сек." end
            task.wait(.25)
        end
    end)
    txt(body,32,260,954,28,"ТИП СОБЫТИЯ",12,p.subtle,true)
    for i,def in ipairs(data.events or {}) do
        local chosen=eventType==def.type
        button(body,32+(i-1)*320,293,310,48,eventNames[def.type] or def.type,
            if chosen then p.selected else p.card,if chosen then ink(p.selected) else p.cardtext,
            function() eventType=def.type render() end,if chosen then p.accent else p.border)
    end
    txt(body,32,357,954,24,"ЛОКАЦИЯ",12,p.subtle,true)
    for i,z in ipairs(data.zones or {}) do
        local chosen=eventZone==z
        button(body,32+(i-1)*190,388,180,42,"Зона "..z,if chosen then p.selected else p.card,
            if chosen then ink(p.selected) else p.cardtext,function() eventZone=z render() end,if chosen then p.accent else p.border)
    end
    local canStart=not e
    local canStop=e and e.phase~="ending"
    local start=button(body,32,458,470,52,"Запустить событие",if canStart then p.accent else p.card,
        if canStart then p.accenttext else p.cardsoft,function()
            if not canStart then say("Сначала заверши текущее событие",false) return end
            eventAction="eventStart" confirm()
        end,p.border)
    start.AutoButtonColor=canStart
    local stop=button(body,516,458,470,52,"Остановить событие",p.card,if canStop then p.danger else p.cardsoft,function()
        if not canStop then say("Нет активного события для остановки",false) return end
        eventAction="eventStop" confirm()
    end,p.border)
    stop.AutoButtonColor=canStop==true
    txt(body,32,523,954,35,"Запуск и остановка требуют подтверждения. Событие влияет на выбранную зону.",14,p.subtle)
end
local function drinkPage()
    txt(body,32,28,954,42,"SCP-294",28,p.text,true)
    txt(body,32,80,954,32,"Личный автомат  /  Управление таймером и эффектом напитка.",16,p.subtle)
    local d=roster.drink
    if not d then txt(body,32,145,954,32,"Профиль недоступен.",16,p.danger,true) return end
    local card=frame(body,32,130,954,200,p.card,12,p.border)
    txt(card,24,12,910,37,d.unlocked and "Автомат разблокирован" or "Автомат заблокирован",22,p.cardtext,true)
    local timer=txt(card,24,59,910,39,"",20,p.cardtext,true)
    local effect=txt(card,24,105,910,38,"",19,p.cardtext,true)
    txt(card,24,153,910,30,d.order and (d.held and "Стакан в рюкзаке" or "Заказ в автомате") or "Нет незавершённого заказа",15,p.cardsoft)
    local labels={income="ДОХОД",xp="ОПЫТ",luck="УДАЧА"}
    task.spawn(function()
        local function clock(seconds)
            seconds=math.max(0,math.ceil(seconds))
            return ("%02d:%02d:%02d"):format(math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
        end
        while timer.Parent and active and page==8 do
            local now=workspace:GetServerTimeNow()
            timer.Text=if d.pending then "Сохранение / действие выполняется…" elseif d.nextAt>now then "Повторная выдача через  "..clock(d.nextAt-now)
                elseif d.unlocked and not d.order then "Готов к выдаче" else "Таймер не активен"
            effect.Text=if d.effect and d.expires>now then "Эффект: "..(labels[d.effect] or d.effect).."  /  "..clock(d.expires-now) else "Активного эффекта нет"
            task.wait(.5)
        end
    end)
    button(body,32,360,470,58,"Сбросить таймер",p.card,p.danger,function()
        if not d.unlocked or d.pending or d.nextAt<=workspace:GetServerTimeNow() then say("Нет активного таймера",false) return end
        drinkAction="drinkReset" confirm()
    end,p.border)
    button(body,516,360,470,58,"Снять эффект",p.card,p.danger,function()
        if d.pending or not d.effect or d.expires<=workspace:GetServerTimeNow() then say("Нет активного эффекта",false) return end
        drinkAction="drinkClear" confirm()
    end,p.border)
    local note=txt(body,32,442,954,65,"Действия независимы и изменяют только ваш профиль. Оплаченный напиток не исчезает; баланс и разблокировка сохраняются.",15,p.subtle)
    note.TextWrapped=true
end
local function mainPage()
    if page==8 then drinkPage() return end
    if page==7 then eventsPage() return end
    if page==6 then rewardPage() return end
    if page==3 then
        txt(body,24,16,920,35,"Мир / спавн",26,p.text,true)
        txt(body,24,57,920,24,"Принудительный спавн заменяет один объект в своей зоне.",13,p.subtle)
        local list=scroll(body,24,100,430,460,math.max(460,#roster.wild*39))
        for i,v in ipairs(roster.wild or {}) do
            local s=roster.species[v.kind]
            if s then
                local row=frame(list,0,(i-1)*39,413,34,p.card,6,p.border)
                txt(row,9,0,395,34,"Линия "..v.lane.."  •  "..s.key.." / "..s.name,13,p.cardtext)
            end
        end
        local box=frame(body,474,100,480,215,p.card,10,p.border)
        txt(box,17,11,440,29,"Создать объект",18,p.cardtext,true)
        speciesSelector(box,17,45,446,70)
        button(box,17,130,446,45,"Подтвердить спавн",p.accent,p.accenttext,function() action="spawn" confirm() end)
        txt(box,17,179,446,28,"Зона определяется каталогом автоматически.",12,p.cardsoft)
        return
    elseif page==4 then
        txt(body,24,16,925,35,"Журнал действий",26,p.text,true)
        txt(body,24,58,925,23,"Последние 100 операций текущего сервера; запись также в серверном логе.",13,p.subtle)
        local list=scroll(body,24,100,930,465,math.max(465,#roster.logs*55))
        for i,v in ipairs(roster.logs or {}) do
            local row=frame(list,0,(i-1)*55,910,48,p.card,7,p.border)
            local timestamp=os.date("!%H:%M:%S",v.at)
            txt(row,12,3,111,42,timestamp.." UTC",12,p.cardsoft,true)
            txt(row,130,2,415,22,"@"..v.actorName.."  •  "..(names[v.op] or v.op),14,p.cardtext,true)
            txt(row,130,24,672,20,"UID: "..tostring(v.target or "—").."   "..tostring(v.amount or v.kind or (v.eventType and (v.eventType.." / "..tostring(v.location))) or (v.eventId and ("#"..v.eventId)) or "").."    "..v.message,11,p.cardsoft)
            txt(row,800,0,95,48,v.ok and "OK" or "ОТКАЗ",12,if v.ok then p.ok else p.danger,true,true)
        end
        if #roster.logs==0 then txt(body,24,110,925,30,"Операций пока нет.",15,p.subtle) end
        return
    elseif page==5 then themePage() return end
    -- Players and Resources share the same target list. Resource catalog is data-driven.
    txt(body,24,16,350,34,page==2 and "Ресурсы" or "Игроки",24,p.text,true)
    txt(body,24,54,357,25,tostring(#roster.players).." игроков онлайн",13,p.subtle)
    input(body,24,87,350,40,query,"Поиск по нику или ID",function(v) query=v render() end)
    local matching={}
    for _,v in ipairs(roster.players or {}) do
        local q=query:lower()
        if q=="" or v.name:lower():find(q,1,true) or v.display:lower():find(q,1,true) or tostring(v.id):find(q,1,true) then table.insert(matching,v) end
    end
    local list=scroll(body,24,141,352,430,math.max(430,#matching*70))
    for i,v in ipairs(matching) do
        local current=v.id==selected
        local row=frame(list,0,(i-1)*70,340,62,if current then p.selected else p.card,8,if current then p.accent else p.border)
        local col=ink(row.BackgroundColor3)
        frame(row,9,10,41,41,row.BackgroundColor3:Lerp(p.accent,.35),7)
        txt(row,9,10,41,41,string.format("%02d",i),15,ink(row.BackgroundColor3:Lerp(p.accent,.35)),true,true)
        txt(row,61,6,260,25,v.display,15,col,true)
        txt(row,61,31,264,24,"@"..v.name,11,row.BackgroundColor3:Lerp(col,.7))
        local hit=button(row,0,0,340,62,"",row.BackgroundColor3,col,function() selected=v.id render() end)
        hit.BackgroundTransparency=1
        if current then frame(row,0,10,3,42,p.accent,2) end
    end
    frame(body,392,17,1,553,p.border)
    local v=getPlayer()
    if not v then txt(body,414,18,530,50,"Нет доступного игрока",20,p.text,true) return end
    txt(body,414,16,535,32,v.display,24,p.text,true)
    txt(body,414,52,535,22,"@"..v.name.."  •  UID "..tostring(v.id),12,p.subtle)
    local metrics={{"БАЛАНС",v.cash},{"ОПЫТ",tostring(v.xp).." XP"},{"ОБЪЕКТЫ",tostring(v.count)}}
    for i,m in ipairs(metrics) do
        local x=414+(i-1)*181
        local card=frame(body,x,88,170,75,p.card,8,p.border)
        txt(card,12,8,145,20,m[1],11,p.cardsoft,true)
        txt(card,12,31,145,37,m[2],20,p.cardtext,true)
    end
    txt(body,414,176,530,25,"БЫСТРЫЕ ДЕЙСТВИЯ",11,p.subtle,true)
    local ops=if page==2 then {"cash","xp","grant"} else {"cash","xp","grant","gotoPlayer","heal","respawn","bring","home"}
    for i,op in ipairs(ops) do
        local x=414+((i-1)%3)*181
        local y=211+math.floor((i-1)/3)*50
        local isSelected=action==op
        button(body,x,y,170,41,names[op],if isSelected then p.selected else p.card,
            if op=="respawn" then p.danger else ink(if isSelected then p.selected else p.card),
            function() selectAction(op) end,if isSelected then p.accent else p.border)
    end
    local y=page==2 and 270 or 370
    if action=="spawn" then action="cash" end
    local form=frame(body,414,y,532,195,p.card,10,p.border)
    txt(form,14,9,504,31,names[action] or "Действие",17,p.cardtext,true)
    if action=="cash" or action=="xp" then
        local amountBox=input(form,14,52,307,40,amount,"Сумма",function(vv) amount=vv end)
        amountBox:GetPropertyChangedSignal("Text"):Connect(function() amount=amountBox.Text end)
        button(form,333,52,185,40,"Применить",p.accent,p.accenttext,confirm)
        txt(form,14,102,504,30,"Сумма проверяется сервером. Необходимо подтверждение.",12,p.cardsoft)
    elseif action=="grant" then
        speciesSelector(form,14,40,504,65)
        button(form,14,108,42,33,"‹",p.bg,p.text,function() tier=math.max(1,tier-1) render() end,p.border)
        local f=roster.frames[tier] txt(form,63,108,255,33,f and f.name or "Рамка",14,p.cardtext,true)
        button(form,322,108,42,33,"›",p.bg,p.text,function() tier=math.min(math.max(1,#roster.frames),tier+1) render() end,p.border)
        button(form,375,108,143,33,"Применить",p.accent,p.accenttext,confirm)
    else
        txt(form,14,49,504,25,"Действие применится к выбранному игроку.",13,p.cardsoft)
        button(form,14,86,504,42,"Применить",p.accent,p.accenttext,confirm)
    end
end
render=function()
    p=colors()
    if not root then return end
    if body then body:Destroy() end
    if sidebar then sidebar:Destroy() end
    if header then header:Destroy() end
    if footer then footer:Destroy() end
    root.BackgroundColor3=p.bg
    header=frame(root,0,0,1240,79,p.header,10,p.border)
    local badge=frame(header,18,16,44,44,p.accent,8)
    txt(badge,0,0,44,44,"SCP",14,p.accenttext,true,true)
    txt(header,75,13,580,31,"SCP / ADMIN CONTROL",24,p.text,true)
    txt(header,76,45,615,20,"СИСТЕМА УПРАВЛЕНИЯ ОБЪЕКТОМ",10,p.subtle,true)
    txt(header,865,0,230,79,"●  СЕРВЕР АКТИВЕН",12,p.ok,true,true)
    button(header,1100,21,76,34,"Обновить",p.card,p.cardtext,function() refresh(false) end,p.border)
    button(header,1185,21,35,34,"×",p.card,p.cardtext,function() active=false root.Visible=false end,p.border)
    sidebar=frame(root,0,79,220,580,p.header,0,p.border)
    txt(sidebar,20,10,180,28,"УПРАВЛЕНИЕ",11,p.subtle,true)
    for i,name in ipairs(tabs) do
        local col=if page==i then p.selected else p.card
        button(sidebar,16,51+(i-1)*57,188,47,tostring(i).."  /  "..name,col,ink(col),function()
            page=i
            if page==2 then action="cash" end
            if page==7 or page==8 then refresh(false) else render() end
        end,if page==i then p.accent else p.border)
    end
    txt(sidebar,20,515,180,27,"● Авторизован",13,p.ok,true)
    txt(sidebar,20,540,184,22,"Проверка на сервере",10,p.subtle)
    body=frame(root,220,79,1020,580,p.bg,0)
    mainPage()
    footer=frame(root,0,659,1240,49,p.header,9,p.border)
    txt(footer,19,0,392,49,"F4  Панель     1–8  Вкладки     ESC  Закрыть",12,p.subtle,true)
    status=txt(footer,421,0,795,49,lastMsg,12,p.text)
end
local function open()
    if working or not root then return end
    active=not active
    root.Visible=active
    if active then
        working=true local initial=request({op="snapshot"}) working=false
        if not initial.ok then active=false root.Visible=false return end
        roster=initial
        selected=if getPlayer() then selected else (roster.players[1] and roster.players[1].id)
        if not gui:GetAttribute("ThemeLoaded") then
            local pal=initial.palette
            if type(pal)=="table" then
                for _,k in {"accent","background","card","highlight"} do
                    local v=pal[k]
                    if type(v)=="string" and v:match("^%x%x%x%x%x%x$") then hex[k]=v end
                end
            end
            gui:SetAttribute("ThemeLoaded",true)
        end
        render()
        root.Position=UDim2.fromScale(.5,.51)
        Tween:Create(root,TweenInfo.new(.16,Enum.EasingStyle.Quad),{Position=UDim2.fromScale(.5,.5)}):Play()
    elseif modal then modal:Destroy() modal=nil task.spawn(request,{op="cancel"}) end
end
local function setup()
    if gui or player:GetAttribute("SCPAdmin")~=true then return end
    gui=Instance.new("ScreenGui")
    gui.Name="SCPAdminControl" gui.IgnoreGuiInset=true gui.ResetOnSpawn=false gui.DisplayOrder=75
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling gui.Parent=player:WaitForChild("PlayerGui")
    root=frame(gui,0,0,1240,708,p.bg,12,p.border)
    root.AnchorPoint=Vector2.new(.5,.5) root.Position=UDim2.fromScale(.5,.5) root.Active=true root.Visible=false
    scale=Instance.new("UIScale",root)
    local function resize()
        local cam=workspace.CurrentCamera
        if cam then scale.Scale=math.clamp(math.min((cam.ViewportSize.X-28)/1240,(cam.ViewportSize.Y-28)/708),.25,1.3) end
    end
    resize()
    if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize) end
    -- Touch/gamepad-friendly entry, visible only to authorized accounts.
    launch=button(gui,0,0,105,34,"ADMIN  F4",p.bg,p.text,open,p.border)
    local function showLaunch() launch.Visible=not player:GetAttribute("DailyWindow") end
    showLaunch()
    player:GetAttributeChangedSignal("DailyWindow"):Connect(showLaunch)
    launch.AnchorPoint=Vector2.new(1,1) launch.Position=UDim2.new(1,-16,1,-17)
    UIS.InputBegan:Connect(function(key,processed)
        if processed or UIS:GetFocusedTextBox() then return end
        if key.KeyCode==Enum.KeyCode.F4 then open() return end
        if not active then return end
        if key.KeyCode==Enum.KeyCode.Escape then
            if modal then modal:Destroy() modal=nil task.spawn(request,{op="cancel"}) else open() end
            return
        end
        local codes={Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Five,Enum.KeyCode.Six,Enum.KeyCode.Seven,Enum.KeyCode.Eight}
        for i,code in ipairs(codes) do if key.KeyCode==code and not modal then page=i if i==2 then action="cash" end if i==7 or i==8 then refresh(false) else render() end break end end
    end)
end
R:GetAttributeChangedSignal("AnomalyState"):Connect(function()
    if active and page==7 and not modal and not working then task.defer(function()
        if active and page==7 and not modal and not working then refresh(false) end
    end) end
end)
player:GetAttributeChangedSignal("SCPAdmin"):Connect(setup)
setup()

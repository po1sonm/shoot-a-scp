-- Separate, server-authoritative admin endpoint. No client-supplied actor or arbitrary code.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local A=require(script.Parent.AdminCore)
local function start(C,G,callbacks)
    local remote=ReplicatedStorage:WaitForChild("AdminControl")
    local limits,pending,logs,prefs,themeTimes={},{},{},{},{}
    local preferenceStore
    if not RunService:IsStudio() then
        preferenceStore=game:GetService("DataStoreService"):GetDataStore("SCPAdminPreferences_v1")
    end
    local function init(player)
        if not A.allowed(player.UserId) then return end
        -- Attribute is UI hint only; never used for server authorization.
        player:SetAttribute("SCPAdmin",true)
        if preferenceStore then
            task.spawn(function()
                local ok,v=pcall(function() return preferenceStore:GetAsync("u_"..player.UserId) end)
                if ok and player.Parent==Players and prefs[player.UserId]==nil then
                    prefs[player.UserId]=A.palette(v)
                end
            end)
        end
    end
    Players.PlayerAdded:Connect(init)
    for _,p in Players:GetPlayers() do init(p) end
    Players.PlayerRemoving:Connect(function(p) limits[p]=nil pending[p]=nil prefs[p.UserId]=nil themeTimes[p]=nil end)
    local function append(actor,spec,ok,msg)
        local entry={at=os.time(),actor=actor.UserId,actorName=actor.Name,op=spec.op,target=spec.target,
            amount=spec.amount,kind=spec.kind,tier=spec.tier,eventType=spec.eventType,location=spec.location,eventId=spec.eventId,ok=ok,message=msg}
        table.insert(logs,1,entry)
        if #logs>100 then table.remove(logs) end
        print("[SCPAdmin]",HttpService:JSONEncode(entry))
    end
    local function snapshot(actor)
        local roster={}
        for _,pl in Players:GetPlayers() do
            local p=G.profiles[pl.UserId]
            if p then
                table.insert(roster,{id=pl.UserId,name=pl.Name,display=pl.DisplayName,cash=tostring(p.cash),
                    xp=p.xp,count=#p.bag+#p.pen,bag=#p.bag,zone=C.zone(p),admin=A.allowed(pl.UserId)})
            end
        end
        table.sort(roster,function(a,b) return a.name:lower()<b.name:lower() end)
        local species={}
        for i,s in ipairs(C.species) do species[i]={id=i,name=s.name,key=s.key,zone=s.zone} end
        local frames={}
        for i,f in ipairs(C.frameList) do frames[i]={id=f.id,name=f.name} end
        local wild={}
        for id,t in pairs(G.live) do
            table.insert(wild,{id=id,kind=t.kind,lane=t.lane})
        end
        table.sort(wild,function(a,b) return a.lane<b.lane end)
        return {ok=true,events=callbacks.eventStatus and callbacks.eventStatus(),daily=callbacks.dailyStatus and callbacks.dailyStatus(actor),drink=callbacks.drinkStatus and callbacks.drinkStatus(actor),players=roster,species=species,frames=frames,wild=wild,logs=logs,
            palette=prefs[actor.UserId] or A.themes.default}
    end
    local function execute(actor,spec)
        if spec.op=="dailyReset" then return callbacks.daily(actor,spec.op) end
        if spec.op=="drinkReset" or spec.op=="drinkClear" then
            if spec.target~=actor.UserId or not callbacks.adminDrink then return false,"Нет доступа" end
            return callbacks.adminDrink(actor,spec.op)
        end
        if spec.op=="spawn" then return callbacks.spawn(spec.kind) end
        if spec.op=="eventStart" or spec.op=="eventStop" then
            if not callbacks.adminEvent then return false,"Система событий недоступна" end
            return callbacks.adminEvent(spec)
        end
        local pl=Players:GetPlayerByUserId(spec.target)
        if not pl or not G.profiles[pl.UserId] then return false,"Игрок вышел" end
        local p=G.profiles[pl.UserId]
        if spec.op=="cash" or spec.op=="xp" or spec.op=="grant" then
            local ok,msg=A.apply(C,G,actor.UserId,spec)
            if ok then callbacks.sync(pl,p,spec.op) end
            return ok,msg
        end
        if G.pending[pl.UserId] then return false,"Дождись завершения съёмки" end
        if spec.op=="respawn" then
            -- Do not reset inventory; normal CharacterAdded handles the respawn.
            task.defer(function() if pl.Parent==Players then pl:LoadCharacter() end end)
            return true,"Возрождение запрошено"
        end
        local char=pl.Character
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not root or not root:IsA("BasePart") or not hum or hum.Health<=0 then return false,"Персонаж недоступен" end
        if spec.op=="heal" then hum.Health=hum.MaxHealth return true,"Здоровье восстановлено" end
        if spec.op=="home" then return callbacks.home(pl,p) end
        if spec.op=="bring" or spec.op=="gotoPlayer" then
            local from=spec.op=="bring" and pl or actor
            local dest=spec.op=="bring" and actor or pl
            if from==dest then return false,"Выбери другого игрока" end
            if not G.profiles[from.UserId] or G.pending[from.UserId] then return false,"Игрок занят" end
            local c=from.Character
            local dr=dest.Character and dest.Character:FindFirstChild("HumanoidRootPart")
            local fr=c and c:FindFirstChild("HumanoidRootPart")
            if not dr or not fr or not dr:IsA("BasePart") or not fr:IsA("BasePart") then return false,"Персонаж недоступен" end
            local pos=dr.Position+Vector3.new(2,0,0)
            -- Stay in the same live playable deck bounds as the game.
            if pos.Z<1 or pos.Z>83 or pos.Y<0 or pos.Y>30 or math.abs(pos.X)>100 then
                return false,"Недоступная точка назначения"
            end
            callbacks.cancel(from)
            c:PivotTo(CFrame.new(pos))
            return true,"Игрок перемещён"
        end
        return false,"Неизвестное действие"
    end
    remote.OnServerInvoke=function(actor,request)
        -- Roblox supplies actor; any client-provided user ID is ignored.
        if not A.allowed(actor.UserId) then return {ok=false,message="Нет доступа"} end
        local now=os.clock()
        local limit=limits[actor] or {start=now,count=0}
        if now-limit.start>=1 then limit={start=now,count=0} end
        limit.count+=1 limits[actor]=limit
        if limit.count>8 then return {ok=false,message="Слишком много запросов"} end
        if type(request)~="table" or type(request.op)~="string" then return {ok=false,message="Неверный запрос"} end
        if request.op=="snapshot" then return snapshot(actor) end
        if request.op=="dailyOpen" or request.op=="dailyTest" then
            if request.target and request.target~=actor.UserId then return {ok=false,message="Только для себя"} end
            local ok,msg=callbacks.daily(actor,request.op)
            return {ok=ok,message=msg}
        end
        if request.op=="theme" then
            local palette=A.palette(request.palette)
            if not palette then return {ok=false,message="Неверный цвет"} end
            if now-(themeTimes[actor] or -math.huge)<5 then return {ok=false,message="Подожди 5 секунд"} end
            themeTimes[actor]=now
            prefs[actor.UserId]=palette
            if preferenceStore then
                local saved=table.clone(palette)
                local ok=pcall(function() preferenceStore:SetAsync("u_"..actor.UserId,saved) end)
                if not ok then return {ok=false,message="Цвет применён, но не сохранён"} end
            end
            return {ok=true,message="Цвет сохранён"}
        end
        if request.op=="prepare" then
            local spec,msg=A.validate(C,actor.UserId,request.action)
            if not spec then return {ok=false,message=msg} end
            if spec.op=="eventStart" then
                local info=callbacks.eventStatus and callbacks.eventStatus()
                local valid=false
                if info then for _,v in ipairs(info.events) do if v.type==spec.eventType then valid=true break end end end
                if not valid then return {ok=false,message="Неизвестное событие"} end
                if info.state then return {ok=false,message="Событие уже запущено"} end
            elseif spec.op=="eventStop" then
                local info=callbacks.eventStatus and callbacks.eventStatus()
                if not info or not info.state or info.state.eventId~=spec.eventId or info.state.phase=="ending" then
                    return {ok=false,message="Событие уже завершено или изменилось"}
                end
            end
            if spec.target and (not Players:GetPlayerByUserId(spec.target) or not G.profiles[spec.target]) then
                return {ok=false,message="Игрок недоступен"}
            end
            local token=HttpService:GenerateGUID(false)
            pending[actor]={token=token,spec=spec,expires=now+15}
            return {ok=true,token=token}
        end
        if request.op=="cancel" then pending[actor]=nil return {ok=true} end
        if request.op~="commit" or type(request.token)~="string" or #request.token>64 then
            return {ok=false,message="Неверная команда"}
        end
        local ticket=pending[actor]
        pending[actor]=nil -- consume first; replay cannot apply twice.
        if not ticket or ticket.expires<now or request.token~=ticket.token then
            return {ok=false,message="Подтверждение истекло"}
        end
        local ran,ok,msg=pcall(execute,actor,ticket.spec)
        if not ran then warn("[SCPAdmin] operation failed",ok) ok=false msg="Ошибка при выполнении" end
        append(actor,ticket.spec,ok==true,tostring(msg))
        return {ok=ok==true,message=tostring(msg)}
    end
end
return start

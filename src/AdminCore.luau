-- Pure validation and mutations; all callers must pass the server-owned actor UserId.
local A = {}
local ADMINS = table.freeze({
    [557132269] = true, -- MaksimRobloXx
    [1225150859] = true, -- MCvri
    [420596454] = true, -- 222denis3
    [995442322] = true, -- FarSi228
    [10769373035] = true, -- c1own1221
})
function A.allowed(uid)
    return type(uid) == "number" and ADMINS[uid] == true
end
local function int(n,lo,hi)
    return type(n)=="number" and n==n and n>=lo and n<=hi and n%1==0
end
local colorFields={"accent","background","card","highlight"}
A.themes=table.freeze({
    violet=table.freeze({accent="B995FF",background="21172F",card="36284A",highlight="D1BAFF"}),
    turquoise=table.freeze({accent="64E0D4",background="132B2C",card="224043",highlight="A7F4EC"}),
    black=table.freeze({accent="E8E9EA",background="0F1012",card="242527",highlight="FFFFFF"}),
    white=table.freeze({accent="2469C8",background="F5F7FA",card="FFFFFF",highlight="174A8B"}),
    default=table.freeze({accent="E7B463",background="181C21",card="23292E",highlight="F3C574"}),
})
function A.palette(raw)
    if type(raw)~="table" then return nil end
    local out={}
    for _,k in ipairs(colorFields) do
        local v=raw[k]
        if type(v)~="string" or #v~=6 or not v:match("^%x%x%x%x%x%x$") then return nil end
        out[k]=string.upper(v)
    end
    return out
end
local needsTarget={cash=true,xp=true,grant=true,heal=true,respawn=true,home=true,bring=true,gotoPlayer=true}
function A.validate(C,actor,raw)
    if not A.allowed(actor) then return nil,"Нет доступа" end
    if type(raw)~="table" or type(raw.op)~="string" then return nil,"Неверная команда" end
    local op=raw.op
    local spec={op=op}
    if op=="dailyReset" or op=="drinkReset" or op=="drinkClear" then
        if raw.target and raw.target~=actor then return nil,"Только свой таймер" end
        spec.target=actor
        return spec
    end
    if op=="eventStart" then
        if type(raw.eventType)~="string" or #raw.eventType>40 or not raw.eventType:match("^[a-z_]+$") then return nil,"Неверное событие" end
        if not int(raw.location,1,#C.zones) then return nil,"Неверная зона" end
        spec.eventType=raw.eventType spec.location=raw.location
        return spec
    elseif op=="eventStop" then
        if not int(raw.eventId,1,1e12) then return nil,"Нет активного события" end
        spec.eventId=raw.eventId
        return spec
    end
    if needsTarget[op] then
        if not int(raw.target,-1e9,1e15) or raw.target==0 then return nil,"Выбери игрока" end
        spec.target=raw.target
    elseif op~="spawn" then
        return nil,"Неизвестная команда"
    end
    if op=="cash" or op=="xp" then
        if not int(raw.amount,1,if op=="cash" then 1000000000 else 1000000) then return nil,"Сумма вне лимита" end
        spec.amount=raw.amount
    elseif op=="grant" or op=="spawn" then
        if not int(raw.kind,1,#C.species) or not C.species[raw.kind] then return nil,"Неизвестный SCP" end
        spec.kind=raw.kind
        if op=="grant" then
            if not int(raw.tier,1,2^31-1) or not C.frameById[raw.tier] then return nil,"Неверная рамка" end
            spec.tier=raw.tier
        end
    end
    return spec
end
function A.apply(C,G,actor,spec)
    if not A.allowed(actor) then return false,"Нет доступа" end
    local valid,msg=A.validate(C,actor,spec)
    if not valid then return false,msg end
    local p=G.profiles[valid.target]
    if not p then return false,"Профиль недоступен" end
    if valid.op=="cash" then
        local amount=C.adjust(p.cash,valid.amount)
        if not amount then return false,"Некорректный баланс" end
        p.cash=amount
    elseif valid.op=="xp" then
        if not int(p.xp,0,1e12-valid.amount) then return false,"Лимит опыта" end
        p.xp+=valid.amount
    elseif valid.op=="grant" then
        if #p.bag>=C.capture.limit then return false,"Альбом полон" end
        if not int(p.serial,0,1e9-1) then return false,"Лимит идентификаторов" end
        local s=C.species[valid.kind]
        local def=C.frameById[valid.tier]
        -- Old grants retain their original die. A new collectible is cosmetic.
        local face=if C.faceLuck[valid.tier] then valid.tier else 1
        local frame=C.frames[face]
        local rate=C.multiply(s.rate,frame[2])
        p.serial+=1
        table.insert(p.bag,{id=p.serial,kind=valid.kind,rate=rate,base=s.rate,price=C.multiply(rate,C.capture.sale),
            size=1,frameId=def.id,tier=def.family,rawMax=face,mult=frame[2],
            mut=if face>=5 then 4 elseif face>=4 then 3 elseif face>=2 then 2 else 1,dice={face}})
        C.rememberFrame(p,p.bag[#p.bag])
        p.seen[tostring(valid.kind)]=true
    else return false,"Не команда профиля" end
    return true,"Выполнено"
end
return A

-- One profile owns the payment, the roll, the cup and both deadlines.
return function(C,cfg,draw)
    local total=0
    for _,v in cfg.items do
        assert(v.weight>=0 and v.weight%1==0)
        total+=v.weight
    end
    assert(total>0 and cfg.duration<=cfg.cooldown and cfg.brew>0)
    local function choose()
        local ticket=draw(1,total)
        for i,v in cfg.items do
            ticket-=v.weight
            if ticket<=0 then return i end
        end
        error("Invalid drink ticket")
    end
    return function(p,op,revision,now,distance,consumed)
        local d=table.clone(p.coffee or {revision=0})
        if revision~=d.revision then return false,"Заказ уже изменился" end
        if op~="consume" and op~="drinkReset" and op~="drinkClear" and not (distance>=0 and distance<=cfg.distance) then return false,"Подойдите ближе" end
        local price=0
        if op=="unlock" and not d.unlocked then
            price=cfg.unlock
            d.unlocked=true
        elseif not d.unlocked then
            return false,"Нет доступа"
        elseif op=="drinkReset" then
            if (d.nextAt or 0)<=now then return false,"Таймер уже сброшен" end
            d.nextAt=nil
        elseif op=="drinkClear" then
            if not d.effect or (d.expires or 0)<=now then return false,"Нет активного эффекта" end
            d.effect,d.factor,d.expires=nil,nil,nil
        elseif op=="buy" and not d.order and now>=(d.nextAt or 0) then
            price=cfg.price
        elseif op=="take" and d.order and not d.order.held and now>=d.order.readyAt then
            d.order=table.clone(d.order)
            d.order.held=true
        elseif op=="consume" and d.order and d.order.held and consumed==d.order.id then
            d.effect=cfg.items[d.order.item].key
            d.factor=cfg.multiplier
            d.expires=now+cfg.duration
            d.nextAt=now+cfg.cooldown
            d.order=nil
        else
            return false,"Действие недоступно"
        end
        local balance=C.subtract(p.cash,price)
        if not balance then return false,"Недостаточно средств" end
        d.revision+=1
        if op=="buy" then
            d.order={id=d.revision,item=choose(),paidAt=now,readyAt=now+cfg.brew}
        end
        p.cash,p.coffee=balance,d
        return true
    end
end

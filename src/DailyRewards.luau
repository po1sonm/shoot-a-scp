-- One transaction per player. Only the server draws a ticket and prices the sectors.
return function(C,cfg,now,draw)
    local D={}
    local stages=setmetatable({},{__mode="k"})
    local total,longest=0,0
    for _,s in cfg.sectors do
        assert(s.weight>0 and s.weight%1==0 and (s.cash>0 or s.xp>0))
        total+=s.weight
        longest=math.max(longest,s.cash)
    end
    assert(#cfg.sectors==8 and total==100)

    function D.preview(p)
        local xpFactor=C.drinkFactor(p,"xp")
        local income=C.baseIncome(p) -- photo class only boosts passive pen ticks
        if income==0 then income=cfg.zeroIncome end
        -- Prices are computed from the server's ownership chain, not the
        -- equipped camera. Preserve sector ratios even with a lucky pen.
        for i=2,#C.cameras do
            if not (p.owned and p.owned[tostring(i)]) then
                local limit=C.divide(C.cameras[i][2],cfg.maxLensShare*longest)
                if C.compare(income,limit)>0 then income=limit end
                break
            end
        end
        -- At max level, keep awarding XP using the last full interval.
        local level=math.min(C.level(p),#C.skill-1)
        local levelXP=C.skill[level+1][1]-C.skill[level][1]
        local sectors={}
        for i,s in ipairs(cfg.sectors) do
            sectors[i]={index=i,name=s.name,tint=s.tint,weight=s.weight,
                cash=C.multiply(income,s.cash),xp=math.round(math.round(s.xp*levelXP)*xpFactor)}
        end
        local d=p.daily or {}
        return {sectors=sectors,nextFree=d.nextFree or 0,revision=d.revision or 0,
            last=d.last,now=now(),pending=stages[p]~=nil}
    end
    function D.choose(sectors,ticket)
        assert(ticket%1==0 and ticket>=1 and ticket<=total)
        for _,s in ipairs(sectors) do
            ticket-=s.weight
            if ticket<=0 then return s end
        end
        error("Invalid reward weights")
    end
    function D.test(p)
        local offer=D.preview(p)
        offer.result=D.choose(offer.sectors,draw(1,total))
        offer.test=true
        return offer
    end
    -- Stage without touching live funds. If storage is unavailable, the next
    -- autosave/final save carries this same grant, never a second drawing.
    function D.stage(p,mode,revision,purchaseId,quote)
        if stages[p] then return nil,"Идёт сохранение" end
        local offer=D.preview(p)
        local d=table.clone(p.daily or {})
        if mode=="free" then
            if offer.revision~=revision or offer.nextFree>offer.now then return nil,"Попытка недоступна" end
            d.nextFree=offer.now+cfg.cooldown
        elseif mode=="reset" then
            d.nextFree=0
        elseif mode=="quote" then
            if not cfg.paid.enabled or d.quote or not quote then return nil end
            d.quote=quote
        elseif mode=="receipt" then
            if not cfg.paid.enabled or type(purchaseId)~="string" or purchaseId=="" or not quote then return nil end
            d.receipts=table.clone(d.receipts or {})
            if d.receipts[purchaseId] then return nil end
            d.receipts[purchaseId]=true
            d.quote=nil
            offer.sectors=quote
        else
            return nil
        end
        d.revision=offer.revision+1
        if mode=="free" or mode=="receipt" then
            local result=D.choose(offer.sectors,draw(1,total))
            d.last={index=result.index,cash=result.cash,xp=result.xp,at=offer.now}
            offer.result=result
        end
        offer.nextFree=d.nextFree or 0
        offer.revision=d.revision
        offer.last=d.last
        stages[p]={daily=d,result=offer.result}
        return offer
    end
    local function grant(p,s)
        if s.result then
            p.cash=assert(C.adjust(p.cash,s.result.cash))
            p.xp+=s.result.xp
        end
        p.daily=s.daily
    end
    -- Caller serializes writes against autosave, PlayerRemoving and BindToClose.
    function D.write(write,id,p,final)
        local s=stages[p]
        if not s then return write(id,p,final) end
        local copy=table.clone(p)
        grant(copy,s)
        write(id,copy,final)
        -- Income/actions while UpdateAsync yielded must survive.
        grant(p,s)
        stages[p]=nil
        return true
    end
    function D.pending(p) return stages[p]~=nil end
    return D
end

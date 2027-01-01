-- One server timeline. Thresholds, rewards and rolls never come from the client.
return function(C,config,now,randomInteger,zoneAt)
    local function between(bounds)
        return randomInteger(bounds[1],bounds[2])
    end
    local service={nextAt=now+between(config.interval)}
    local sequence,nextWarning=0,0
    local paid=setmetatable({},{__mode="k"})
    local function choose()
        local total=0
        for _,def in config.events do total+=def.weight end
        if total<=0 then return end
        local roll=randomInteger(1,total)
        for _,def in config.events do
            roll-=def.weight
            if roll<=0 then return def end
        end
    end
    local function phase(self,name,start,finish)
        local state=table.clone(self.state)
        state.phase=name
        state.startsAt=start
        state.endsAt=finish
        self.nextAt=finish
        self.state=table.freeze(state)
    end
    -- Reuse the production timeline for an authenticated admin's test.
    local function begin(self,def,location,t)
        nextWarning=t+between(config.interval)
        sequence+=1
        self.state={eventId=sequence,type=def.type,location=location,
            activeEndsAt=t+config.warning+between(config.duration),
            rewardSeconds=def.rewardSeconds or 0}
        self.pool=def.spawnPct and C.eventPool(location,def.spawnPct)
        phase(self,"warning",t,t+config.warning)
    end
    function service:forceStart(kind,location,t)
        if self.state then return false,"Событие уже запущено" end
        if type(location)~="number" or location%1~=0 or location<1 or location>#C.zones then
            return false,"Неверная зона"
        end
        local def
        for _,v in config.events do if v.type==kind then def=v break end end
        if not def then return false,"Неизвестное событие" end
        begin(self,def,location,t)
        return true,"Событие запущено"
    end
    function service:forceStop(eventId,t)
        local e=self.state
        if not e or e.eventId~=eventId or e.phase=="ending" then return false,"Событие уже завершено или изменилось" end
        local copy=table.clone(e) copy.activeEndsAt=t self.state=copy
        phase(self,"ending",t,t+config.ending)
        return true,"Событие остановлено"
    end
    function service:adminStatus()
        local events={}
        for i,v in config.events do events[i]={type=v.type} end
        local zones={}
        for i in C.zones do zones[i]=i end
        return {events=events,zones=zones,state=self.state,nextAt=self.nextAt}
    end
    -- Scheduled from absolute deadlines. A delayed tick cannot extend a bonus.
    function service:advance(t,profiles)
        if t<self.nextAt then return false end
        if not self.state then
            local open=0
            for _,p in profiles do open=math.max(open,C.zone(p)) end
            if open==0 then self.nextAt=t+5 return false end
            nextWarning=t+between(config.interval)
            self.nextAt=nextWarning
            if randomInteger(1,10000)>config.chance*10000 then return false end
            local def=choose()
            if not def then return false end
            sequence+=1
            self.state={eventId=sequence,type=def.type,location=randomInteger(1,open),
                activeEndsAt=t+config.warning+between(config.duration),
                rewardSeconds=def.rewardSeconds or 0}
            self.pool=def.spawnPct and C.eventPool(self.state.location,def.spawnPct)
            phase(self,"warning",t,t+config.warning)
        end
        local e=self.state
        if e.phase=="warning" and t>=e.endsAt then
            phase(self,"active",e.endsAt,e.activeEndsAt)
            e=self.state
        end
        if e.phase=="active" and t>=e.endsAt then
            phase(self,"ending",e.endsAt,e.endsAt+config.ending)
            e=self.state
        end
        if e.phase=="ending" and t>=e.endsAt then
            self.nextAt=math.max(nextWarning,e.endsAt+config.cooldown)
            self.state=nil
            self.pool=nil
        end
        return true
    end
    function service:active(location,t)
        local e=self.state
        if e and e.phase=="active" and e.location==location and t>=e.startsAt and t<e.endsAt then
            return e
        end
    end
    function service:spawnKind(location,draw,t)
        local pool=self:active(location,t) and self.pool
        return C.spawnKind(location,draw,pool)
    end
    -- Only called with the item returned by Game.track and its validated final ray.
    function service:reward(p,item,pending,originZ,t,sector)
        if not item or pending~=item.id or p.hand~=item.id or p.bag[#p.bag]~=item
            or (paid[p] or 0)>=item.id then return 0 end
        paid[p]=item.id
        local location=sector or C.species[item.kind].zone
        local e=self:active(location,t)
        if not e or e.rewardSeconds==0 or location>C.zone(p)
            or zoneAt(originZ,C.length)~=location then return 0 end
        local amount=math.floor(item.rate*e.rewardSeconds+.5)
        p.cash=C.adjust(p.cash,amount)
        return amount
    end
    return service
end

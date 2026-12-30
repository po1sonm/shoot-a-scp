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
            self.draws=def.draws or 1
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
            self.draws=nil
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
        local kind=C.spawnKind(location,draw)
        local e=self:active(location,t)
        if e and e.type=="scp_surge" then
            for _=2,self.draws do
                local alt=C.spawnKind(location,draw)
                if C.species[alt].rarity>C.species[kind].rarity then kind=alt end
            end
        end
        return kind
    end
    -- Only called with the item returned by Game.track and its validated final ray.
    function service:reward(p,item,pending,originZ,t)
        if not item or pending~=item.id or p.hand~=item.id or p.bag[#p.bag]~=item
            or (paid[p] or 0)>=item.id then return 0 end
        paid[p]=item.id
        local location=C.species[item.kind].zone
        local e=self:active(location,t)
        if not e or e.rewardSeconds==0 or location>C.zone(p)
            or zoneAt(originZ,C.length)~=location then return 0 end
        local amount=math.floor(item.rate*e.rewardSeconds+.5)
        p.cash=C.adjust(p.cash,amount)
        return amount
    end
    return service
end

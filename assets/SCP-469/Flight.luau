local M={}
function M.reservation(c,studio,sectors)
    if not studio or not c.Enabled then return end
    assert(sectors[c.SectorId] and c.Route%1==0 and c.Route>=1 and c.Route<=4)
    assert(c.ActiveDuration>1 and c.AppearDuration>0 and c.DisappearDuration>0)
    assert(1<=c.IntervalMin and c.IntervalMin<=c.IntervalMax and c.IntervalMax<=3)
    local first=(c.SectorId-1)*8+2*c.Route-1
    return first,first+1
end
function M.geometry(c,gates,length)
    local depth=length*(c.SectorId-1)+27+54*(c.Route-1)
    local a,b=assert(gates[depth]),assert(gates[-depth])
    assert(math.abs(a.Position.Z-b.Position.Z)<.01)
    local scale=c.ModelScale
    -- Conservative horizontal radius incl. loose quills and yaw.
    local clearance=13*scale
    assert(scale>0 and c.HoverHeight>.6*scale and c.HoverHeight+20*scale<40.96)
    assert(math.min(c.SpawnOffset,c.DespawnOffset)>=clearance)
    assert(c.SpawnOffset+c.DespawnOffset<a.Position.X-b.Position.X)
    return depth,a.Position.X,b.Position.X,a.Position.Y-a.Size.Y*.5+c.HoverHeight
end
function M.smooth(t)
    t=math.clamp(t,0,1)
    return t*t*(3-2*t)
end
-- Start and Duration still describe only the photographable interval.
function M.sample(now,start,duration,a,b,c)
    local total=c.AppearDuration+duration+c.DisappearDuration
    local u=math.clamp((now-start+c.AppearDuration)/total,0,1)
    local age=(now-start)/duration
    return a+(b-a)*u,M.smooth(math.min(age,1-age)/.09)
end
function M.assembly(now,start,exit,c)
    if now<start then return math.clamp(1+(now-start)/c.AppearDuration,0,1),false end
    return math.clamp(1-(now-exit)/c.DisappearDuration,0,1),now>=exit
end
function M.phase(t,now)
    if now<t.start then return "Appearing" end
    if now<t.expires then return "Active" end
    if now<t.cleanup then return "Disappearing" end
    return "Cleanup"
end
return M
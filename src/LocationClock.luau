-- A presentation envelope, never a second scheduler. All times are server seconds.
local Clock={}
local types={fog=true,magnetic_storm=true,scp_surge=true}
local phases={warning=true,active=true,ending=true}
local function smooth(x)
    local u=math.clamp(x,0,1)
    return u*u*(3-2*u)
end
function Clock.key(e,now,inside)
    if not inside or not e or not types[e.type] or not phases[e.phase]
        or e.eventId==nil or not e.location or type(e.startsAt)~="number" or type(e.endsAt)~="number"
        or not (e.startsAt<=now and now<e.endsAt) then return nil end
    return tostring(e.eventId).."/"..e.type.."/"..e.location
end
function Clock.sample(e,now,entered,lite)
    local t=now-e.startsAt
    local left=e.endsAt-now
    local warning=e.phase=="warning"
    local ending=e.phase=="ending"
    local attack=if e.type=="fog" then 2.8 elseif e.type=="scp_surge" then 1.65 else 1.1
    local age=now-(e.activeEndsAt or e.endsAt)
    -- Fade near the phase deadline even if the next snapshot is delayed.
    local gain=if warning then 0 elseif ending then .68*smooth(left/(e.endsAt-e.startsAt))
        else smooth(t/attack)*(.68+.32*smooth(left/2.1))
    if t<0 or left<=0 then gain=0 end
    gain*=smooth((now-entered)/.55)*(lite and .57 or 1)
    local release=if ending then smooth(t/(e.endsAt-e.startsAt)) else 0
    local rise=if ending then 1 else smooth(t/attack)
    local drift=age*.82+.39*math.sin(age*.31)
    local cycle=math.floor(age/4.8)
    local arc=(age%4.8)-1.36
    local discharge=ending and 0 or smooth(arc/.26)*(1-smooth((arc-.26)/.72))
    local crest=(age%6.2)/6.2
    local pulse=.5-.5*math.cos(age*math.pi*2/3.1)
    return {gain=gain,elapsed=t,age=age,cycle=cycle,bolt=discharge,wave=crest,
        pulse=pulse,rise=rise,release=release,wind=.5+.5*math.sin(drift),
        mode=if warning then "warning" elseif ending then "ending"
            elseif t<attack then "start" else "active"}
end
-- Shared teardown for expiry, death, scope exit, camera replacement and disposal.
function Clock.owner(create)
    local key,live
    return function(nextKey,context)
        if live and (key~=nextKey or context~=live.context) then
            local old=live
            live,key=nil,nil
            old:close()
        end
        if nextKey and not live then
            live=create(context)
            live.context=context
            key=nextKey
        end
        return live
    end
end
return Clock

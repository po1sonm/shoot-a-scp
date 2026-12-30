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
    -- Align the first flash to the active snapshot, never to the moment the user entered.
    -- Suppress a partial last strike if it would be cut short by the deadline.
    local cycle=math.floor(t/4.8)
    local beat=t%4.8
    local ready=if e.phase=="active" then smooth((left+beat-3.35)/.8) else 0
    local charge=ready*smooth(beat/1.53)*(1-smooth((beat-1.53)/.41))
    local progress=smooth((beat-1.24)/.36)
    local discharge=ready*smooth((beat-1.24)/.36)*(1-smooth((beat-1.60)/.93))
    local shock=smooth((beat-1.60)/1.70)
    local crest=(age%6.2)/6.2
    local pulse=.5-.5*math.cos(age*math.pi*2/3.1)
    local tension=if ending then 1-release else smooth(t/(e.endsAt-e.startsAt))
    -- The secondary beat grows as the breach approaches its peak.
    local alarm=(pulse^3+.48*tension*(.5-.5*math.cos(age*math.pi*4/3.1))^4)*(1-release)
    return {tension=tension,alarm=alarm,gain=gain,elapsed=t,age=age,cycle=cycle,bolt=discharge,wave=crest,
        charge=charge,front=progress,shock=shock,ring=ready*math.sin(math.pi*shock),
        beat=beat,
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

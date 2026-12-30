-- Shared trajectory. Only the server chooses a move, on a validated hold.
local E={}
-- Rarities 1 and 2 have no evasive response. Times in seconds, offsets in studs.
E.tuning={
    [3]={delay=.23,rest=1.65,duration=1.05,shift=2.45,swerve=2.0},
    [4]={delay=.16,rest=.95,duration=.96,shift=2.65,swerve=2.35},
    [5]={delay=.10,rest=.64,duration=.91,shift=2.8,swerve=2.65},
    [6]={delay=.08,rest=.48,duration=.88,shift=2.9,swerve=2.85},
    [7]={delay=.06,rest=.36,duration=.86,shift=3.0,swerve=3.0},
    [8]={delay=.05,rest=.25,duration=.84,shift=3.05,swerve=3.15},
}
local window,exitRun=5,1.6
function E.plan(target,rarity,now,held,random)
    local spec=E.tuning[rarity]
    if not spec or held<spec.delay or now<(target.readyAt or 0) then return end
    -- One budget per live target across all players, cancels and refocuses.
    target.evadeUntil=target.evadeUntil or math.min(now+window,target.expires-exitRun)
    if now+spec.duration>target.evadeUntil then return end
    target.readyAt=now+spec.duration+spec.rest*(.8+.4*random())
    local function signed(limit)
        return (if random()<.5 then -1 else 1)*limit*(.76+.24*random())
    end
    -- Relative time keeps the replicated Vector3 precise even at Unix timestamps.
    return now-target.start,signed(spec.shift),signed(spec.swerve)
end

function E.sample(age,duration,side,depth,rarity,move)
    local distance=92*math.clamp(age/duration,0,1)
    local z,turn=-depth,0
    if move then
        local u=(age-move.X)/E.tuning[rarity].duration
        if u>0 and u<1 then
            -- Zero position and velocity offset at either end. Every lane centre
            -- is at least 27 studs from its zone boundary. Never offset height.
            local wave=math.sin(math.pi*u)^2
            distance+=move.Y*wave
            z+=move.Z*wave
            turn=side*move.Z*.14*math.sin(2*math.pi*u)
        end
    end
    return side*(46-math.clamp(distance,0,92)),z,turn
end
return E

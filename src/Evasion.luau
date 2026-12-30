-- Shared trajectory. Only the server chooses a move, at validated focus start, then on continued holds.
local E={}
-- Rarities 1 and 2 have no evasive response. Times in seconds, offsets in studs.
E.tuning={
    [3]={rest=1.10,duration=1.12,attack=.35,shift=6.6,swerve=3.0,feint=.14},
    [4]={rest=.72,duration=1.04,attack=.32,shift=7.1,swerve=3.5,feint=.21},
    [5]={rest=.48,duration=.98,attack=.30,shift=7.5,swerve=3.9,feint=.27},
    [6]={rest=.36,duration=.94,attack=.29,shift=7.8,swerve=4.2,feint=.30},
    [7]={rest=.27,duration=.90,attack=.28,shift=8.0,swerve=4.5,feint=.33},
    [8]={rest=.18,duration=.87,attack=.27,shift=8.2,swerve=4.8,feint=.36},
}
local window,exitRun=5,1.6
-- Fast optics still gain time and assistance, but an alert target gets
-- a readable first beat. Spent encounters and drills use the normal focus.
function E.focus(base,rarity,remaining,budget)
    local spec=E.tuning[rarity]
    if not spec or remaining<=exitRun or (budget and budget<=0) then return base end
    return math.max(base,.30+.32*base)
end
function E.plan(target,rarity,now,random)
    local spec=E.tuning[rarity]
    if not spec or now<(target.readyAt or 0) then return end
    -- One budget per live target across all players, cancels and refocuses.
    target.evadeUntil=target.evadeUntil or math.min(now+window,target.expires-exitRun)
    if now+.04+spec.duration>target.evadeUntil then return end
    target.readyAt=now+spec.duration+spec.rest*(.70+.60*random())
    -- A short lead lets the attribute reach observers before the first stride.
    local at=now-target.start+.04
    local stride=spec.shift*(.88+.12*random())
    local lateral=spec.swerve*(.65+.35*random())*(if random()<.5 then -1 else 1)
    -- Avoid pushing into the entrance wall or running out of lane on a dash.
    local speed=92/(target.expires-target.start)
    -- Repeated holds favour a cut in the opposite direction. Keep the
    -- first dash unpredictable and always leave the gate clear.
    local forward=random()<(if target.lastForward==nil then .65 elseif target.lastForward then .20 else .80)
    if at*speed<stride then forward=true end
    if (at+spec.attack)*speed+stride>=92 then forward=false end
    target.lastForward=forward
    return at,if forward then stride else -stride,lateral
end

function E.sample(age,duration,side,depth,rarity,move)
    local distance=92*math.clamp(age/duration,0,1)
    local z,turn=-depth,0
    if move then
        local spec=E.tuning[rarity]
        local elapsed=age-move.X
        if elapsed>0 and elapsed<spec.duration then
            -- Travel across the viewfinder first, brake, cut back past the
            -- normal route and rejoin it. All segments meet at zero slope.
            local attack=spec.attack
            local pivot=attack+(spec.duration-attack)*(.64+.04*math.sign(move.Z))
            local a,b,u
            if elapsed<attack then
                a,b,u=0,1,elapsed/attack
            elseif elapsed<pivot then
                a,b,u=1,-spec.feint,(elapsed-attack)/(pivot-attack)
            else
                a,b,u=-spec.feint,0,(elapsed-pivot)/(spec.duration-pivot)
            end
            distance+=move.Y*(a+(b-a)*u*u*(3-2*u))
            local phase=math.pi*elapsed/spec.duration
            z+=move.Z*math.sin(phase)^2
            turn=side*move.Z*.12*math.sin(2*phase)
        end
    end
    return side*(46-math.clamp(distance,0,92)),z,turn
end
return E

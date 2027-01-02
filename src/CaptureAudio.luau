-- Owner import: cinema/Exposure.wav, a single bank. Times are source seconds.
local Audio={assetId=96677688205197,silverId=118222739073057,goldId=117611277201875,steelId=0,horizonId=0}
-- Optional owner-authorized stereo master. Never wait for the CDN in the render loop.
function Audio.silver(parent)
    if Audio.silverId<=0 then return end
    local sound=Instance.new("Sound")
    sound.Name="SilverPrint"
    sound.SoundId="rbxassetid://"..Audio.silverId
    sound.Volume=.68
    sound.Parent=parent
    return sound
end
-- Owner import: cinema/GoldenFrame/Goldstrike.wav. The 67-frame SilverPrint pickup starts at clock.start[4] for gold only.
function Audio.gold(parent)
    if Audio.goldId<=0 then return end
    local sound=Instance.new("Sound")
    sound.Name="Goldstrike"
    sound.SoundId="rbxassetid://"..Audio.goldId
    sound.Volume=.76
    sound.Parent=parent
    return sound
end
-- Publish the stereo mix with experience permission before setting steelId.
function Audio.steel(parent)
    if Audio.steelId<=0 then return end
    local master=Instance.new("Sound")
    master.Name="MagneticForge"
    master.SoundId="rbxassetid://"..Audio.steelId
    master.Volume=.74
    master.Parent=parent
    return master
end
-- Owner-authorized EventHorizon.wav starts at SilverPrint frame 505.
function Audio.horizon(parent)
    if Audio.horizonId<=0 then return end
    local sound=Instance.new("Sound")
    sound.Name="EventHorizon"
    sound.SoundId="rbxassetid://"..Audio.horizonId
    sound.Volume=.74
    sound.Parent=parent
    return sound
end
local bank={
    -- offset, duration, level, local fallback, fallback pitch
    turn={.10,.71,.29,"air",1.56}, catch={1,.17,.22,"tap",.91},
    shutter={1.3,.36,.48,"click",1.92}, spin={2,.99,.31,"roll",1.33},
    stop={3.2,.15,.37,"tap",1.65}, charge={3.6,.53,.27,"rise",1.1},
    beam={4.3,1.16,.41,"air",1.63}, hit={5.6,1.05,.51,"impact",.84},
    fold={6.9,.76,.34,"rise",1.32}, paper={7.9,.38,.38,"tap",1.13},
    spring={9,.74,.38,"tap",1.62},
    epic={10,.89,.45,"impact",1.52},
    lock={11.1,.42,.25,"tap",1.83}, alloy={11.7,.8,.44,"impact",1.24},
    forge={12.7,.91,.32,"rise",.71}, crown={13.8,1.24,.49,"impact",.98},
    -- Local mechanical fallback when the new master is not registered.
    void={20.2,1.7,.21,"air",.53}, gravity={15.3,1.93,.36,"rise",.55},
    eclipse={17.5,2.45,.54,"impact",.68},
    tick={8.5,.075,.135,"click",2.22},
}
local files={air="action_falling.ogg",rise="action_falling.ogg",impact="action_jump_land.mp3",
    click="volume_slider.ogg",tap="action_jump_land.mp3",roll="action_footsteps_plastic.mp3"}
-- Separate from Exposure.wav. Never route a forge impact into the generic blast slot.
local hardware={
    infall={0,.41,.38,"rise",.51}, pinch={0,.16,.49,"roll",.54}, nova={0,.7,.52,"tap",.58},
    field={0,.53,.42,"roll",.71}, anvil={0,.46,.54,"tap",.67},
    strike={0,.39,.45,"click",.83}, quench={0,.67,.59,"tap",.52},
    hone={0,.58,.41,"air",1.82},
    shear={0,.43,.42,"tap",.58}, rivet={0,.26,.4,"click",1.24},
    detent={0,.18,.35,"click",1.33}, ratchet={0,.23,.22,"tap",1.91},
    land={0,.41,.41,"roll",.69}, chip={0,.14,.18,"click",2.01},
    suction={0,1.03,.22,"rise",.58}, drive={0,.46,.29,"roll",.61},
    iris={0,.51,.37,"click",1.73}, cast={0,.51,.45,"tap",.56}, stamp={0,.42,.49,"tap",.62},
}
local imported=Audio.assetId>0
local templates={}
if imported then files.bank="" end
for key,file in pairs(files) do
    local template=Instance.new("Sound")
    template.SoundId=key=="bank" and ("rbxassetid://"..Audio.assetId) or "rbxasset://sounds/"..file
    templates[key]=template
end
task.spawn(function()
    local list={}
    for _,v in pairs(templates) do table.insert(list,v) end
    pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
end)
-- Extra voices are attached to the same ScreenGui as the lead. No delayed
-- callbacks: a skip, cancellation or respawn silences the entire chord at once.
-- Key, duration, attack pitch, end pitch, relative level, end level, EQ low/mid/high.
local beds={
    infall={{"air",.49,2.1,.42,.67,.01,6,0,-5},{"roll",.36,1.9,.51,.51,.03,4,0,-9}},
    pinch={{"tap",.15,.62,.44,.73,.01,8,-2,-7}},
    nova={{"click",.19,1.22,.81,.82,.04,2,1,-1},{"roll",.87,.59,.42,.92,0,9,-2,-10},
          {"air",1.94,1.45,.49,.8,0,4,-3,1}},
    field={{"rise",.33,.55,2.1,1,.05,4,-3,3},{"roll",.41,.84,.35,.74,.03,8,2,-4}},
    anvil={{"tap",.19,1.53,.61,.8,0,3,-4,-1},{"roll",.43,1.05,.54,.75,0,6,0,-1}},
    strike={{"click",.2,1.63,.88,.53,.02,3,-4,4},{"roll",.32,1.85,.56,.67,0,5,-2,0},{"tap",.5,.76,.53,.82,.04,5,0,1}},
    quench={{"tap",.53,.57,.35,1,.04,8,1,-1},{"roll",.64,.82,.36,.95,.02,7,-2,-1},{"air",.83,1.5,.41,.83,0,4,-2,2}},
    hone={{"rise",.57,1.43,2.26,.68,0,-3,0,7},{"click",.46,2.01,1.73,.46,0,0,3,7}},
    shear={{"roll",.53,1.14,.36,.78,.08,6,-3,-5},{"air",.85,1.96,.28,.66,0,4,-3,1},
        {"click",.17,1.66,.58,.68,0,0,1,1},{"tap",.57,.79,.32,.88,0,6,-2,-5}},
    rivet={{"roll",.24,2.13,.91,.68,.01,-4,1,0},{"tap",.47,1.5,.4,.7,0,3,-2,-2}},
    detent={{"tap",.16,1.4,.75,.73,.01,2,1,-1},{"roll",.12,2.1,1.09,.46,0,0,-1,1}},
    ratchet={{"roll",.31,1.03,2.21,.71,.18,-6,1,1},{"air",.19,2.3,.8,.42,0,-2,-1,1}},
    land={{"tap",.44,.55,.31,.89,.06,7,0,-7},{"air",.27,.73,.38,.45,.03,4,0,-8}},
    chip={{"click",.23,1.77,2.45,.56,.05,-17,-3,1}},
    suction={{"roll",.78,.47,1.81,.32,.11,-2,-3,1},{"air",.96,.68,2.27,.71,.93,2,0,-2}},
    drive={{"air",.63,.37,1.47,.72,.24,7,-4,-1},{"tap",.53,.61,.41,.58,.07,6,-3,-5}},
    iris={{"tap",.24,2.23,.74,.72,0,1,-2,3},{"air",.88,1.79,.52,.56,.03,3,1,-3},
        {"click",.71,1.05,1.09,.46,.05,-16,-2,0}},
    cast={{"roll",.71,.98,.44,.74,.05,6,-3,-9},{"air",.49,1.58,.53,.42,.03,3,0,-6}},
    stamp={{"click",.22,1.26,.86,.54,.07,0,1,-2},{"roll",.48,.88,.56,.45,.05,4,-3,0}},
    void={{"air",1.65,.84,.32,.61,.26,5,-5,-11}},
    gravity={{"air",1.69,.42,1.54,.75,.64,4,0,-8},{"roll",1.58,.40,1.93,.23,.06,0,-3,-9}},
    eclipse={{"tap",.40,.53,.30,.67,.02,5,-2,-7},{"air",1.98,1.54,.32,.80,.02,3,-4,-1},
        {"click",.65,1.54,.44,.28,.05,-2,0,-3}},
    forge={{"roll",.71,.56,1.88,.27,.12,0,-6,1},{"air",.82,.81,2.1,.45,.43,-6,2,-3}},
    crown={{"tap",.31,.71,.44,.69,.03,4,0,-2},{"air",.86,1.6,.68,.43,.01,-5,2,-1},
        {"click",.28,1.86,1.18,.43,.09,-6,3,-2}},
    lock={{"click",.12,2.13,1.4,.51,.08,-12,2,1}},
    alloy={{"tap",.24,.82,.59,.79,.05,4,-3,0},{"click",.34,1.62,1.12,.38,.07,-8,2,1}},
    epic={{"air",.76,.49,1.63,.37,.025,-2,3,-4},{"air",.58,2.1,.60,.63,.055,-5,2,1},{"click",.36,1.31,2.06,.36,.13,-6,1,1}},
    spring={{"tap",.18,1.14,1.89,.38,.07,-3,1,-1},{"click",.26,.94,1.81,.61,.03,-9,3,2},{"air",.30,1.55,2.1,.42,.02,-12,1,1}},
    turn={{"air",.58,1.21,2.18,.36,.04,-14,-2,2}},
    shutter={{"tap",.09,2.25,1.65,.42,.06,-8,3,2}},
    charge={{"click",.50,.39,1.41,.13,.69,-12,1,1}},
    beam={{"air",1.14,.60,1.91,.54,.30,-4,1,-5},{"click",.86,1.47,.56,.14,.02,-15,2,-6}},
    hit={{"tap",.24,.62,.44,.78,.02,3,-4,-6},{"roll",.53,1.83,.47,.21,.01,-5,2,-1},{"air",.73,.46,1.17,.48,0,2,-7,-12}},
    fold={{"air",.65,2.13,.53,.44,.03,-9,0,-1}},
    paper={{"tap",.24,.81,.52,.71,.04,4,-3,-5},{"roll",.22,1.94,.72,.44,.03,-6,1,-6},{"click",.13,1.2,.9,.19,.01,-8,1,1}},
}
local tweens=game:GetService("TweenService")
local debris=game:GetService("Debris")
local function texture(parent,name,layer,gain,pitch)
    local s=templates[layer[1]]:Clone()
    s.Name=name.."Detail"
    local seconds=layer[2]/pitch
    s.Volume=gain*layer[5]
    s.PlaybackSpeed=layer[3]*pitch
    s.Looped=layer[1]=="air" or layer[1]=="roll"
    local eq=Instance.new("EqualizerSoundEffect")
    eq.LowGain,eq.MidGain,eq.HighGain=layer[7],layer[8],layer[9]
    eq.Parent=s
    s.Parent=parent
    s:Play()
    tweens:Create(s,TweenInfo.new(seconds,Enum.EasingStyle.Sine),
        {Volume=s.Volume*layer[6],PlaybackSpeed=layer[4]*pitch}):Play()
    debris:AddItem(s,seconds+.01)
end
local function voice(parent,name,gain,pitch,cue,loaded,sound)
    local key=cue[4]
    -- On an unavailable or unapproved bank use a resident sound immediately.
    if not loaded and beds[name] then
        for _,layer in ipairs(beds[name]) do
            texture(parent,name,layer,cue[3]*(gain or 1)*.52,pitch or 1)
        end
    end
    sound=sound or templates[key]:Clone()
    sound.Name=name
    sound.PlaybackSpeed=(pitch or 1)*(loaded and 1 or cue[5])
    sound.Volume=cue[3]*(gain or 1)*(loaded and 1 or .59)
    local duration=cue[2]/(pitch or 1)
    if name=="iris" or name=="chip" then
        local room=Instance.new("ReverbSoundEffect")
        room.DecayTime=name=="iris" and 1.18 or .44
        room.WetLevel=-9
        room.DryLevel=-2
        room.Parent=sound
        duration+=room.DecayTime
    end
    sound.Parent=parent
    if loaded then
        assert(sound.IsLoaded and sound.TimeLength>=cue[1]+cue[2],"Cue not resident")
        sound.PlaybackRegionsEnabled=true
        sound.PlaybackRegion=NumberRange.new(cue[1],cue[1]+cue[2])
        sound.TimePosition=cue[1]
    elseif key=="air" or key=="rise" or key=="roll" then
        sound.Looped=true
        game:GetService("TweenService"):Create(sound,TweenInfo.new(duration,Enum.EasingStyle.Sine),
            {PlaybackSpeed=key=="rise" and 2.45 or .71,Volume=sound.Volume*(key=="rise" and 1.65 or .06)}):Play()
    end
    sound:Play()
    debris:AddItem(sound,duration+.015)
end
-- The template's IsLoaded is not proof that a new playback instance is
-- seekable. Prime the actual voices used by the two shutter transients.
function Audio.prepare(parent)
    local ready={}
    if imported then
        for _,name in {"shutter","hit","beam","spin","turn","catch","charge","fold","paper"} do
            local s=templates.bank:Clone()
            s.Name=name.."Bank"
            s.Parent=parent
            ready[name]=s
        end
    end
    return ready
end
function Audio.play(parent,name,gain,pitch,ready)
    local cue=hardware[name] or bank[name]
    if not cue then return false end
    if not hardware[name] and imported and (templates.bank.IsLoaded or (ready and ready[name] and ready[name].IsLoaded)) then
        local s=ready and ready[name] or templates.bank:Clone()
        if ready then ready[name]=nil end
        local ok=pcall(voice,parent,name,gain,pitch,cue,true,s)
        if ok then return true end
        s:Destroy()
    end
    voice(parent,name,gain,pitch,cue,false)
    return true
end
-- Accept a master only at its own cut, and never restart a dead/stalled
-- transport halfway through a shutter. Return false for individual cues.
function Audio.track(master)
    local finished=not master
    local playing=false
    local last,changedAt=0,0
    return function(elapsed)
        if finished or elapsed<0 then return false end
        if not playing then
            if elapsed>.115 then finished=true return false end
            if not master.IsLoaded or master.TimeLength<=elapsed then return false end
            master.TimePosition=elapsed
            master:Play()
            playing=true
            last,changedAt=elapsed,elapsed
        end
        local pos=master.TimePosition
        if math.abs(pos-last)>.003 then last,changedAt=pos,elapsed end
        if elapsed>=master.TimeLength or (not master.IsPlaying and elapsed>.085) or elapsed-changedAt>.18 then
            finished=true
            master:Stop()
            return false
        end
        if math.abs(pos-elapsed)>.145 and elapsed-changedAt<.095 then master.TimePosition=elapsed end
        return master.IsPlaying
    end
end
return Audio

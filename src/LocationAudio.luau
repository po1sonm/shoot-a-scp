-- Non-spatial client bus. Source textures ship with Roblox, no external asset IDs.
local Audio={}
local sin,pi=math.sin,math.pi
local function eq(parent,low,mid,high)
    local e=Instance.new("EqualizerSoundEffect")
    e.LowGain=low
    e.MidGain=mid
    e.HighGain=high
    e.Parent=parent
end
local function space(parent,seconds,wet)
    local room=Instance.new("ReverbSoundEffect")
    room.DecayTime=seconds
    room.Density=.68
    room.Diffusion=.87
    room.DryLevel=-1
    room.WetLevel=wet
    room.Parent=parent
end
local function volume(voice,gain,rate)
    if not voice then return end
    if rate then voice.PlaybackSpeed=rate end
    voice.Volume=math.clamp(gain,0,2.4)
    if gain>0 and not voice.IsPlaying then voice:Play()
    elseif gain<=0 and voice.IsPlaying then voice:Stop() end
end
-- Extract a brief pitched grain. Loop an integer number of periods of the UI tone.
local function tone(channel,name)
    local p=channel(name,"volume_slider.ogg",.5,true)
    p.PlaybackRegionsEnabled=true
    p.PlaybackRegion=NumberRange.new(.021,.021+24/392)
    p.LoopRegion=p.PlaybackRegion
    eq(p,0,-6,-28)
    return p
end
local layers={}
function layers.fog(channel,lite)
    local wind=channel("PolarFront","action_falling.ogg",.68,true)
    eq(wind,4,-2,-12)
    space(wind,2.4,-9)
    local ice=channel("IceDust","action_swim.mp3",1.3,true)
    eq(ice,-27,-9,2)
    local call
    if not lite then
        call=tone(channel,"DistantSignal")
        space(call,4,-4)
    end
    return function(s)
        local g,swell,t=s.gain,s.wind,s.age
        local breath=(.5+.5*sin(t*.47+.7))^4
        local thaw=sin(s.release*pi)
        volume(wind,g*(1.23+.72*swell+.45*thaw),.54+.22*swell+.21*thaw)
        volume(ice,g*(.23+.5*swell+.44*thaw),1.08+.27*sin(t*.71))
        volume(call,g*(.006+.062*breath)*(1-s.release),.43+.036*sin(t*.44)-.09*s.release)
    end
end
-- Schedule only an onset crossed during continuous playback. Do not replay old
-- thunder after late join, unmute or a missed active phase.
local function accent(sound,period)
    local previous
    return function(s,clock,gain,rate)
        local k=math.floor(clock/period)
        if previous and k>previous and clock%period<.19 and s.gain>.08 and gain>0 then
            sound:Stop()
            sound.PlaybackSpeed=rate
            sound.Volume=gain*s.gain
            sound:Play()
        end
        previous=k
    end
end
function layers.magnetic_storm(channel,lite)
    local air=channel("RadioWind","action_falling.ogg",1.58,true)
    eq(air,-24,0,3)
    local mod=Instance.new("TremoloSoundEffect")
    mod.Frequency=11
    mod.Depth=.66
    mod.Duty=.41
    mod.Parent=air
    local coil=tone(channel,"Coil")
    local crack=channel("StaticSnap","impact_water.mp3",2.4,false)
    eq(crack,-26,1,-7)
    space(crack,1.4,-9)
    local strike=accent(crack,4.8)
    local thunder,tail
    if not lite then
        local grit=Instance.new("DistortionSoundEffect")
        grit.Level=.18
        grit.Parent=air
        -- Only the low rolling decay. Exclude the dry attack.
        tail=channel("InductionTail","impact_explosion_03.mp3",.76,false)
        tail.PlaybackRegionsEnabled=true
        tail.PlaybackRegion=NumberRange.new(1.05,2.52)
        eq(tail,1,-13,-32)
        space(tail,1.85,-10)
        thunder=accent(tail,4.8)
    end
    return function(s)
        local g=s.gain
        mod.Frequency=8+12*s.charge+7*s.ring
        volume(air,g*(.73+.33*s.wind+.69*s.bolt+.23*s.ring),1.31+.64*s.bolt-.49*s.release)
        volume(coil,g*(.012+.081*s.charge^2+.023*s.ring),
            (.54+.73*s.charge-.22*s.release)*(1+.012*sin(27*s.age)))
        strike(s,s.elapsed-1.6,.118*s.bolt,2.38+.12*sin(s.cycle))
        if thunder then thunder(s,s.elapsed-1.72,.13*s.bolt,.68+.072*sin(s.cycle*3.5)) end
    end
end

function layers.scp_surge(channel,lite)
    local drag=channel("Infall","action_falling.ogg",.52,true)
    eq(drag,5,-4,-15)
    local signal=tone(channel,"Containment")
    space(signal,2.1,-7)
    local heart=channel("BreachThud","action_jump_land.mp3",.39,false)
    eq(heart,6,-6,-16)
    space(heart,1.3,-7)
    local hit=accent(heart,3.1)
    local sub,reply
    if not lite then
        sub=tone(channel,"Subharmonic")
        space(sub,2.7,-9)
        local double=channel("BreachEcho","action_jump_land.mp3",.59,false)
        eq(double,4,-3,-12)
        reply=accent(double,3.1)
    end
    return function(s)
        local g,t=s.gain,s.age
        local beat=s.alarm
        local crest=sin(pi*s.wave)^6*(1-s.release)
        local collapse=sin(pi*s.release)
        local pitch=.39+.14*beat+.093*s.tension-.12*s.release
        volume(drag,g*(.68+.54*beat+.86*crest+.51*collapse),.42+.32*beat+.43*collapse)
        volume(signal,g*(.035+.055*beat+.021*crest),pitch)
        volume(sub,g*(.049+.04*s.tension+.053*collapse),pitch*.506+.006*sin(t*2.7))
        local active=if s.mode=="ending" then 0 else 1
        hit(s,t-1.55,active*(.31+.22*s.tension),.45-.09*s.tension)
        if reply then reply(s,t-1.94,active*.34*s.tension,.57) end
    end
end

function Audio.mount(root,kind,lite)
    local voices={}
    local function channel(name,file,pitch,loop)
        local sound=Instance.new("Sound")
        sound.Name=name
        sound.SoundId="rbxasset://sounds/"..file
        sound.Volume=0
        sound.PlaybackSpeed=pitch
        sound.Looped=loop
        sound.Parent=root
        table.insert(voices,sound)
        return sound
    end
    local alert=channel("Dispatch","volume_slider.ogg",1,false)
    local render=layers[kind](channel,lite)
    local audible=false
    return function(s,enabled,cue)
        if not enabled then
            if audible then
                for _,sound in ipairs(voices) do sound:Stop() end
                audible=false
            end
            return
        end
        audible=true
        if cue then
            alert.PlaybackSpeed=cue
            alert.Volume=lite and .063 or .098
            alert:Play()
        end
        render(s)
    end
end
return Audio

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
function layers.magnetic_storm(channel,lite)
    local air=channel("Pressure","action_falling.ogg",1.62,true)
    local layer
    eq(air,-28,-4,-7)
    local mod=Instance.new("TremoloSoundEffect")
    mod.Frequency=11
    mod.Depth=.62
    mod.Duty=.41
    mod.Parent=air
    if not lite then
        layer=channel("Corona","action_falling.ogg",.82,true)
        eq(layer,-12,-3,-21)
        local grit=Instance.new("DistortionSoundEffect")
        grit.Level=.29
        grit.Parent=layer
    end
    return function(s)
        volume(air,s.gain*(.097+.12*s.bolt),1.42+.37*s.bolt)
        volume(layer,s.gain*.13*s.bolt)
    end
end
function layers.scp_surge(channel,lite)
    local air=channel("Pressure","action_falling.ogg",.39,true)
    local layer
    eq(air,3,-9,-26)
    if not lite then
        layer=channel("Undertow","action_falling.ogg",.51,true)
        eq(layer,1,-3,-18)
    end
    return function(s)
        local crest=sin(pi*s.wave)^6
        volume(air,s.gain*(.15+.14*s.pulse),.36+.11*s.pulse)
        volume(layer,s.gain*.17*crest)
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

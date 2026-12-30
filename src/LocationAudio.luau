-- Client UI bus. All sources ship with Roblox. No external IDs or world emitters.
local Audio={}
local function eq(parent,low,mid,high)
    local e=Instance.new("EqualizerSoundEffect")
    e.LowGain=low
    e.MidGain=mid
    e.HighGain=high
    e.Parent=parent
end
function Audio.mount(root,kind,lite)
    local function channel(name,file,pitch,loop)
        local sound=Instance.new("Sound")
        sound.Name=name
        sound.SoundId="rbxasset://sounds/"..file
        sound.Volume=0
        sound.PlaybackSpeed=pitch
        sound.Looped=loop
        sound.Parent=root
        return sound
    end
    local fog,storm=kind=="fog",kind=="magnetic_storm"
    local air=channel("Pressure","action_falling.ogg",fog and .71 or storm and 1.62 or .39,true)
    local alert=channel("Dispatch","volume_slider.ogg",1,false)
    local layer
    if fog then
        eq(air,-1,-7,-15)
        if not lite then
            layer=channel("Ice","action_falling.ogg",1.26,true)
            eq(layer,-31,-15,-4)
        end
    elseif storm then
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
    else
        eq(air,3,-9,-26)
        if not lite then
            layer=channel("Undertow","action_falling.ogg",.51,true)
            eq(layer,1,-3,-18)
        end
    end
    local function mix(ch,volume)
        if not ch then return end
        ch.Volume=volume
        if volume>0 and not ch.IsPlaying then ch:Play()
        elseif volume==0 and ch.IsPlaying then ch:Stop() end
    end
    return function(s,enabled,cue)
        if not enabled then
            mix(air,0) mix(layer,0) alert:Stop()
            return
        end
        if cue then
            alert.PlaybackSpeed=cue
            alert.Volume=lite and .063 or .098
            alert:Play()
        end
        local g=s.gain
        if fog then
            mix(air,g*(.18+.044*math.sin(s.age*.88)))
            mix(layer,g*(.07+.04*math.sin(s.age*.53)))
        elseif storm then
            air.PlaybackSpeed=1.42+.37*s.bolt
            mix(air,g*(.097+.12*s.bolt))
            mix(layer,g*.13*s.bolt)
        else
            local crest=math.sin(math.pi*s.wave)^6
            air.PlaybackSpeed=.36+.11*s.pulse
            mix(air,g*(.15+.14*s.pulse))
            mix(layer,g*.17*crest)
        end
    end
end
return Audio

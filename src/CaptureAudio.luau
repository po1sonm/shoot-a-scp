-- Owner import: cinema/Exposure.wav, a single bank. Times are source seconds.
local Audio={assetId=0}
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
    void={20.2,1.7,.21,"air",.53}, gravity={15.3,1.93,.36,"rise",.55},
    eclipse={17.5,2.45,.54,"impact",.68},
    tick={8.5,.075,.135,"click",2.22},
}
local files={air="action_falling.ogg",rise="action_falling.ogg",impact="impact_explosion_03.mp3",
    click="volume_slider.ogg",tap="action_jump_land.mp3",roll="action_footsteps_plastic.mp3"}
local imported=Audio.assetId>0
local templates={}
if imported then files.bank="" end
for key,file in pairs(files) do
    local template=Instance.new("Sound")
    template.SoundId=imported and ("rbxassetid://"..Audio.assetId) or "rbxasset://sounds/"..file
    templates[key]=template
end
task.spawn(function()
    local list={}
    for _,v in pairs(templates) do table.insert(list,v) end
    pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
end)
function Audio.play(parent,name,gain,pitch)
    local cue=bank[name]
    local key=cue[4]
    -- On an unavailable or unapproved bank use a resident sound immediately.
    local loaded=imported and templates.bank.IsLoaded
    local sound=templates[loaded and "bank" or key]:Clone()
    sound.Name=name
    sound.PlaybackSpeed=(pitch or 1)*(loaded and 1 or cue[5])
    sound.Volume=cue[3]*(gain or 1)*(loaded and 1 or .59)
    local duration=cue[2]/(pitch or 1)
    sound.Parent=parent
    if loaded then
        sound.PlaybackRegionsEnabled=true
        sound.PlaybackRegion=NumberRange.new(cue[1],cue[1]+cue[2])
        sound.TimePosition=cue[1]
    elseif key=="air" or key=="rise" or key=="roll" then
        sound.Looped=true
        game:GetService("TweenService"):Create(sound,TweenInfo.new(duration,Enum.EasingStyle.Sine),
            {PlaybackSpeed=key=="rise" and 2.45 or .71,Volume=sound.Volume*(key=="rise" and 1.65 or .06)}):Play()
    end
    sound:Play()
    game:GetService("Debris"):AddItem(sound,duration+.015)
end
return Audio

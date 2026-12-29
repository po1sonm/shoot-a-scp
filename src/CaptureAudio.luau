-- Import cinema/Stage1.wav as one audio asset owned by the experience.
local Audio={assetId=0}
-- cue: sprite offset, length, gain, fallback speed, optional speed in the imported bank
local bank={
    turn={0,.32,.34,.73,.54}, catch={3,.13,.16,1.1,.82},
    shutter={1,.34,.50,1.9}, spin={2,.56,.28,1.2,.56},
    stop={3,.13,.31,1.5}, beam={4,.41,.26,.62,.36}, hit={5,.68,.39,.52,.84},
    fold={0,.32,.22,.8,.49},
    tick={6,.057,.15,2.1}, paper={7,.46,.38,1.24},
}
local template=Instance.new("Sound")
local imported=Audio.assetId>0
template.SoundId=imported and ("rbxassetid://"..Audio.assetId) or "rbxasset://sounds/volume_slider.ogg"
task.spawn(function()
    pcall(function() game:GetService("ContentProvider"):PreloadAsync({template}) end)
end)
function Audio.play(parent,name,gain)
    local cue=bank[name]
    if not imported and (name=="turn" or name=="beam" or name=="spin" or name=="fold") then return end
    local sound=template:Clone()
    sound.Name=name
    sound.PlaybackSpeed=imported and (cue[5] or 1) or cue[4]
    sound.Volume=cue[3]*(gain or 1)*(imported and 1 or .54)
    sound.Parent=parent
    sound.TimePosition=imported and cue[1] or 0
    sound:Play()
    game:GetService("Debris"):AddItem(sound,cue[2]/(imported and sound.PlaybackSpeed or 1)+.025)
end
return Audio

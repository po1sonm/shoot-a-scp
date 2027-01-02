-- One client-owned timeline per confirmed item. No game state or rolls here.
local T=require(script.Parent.CaptureTiming)
local Rig=require(script.Parent.CaptureRig)
local UI=require(script.Parent.CaptureUI)
local Audio=require(script.Parent.CaptureAudio)
local run=game:GetService("RunService")
local inputs=game:GetService("UserInputService")
local actions=game:GetService("ContextActionService")
local player=game:GetService("Players").LocalPlayer

return function(gui,K,C)
    local D={}
    local options={flash=true,shake=true,sound=true}
    local active
    function D.option(key,change)
        if change then options[key]=not options[key] end
        return options[key]
    end
    function D.cancel()
        if active then active:close() end
    end
    function D.show(item,impact,index,done,entry)
        D.cancel()
        local session={cleanup={}}
        active=session
        function session:add(fn)
            table.insert(self.cleanup,fn)
        end
        function session:connect(signal,fn)
            local c=signal:Connect(fn)
            self:add(function() c:Disconnect() end)
        end
        function session:close()
            if active~=self then return end
            active=nil
            for i=#self.cleanup,1,-1 do
                local ok,err=pcall(self.cleanup[i])
                if not ok then warn(err) end
            end
            local ok,err=pcall(done)
            if not ok then warn("Exposure completion "..tostring(err)) end
        end
        local function failed(err)
            warn("Exposure: "..tostring(err))
            session:close()
        end
        local function begin()
            local character=player.Character
            local humanoid=character and character:FindFirstChildOfClass("Humanoid")
            local cam=workspace.CurrentCamera
            if not humanoid or humanoid.Health<=0 or not cam then session:close() return end
            local clock=T.timeline(item)
            local screen=Instance.new("ScreenGui")
            screen.Name="Exposure"
            screen.IgnoreGuiInset=true
            screen.ResetOnSpawn=false
            screen.DisplayOrder=30
            screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
            screen.Parent=gui.Parent
            session:add(function() screen:Destroy() end)
            local mouse=inputs.MouseIconEnabled
            inputs.MouseIconEnabled=true
            session:add(function() inputs.MouseIconEnabled=mouse end)
            actions:BindActionAtPriority("ExposurePose",function() return Enum.ContextActionResult.Sink end,
                false,3200,table.unpack(Enum.PlayerActions:GetEnumItems()))
            local locked=true
            local function releaseMovement()
                if not locked then return end
                locked=false
                actions:UnbindAction("ExposurePose")
            end
            session:add(releaseMovement)
            local master=clock.silver and options.sound and Audio.silver(screen)
            if clock.gold and options.sound then master=Audio.gold(screen) end
            if clock.steel and options.sound then master=Audio.steel(screen) end
            local offset=(clock.steel or clock.gold) and clock.start[4] or 0
            local tail=clock.horizon and options.sound and Audio.horizon(screen)
            local t=0
            local handed=false
            local synced=false
            local skipped=false
            local ready=options.sound and Audio.prepare(screen)
            local track=Audio.track(master)
            local function play(name,gain,pitch)
                if skipped or active~=session or (handed and name=="tick" and
                    (t*30-T.horizon.start>=190 and t*30-T.horizon.start<T.horizon.burst)) then return end
                -- SilverPrint contains a single studio die. Keep the transients
                -- of the actual throw tied to its contacts even under the bed.
                if synced then
                    if name=="stop" then gain=(gain or 1)*.51
                    elseif name=="shutter" then gain=(gain or 1)*.32
                    else return end
                end
                if options.sound then
                    local ok,err=pcall(Audio.play,screen,clock.gold and name=="crown" and "stamp" or name,gain,pitch,ready)
                    if not ok then warn("Exposure sound "..name.." "..tostring(err)) end
                end
            end
            local function close() session:close() end
            session:connect(humanoid.Died,close)
            session:connect(player.CharacterRemoving,close)
            session:connect(gui.Destroying,close)
            session:connect(player.AncestryChanged,function(_,parent) if not parent then close() end end)
            session:connect(workspace:GetPropertyChangedSignal("CurrentCamera"),close)
            local draw=Rig(session,character,cam,item,impact,index,clock,options,entry,play,C)
            local function skip()
                if active~=session then return end
                if t<clock.reveal then
                    skipped=true
                    for _,child in ipairs(screen:GetChildren()) do
                        if child:IsA("Sound") then child:Stop() end
                    end
                    t=clock.reveal+.16
                else
                    close()
                end
            end
            session:connect(inputs.InputBegan,function(input,used)
                if not used and input.KeyCode==Enum.KeyCode.E then skip() end
            end)
            if active~=session then return end
            local paint=UI(screen,K,C,item,clock,options,play,skip)
            local cues={{T.release-.09,"turn"},{T.catch,"catch"},{T.shutter,"shutter"},
                {T.roll,"spin"},{clock.beam-.51,"charge"},{clock.beam,"beam"},{clock.hit,"hit"},{clock.film,"fold"},
                {clock.printAt,"paper"}}
            if clock.silver then
                cues[1][1],cues[2][1],cues[3][1],cues[4][1]=49/30,87/30,129/30,142/30
            end
            local nextCue=1
            local function frame(dt)
                if active~=session then return end
                t=t+dt
                if t>=clock.finish or not gui.Enabled or not screen.Parent or character~=player.Character
                    or character:FindFirstChild("HeldSCP") then close() return end
                if clock.horizon and not handed and t>=T.horizon.start/30 then
                    if master then master:Stop() end
                    master,offset,synced,handed=tail,T.horizon.start/30,false,true
                    track=Audio.track(master)
                end
                if not skipped and t<clock.reveal and options.sound then
                    local ok,live=pcall(track,t-offset)
                    synced=ok and live
                    if not ok then
                        if master then master:Stop() end
                        track=Audio.track(nil)
                        warn("Exposure master "..tostring(live))
                    end
                end
                -- Each edge is consumed once, even after a long render frame.
                -- Never replay the whole backlog on a skip or window resume.
                while not skipped and cues[nextCue] and t>=cues[nextCue][1] do
                    local cue=cues[nextCue]
                    nextCue+=1
                    local age=t-cue[1]
                    local limit=if cue[2]=="shutter" or cue[2]=="hit" then .46 else .19
                    if age<limit then play(cue[2]) end
                end
                -- The longer readout is optional. Moving can dismiss it just like Next.
                if t>=clock.reveal then
                    releaseMovement()
                    if humanoid.MoveDirection.Magnitude>.1 then close() return end
                end
                paint(t,draw(t))
            end
            session:connect(run.RenderStepped,function(dt)
                local ok,err=pcall(frame,dt)
                if not ok then failed(err) end
            end)
            frame(0)
        end
        local ok,err=pcall(begin)
        if not ok then failed(err) end
    end
    return D
end

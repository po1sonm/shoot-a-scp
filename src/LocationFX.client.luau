-- Independent observer of the atomic AnomalyState. No server calls or camera writes.
local R=game:GetService("ReplicatedStorage")
local pl=game:GetService("Players").LocalPlayer
local playerGui=pl:WaitForChild("PlayerGui")
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local Feed=require(R:WaitForChild("AnomalyFeed"))
local C=require(R:WaitForChild("Catalog"))
local Clock=require(R:WaitForChild("LocationClock"))
local Audio=require(R:WaitForChild("LocationAudio"))
local Art=require(R:WaitForChild("LocationArt"))
local H=Color3.fromHex
local colors={fog="85EBFF",magnetic_storm="CC9CFF",scp_surge="FF945D"}
local status={warning="ПРЕДУПРЕЖДЕНИЕ",start="ПРОРЫВ ПЕРИМЕТРА",active="НАБЛЮДЕНИЕ",ending="СТАБИЛИЗАЦИЯ"}
local settings=UserSettings():GetService("UserGameSettings")
local function reduced()
    local pref=settings.SavedQualityLevel.Value
    return input.TouchEnabled or (pref>0 and pref<=4) or pl:GetAttribute("ReducedAnomalies")==true
end
local function frame(parent,color,x,y,w,h)
    local f=Instance.new("Frame")
    f.BackgroundColor3=H(color)
    f.BorderSizePixel=0
    f.Position=UDim2.fromOffset(x,y)
    f.Size=UDim2.fromOffset(w,h)
    f.Parent=parent
    return f
end
local function dispatch(panel,e,lite)
    -- This strip fits the existing 366px instrument panel and inherits its UIScale.
    local strip=frame(panel,"0B1325",0,86,366,26)
    strip.Name="FieldDispatch"
    strip.BackgroundTransparency=.12
    local legend=Instance.new("TextLabel")
    legend.Font=Enum.Font.GothamBold
    legend.TextSize=14
    legend.Size=UDim2.fromOffset(276,26)
    legend.Position=UDim2.fromOffset(30,0)
    legend.TextXAlignment=Enum.TextXAlignment.Left
    legend.BackgroundTransparency=1
    legend.Parent=strip
    local edge=frame(strip,colors[e.type],0,0,4,26)
    local diamond=frame(strip,"FFFFFF",12,9,8,8)
    diamond.Rotation=45
    local sweep=frame(strip,colors[e.type],0,24,37,2)
    local meter={}
    for i=1,(lite and 4 or 8) do
        meter[i]=frame(strip,colors[e.type],0,0,4,1)
    end
    local phase
    return strip,function(s,flash)
        if phase~=s.mode then
            phase=s.mode
            local c=H(if phase=="warning" then "FFD577" elseif phase=="ending" then "83FACE" else colors[e.type])
            legend.Text="SCP  /  "..string.format("%03d",e.eventId).."   •   "..status[phase]
            legend.TextColor3=c
            diamond.BackgroundColor3=c
            edge.BackgroundColor3=c
            sweep.BackgroundColor3=c
        end
        local level=if phase=="warning" then .26+.46*s.pulse
            elseif e.type=="magnetic_storm" then .18+.51*s.charge+.3*s.ring
            elseif e.type=="scp_surge" then .21+.73*s.alarm else .24+.54*s.wind
        for i,p in ipairs(meter) do
            local shape=.5+.5*math.sin(s.age*4-i*.93)
            local height=math.round(2+16*shape*level*(1-s.release))
            p.Position=UDim2.fromOffset(359-6*i,13-height/2)
            p.Size=UDim2.fromOffset(4,height)
            p.BackgroundColor3=edge.BackgroundColor3
        end
        sweep.Position=UDim2.fromOffset(4+math.floor((s.age*.24%1)*325),24)
        diamond.BackgroundTransparency=flash and .37*s.pulse or 0
        strip.Position=UDim2.fromOffset(0,86+math.floor(8*math.max(0,1-s.elapsed/.45)^2))
    end
end
-- RGB separation is confined to the outer 16% on each side. The existing
-- AnomalyHUD signal lines and focus reticle are left in place.
local function edgeSignal(scope,lite)
    local band=frame(scope,"FFFFFF",0,0,0,0)
    band.Name="FieldPhaseShift"
    band.BackgroundTransparency=1
    band.Size=UDim2.fromScale(1,1)
    local lines={}
    for i=1,(lite and 2 or 5) do
        for side=0,1 do
            for channel=0,1 do
                local line=frame(band,channel==0 and "60ECFF" or "C67CFF",0,0,0,0)
                line.AnchorPoint=Vector2.new(side,0)
                line.BackgroundTransparency=1
                table.insert(lines,{p=line,i=i,side=side,ch=channel})
            end
        end
    end
    return band,function(s,flash)
        local g=s.gain*(flash and 1 or .18)
        for _,d in ipairs(lines) do
            local u=(s.age*.29+d.i*.28+d.side*.42)%1
            local drift=math.sin(13*s.age+d.i*4.2+d.side)
            local length=.027+(.08+.032*drift)*s.bolt+.013*d.ch
            d.p.Position=UDim2.new(d.side,0,.2+.65*u,math.round(3*drift)+3*d.ch)
            d.p.Size=UDim2.new(length,0,0,d.i%2==0 and 5 or 2)
            d.p.BackgroundTransparency=1-g*(.18*s.charge+.49*s.bolt+.14*s.ring)*math.sin(u*math.pi)
        end
    end
end
local warned,started
local panel,current,now,failed
local function create(camera)
    local e=current
    local root=Instance.new("Folder")
    root.Name="LocalFieldFX"
    root.Parent=workspace
    local self={root=root,entered=now,panel=panel,lite=reduced()}
    function self:close()
        if self.cc then self.cc:Destroy() end
        if self.band then self.band:Destroy() end
        if self.strip then self.strip:Destroy() end
        for _,obj in ipairs(root:GetDescendants()) do
            if obj:IsA("Sound") then obj:Stop()
            elseif obj:IsA("ParticleEmitter") then obj.Enabled=false obj:Clear() end
        end
        root:Destroy()
    end
    local ok,err=pcall(function()
        self.mix=Audio.mount(root,e.type,self.lite)
        self.strip,self.paint=dispatch(panel,e,self.lite)
        if e.type=="magnetic_storm" then
            self.band,self.signal=edgeSignal(playerGui:FindFirstChild("Viewfinder"),self.lite)
        end
    end)
    if not ok then self:close() error(err) end
    return self
end
local own=Clock.owner(create)
local elapsed=0
local function update(dt)
    now=workspace:GetServerTimeNow()
    current=Feed.current(now)
    if not current then failed=nil own(nil) return end
    if failed==current.eventId then return end
    local gui=playerGui:FindFirstChild("SCPPhoto")
    panel=gui and gui:FindFirstChild("AnomalyPanel")
    local camera=workspace.CurrentCamera
    local inside=panel and panel.Visible and gui.Enabled and Feed.inside(current,pl,C)
    local key=Clock.key(current,now,inside)
    local live=own(key,camera)
    if not live then return end
    if live.panel~=panel or live.lite~=reduced()
        or (live.band and live.band.Parent~=playerGui:FindFirstChild("Viewfinder")) then
        own(nil)
        return
    end
    local flash=gui:GetAttribute("AnomalyFlash")==true
    local sound=gui:GetAttribute("AnomalySound")==true
    local s=Clock.sample(current,now,live.entered,live.lite)
    local cue
    if s.mode=="warning" and warned~=key then
        warned=key
        if s.elapsed<.72 then cue=1.28 end
    elseif s.mode=="start" and started~=key then
        started=key
        if s.elapsed<.5 then cue=.84 end
    end
    live.mix(s,sound,cue)
    elapsed+=dt
    if elapsed<(live.lite and 1/15 or 1/30) and live.mode==s.mode then return end
    elapsed%=live.lite and 1/15 or 1/30
    live.mode=s.mode
    live.paint(s,flash)
    if live.signal then live.signal(s,flash) end
    if s.mode=="warning" then return end
    if not live.draw then
        live.cc=Instance.new("ColorCorrectionEffect")
        live.cc.Name="FieldTone"
        live.cc.Parent=camera
        local z0=-current.location*C.length
        live.draw=Art[current.type](live.root,live.cc,z0,z0+C.length,live.lite)
    end
    live.draw(s,camera.CFrame.Position,flash)
end
local tick=run.RenderStepped:Connect(function(dt)
    local ok,err=pcall(update,dt)
    if not ok then
        own(nil)
        warn("LocationFX: "..tostring(err))
        failed=current and current.eventId
    end
end)
local removed=pl.CharacterRemoving:Connect(function() own(nil) end)
script.Destroying:Connect(function()
    tick:Disconnect()
    removed:Disconnect()
    own(nil)
end)

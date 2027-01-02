-- Stable instrument panel and gameplay visibility. Cinematic FX are a separate subscriber.
local R=game:GetService("ReplicatedStorage")
local Feed=require(R:WaitForChild("AnomalyFeed"))
local light=game:GetService("Lighting")
local pl=game:GetService("Players").LocalPlayer
local H=Color3.fromHex
local definitions={
    fog={"Аномальный туман","85E9FF","Видимость ниже · редкие чаще"},
    magnetic_storm={"Магнитная буря","C59AFF","Помехи по краям · редкие чаще"},
    scp_surge={"Всплеск SCP","FFB663","Редкие чаще · обычный фокус"},
}
return function(gui,K,C,sight,profile,menu,notice)
    -- Same instrument look as the camera terminal: flat dark glass, thin rim, Code font.
    local box=K.new(gui,"Frame",0,0,366,81)
    box.Name="AnomalyPanel"
    box.BackgroundColor3=H("131E21")
    box.BackgroundTransparency=0
    box.Visible=false
    box.ZIndex=4
    local edge=K.line(box,1,"536D6D")
    edge.Transparency=.34
    local scale=Instance.new("UIScale",box)
    local strip=K.new(box,"Frame",7,9,4,63)
    strip.BackgroundColor3=H("FFFFFF")
    local function label(name,x,y,w,h,size,left)
        local l=K.new(box,"TextLabel",x,y,w,h)
        l.Name=name
        l.Font=Enum.Font.Code
        l.TextSize=size
        l.TextScaled=true
        l.TextColor3=H("BDDEDA")
        local fit=Instance.new("UITextSizeConstraint",l)
        fit.MaxTextSize=size
        if left then l.TextXAlignment=Enum.TextXAlignment.Left end
        return l
    end
    local sector=label("Sector",20,5,263,18,16,true)
    local title=label("Anomaly",19,21,266,31,25,true)
    local desc=label("Condition",20,51,339,23,19,true)
    local timer=label("Remaining",277,16,81,32,25,false)
    local rail=K.new(box,"Frame",20,76,331,2)
    rail.BackgroundColor3=H("FFFFFF")
    local scope=gui.Parent:WaitForChild("Viewfinder")
    local touch=game:GetService("UserInputService").TouchEnabled
    local interference=K.new(scope,"Frame",0,0,0,0)
    interference.Name="SignalNoise"
    interference.Visible=false
    interference.Size=UDim2.fromScale(1,1)
    local lines={}
    for i=1,(touch and 6 or 10) do
        local line=K.new(interference,"Frame",0,0,0,0)
        line.BackgroundColor3=H(i%3==0 and "776CDD" or "A5DFFF")
        line.AnchorPoint=Vector2.new(i%2,0)
        table.insert(lines,line)
    end
    local view=C.anomalyView
    local saved
    local function clearFog()
        if not saved then return end
        light.FogColor=saved.color
        light.FogEnd=saved.far
        light.FogStart=saved.near
        saved=nil
    end
    local function visibility(e,inside,now)
        local active=inside and e.phase=="active"
        if active and e.type=="fog" then
            saved=saved or {near=light.FogStart,far=light.FogEnd,color=light.FogColor}
            local a=math.min(1,(now-e.startsAt)/view.rise,(e.endsAt-now)/view.fade)
            light.FogColor=saved.color:Lerp(H("A3BECF"),a)
            light.FogStart=saved.near+(view.fogStart-saved.near)*a
            light.FogEnd=1/((1-a)/math.max(saved.far,1)+a/(touch and view.farTouch or view.far))
        else clearFog() end
        interference.Visible=active and e.type=="magnetic_storm"
        if interference.Visible then
            for i,line in lines do
                local wave=math.sin(now*2+i*3.1)
                line.Position=UDim2.fromScale(i%2,.16+.68*((now*.12+i*.381)%1))
                line.Size=UDim2.new(view.width+wave*view.sway,0,0,i%3==0 and 8 or 2)
                line.BackgroundTransparency=(touch and view.touchTransparency or view.transparency)+wave*view.pulse
            end
        end
    end
    local receipt
    local onPhoto=R.Action.OnClientEvent:Connect(function(_,_,item,_,_,bonus)
        if type(item)=="table" and bonus and bonus~=0 then receipt=bonus end
    end)
    local elapsed,anim=0,0
    local last,second,layout,lastBounds
    local shownAt,restY=0,4
    local beat=game:GetService("RunService").Heartbeat:Connect(function(dt)
        elapsed+=dt
        anim+=dt
        if elapsed<.1 then return end
        elapsed=0
        if receipt and not sight.busy then
            notice("Фонд SCP  •  Бонус за кадр  +"..C.money(receipt))
            receipt=nil
        end
        local now=workspace:GetServerTimeNow()
        local e=Feed.current(now)
        local p=profile()
        local visible=e~=nil and p~=nil and e.location<=C.zone(p) and gui.Enabled
            and not sight.busy and not menu() and not pl:GetAttribute("Practice")
        if visible and not box.Visible then shownAt=anim end
        box.Visible=visible
        local inside=visible and Feed.inside(e,pl,C)
        visibility(e,inside,now)
        if not visible then last=nil return end
        local bounds=gui.AbsoluteSize
        local inSight=sight.active
        local mode=if inSight then "camera" else "home"
        if last~=e or layout~=mode or lastBounds~=bounds then
            layout=mode
            lastBounds=bounds
            local size=math.clamp(math.min(bounds.X/1270,(bounds.Y+58)/780),.42,1.3)
            if inSight then
                size=math.min(size,(bounds.X*.5-249*size-22)/366)
                box.AnchorPoint=Vector2.zero
                restY=4
            else
                box.AnchorPoint=Vector2.new(.5,0)
                restY=math.floor(26*size)
            end
            scale.Scale=math.max(.39,size)
            local def=definitions[e.type]
            local color=H(def[2])
            local ending=e.phase=="ending"
            local accent=if ending then H("95FEC9") elseif e.phase=="warning" then H("FFD272") else color
            strip.BackgroundColor3=accent rail.BackgroundColor3=accent
            edge.Color=accent
            sector.TextColor3=accent timer.TextColor3=accent
            sector.Text="ФОНД SCP  /  "..C.sectors[e.location][1]
            title.Text=(if e.phase=="warning" then "Скоро · " else "")..def[1]
            desc.Text=if ending then "Завершено · режим штатный" else def[3]..
                (if e.rewardSeconds>0 then " · +"..e.rewardSeconds.." с дохода" else "")
            gui:SetAttribute("AnomalySound",sight.option("sound"))
            gui:SetAttribute("AnomalyFlash",sight.option("flash"))
            last=e
        end
        -- The banner drops in from above the screen edge when it appears.
        local t=math.clamp((anim-shownAt)/.46,0,1)
        local u=t-1
        local eased=1+u*u*u*(2.2*u-1.2)
        local drop=(restY+81*scale.Scale+10)*(1-eased)
        local y=restY-math.floor(drop+.5)
        box.Position=if inSight then UDim2.fromOffset(10,y) else UDim2.new(.5,0,0,y)
        local remain=e.endsAt-now
        local sec=math.ceil(remain)
        if sec~=second then
            second=sec
            timer.Text=string.format("%02d:%02d",math.floor(sec/60),sec%60)
        end
        rail.Size=UDim2.fromOffset(math.max(1,331*remain/(e.endsAt-e.startsAt)),2)
    end)
    gui.Destroying:Connect(function()
        beat:Disconnect() onPhoto:Disconnect()
        clearFog() interference:Destroy()
    end)
end

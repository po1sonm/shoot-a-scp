-- Cosmetic only. Each client owns a small, distance-limited set of emitters.
local tween=game:GetService("TweenService")
local run=game:GetService("RunService")
local H=Color3.fromHex
local palette={"B3EDFF","FFAD22","FF491B","27F5B0","3486FF","B23DFF"}
local function setup(model,stage,low)
    local torso=model.PrimaryPart
    local color=H(palette[stage])
    local accent=H(if stage==6 then "47FFED" elseif stage==3 then "FFBC33"
        elseif stage<=2 then "FFF6B8" else "C4FFFF")
    local owned,emitters,arcs={},{},{}
    local function add(kind,parent)
        local obj=Instance.new(kind)
        obj.Name="TrainingFX"
        obj.Parent=parent
        table.insert(owned,obj)
        return obj
    end
    local function pin(x,y,z)
        local a=add("Attachment",torso)
        a.Position=Vector3.new(x,y,z)
        return a
    end
    local loops={}
    local function sway(obj,seconds,goal)
        local info=TweenInfo.new(seconds,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true)
        local motion=tween:Create(obj,info,goal)
        table.insert(loops,motion)
        motion:Play()
    end
    local function particles(a,texture,size,rate,alpha)
        local fx=Instance.new("ParticleEmitter")
        local fire=texture=="fire_main"
        local sign=math.sign(a.Position.X)
        fx.Name="TrainingFX"
        fx.Texture="rbxasset://textures/particles/"..texture..".dds"
        fx.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,H("FFFCE2")),
            ColorSequenceKeypoint.new(.26,accent),
            ColorSequenceKeypoint.new(.77,color),
            ColorSequenceKeypoint.new(1,if stage==3 then H("F02D18") else color)})
        if fire and stage==3 then
            fx.Color=ColorSequence.new({
                ColorSequenceKeypoint.new(0,H("FFE87A")),ColorSequenceKeypoint.new(.27,H("FF771C")),
                ColorSequenceKeypoint.new(.64,H("FF3304")),ColorSequenceKeypoint.new(1,H("B5131C"))})
        end
        fx.LightEmission=if fire then .67 else .92
        fx.LightInfluence=0
        fx.Lifetime=if fire then NumberRange.new(.75,1.05) else NumberRange.new(.59,1.08)
        fx.Speed=if fire then NumberRange.new(2.2,3.8) else NumberRange.new(2.4,5.1)
        fx.Acceleration=Vector3.new(sign*(fire and 1.65 or 1.25),fire and 3.1 or -1.65,0)
        fx.Drag=.65
        fx.SpreadAngle=Vector2.new(fire and 9 or 15,12)
        fx.Rotation=NumberRange.new(-16,16)
        fx.RotSpeed=if fire then NumberRange.new(-29,29) else NumberRange.new(-138,138)
        fx.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),
            NumberSequenceKeypoint.new(.17,size),NumberSequenceKeypoint.new(.56,size*.7),
            NumberSequenceKeypoint.new(1,0)})
        fx.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
            NumberSequenceKeypoint.new(.13,alpha),NumberSequenceKeypoint.new(.46,alpha+.08),
            NumberSequenceKeypoint.new(1,1)})
        fx.Rate=0
        fx.Parent=a
        tween:Create(fx,TweenInfo.new(.6),{Rate=rate*(low and .34 or 1)}):Play()
        table.insert(emitters,fx)
    end
    local function flame(side,outer)
        local x=side*(outer and 1.99 or 1.37)
        local foot=pin(x,-2.76,-.28)
        local tip=pin(x+side*.21,outer and -1.32 or -.65,-.3)
        foot.Axis=Vector3.new(side*.83,.55,0).Unit
        tip.Axis=Vector3.new(side*.77,.64,0).Unit
        local fire=add("Beam",foot)
        fire.Attachment0=foot fire.Attachment1=tip
        fire.FaceCamera=true fire.Segments=low and 6 or 12
        fire.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,H("FFF3A1")),ColorSequenceKeypoint.new(.33,accent),
            ColorSequenceKeypoint.new(.78,color),ColorSequenceKeypoint.new(1,H("EC3213"))})
        fire.LightEmission=.47 fire.LightInfluence=0
        fire.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
            NumberSequenceKeypoint.new(.19,.03),NumberSequenceKeypoint.new(.72,.18),NumberSequenceKeypoint.new(1,.73)})
        fire.Width0=0 fire.Width1=0
        tween:Create(fire,TweenInfo.new(.48),{Width0=outer and .47 or .75}):Play()
        fire.CurveSize0=outer and .97 or .12 fire.CurveSize1=.31
        sway(fire,.38+side*.06,{CurveSize0=outer and .13 or 1.02,CurveSize1=1.15})
        sway(tip,(outer and .42 or .25)-side*.04,{Position=tip.Position+Vector3.new(side*.46,outer and .58 or -.51,0)})
    end
    -- Curved light follows the silhouette behind both arms. Nothing crosses the lens target.
    local function ribbon(side,outer)
        local foot=pin(side*(outer and 1.05 or 1.42),-2.7,.58)
        local tip=pin(side*(outer and 1.74 or .94),outer and 2.45 or 1.86,.52)
        foot.Axis=Vector3.new(side*.91,.42,0).Unit
        tip.Axis=Vector3.new(-side*.91,.42,0).Unit
        local band=add("Beam",foot)
        band.Attachment0=foot band.Attachment1=tip
        band.FaceCamera=true band.Segments=low and 8 or 16
        band.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,accent),ColorSequenceKeypoint.new(.46,color),
            ColorSequenceKeypoint.new(.8,outer and H("FF84DA") or accent),
            ColorSequenceKeypoint.new(1,H("FFFFFF"))})
        band.LightInfluence=0 band.LightEmission=.94
        band.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
            NumberSequenceKeypoint.new(.24,.23),NumberSequenceKeypoint.new(.78,outer and .45 or .14),
            NumberSequenceKeypoint.new(1,1)})
        band.Width0=0 band.Width1=0
        local w=outer and .32 or (stage==6 and .19 or .12)
        tween:Create(band,TweenInfo.new(.58),{Width0=w,Width1=w*.26}):Play()
        band.CurveSize0=outer and 3.35 or 1.5
        band.CurveSize1=outer and 1.65 or 2.34
        sway(band,(outer and 1.44 or 1.07)+side*.12,
            {CurveSize0=outer and 2.05 or 2.28,CurveSize1=outer and 2.76 or 1.5})
    end
    for _,side in {-1,1} do
        local foot=if stage==3 then pin(side*1.61,-2.85,-.22) else pin(side*1.35,-2.73,.14)
        particles(foot,"sparkles_main",stage==1 and .48 or .72,stage>=2 and 8 or 0,.025)
        if stage==2 or stage==3 then
            particles(foot,"fire_sparks_main",1.3,5,.04)
        end
        if stage==3 then
            flame(side,false)
            if not low then flame(side,true) end
            particles(foot,"fire_main",2.26,11,.12)
        elseif stage==6 then
            particles(foot,"fire_main",1.72,10,.12)
        end
        if stage>=4 then
            ribbon(side,false)
            if stage==6 and not low then ribbon(side,true) end
            particles(pin(side*2.15,-.93,.35),"sparkles_main",.67,6,.06)
        end
        if stage>=5 then
            local prev=pin(side*1.24,1.48,.29)
            for i,p in {{2.55,.91},{2.14,.42},{2.87,.14},{2.17,-.87},{1.61,-2.1}} do
                local point=pin(side*p[1],p[2],.18)
                if i<5 and (not low or i%2==1) then
                    local delta=if i%2==1 then .34 else -.19
                    sway(point,.15+i*.043,{Position=point.Position+Vector3.new(side*delta,-.33,.18)})
                end
                local beam=add("Beam",prev)
                beam.Attachment0=prev beam.Attachment1=point
                beam.FaceCamera=true beam.Segments=1
                beam.Color=ColorSequence.new(accent,color)
                beam.LightEmission=1 beam.LightInfluence=0
                beam.Transparency=NumberSequence.new(.09)
                beam.Width0=0 beam.Width1=0
                table.insert(arcs,beam)
                prev=point
            end
        end
    end
    local halo
    if stage>=4 then
        halo=add("Highlight",model)
        halo.Adornee=model halo.DepthMode=Enum.HighlightDepthMode.Occluded
        halo.OutlineColor=color halo.FillColor=color
        halo.FillTransparency=1 halo.OutlineTransparency=1
        tween:Create(halo,TweenInfo.new(.65),{OutlineTransparency=.09,FillTransparency=.91}):Play()
        sway(halo,1.26,{OutlineColor=accent})
    end
    local light=add("PointLight",torso)
    light.Color=color light.Range=6 light.Brightness=0 light.Shadows=false
    local idle=stage>=3 and (low and .15 or .38) or 0
    local width=stage==6 and .092 or .066
    local function settle()
        local info=TweenInfo.new(.52,Enum.EasingStyle.Sine)
        tween:Create(light,info,{Brightness=idle}):Play()
        for _,beam in arcs do
            tween:Create(beam,info,{Width0=width,Width1=width*.66}):Play()
        end
    end
    settle()
    local function pulse()
        for _,fx in emitters do fx:Emit(low and 2 or 4) end
        -- Decay to a fixed idle state, even for consecutive successful photos.
        light.Brightness=low and .88 or 1.65
        for _,beam in arcs do
            beam.Width0=width*2.35 beam.Width1=width*1.6
        end
        settle()
    end
    local function clear()
        for _,motion in loops do motion:Cancel() end
        for _,obj in owned do obj:Destroy() end
    end
    return {stage=stage,low=low,pulse=pulse,clear=clear,nextArc=os.clock()+.55}
end

return function(gui,enabled)
    local active={}
    local pens=workspace.Patrol.Pens
    local function refresh(m,stage,low)
        local fx=active[m]
        if fx and (fx.stage~=stage or fx.low~=low) then fx.clear() fx=nil end
        if not fx then fx=setup(m,stage,low) active[m]=fx end
        return fx
    end
    local quality=UserSettings():GetService("UserGameSettings")
    local function reduced()
        local level=quality.SavedQualityLevel.Value
        return game:GetService("UserInputService").TouchEnabled or (level>0 and level<=4)
    end
    local elapsed=0
    local connection=run.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed<.4 then return end
        elapsed=0
        local cam=workspace.CurrentCamera
        local low=reduced()
        local radius=low and 36 or 70
        local near={}
        for _,pen in pens:GetChildren() do
            local stock=pen:FindFirstChild("Stock")
            local m=stock and stock:FindFirstChild("Training")
            if not (cam and m and m.PrimaryPart) then continue end
            local distance=(cam.CFrame.Position-m.PrimaryPart.Position).Magnitude
            if distance>radius then continue end
            near[m]=true
            local fx=refresh(m,m:GetAttribute("EffectStage") or 1,low or distance>36)
            if fx.stage>=5 and distance<=36 and enabled() and os.clock()>=fx.nextArc then
                fx.nextArc=os.clock()+(low and 4.8 or 2.8)
                fx.pulse()
            end
        end
        for m,fx in active do
            if not near[m] then fx.clear() active[m]=nil end
        end
    end)
    gui.Destroying:Connect(function()
        connection:Disconnect()
        for _,fx in active do fx.clear() end
    end)
    return function(m,stage)
        if enabled() then refresh(m,stage,reduced()).pulse() end
    end
end

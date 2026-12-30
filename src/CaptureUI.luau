local T=require(script.Parent.CaptureTiming)
local Stages=require(script.Parent.CaptureStages)
local Dice=require(script.Parent.CaptureDice)
local H,U=Color3.fromHex,UDim2.fromOffset

local function pulse(t)
    if t<0 then return 0 end
    if t<.14 then return .48+.66*T.ease(t/.14) end
    local d=t-.14
    return 1+.14*math.cos(d*24)*math.exp(-d*12)
end
local function title(K,p,y,width,height,text,top,bottom,size)
    local pin=K.new(p,"Frame",0,y+height/2,0,0)
    local scale=Instance.new("UIScale",pin)
    local shadow=K.label(pin,-width/2,5-height/2,width,height,text,size,"19152D")
    local label=K.label(pin,-width/2,-height/2,width,height,text,size)
    for _,l in ipairs({shadow,label}) do
        l.Font=Enum.Font.FredokaOne
        l.UIStroke.Thickness=math.clamp(size*.079,2,6)
        l.UIStroke.Color=H("140F28")
        l.UIStroke.LineJoinMode=Enum.LineJoinMode.Round
    end
    local g=Instance.new("UIGradient",label)
    g.Rotation=90
    g.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,H("FFFFFF")),ColorSequenceKeypoint.new(.42,H(top)),
        ColorSequenceKeypoint.new(.46,H(bottom)),ColorSequenceKeypoint.new(1,H(top))})
    local tint
    return function(value,s,color,shift,angle)
        pin.Rotation=angle or 0
        if shift then pin.Position=U(0,y+height/2+shift) end
        if color and color~=tint then
            tint=color
            g.Color=ColorSequence.new({
                ColorSequenceKeypoint.new(0,H("FFFFFF")),ColorSequenceKeypoint.new(.42,color:Lerp(H("FFFFFF"),.62)),
                ColorSequenceKeypoint.new(.46,color),ColorSequenceKeypoint.new(1,color:Lerp(H("FFFFFF"),.32))})
        end
        pin.Visible=s>.01
        if value then label.Text=value shadow.Text=value end
        scale.Scale=math.max(.01,s)
    end
end

local inks={"A5DFFF","8EFC62","BC89FF","90DFFF","FFC62E","FA67FF"}
local function display(n,rolling)
    local decimals=n<10 and 4 or n<100 and 3 or n<1000 and 2 or 1
    local factor=10^decimals
    local floor=math.floor(n*factor)/factor
    local s=string.format("%."..decimals.."f",floor):gsub("0+$",""):gsub("%.$","")
    return "[1 in "..((not rolling and math.abs(n-floor)>1e-9) and "≈" or "")..s.."]"
end
local function description(e,i)
    local tickets=e.weight.."/"..e.total
    if i==1 then return "Базовый шанс вида в зоне   ·   "..tickets end
    return "Базовый спаун × кадр этой ступени или выше   ·   "..tickets.." × (1 − ("..
        e.steps[i].below.."/1000)^"..e.count..")"
end

return function(screen,K,C,item,clock,subject,options,play,skip)
    local root=K.new(screen,"Frame",0,0,0,0)
    root.Size=UDim2.fromScale(1,1)
    local dim=K.new(root,"Frame",0,0,0,0)
    dim.BackgroundColor3=H("120F29")
    dim.Size=root.Size
    local pin=K.new(root,"Frame",0,0,0,0)
    pin.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale",pin)
    local diceLayer=K.new(pin,"Frame",0,0,0,0)
    local spin=Dice(diceLayer,item,clock,play,C)
    local luck=title(K,diceLayer,-238,630,86,"Luck","E4FFA6","65D442",68)
    local values=K.label(diceLayer,-396,163,792,38,"d1000   "..table.concat(item.dice,"   ·   "),23,"D6F6FF")
    local backdrop=K.new(pin,"Frame",0,0,0,0)
    local card=K.new(pin,"Frame",-176,-218,352,424)
    local growth=Instance.new("UIScale",card)
    card.AnchorPoint=Vector2.new(.5,.5)
    card.Position=U(0,-6)
    local shadows={}
    for i=1,5 do
        shadows[i]=K.panel(card,-i*3,11-i,352+i*6,424+4*i,"100C22","09061C",10+i*3,false,true)
    end
    local shadow=K.panel(card,0,8,352,424,"D3D7E2","817D94",11,"141128",true)
    shadow.UIStroke.Thickness=4
    local paper=K.panel(card,0,0,352,424,"FFFFFF","FFFDF6",11,"252135",true)
    local plate=K.panel(paper,15,15,322,307,"2A2E41","191B35",5,"4C4964",true)
    local wash=plate.UIGradient
    local floor=K.new(plate,"Frame",0,222,322,85)
    floor.BackgroundColor3=H("789EBE")
    K.round(floor,5)
    local contact=K.panel(plate,70,245,182,12,"29365B","48658F",6,false,true)
    -- Low, staggered layers keep the specimen readable over the vista.
    local skyline={}
    for i=1,16 do
        local side=i<=8 and -1 or 1
        local lane=(i-1)%8
        local h=27+((lane*17+9*i)%37)+(7-lane)*7
        local x=side<0 and 5+lane*15 or 302-lane*15
        local cliff=K.new(plate,"Frame",x,222-h,15,h)
        cliff.BackgroundColor3=H(i%2==0 and "5988C2" or "486BA5")
        local lip=K.new(plate,"Frame",x,222-h,15,7)
        lip.BackgroundColor3=H("F3FEFF")
        skyline[i]={cliff,lip,x,222-h}
    end
    local preview=K.new(plate,"ViewportFrame",0,0,322,307)
    preview.Ambient=H("CED2EC")
    preview.LightColor=H("FFF3DD")
    preview.LightDirection=Vector3.new(.4,-.8,.62)
    local eye=Instance.new("Camera",preview)
    eye.FieldOfView=29
    preview.CurrentCamera=eye
    local info=C.species[item.kind]
    local trim=K.new(plate,"Frame",0,0,322,307)
    for _,x in ipairs({15,307}) do
        for _,y in ipairs({15,292}) do
            for _,r in ipairs({{x==15 and x or x-18,y,22,4},{x,y==15 and y or y-18,4,22}}) do
                local line=K.new(trim,"Frame",table.unpack(r))
                line.BackgroundColor3=H("FFFFFF")
                line.BackgroundTransparency=.11
                K.round(line,2)
            end
        end
    end
    local sheen=K.new(plate,"Frame",0,0,322,307)
    sheen.BackgroundColor3=H("FFFFFF")
    local sweep=Instance.new("UIGradient",sheen)
    sweep.Rotation=24
    sweep.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.36,1),
        NumberSequenceKeypoint.new(.49,.65),NumberSequenceKeypoint.new(.52,.9),
        NumberSequenceKeypoint.new(.59,1),NumberSequenceKeypoint.new(1,1)})
    -- Developing ridge in the emulsion. Only the margins and a thin
    -- travelling line sit above the portrait; keep all statistics separate.
    local seam=K.new(plate,"Frame",0,0,322,3)
    seam.BackgroundColor3=H("FFFDE3")
    local border=K.new(paper,"Frame",0,0,0,0)
    for i=1,7 do
        local perforation=K.new(border,"Frame",18+(i-1)*8,405,5,3)
        perforation.BackgroundColor3=H("989AB4")
        perforation.BackgroundTransparency=.24
    end
    for i,c in ipairs({"53BBD7","7198F5","E47D9E","F3B83B"}) do
        local patch=K.new(border,"Frame",290+(i-1)*11,405,8,3)
        patch.BackgroundColor3=H(c)
        patch.BackgroundTransparency=.15
    end
    -- A travelling negative on the unexposed margin. The shutter advances
    -- with the actual emulsion, with no future tier markers or invented stats.
    local negative=K.new(paper,"Frame",0,323,352,72)
    local gate=K.panel(negative,42,18,268,39,"3A3C54","191A2B",6,false,true)
    local windows={}
    for i=1,9 do
        local x=7+(i-1)*28.6
        local window=K.new(gate,"Frame",x,8,24,23)
        K.round(window,2)
        for _,y in ipairs({2,33}) do
            local hole=K.new(gate,"Frame",x+8,y,8,4)
            hole.BackgroundColor3=H("FCF7F1")
            hole.BackgroundTransparency=.22
        end
        windows[i]=window
    end
    local identity=K.new(paper,"Frame",0,0,352,424)
    local stamp=K.panel(identity,31,273,121,26,"353554","24213C",6,false,true)
    K.label(stamp,4,1,113,24,info.key,15).UIStroke.Thickness=1
    local printName=K.label(identity,10,326,332,51,info.name,36,"25223F")
    printName.UIStroke.Enabled=false
    local ribbon=K.panel(identity,80,380,192,31,"363653","201D36",12,false,true)
    local base=K.label(ribbon,7,0,178,31,"",20)
    base.UIStroke.Thickness=1.7
    local rarity=C.rarity[info.rarity]
    local counter=title(K,pin,-376,778,82,"","FFFFFF","9FE7FF",64)
    local caption=K.label(pin,-372,-295,744,30,"Шанс этой ступени или выше",18,"E6F3FF")
    local badge=title(K,pin,244,760,62,"NORMAL","FFFFFF","CDEAFF",59)
    local stats=K.panel(pin,-254,322,508,58,"302A4D","18162F",20,"110D21",true)
    K.label(stats,10,4,245,50,"Luck ×"..item.mult,32,"FFE872")
    K.label(stats,245,4,248,50,"$"..item.rate.."/с",33,"89FF72")
    local direct=Stages(K,backdrop,card,clock,options,play)
    local quality=item.quality and require(script.Parent.QualityUI).create(root,K,item,options)
    local white=K.new(root,"Frame",0,0,0,0)
    white.BackgroundColor3=H("F9FFFF")
    white.Size=root.Size
    white.ZIndex=7
    local exit=K.button(root,0,0,166,44,"gray","Пропустить",skip,18)
    -- The admin launcher owns the bottom-right corner for authorized users.
    local admin=screen.Parent and screen.Parent:FindFirstChild("SCPAdminControl")
    exit.AnchorPoint=Vector2.new(admin and 0 or 1,1)
    exit.Position=if admin then UDim2.new(0,14,1,-16) else UDim2.new(1,-18,1,-16)
    exit.ZIndex=10
    local lastValue,lastTick,developed="",-1,false
    local exposure=item.exposure
    local zoom,startZoom,initial,center
    return function(t)
        local bounds=root.AbsoluteSize
        local margin=T.ease((t-clock.transfer)/T.develop)
        scale.Scale=math.clamp(math.min(bounds.Y/(805+92*margin),bounds.X/984),.2,2.3)
        local diceFade=T.ease((t-T.roll+.09)/.22)*(1-T.ease((t-clock.last-.42)/.26))
        local fold=T.ease((t-clock.film)/T.collapse)
        local show=t-clock.reveal
        if quality then quality(show,bounds,scale.Scale) end
        local stage,phase=T.phase(clock,t)
        local fx=direct(t,stage,phase)
        -- Reflect the first two pulses along the paper edge. Once the
        -- metal extrusion arrives its own bevels take over.
        if stage==2 or stage==3 then
            local hot=T.ease(phase/.26)*(stage==3 and 1-T.ease((phase-.76)/.24) or 1)
            paper.UIStroke.Color=H("252135"):Lerp(fx.ink,hot)
            paper.UIStroke.Thickness=2+hot*(3+1.25*math.sin(phase*math.pi))
            shadow.UIStroke.Color=H("141128"):Lerp(H("143930"),hot)
        else
            paper.UIStroke.Color=H("252135")
            paper.UIStroke.Thickness=2
            shadow.UIStroke.Color=H("141128")
        end
        local home=T.ease((t-clock.finish+.54)/.34)
        dim.BackgroundTransparency=math.max(.04,1-.5*diceFade-.59*fold-.32*home-fx.shade)
        local flash=T.unit((t-T.shutter)/.18)
        local impact=t>=clock.hit and .36*(1-T.unit((t-clock.hit)/.23))^2 or 0
        white.BackgroundTransparency=1-fx.flare-(options.flash and t>=T.shutter and (.78*(1-flash)^2+impact) or 0)
        diceLayer.Visible=diceFade>0
        spin(t)
        local result=t>=clock.last
        values.Visible=result
        values.TextTransparency=1-diceFade
        values.UIStroke.Transparency=1-diceFade
        luck(result and "Luck ×"..item.mult or "Luck",diceFade*(result and pulse(t-clock.last) or 1))
        card.Visible=fold>0
        if fold<=0 then badge(nil,0) end
        stats.Visible=show>=0
        identity.Visible=show>=0
        caption.Visible=t>=clock.transfer and exposure~=nil
        if not caption.Visible then counter(nil,0) end
        if fold<=0 then return end

        -- Keep the optical centre over the world model during the hand-off.
        local develop=T.ease((t-clock.transfer)/T.develop)
        local w=T.unit((t-clock.printAt)/T.wobble)
        local kick=math.sin(math.pi*w)*math.exp(-2*w)
        local size=.53+.52*develop+.19*kick
        negative.Visible=develop>.6 and show<0
        if negative.Visible then
            local head=stage==1 and develop*8 or phase*8
            for i,p in ipairs(windows) do
                local separation=i-1-head
                local tint=fx.ink or H("9CD7F7")
                p.BackgroundColor3=H("555D78"):Lerp(tint,.34+.61*math.exp(-separation^2*.39))
                p.BackgroundTransparency=.08+.27*T.ease(separation*.45)
            end
        end
        seam.Visible=develop>0 and develop<1
        seam.Position=U(1,304*develop)
        seam.BackgroundTransparency=1-(options.flash and .63 or .19)*math.sin(math.pi*develop)
        border.Visible=develop>.82
        shadow.Position=U(-3*kick,8+9*kick)
        for i,b in ipairs(shadows) do b.Position=U(-i*3-5*kick,11-i+18*kick) end
        growth.Scale=size*fx.size
        card.Position=U(fx.x,43.5*.53*(1-develop)-6*develop-16*kick+fx.y)
        card.Rotation=fx.angle-12*(1-fold)-6*math.sin(develop*math.pi)+11*math.sin(2*math.pi*w)*(1-w)^2
        if show>=0 then
            card.Position=U(0,-6)
            card.Rotation=0
        end
        -- Leave room above and below even during a fast oblique corner sweep.
        local angle=math.rad(card.Rotation)
        local trimWidth=stage>=4 and 17 or 0
        local half=growth.Scale*((212+trimWidth)*math.abs(math.cos(angle))+
            (176+trimWidth)*math.abs(math.sin(angle)))
        local y=card.Position.Y.Offset
        local above=math.max(0,half-y-268)
        local below=math.min(108,math.max(0,half+y-228))
        if show>=0 then stats.Position=U(-254,322+below) end
        badge(fx.title,fx.titleScale or pulse(t-clock.base),fx.ink,below+(fx.titleDrop or 0),fx.titleAngle)
        for i,b in ipairs(shadows) do b.BackgroundTransparency=1-develop*(.147-i*.02) end
        floor.BackgroundTransparency=1-.39*develop
        contact.BackgroundTransparency=1-.28*develop
        trim.Visible=develop>.62
        sheen.BackgroundTransparency=options.flash and .12 or .81
        sweep.Offset=Vector2.new(-1.3+2.6*develop,0)
        local density=T.ease((t-clock.transfer)/.21)
        paper.BackgroundTransparency=1-density
        shadow.BackgroundTransparency=1-density
        plate.BackgroundTransparency=1-density
        for _,b in ipairs({paper,shadow,plate}) do b.UIStroke.Transparency=1-fold end
        if t<clock.transfer then return end
        if not initial then
            -- Express the camera in model space before placing the same clone on paper.
            local world=workspace.CurrentCamera
            local pivot=subject:GetPivot()
            local delta=world.CFrame.Position-subject:GetBoundingBox().Position
            initial=pivot:VectorToObjectSpace(delta.Unit)
            local ratio=.53*307*scale.Scale/math.max(1,world.ViewportSize.Y)
            startZoom=delta.Magnitude*ratio*math.tan(math.rad(world.FieldOfView/2))/math.tan(math.rad(eye.FieldOfView/2))
            subject.Parent=preview
            subject:PivotTo(CFrame.identity)
            local cf,sz=subject:GetBoundingBox()
            center=cf.Position
            zoom=math.max(sz.Y,sz.X+.36*sz.Z,sz.Z)*2.64
        end
        local parallax=fx.parallax or 0
        for _,layer in ipairs(skyline) do
            local x=layer[3]+math.clamp(-13*parallax,-3,3)
            layer[1].Position=U(x,layer[4])
            layer[2].Position=U(x,layer[4])
            layer[1].BackgroundTransparency=1-develop*.27
            layer[2].BackgroundTransparency=1-develop*.61
        end
        local portrait=Vector3.new(.47+parallax,.27-.34*parallax,-1).Unit
        preview.LightDirection=Vector3.new(.4+parallax*1.6,-.8,.62)
        local epic=stage==3 and math.sin(math.pi*phase)^2 or 0
        local gold=stage==5 and math.sin(math.pi*phase)^2 or 0
        preview.LightColor=H("FFF3DD"):Lerp(H("DCA5FF"),epic*.72):Lerp(H("FFD172"),gold*.81)
        if gold>0 then
            sweep.Offset=Vector2.new(-1.32+2.64*T.ease((phase-.30)/.54),0)
            sheen.BackgroundTransparency=options.flash and .44 or .9
        end
        local normal=initial:Lerp(portrait,develop).Unit
        eye.CFrame=CFrame.lookAt(center+normal*(startZoom+(zoom-startZoom)*develop)*(1-fx.depth),center)
        local gravity=fx.eclipse or 0
        preview.ImageColor3=H("CFCDDA"):Lerp(H("EBE8E1"),develop):Lerp(H("9082C7"),gravity)
        preview.Ambient=H("CED2EC"):Lerp(H("9DA7F9"),gravity)
        if stage==6 then
            preview.LightDirection=Vector3.new(.45+gravity*math.sin(phase*14),-.74,.5)
        end
        wash.Color=ColorSequence.new(H("2A2E41"):Lerp(H("C1E7FF"):Lerp(H("BFB5FF"),epic):Lerp(H("8471ED"),gravity),develop),H("191B35"):Lerp(H("A9CAE4"),develop))
        if not developed and show>=0 then
            developed=true
            base.Text=rarity[1]
            base.TextColor3=H(rarity[2])
            if info.rarity==7 then base.UIStroke.Color=H("E0BFFF") end
            exit.TextLabel.Text="Дальше"
        end
        if not exposure then return end
        local rolling=stage>1 and show<0
        local n=T.dial(exposure,stage,phase)
        local value=display(n,rolling)
        local sprint=math.sin(math.pi*phase)
        if value~=lastValue then
            lastValue=value
            if rolling and t-lastTick>.092-.046*sprint then
                lastTick=t
                play("tick",.68+.26*sprint,.86+.044*stage+.19*phase)
            end
        end
        caption.Text=rolling and "Проявление" or description(exposure,stage)
        caption.Visible=above<5
        local sizePulse=.06*math.exp(-23*(t-lastTick))+.045*sprint
        counter(value,T.ease((t-clock.transfer)/.16)*(1+sizePulse),H(inks[stage]),-math.min(57,math.max(0,above-12)))
    end
end

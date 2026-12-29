local A=require(game.ReplicatedStorage.Models)
local Tween=game:GetService("TweenService")
local Run=game:GetService("RunService")
local H=Color3.fromHex
local U=UDim2.fromOffset
return function(gui,K,C,anchor)
    local D={}
    local mode=2
    local function ease(b,d,goal,style)
        Tween:Create(b,TweenInfo.new(d,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),goal):Play()
    end
    function D.effects(change)
        if change then mode=(mode+1)%3 end
        return ({"Эффекты • выкл","Эффекты • мало","Эффекты • все"})[mode+1]
    end
    local sound=Instance.new("Sound")
    sound.SoundId="rbxasset://sounds/volume_slider.ogg"
    sound.Volume=.57 sound.PlaybackSpeed=1.95 sound.Parent=gui
    local root=anchor(.5,.5)
    root.ZIndex=30
    function D.show(item,done,preview)
        local intensity=mode*.5
        local species=C.species[item.kind]
        local layer=K.new(root,"Frame",0,0,0,0)
        local shade=K.new(layer,"TextButton",-2700,-1800,5400,3600)
        shade.Text="" shade.AutoButtonColor=false shade.BackgroundColor3=H("070B20")
        shade.BackgroundTransparency=.38
        local flash=K.new(layer,"Frame",-2700,-1800,5400,3600)
        flash.BackgroundColor3=H("FFFFFF") flash.BackgroundTransparency=1-.82*intensity
        ease(flash,.25,{BackgroundTransparency=1})
        sound:Play()
        task.delay(.075,function() sound.PlaybackSpeed=1.4 sound:Play() end)
        task.delay(.16,function() sound:Stop() sound.PlaybackSpeed=1.95 end)
        local holder=K.new(layer,"Frame",0,0,0,0)
        local scale=Instance.new("UIScale",holder)
        local function pop()
            scale.Scale=1-.21*intensity
            ease(scale,.28,{Scale=1},Enum.EasingStyle.Back)
        end
        scale.Scale=.16
        ease(scale,.36,{Scale=1},Enum.EasingStyle.Back)
        local aura=K.new(holder,"Frame",0,0,0,0)
        local paper=K.panel(holder,-178,-246,356,473,"FFFFFF","E9E6DB",12,nil,true)
        local scene=K.panel(paper,21,23,314,303,"BBD3DF","6B7AA2",9,"26233D",true)
        local floor=K.panel(scene,67,235,180,21,"2B213E","242448",11,false,true)
        floor.BackgroundTransparency=.74
        local viewport=K.preview(paper,A.creature(item.kind,item.mut),21,23,314,303,false)
        viewport.BackgroundTransparency=1 viewport.Ambient=H("9797B2") viewport.LightColor=H("DBD9E2")
        K.round(viewport,9)
        viewport.ImageColor3=H("101329")
        local border=K.new(paper,"Frame",0,0,356,473)
        local name=K.label(paper,7,327,342,51,"???",32)
        local rare=K.label(paper,4,375,348,34,"Проявление",22)
        local rate=K.label(paper,5,412,346,51,"$???/s",33,"96FF57")
        local dice=K.panel(layer,-174,-329,348,61,"493A75","201834",17)
        local die=K.icon(dice,"Dice",1,-3,68)
        local face=K.label(dice,64,1,196,59,"Бросок",23)
        local mult=K.label(dice,255,0,87,61,"×1",31,"FFF283")
        local skip=K.button(layer,-114,259,228,54,"blue","Пропустить",function() end)
        local grad=paper.UIGradient
        local finished,closed=false,false
        local tier=1
        local orbit={}
        local started=os.clock()
        local camera=viewport.CurrentCamera
        local base=camera.CFrame
        local update=Run.RenderStepped:Connect(function()
            local t=os.clock()-started
            paper.Rotation=math.sin(2*t)*intensity*(finished and 1.8 or 4)
            camera.CFrame=CFrame.Angles(0,math.sin(2*t)*.21*intensity,0)*base
            if tier>=3 then grad.Rotation=90+t*62*intensity end
            for i,b in orbit do
                local a=t*1.4+i*math.pi/4
                b.Position=U(173+235*math.cos(a),205+229*math.sin(a)+42*math.cos(a))
                b.Rotation=t*54+i*11
            end
        end)
        layer.Destroying:Once(function() update:Disconnect() end)
        local function trim(t)
            tier=t
            border:ClearAllChildren()
            table.clear(orbit)
            aura:ClearAllChildren()
            local f=C.frames[t]
            mult.Text="×"..f[2]
            local colors={ColorSequenceKeypoint.new(0,H(f[4])),ColorSequenceKeypoint.new(.43,H(f[5])),
                ColorSequenceKeypoint.new(.58,H(t>=3 and "FFFFFF" or f[4])),ColorSequenceKeypoint.new(1,H(f[5]))}
            if t==6 then colors[3]=ColorSequenceKeypoint.new(.58,H("4FE0FF")) end
            grad.Color=ColorSequence.new(colors)
            if t==2 then
                for _,y in {3,454} do
                    for i=1,6 do
                        local b=K.panel(border,21,y+i*2,314,2,i%2==0 and "DF9840" or "602910","F3BE5F",1,false,true)
                        b.BackgroundTransparency=.44
                    end
                end
                for side=0,1 do for i=1,5 do
                    local b=K.new(border,"Frame",4+side*335+i*2,17+i*23,2,95+i*22)
                    b.BackgroundColor3=H(i%2==0 and "75371C" or "FFDE97") b.BackgroundTransparency=.3
                end end
                for _,x in {10,336} do for _,y in {9,451} do K.panel(border,x,y,9,9,"FFDA86","95552C",5,false,true) end end
            elseif t>=3 then
                for j=1,3 do
                    local b=K.new(border,"Frame",j*5,j*5,356-j*10,473-j*10)
                    K.round(b,8) K.line(b,2,j%2==0 and "FFFFFF" or f[5]).Transparency=.29
                end
                if t>=5 then
                    for _,x in {0,332} do for _,y in {1,448} do
                        local jewel=K.panel(border,x,y,24,24,"FFFFFF",f[5],3,f[4],true) jewel.Rotation=45
                    end end
                end
                if t>=4 and intensity>0 then
                    for i=1,(t-3)*2 do
                        local r=220+i*17
                        local halo=K.new(aura,"Frame",-r,-r,2*r,2*r)
                        K.round(halo,r)
                        local line=K.line(halo,i%2==0 and 2 or 6,"FFFFFF")
                        line.Transparency=.24+(1-intensity)*.6
                        local a=Instance.new("UIGradient",line)
                        a.Color=grad.Color
                        a.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.97),
                            NumberSequenceKeypoint.new(.25,0),NumberSequenceKeypoint.new(.5,1),
                            NumberSequenceKeypoint.new(.8,.03),NumberSequenceKeypoint.new(1,.98)})
                        a.Rotation=i*47
                        Tween:Create(a,TweenInfo.new(2+i*.3,Enum.EasingStyle.Linear,Enum.EasingDirection.InOut,-1),
                            {Rotation=a.Rotation+360*(i%2==0 and 1 or -1)}):Play()
                    end
                    for j=1,math.floor((t-2)*7*intensity) do
                        local a=math.pi*2*j/((t-2)*7*intensity)
                        local r=238+((j*53)%96)
                        local star=K.label(aura,math.cos(a)*r-13,math.sin(a)*r*.82-13,26,26,"✦",11+j%4*4,j%2==0 and "FFFFFF" or f[4])
                        star.UIStroke.Transparency=.75
                        Tween:Create(star,TweenInfo.new(.43+j%3*.21,Enum.EasingStyle.Sine,Enum.EasingDirection.Out,-1,true),{TextTransparency=.78,Rotation=60}):Play()
                    end
                end
                if t==6 and intensity>0 then
                    for i=1,8 do
                        local b=K.panel(border,0,0,12,12,"FFFFFF",i%2==1 and "8CDFFF" or "FC7EFF",2,false,true)
                        table.insert(orbit,b)
                    end
                end
            end
            if t>1 then
                pop()
                for j=1,math.floor(3*t*intensity) do
                    local a=math.pi*2*j/(3*t*intensity)
                    local star=K.label(holder,-16,-20,32,32,"✦",24,f[4])
                    ease(star,.48,{Position=U(math.cos(a)*281-15,math.sin(a)*290-24),TextTransparency=1,Rotation=150})
                    game:GetService("Debris"):AddItem(star,.5)
                end
            end
        end
        local function close()
            if closed then return end
            closed=true update:Disconnect() layer:Destroy() done()
        end
        local function finish()
            if closed or finished then return end
            finished=true
            if item.tier~=tier then trim(item.tier) end
            name.Text=species.name
            rare.Text=C.rarity[species.rarity][1].."  •  "..C.frames[tier][3]
            rare.TextColor3=H(C.rarity[species.rarity][2])
            rate.Text=C.money(item.rate).."/с"
            face.Text="Лучший  "..math.max(table.unpack(item.dice))
            local top=({"E0E8EB","FFF5B3","D2F9FF","FFE79E","8EEBFF","45128D"})[tier]
            local bottom=({"A0AEC6","D98D4D","6573B1","DB6329","3526BE","090827"})[tier]
            scene.UIGradient.Color=ColorSequence.new(H(top),H(bottom))
            if tier>=3 then
                for i=1,3 do
                    local r=61+i*21
                    local ring=K.new(scene,"Frame",157-r,147-r,2*r,2*r)
                    K.round(ring,r)
                    local rim=K.line(ring,i%2==1 and 2 or 5,tier==6 and "60CFFF" or "FFFFFF")
                    rim.Transparency=tier==6 and .45 or .69
                    if intensity>0 then
                        Tween:Create(rim,TweenInfo.new(1+i*.25,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Transparency=.93}):Play()
                    end
                end
                for i=1,tier*3 do
                    local b=K.new(scene,"Frame",12+(i*107)%285,12+(i*71)%272,2+i%5,2+i%5)
                    b.BackgroundTransparency=.34 b.BackgroundColor3=H("FFFFFF") b.Rotation=45
                end
            end
            ease(viewport,.18,{ImageColor3=H(tier==1 and "D9DBDE" or "FFFFFF")})
            skip.TextLabel.Text="Дальше"
            if not preview then task.delay(1.25+.16*tier,close) end
        end
        skip.TextButton.Activated:Connect(function() if finished then close() else finish() end end)
        task.spawn(function()
            task.wait(.19)
            local best=0
            for i,n in item.dice do
                if closed or finished then return end
                best=math.max(best,n)
                die.Rotation=-90*intensity
                ease(die,.23,{Rotation=0},Enum.EasingStyle.Back)
                face.Text=i.."/"..#item.dice.."    "..n
                local t=C.tier(best)
                if t>tier then trim(t) end
                local value=.18+.57*i/#item.dice
                ease(viewport,.14,{ImageColor3=Color3.new(value,value,value)})
                task.wait(if i==1 or t>1 then .29 else .16)
            end
            finish()
        end)
    end
    return D
end

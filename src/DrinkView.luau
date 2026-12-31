-- The shell is shared. Only its owner sees their own order, prompts and liquid.
local R=game:GetService("ReplicatedStorage")
local cfg=require(R.DrinkConfig)
local action=R.Drink294
local pl=game.Players.LocalPlayer
local machine=workspace:WaitForChild("Patrol"):WaitForChild("SCP294")
local function now() return workspace:GetServerTimeNow() end
local function clock(seconds)
    local n=math.max(0,math.ceil(seconds))
    return string.format("%02d:%02d",n//60,n%60)
end
local function cash(n)
    return "$"..tostring(n):reverse():gsub("(%d%d%d)","%1 "):reverse():gsub("^ ","")
end
local function object(kind,parent,props)
    local o=Instance.new(kind)
    for k,v in props do o[k]=v end
    o.Parent=parent
    return o
end
local function pixel(parent,x,y,w,h,tint)
    return object("Frame",parent,{BorderSizePixel=0,BackgroundColor3=Color3.fromHex(tint),
        Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h)})
end
local function text(parent,x,y,w,h,tint)
    return object("TextLabel",parent,{Text="",TextScaled=true,BackgroundTransparency=1,Font=Enum.Font.Code,
        TextColor3=Color3.fromHex(tint),Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h)})
end
-- Driven only by confirmed server effects: payment, pickup and sip-in-progress do not reveal the badge.
local function badgeAnimator(badge,caption,tweenService,home,off)
    local key,expiry,tween
    local needsSlide=false
    return function(d,active,t,show)
        if not (active and d.expires and t<d.expires) then
            if tween then tween:Cancel() tween=nil end
            key,expiry=nil,nil
            needsSlide=false
            badge.Visible=false
            badge.Position=off
            return
        end
        if key~=d.effect or expiry~=d.expires then
            if tween then tween:Cancel() tween=nil end
            key,expiry=d.effect,d.expires
            needsSlide=true
            badge.Position=off
        end
        caption.Text=active.label.." ×"..d.factor.."  "..clock(d.expires-t)
        if not show then
            badge.Visible=false
            if tween then tween:Cancel() tween=nil badge.Position=home end
            return
        end
        badge.Visible=true
        if needsSlide then
            needsSlide=false
            tween=tweenService:Create(badge,TweenInfo.new(.34,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Position=home})
            tween:Play()
        end
    end
end
return function(gui,hot,sight,page,notice)
    local surface=object("SurfaceGui",pl.PlayerGui,{Name="DrinkCRT",ResetOnSpawn=false,
        Adornee=machine.Screen,Face=Enum.NormalId.Front,LightInfluence=0,CanvasSize=Vector2.new(540,410),MaxDistance=90})
    local function plate(part,width,height)
        return object("SurfaceGui",pl.PlayerGui,{Name="DrinkCRT",ResetOnSpawn=false,
            Adornee=part,Face=Enum.NormalId.Front,LightInfluence=.12,CanvasSize=Vector2.new(width,height),MaxDistance=85})
    end
    -- Preserve legibility at oblique angles where the imported atlas uses a coarse mip.
    local sign=plate(machine.Header,640,262)
    pixel(sign,0,0,640,262,"282729")
    text(sign,12,2,616,114,"D9D5CF").Text="SCP−294"
    text(sign,12,112,616,66,"D9D5CF").Text="КОФЕЙНЫЙ АВТОМАТ"
    pixel(sign,38,187,564,3,"C4C1BA")
    text(sign,34,196,572,54,"D9D5CF").Text="КЛАСС: ЕВКЛИД"
    local key=plate(machine.Button,800,123)
    pixel(key,0,0,800,123,"17272B")
    pixel(key,8,7,784,109,"8FBFBF")
    pixel(key,12,11,776,101,"17272B")
    text(key,20,22,760,79,"B9EDE5").Text="ПОЛУЧИТЬ НАПИТОК"
    local back=pixel(surface,0,0,540,410,"0C2023")
    back.ClipsDescendants=true
    for i=0,65 do pixel(back,0,6*i,540,2,"172E31").BackgroundTransparency=.45 end
    local stripe=pixel(back,0,0,540,6,"71C0B8")
    stripe.BackgroundTransparency=.8
    local title=text(back,20,22,500,130,"B9EDE5")
    local sub=text(back,20,178,500,60,"D3F1E9")
    local track=pixel(back,50,268,440,9,"234348")
    local fill=pixel(track,0,0,1,9,"9ACFC9")
    local hint=text(back,14,309,512,66,"A0CAC6")
    local note=pixel(back,200,234,140,66,"719F90")
    text(note,10,5,120,56,"102A26").Text="$"
    note.Visible=false
    local badge=pixel(gui,0,0,225,39,"102124")
    badge.Name="DrinkStatus" badge.BackgroundTransparency=.12
    local badgeHome=UDim2.new(1,0,.5,0)
    local badgeOff=UDim2.new(1,225,.5,0)
    badge.AnchorPoint=Vector2.new(1,.5) badge.Position=badgeOff
    local caption=text(badge,7,6,211,27,"BCE6DF")
    badge.Visible=false
    local updateBadge=badgeAnimator(badge,caption,game:GetService("TweenService"),badgeHome,badgeOff)
    local d,orderCup,active
    local prompts={}
    local function station(op,target,label,seconds)
        local prompt=object("ProximityPrompt",target,{Name="Drink_"..op,ActionText=label,
            ObjectText="SCP-294",Enabled=false,RequiresLineOfSight=false,UIOffset=Vector2.new(0,46),
            HoldDuration=seconds,MaxActivationDistance=cfg.distance-.15})
        prompts[op]=prompt
        prompt.Triggered:Connect(function()
            if d and prompt.Enabled then action:FireServer(op,d.revision) end
        end)
    end
    station("unlock",machine:WaitForChild("Access"),"Разблокировать • "..cash(cfg.unlock),1.1)
    station("buy",machine.Button,"Купить напиток • "..cash(cfg.price),.85)
    station("take",machine.Tray,"Забрать напиток",.18)
    local stream=object("Part",machine,{Name="Pour",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,
        CastShadow=false,Size=Vector3.new(.047,.69,.047),Transparency=1,
        CFrame=machine.Tray.CFrame*CFrame.new(0,.784,0)})
    local meniscus=stream:Clone()
    meniscus.Name="CupInterior"
    meniscus.Shape=Enum.PartType.Cylinder
    meniscus.Color=Color3.fromHex("413C36")
    meniscus.Parent=machine
    local motor=object("Sound",machine.Tray,{SoundId="rbxasset://sounds/action_footsteps_plastic.mp3",
        Looped=true,Volume=.095,PlaybackSpeed=.47,RollOffMaxDistance=19})
    local ding=object("Sound",machine.Button,{SoundId="rbxasset://sounds/volume_slider.ogg",Volume=.17,PlaybackSpeed=.73,RollOffMaxDistance=16})
    local function removeCup()
        if orderCup then orderCup:Destroy() orderCup=nil end
    end
    action.OnClientEvent:Connect(function(data,msg)
        if msg and notice then notice(msg) end
        if not data or (d and data.revision<=d.revision) then return end
        d=data
        active=nil
        for _,v in cfg.items do if d.effect==v.key then active=v end end
        removeCup()
        if d.order and not d.order.held then
            local v=cfg.items[d.order.item]
            orderCup=R.DrinkCups[v.model]:Clone()
            orderCup.Anchored=true orderCup.CFrame=machine.Tray.CFrame
            orderCup.Transparency=1 orderCup.Parent=machine
            stream.Color=Color3.fromHex(v.color)
            if sight.option("sound") and now()-d.order.paidAt<1 then ding:Play() end
        end
        hot.Position=UDim2.new(.5,0,1,d.order and d.order.held and -74 or 0)
    end)
    local watched=setmetatable({},{__mode="k"})
    local function character(char)
        local function connect(tool)
            if not tool:IsA("Tool") or tool:GetAttribute("CupOwner")~=pl.UserId or watched[tool] then return end
            watched[tool]=true
            tool.Activated:Connect(function()
                if d and tool.Parent==char and not page() and not sight.active and not sight.busy then
                    action:FireServer("sip",d.revision)
                end
            end)
        end
        char.ChildAdded:Connect(function(o) task.defer(connect,o) end)
        for _,tool in char:GetChildren() do connect(tool) end
    end
    pl.CharacterAdded:Connect(character)
    if pl.Character then character(pl.Character) end
    task.spawn(function()
        repeat action:FireServer("sync") task.wait(2) until d
    end)
    local hidden
    local function maskCamera(char,holding)
        local camera=char and char:FindFirstChild("Camera")
        if hidden and (not holding or camera~=hidden) then
            for _,part in hidden:GetDescendants() do
                if part:IsA("BasePart") then part.LocalTransparencyModifier=0 end
            end
            hidden=nil
        end
        if holding and camera and not hidden then
            hidden=camera
            for _,part in camera:GetDescendants() do
                if part:IsA("BasePart") then part.LocalTransparencyModifier=1 end
            end
        end
    end
    while gui.Parent do
        local t=now()
        local char=pl.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local near=root and (root.Position-machine.Button.Position).Magnitude<85
        local tool=char and char:FindFirstChildOfClass("Tool")
        local holding=tool and tool:GetAttribute("CupOwner")==pl.UserId
        maskCamera(char,holding)
        if d then
            local order=d.order
            local v=order and cfg.items[order.item]
            local locked=not d.unlocked
            local waitLeft=(d.nextAt or 0)-t
            local ready=order and not order.held and t>=order.readyAt
            local brew=order and not order.held and not ready
            local front=near and root.Position.Z>machine.Cabinet.Position.Z
            prompts.unlock.Enabled=front and locked or false
            prompts.buy.Enabled=front and not locked and not order and waitLeft<=0 or false
            prompts.take.Enabled=front and ready or false
            machine.Access.LocalTransparencyModifier=locked and 0 or 1
            updateBadge(d,active,t,not page() and not sight.active and not sight.busy)
            local pouring=false
            if near then
                local a,b,c="СЛУЧАЙНЫЙ\nНАПИТОК",cash(cfg.price),"ГОТОВ К ВЫДАЧЕ"
                local progress=1
                note.Visible=false
                if locked then
                    a,b,c="SCP−294\nНЕТ ДОСТУПА",cash(cfg.unlock),"РАЗБЛОКИРОВАТЬ"
                elseif order then
                    local effect=v.label.." ×"..cfg.multiplier
                    if order.held then
                        a,b,c="НАПИТОК\nПОЛУЧЕН",effect,"В РЮКЗАКЕ"
                    elseif ready then
                        a,b,c="ЗАБЕРИТЕ\nНАПИТОК",effect,"ВЫДАЧА ЗАВЕРШЕНА"
                        orderCup.Transparency=0 orderCup.CFrame=machine.Tray.CFrame
                    else
                        progress=math.clamp((t-order.paidAt)/(order.readyAt-order.paidAt),0,1)
                        if progress<.23 then
                            a,b,c="ОПЛАТА\nПРИНЯТА",cash(cfg.price),""
                            note.Visible=true note.Position=UDim2.fromOffset(200,340-progress*498)
                        else
                            a,b,c="ПРИГОТОВЛЕНИЕ\nНАПИТКА...",effect,math.floor(progress*100).."%"
                        end
                        local drop=math.clamp((progress-.23)*8,0,1)
                        orderCup.Transparency=1-drop
                        orderCup.CFrame=machine.Tray.CFrame*CFrame.new(0,.34*(1-drop),0)
                        pouring=progress>.36 and progress<.98
                    end
                elseif waitLeft>0 then
                    a,b,c="ПОВТОРНАЯ\nВЫДАЧА",clock(waitLeft),"ОХЛАЖДЕНИЕ"
                    progress=1-waitLeft/cfg.cooldown
                end
                title.Text=a sub.Text=b hint.Text=c
                fill.Size=UDim2.fromScale(math.clamp(progress,0,1),1)
                stripe.Visible=sight.option("flash")
                stripe.Position=UDim2.fromOffset(0,math.floor(t*(brew and 316 or 57)%410))
            end
            meniscus.Transparency=1
            if near and brew and orderCup.Transparency<.1 then
                local remaining=math.clamp((order.readyAt-t)/(order.readyAt-order.paidAt)/.64,0,1)
                meniscus.Transparency=1-remaining
                meniscus.Size=Vector3.new(.013,.727,.727)
                meniscus.CFrame=orderCup.CFrame*CFrame.new(0,.462,0)*CFrame.Angles(0,0,math.pi/2)
            end
            stream.Transparency=pouring and .08 or 1
            if near and brew and sight.option("sound") then
                if not motor.IsPlaying then motor:Play() end
            elseif motor.IsPlaying then motor:Stop() end
        end
        task.wait(near and d and d.order and not d.order.held and t<d.order.readyAt and .05 or .24)
    end
end

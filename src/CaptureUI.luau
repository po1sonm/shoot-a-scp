local T=require(script.Parent.CaptureTiming)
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
        e.steps[i].below.."/"..e.sides..")^"..e.count..")"
end

return function(screen,K,C,item,clock,options,play,skip)
    local root=K.new(screen,"Frame",0,0,0,0)
    root.Size=UDim2.fromScale(1,1)
    local pin=K.new(root,"Frame",0,0,0,0)
    pin.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale",pin)
    local diceLayer=K.new(pin,"Frame",0,0,0,0)
    local luck=title(K,diceLayer,-238,630,86,"Luck","E4FFA6","65D442",68)
    local info=C.species[item.kind]
    local rarity=C.rarity[info.rarity]
    local counter=title(K,pin,-411,778,82,"","FFFFFF","9FE7FF",64)
    local caption=K.label(pin,-405,-326,810,28,"",18,"E6F3FF")
    local badge=title(K,pin,286,760,52,"NORMAL","FFFFFF","CDEAFF",51)
    local stats=K.new(pin,"Frame",-390,344,780,92)
    K.label(stats,0,0,780,40,info.key.."   "..info.name.."   ·   "..rarity[1],31,rarity[2])
    local gain=item.xpGain and ("     +"..item.xpGain.." XP") or ""
    K.label(stats,0,43,780,47,"Luck ×"..item.mult.."     "..C.itemRateText(item).."/с"..gain,36,"A4FF95")
    local quality=item.quality and require(script.Parent.QualityUI).create(root,K,item,options)
    local exit=K.button(root,0,0,166,44,"gray","Пропустить",skip,18)
    -- The admin launcher owns the bottom-right corner for authorized users.
    local admin=screen.Parent and screen.Parent:FindFirstChild("SCPAdminControl")
    exit.AnchorPoint=Vector2.new(admin and 0 or 1,1)
    exit.Position=if admin then UDim2.new(0,14,1,-16) else UDim2.new(1,-18,1,-16)
    exit.ZIndex=10
    local lastValue,lastTick,developed="",-1,false
    local exposure=item.exposure
    local printDef=item.frameId and C.frameById[item.frameId]
    local printInk=printDef and H(printDef.ink)
    local printName=printDef and printDef.name
    return function(t,fx)
        local bounds=root.AbsoluteSize
        scale.Scale=math.clamp(math.min(bounds.Y/897,bounds.X/984),.2,2.3)
        local optical=clock.motion and clock.motion(t) or t
        local diceFade=T.ease((optical-T.roll+.09)/.22)*(1-T.ease((optical-(clock.optical or clock).last-.42)/.26))
        local show=t-clock.reveal
        if quality then quality(show,bounds,scale.Scale) end
        local stage,phase=T.phase(clock,t)
        diceLayer.Visible=diceFade>0
        local result=t>=clock.last
        luck(result and "Luck ×"..item.mult or "Luck",diceFade*(result and pulse(t-clock.last) or 1))
        stats.Visible=show>=0
        if show>=0 and not developed then
            developed=true
            exit.TextLabel.Text="Дальше"
        end
        -- Lower third clearance as the airborne print settles. Leave the
        -- SilverPrint titles and every other result on their own marks.
        local terminal=fx.horizon~=nil or (clock.gold and stage==5) or (clock.steel and stage==4)
        local margin=0
        if fx.horizon then
            margin=38*T.ease(fx.horizon/35)*(1-T.ease((fx.horizon-295)/35))
        elseif terminal then
            local tail=clock.steel and .69 or .67
            local hold=clock.steel and T.steel.length-tail or 5.73
            margin=(clock.steel and 43 or 52)*T.ease(fx.age/.32)*(1-T.ease((fx.age-hold)/tail))
        end
        if printDef and show>=0 then
            badge(printName,1,printInk,0,0)
        else
            badge(fx.title,fx.titleScale or pulse(t-clock.base),fx.ink,
                (fx.titleDrop or 0)+margin,fx.titleAngle)
        end
        caption.Visible=t>=clock.transfer and exposure~=nil
        if not caption.Visible then counter(nil,0) return end
        local rolling=stage>1 and show<0
        local n=if show>=0 and exposure.oneIn then exposure.oneIn else T.dial(exposure,stage,phase)
        local value=display(n,rolling)
        local sprint=math.sin(math.pi*phase)
        if value~=lastValue then
            lastValue=value
            if rolling and t-lastTick>.092-.046*sprint then
                lastTick=t
                play("tick",.68+.26*sprint,.86+.044*stage+.19*phase)
            end
        end
        if terminal and rolling then caption.Visible=false end
        if exposure.tickets then
            caption.Text=if show<0 then "Проявление рамки" else
                "Шанс этой рамки после броска  ·  "..exposure.tickets.." / "..exposure.total
        else
            caption.Text=rolling and "Проявление" or description(exposure,stage)
        end
        local sizePulse=.06*math.exp(-23*(t-lastTick))+.045*sprint
        counter(value,T.ease((t-clock.transfer)/.16)*(1+sizePulse)*(terminal and rolling and .78 or 1),(show>=0 and printInk) or H(inks[stage]),terminal and rolling and -30 or 0)
    end
end

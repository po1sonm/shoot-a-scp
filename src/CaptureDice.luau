-- A d1000 roll is displayed as a numerical die, not reduced modulo six.
local T=require(script.Parent.CaptureTiming)
local V,CF,H=Vector3.new,CFrame.new,Color3.fromHex
local digits={"abcdef","bc","abdeg","abcdg","bcfg","acdfg","acdefg","abc","abcdefg","abcdfg"}
local bars={a={0,.39},b={.22,.195},c={.22,-.195},d={0,-.39},e={-.22,-.195},f={-.22,.195},g={0,0}}
local function cube(number)
    local m=Instance.new("Model")
    local function block(size,cf,color)
        local p=Instance.new("Part")
        p.Anchored=true
        p.CanCollide=false
        p.Size=size
        p.CFrame=cf
        p.Color=H(color)
        p.Material=Enum.Material.SmoothPlastic
        p.Parent=m
        return p
    end
    m.PrimaryPart=block(V(1.91,1.91,1.91),CF(),"BAD8FC")
    for i=1,6 do
        local face=i<=4 and CFrame.Angles(0,(i-1)*math.pi*.5,0) or CFrame.Angles(i==5 and math.pi/2 or -math.pi/2,0,0)
        block(V(1.77,1.77,.07),face*CF(0,0,.975),"FFFFFF")
        if i>1 then
            -- Decorative facet marks on the backs, only the front is a score.
            block(V(.76,.76,.03),face*CF(0,0,1.02)*CFrame.Angles(0,0,.785),"424271")
            block(V(.38,.38,.04),face*CF(0,0,1.05)*CFrame.Angles(0,0,.785),"81F0FF")
        end
    end
    local value=tostring(number)
    local scale=math.min(1.5,1.62/(.65*#value))
    for i=1,#value do
        local pattern=digits[tonumber(value:sub(i,i))+1]
        for j=1,#pattern do
            local xy=bars[pattern:sub(j,j)]
            local x=((i-(#value+1)/2)*.65+xy[1])*scale
            local w,h=.115,.39
            if xy[1]==0 then w,h=.48,.115 end
            block(V(w*scale,h*scale,.035),CF(x,xy[2]*scale,1.03),"171635")
        end
    end
    return m
end
return function(parent,item,clock,play)
    local view=Instance.new("ViewportFrame")
    view.Size=UDim2.fromOffset(900,420)
    view.Position=UDim2.fromOffset(-450,-216)
    view.BackgroundTransparency=1
    view.Ambient=H("D5D8FA")
    view.LightColor=H("FFFFFF")
    view.LightDirection=V(-.5,-.7,-.85)
    view.Parent=parent
    local camera=Instance.new("Camera",view)
    camera.FieldOfView=30
    camera.CFrame=CF(0,0,15)
    view.CurrentCamera=camera
    local dice={}
    for i,number in ipairs(item.dice) do
        local m=cube(number)
        m.Parent=view
        dice[i]=m
    end
    local cols=math.min(#dice,4)
    local stopped=0
    return function(t)
        local fade=T.ease((t-clock.beam+.18)/.17)
        view.Visible=t>=T.roll and fade<1
        if not view.Visible then return end
        view.ImageTransparency=fade
        for i,m in ipairs(dice) do
            local stop=T.firstStop+(i-1)*T.stagger
            local dt=t-stop
            local u=T.unit(1+dt/(T.firstStop-T.roll))
            local spin=(1-u)^2
            local row=math.floor((i-1)/cols)
            local across=math.min(cols,#dice-row*cols)
            local x=((i-1)%cols-(across-1)*.5)*2.92
            local y=#dice>4 and (1-2*row)*1.51 or 0
            local bounce=dt>=0 and math.sin(dt*33)*math.exp(-dt*15) or 0
            local z=-7*(1-T.ease(u*3))+bounce*.85+math.sin(u*math.pi)*1.46
            if #dice==1 then z=z+4 end
            local roll=(i%2==0 and 1 or -1)
            m:PivotTo(CF(x,y-1.2*(1-u)^3+math.sin(u*math.pi)*.74,z)*
                CFrame.Angles(spin*math.pi*3.5,roll*spin*math.pi*4.25,roll*(spin*2+bounce*.1)))
            if dt>=0 and stopped<i then
                stopped=i
                play("stop",1/math.sqrt(#dice))
            end
        end
    end
end

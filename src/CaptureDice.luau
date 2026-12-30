-- Render each confirmed d1000 in its existing Catalog band. No new roll.
local T=require(script.Parent.CaptureTiming)
local V,CF,H=Vector3.new,CFrame.new,Color3.fromHex
local q=math.pi/2
-- Outward normals +Z, +Y, +X, -X, -Y, -Z. Opposites sum to seven.
local faces={
    CFrame.identity,CFrame.Angles(-q,0,0),CFrame.Angles(0,q,0),
    CFrame.Angles(0,-q,0),CFrame.Angles(q,0,0),CFrame.Angles(0,math.pi,0),
}
local pips={
    {{0,0}},
    {{-1,-1},{1,1}},
    {{-1,-1},{0,0},{1,1}},
    {{-1,-1},{1,1},{-1,1},{1,-1}},
    {{-1,-1},{1,1},{-1,1},{1,-1},{0,0}},
    {{-1,-1},{-1,0},{-1,1},{1,-1},{1,0},{1,1}},
}
local function cube()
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
    m.PrimaryPart=block(V(1.92,1.92,1.92),CF(),"D1DEF1")
    for number,face in ipairs(faces) do
        block(V(1.86,1.86,.08),face*CF(0,0,.96),"FFFEFA")
        for _,xy in ipairs(pips[number]) do
            local pos=face*CF(xy[1]*.52,xy[2]*.52,1)*CFrame.Angles(0,q,0)
            local w=number==1 and .46 or .34
            -- A shallow bevel around each pip catches the key light on the roll.
            block(V(.027,w+.064,w+.064),pos,"99A4BB").Shape=Enum.PartType.Cylinder
            block(V(.041,w,w),pos,number==1 and "AE2045" or "13142B").Shape=Enum.PartType.Cylinder
        end
    end
    return m
end
return function(parent,item,clock,play,C)
    local view=Instance.new("ViewportFrame")
    view.Size=UDim2.fromOffset(900,420)
    view.Position=UDim2.fromOffset(-450,-210)
    view.BackgroundTransparency=1
    view.Ambient=H("C6C9EA")
    view.LightColor=H("FFFFFF")
    view.LightDirection=V(-.5,-.7,-.85)
    view.Parent=parent
    local camera=Instance.new("Camera",view)
    camera.FieldOfView=30
    camera.CFrame=CF(0,0,22)
    view.CurrentCamera=camera
    local dice,landing={},{}
    for i,number in ipairs(item.dice) do
        local m=cube()
        landing[i]=faces[C.tier(number)]:Inverse()
        m.Parent=view
        dice[i]=m
    end
    local cols=math.min(#dice,4)
    local stopped=0
    return function(t)
        local fade=T.ease((t-clock.last-.42)/.26)
        view.Visible=t>=T.roll and fade<1
        if not view.Visible then return end
        view.ImageTransparency=1-(1-fade)*T.ease((t-T.roll)/.16)
        for i,m in ipairs(dice) do
            local stop=T.firstStop+(i-1)*T.stagger
            local dt=t-stop
            local u=T.unit((t-T.roll)/(stop-T.roll))
            local spin=(1-u)^1.8
            local row=math.floor((i-1)/cols)
            local across=math.min(cols,#dice-row*cols)
            local x=((i-1)%cols-(across-1)*.5)*3.48
            local y=#dice>4 and (1-2*row)*1.73 or 0
            -- Two progressively lighter contacts, then a completely still up-face.
            local hop=T.unit(dt/.19)
            local settle=T.unit((dt-.19)/.115)
            local bounce=4*hop*(1-hop)+.78*settle*(1-settle)
            local z=-6*(1-T.ease(u*3))+bounce*.36+math.sin(u*math.pi)*1.12
            local sign=i%2==0 and 1 or -1
            local lift=-1.7*(1-u)^3+math.sin(u*math.pi)*.97+bounce*.24
            m:PivotTo(CF(x,y+lift,z)*
                CFrame.Angles(.14+spin*math.pi*3.5,sign*(.16+spin*math.pi*4.25),sign*(spin*2+bounce*.095))*
                landing[i])
            if dt>=0 and stopped<i then
                stopped=i
                if dt<.14 then play("stop",1/math.sqrt(#dice),.94+.026*(i%5)) end
            end
        end
    end
end

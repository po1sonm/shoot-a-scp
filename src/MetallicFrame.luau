-- COLD PRESS / a terminal result only. Coordinates relative to the photographed
-- surface, in studs. Sampling at absolute times also supports a direct skip.
local T=require(script.Parent.CaptureTiming)
local S={atlasId=0}
local V,F,A,H=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromHex
local pi,sin,cos,rad,exp=math.pi,math.sin,math.cos,math.rad,math.exp
local metal,neon=Enum.Material.Metal,Enum.Material.Neon
local function ramp(t,a,b) return T.ease((t-a)/(b-a)) end
local function hit(t,at,len) return t>=at and 1-ramp(t,at,at+len) or 0 end
S.cues={{41,"ratchet",.8,.89},{57,"suction",.93,1.3},{70,"rivet",.8,.97},
    {82,"shear",1,1},{91,"drive",.69,1.16},{112,"land",1,.77},
    {122,"chip",.54,1.15},{134,"detent",.62,1.38}}
-- Frame, scale, x/y/z centre, yaw pitch roll, crane azimuth, distance,
-- lens height, optical offset Y, vertical FOV, roll. Contact breaks the tangent.
local keys={
    {34,1.26,0,3.8,0,7,-4,-1, 6,11,2,0,49,-2},
    {45,1.36,-.09,4.35,0,9,-3,-5, 15,12,2.4,-.14,46,-2.3},
    {54,1.43,-.17,4.93,.36,2,-7,-7, 9,13.4,3.43,-.29,45,1},
    {63,1.54,-.22,5.51,.31,-7,-9,-5, 8,15.1,4.58,-.16,43,3.5},
    {70,1.42,-.12,4.52,.07,-16,-4,1, 7,13.6,4.88,.27,44,2},
    {75,1.37,0,3.88,.21,-11,0,2, 3,9.81,4.55,.29,41,0},
    {80,1.29,.018,3.25,.58,2,4,0, -5,6.15,3.63,.32,37,-1.7},
    {82,1.26,0,2.99,.65,6,6,0, -7,5.45,3.35,.35,37,-2.1},
    {85,1.87,.13,6.43,.39,15,-9,6, -8,9.85,5.72,.16,48,-3.3},
    {91,2.30,.26,9.81,-.14,7,-17,9, -11,18.48,10.84,-.38,54,-2.6},
    {96,2.27,.09,10.14,-.43,-22,-9,4, -15,22.58,12.22,-.86,51,-1},
    {102,2.12,-.18,9.11,-.28,-41,-3,-6, -18,24.34,11.67,-1.34,49,1.65},
    {109,1.96,-.13,6.2,-.12,-27,4,-3, -17,23.72,8.35,-.73,47,1.1},
    {112,1.89,0,4.47,0,-12,6,0, -13,22.45,6.35,.43,46,0},
    {117,1.94,.04,5.43,0,0,-3,2, -9,21.48,4.65,.42,45,-.84},
    {122,1.91,0,4.52,0,6,-6,0, -6,21.32,3.91,.37,45,.28},
    {127,1.95,0,4.81,0,8,-5,-.5, -2,21.4,4.35,.3,44,0},
    {134,1.97,0,4.66,0,5,-4,0, 3,21.87,5.13,.14,42,0},
    {146,1.97,0,4.66,0,-3,-4,0, 6,22.4,5.99,.04,40,0},
    {155,1.97,0,4.66,0,-6,-4,0, 4,23.56,6.47,0,39,0},
}
local function slope(i,k,incoming)
    local l,m,r=keys[i-1],keys[i],keys[i+1]
    if not l or not r then return 0 end
    if k==4 then
        if m[1]==82 then return incoming and -.14 or 1.28 end
        if m[1]==112 then return incoming and -.56 or .39 end
        if m[1]==122 then return incoming and -.25 or .088 end
    end
    local x,y=(m[k]-l[k])/(m[1]-l[1]),(r[k]-m[k])/(r[1]-m[1])
    return x*y<=0 and 0 or 2*x*y/(x+y)
end
function S.pose(p,aspect,shake,match)
    local f=math.min(p.age*30,155)
    local i=2
    while i<#keys and keys[i][1]<f do i+=1 end
    local a,b=keys[i-1],keys[i]
    local dt=b[1]-a[1]
    local u=T.unit((f-a[1])/dt)
    local function k(j)
        return a[j]+T.ease(u)*(b[j]-a[j])+dt*u*(1-u)*((1-u)*slope(i-1,j,false)-u*slope(i,j,true))
    end
    local rot=A(0,rad(k(6)),0)*A(rad(k(7)),0,rad(k(8)))
    local s=k(2)
    -- Diamond feet project below the stock. Include their actual support
    -- function, even on a tilted print, instead of letting the locks sink.
    local x,y,z=math.abs(rot.RightVector.Y),math.abs(rot.UpVector.Y),math.abs(rot.LookVector.Y)
    local half=s*math.max(2.03*x+2.39*y+.16*z,1.815*x+2.155*y+.333*math.max(x,y)+.374*z)
    local gap=math.max(0,k(4)-half-.047)
    local pos=V(k(3),half+gap+.047,k(5))
    local function kick(n) local t=f-n return t>0 and sin(t*1.12)*exp(-t*.235) or 0 end
    local impulse=shake and (.24*kick(70)+kick(82)+.72*kick(112)+.14*kick(122)) or 0
    local az,d=rad(k(9)),k(10)*math.max(1,.96/math.max(aspect,.3))
    local eye=V(sin(az)*d,k(11)+impulse*.28,cos(az)*d)
    local target=V(pos.X*.61+impulse*.16,pos.Y+k(12)-impulse*.2,pos.Z*.46)
    local camera=CFrame.lookAt(eye,target)*A(0,0,rad((shake and k(14) or 0)+impulse*1.13))
    local frame=F(pos)*rot
    local fov=k(13)+impulse
    if f<49 then
        match(p,{cf=frame,camera=camera,size3=s,gap=gap,fov=fov},ramp(f,34,49))
    else
        p.cf,p.camera,p.size3,p.gap,p.half,p.fov=frame,camera,s,gap,half,fov
    end
    -- Give the macro and the moving stamp the entire field.
    p.titleScale*=1-ramp(f,38,51)
    if f>=82 then
        local v=ramp(f,87,94)
        p.titleScale=v+.19*sin(pi*ramp(f,88,97))-.055*sin(pi*ramp(f,97,105))
            +.093*sin(pi*ramp(f,112,118))
        p.titleDrop=-18*(1-v)+6*sin(pi*ramp(f,112,119))
        p.titleAngle=-4*(1-v)
        p.ink=H("EFFDFF"):Lerp(H("79D3FF"),ramp(f,92,118))
    end
end

-- Two opposed dies. Each jaw and its slot are built in print space. The
-- piston telescopes against a stationary yoke before springing free at f82.
local function press(draw,p,f,intensity)
    if f<=38 or f>=104 then return end
    local deploy=ramp(f,38,62)
    local clamp=ramp(f,60,70)
    local force=ramp(f,73,82)
    local open=1-(1-T.unit((f-82)/19))^2.6
    local opacity=ramp(f,38,49)*(1-ramp(f,88,104))
    local s=p.size3
    for side=-1,1,2 do
        local lift=1-deploy
        local travel=1.56*(1-clamp)+.29*(1-force)+open*3.85+1.6*lift
        local axis=p.cf*F(side*1.93*s,0,-.08*s)*A(0,side*(lift*.66-.39*open),-side*(lift*.21+open*.18))
        axis+=V(0,s*(lift*1.22+open*1.68),0)
        local function part(name,at,x,y,z,c,light)
            draw.box(name,at,x*s,y*s,z*s,c,opacity*(light and intensity or 1),light and neon or metal,not light)
        end
        local function at(x,y,z) return axis*F(side*x*s,y*s,z*s) end
        local rear=2.67+open*2.6+lift*1.14
        local function jaw(x,y,z) return at(x+travel,y,z) end
        part("Die",jaw(.29,0,0),.59,3.02,.92,"182543")
        part("Facing",jaw(.13,0,.45),.23,2.81,.16,"DAF1FF")
        part("Gasket",jaw(.42,0,.48),.17,2.77,.16,"506581")
        part("Coolant",jaw(.29,0,.59),.046,2.73,.062,"41E7FF",true)
        part("Yoke",at(rear,0,-.29),.74,3.83,1.46,"1A2C50")
        for j=-1,1 do
            local y=.98*j
            local span=math.max(.16,rear-travel-.26)
            part("Piston",at(travel+.38+span/2,y,-.09),span,.32,.44,"A6CBEA")
            part("Strip",at(travel+.38+span/2,y,.14),span,.045,.04,"E7FFFF",true)
            part("Sleeve",at(rear-.28,y,-.09),.87,.71,.83,"385778")
            part("Cap",at(rear-.57,y,.36),.16,.85,.11,"9FB8CE")
            part("Cap",at(rear+.23,y,.48),.48,.61,.12,"E4F6FF")
            part("SocketPin",at(rear+.23,y,.56)*A(0,0,pi/4+side*force*pi),.24,.24,.14,"0B2141")
            part("Thumb",jaw(.41,y,.63),.56,.36,.19,"284675")
            part("Thumb",jaw(.4,y,.74),.32,.19,.09,"C7EDFF")
        end
        for n=1,5 do
            local y=(n-3)*.286
            part("Groove",at(rear+.02,y,.51)*A(0,0,-side*.26),.56,.12,.08,"060F23")
            if f>50+n*3 then
                part("Diode",at(rear+.02,y,.56)*A(0,0,-side*.26),.39,.06,.04,"53EDFF",true)
            end
        end
        for v=-1,1,2 do
            local pin=jaw(.37,v*1.45,.06)*A(0,0,side*v*(.75*(1-clamp)+open*.59))
            part("Fork",pin*F(side*.18*s,v*.36*s,0),.54,.95,.77,"7895C7")
            part("ForkEdge",pin*F(side*.13*s,v*.42*s,.42*s),.16,.86,.08,"E1F7FF")
        end
    end
end

-- Long-exposure arcs sample a deterministic helical trajectory in the
-- actual local coordinate frame. They are drawn into the two die slots.
local function flux(draw,p,f,light)
    if f<=47 or f>=85 then return end
    local step=ramp(f,47,80)
    for j=1,24 do
        local side=j%2==0 and 1 or -1
        local t=((f-47)*(.019+.005*step)+j*.377)%1
        local function point(v)
            local a=j*2.39+v*5.1
            local r=(1-v)^1.42
            local q=p.cf*V(side*(1.97*p.size3+10*r),cos(a)*r*5+sin(j*3.8)*1.46,sin(a)*r*5-.2)
            return V(q.X,math.max(.14,q.Y),q.Z)
        end
        local v=light*sin(pi*t)*step*(1-ramp(f,77,82))
        local endPoint=point(t)
        draw.line("Whisker",endPoint,point(t-.069),.04,j%3==0 and "FFF5C4" or "52D9FF",v,neon)
        draw.line("Tracery",point(t-.069),point(t-.126),.025,"92F7FF",v*.42,neon)
        draw.box("Grain",F(endPoint)*A(f*.26,j,t*4),.15,.09,.19,"E2F8FF",v,metal)
    end
end
-- Flexing, delayed V-shaped ground plates. The fronts travel laterally, then
-- the unsupported material falls back, leaving no edits on the shared terrain.
local function slip(draw,f,at,light)
    local d=f-at
    if d<=0 or d>=30 then return end
    local travel=T.unit(d/30)
    for i=0,33 do
        local a=i*pi/17
        local r=(1-(1-travel)^2.83)*(at==82 and 18 or 13)*(1+.08*sin(i*7.4))
        local w=r*.196
        local height=(.32+.34*sin(i*11)^2)*(1-travel)^2
        local cf=A(0,a,0)*F(0,height*.6+.046,r)*A(-height*.79,0,0)
        local alpha=(1-travel)^1.36
        draw.box("Wake",cf,w,.14,.56+height,"87EFFF",alpha*light,neon)
        if i%2==0 then
            draw.box("Scale",cf*F(0,.14,-.55),w,.16,.53,"203D5B",alpha,metal)
        end
    end
end
local function swarf(draw,f,light)
    for i=1,48 do
        local side=i%2==0 and -1 or 1
        local stamp=i%3==0
        local n=f-(stamp and 112 or 82)-i%6*.68
        local v=n/(26+(i*7)%23)
        if v<0 or v>1 then continue end
        local r=(stamp and 9 or 15)*(1-(1-v)^2)
        local dx=side*(2.1+r*(.5+.47*sin(i*2.4)^2))
        local z=.75+r*cos(i*3.12+i*.27)*.73
        local y=(stamp and .34 or 1.9)*(1-v)+.09+(stamp and 12 or 35)*v*(1-v)*(.2+.8*sin(i)^2)
        local cf=F(dx,y,z)*A(i*.4+n*.12,i+n*.07,i+n*.31)
        draw.box("Shard",cf,.19,.13,.33,i%3==0 and "445980" or "C9F0FF",1-v^3,metal,true)
        local tail=cf.Position+V(-side*.91,1.6*v-.7,-.32*cos(i))
        draw.line("Spark",cf.Position,tail,.037,i%4==0 and "FFB759" or "ACFFFF",light*(1-v)^2,neon)
    end
end
local function glint(draw,p,f,light)
    if f<56 then return end
    local s=p.size3
    for i=0,3 do
        local upright=i%2==1
        local w=upright and 2.155 or 1.815
        local axis=p.cf*A(0,0,-pi*.5*i)*F(0,(upright and 1.815 or 2.155)*s,.188*s)
        -- Cold-worked face: two polished ribbons grow from the centre,
        -- separating a midnight enamel channel from the fine bevel.
        local b=ramp(f,82,94)
        local span=(w-.27)*b
        for sign=-1,1,2 do
            local edge=axis*F(sign*span*s*.5,0,.013*s)
            draw.box("Damask",edge,span*s,.133*s,.05*s,"142B48",b,metal,true)
            draw.box("BrightCut",edge*F(0,.067*s,.022*s),span*s,.043*s,.031*s,"F1FDFF",b,metal)
            draw.box("Ribbon",edge*F(0,-.037*s,.028*s),span*s,.026*s,.026*s,"76E7FF",b*light*.71,neon)
            for j=1,3 do
                local notch=axis*F(sign*s*(span-.09*j),0,.068*s)*A(0,0,.37*sign)
                draw.box("Milling",notch,s*.04,s*.134,.043*s,j==1 and "5BD1FF" or "D9EEFF",b,metal)
            end
        end
        local bezel=axis*F(0,0,.055*s)*A(0,0,pi/4+pi*(1-b))
        draw.box("Boss",bezel,.194*s,.194*s,.097*s,"1E3553",b,metal,true)
        draw.box("Seal",bezel*F(0,0,.065*s),.114*s,.114*s,.041*s,"C9F8FF",b*light,neon)
        local run=ramp(f,57+i*2,82)+ramp(f,112+2*i,133+2*i)
        local t=run%1
        local pos=axis*F((2*t-1)*s*w,0,.125*s)*A(0,0,-.35)
        draw.box("Glide",pos,.51*s,.2*s,.05,"ECFFFF",sin(pi*t)*light,neon)
        draw.box("Bead",pos*F(.3*s,0,0),.033*s,.23*s,.08,"D1F8FF",sin(pi*t)*light,neon)
        local dew=sin(pi*ramp(f,115+i*4,126+i*4))
        for j=0,1 do
            draw.box("Star",axis*F(w*s,0,.36*s)*A(0,0,j*pi/2+.24+dew*.36),
                s*dew*(j==1 and 1.62 or .88),.044,.05,"F7FFFF",dew*light,neon)
        end
    end
end
function S.draw(draw,p,options)
    local f=math.min(155,p.age*30+1e-6)
    local light=options.flash and 1 or .36
    local charge=ramp(f,43,79)*(1-ramp(f,79,83))
    local blow=hit(f,82,16)
    local stamp=hit(f,112,10)
    p.power=.42+light*(1.69*charge+5.73*blow+3*stamp+.63*hit(f,70,6))
    p.flare=options.flash and (.30*hit(f,82,5)+.13*hit(f,112,6)+.047*hit(f,70,3)) or 0
    p.dark=light*(.21*charge+.064*blow)
    p.spill=H("5BAAFF"):Lerp(H("C1F8FF"),math.max(blow,stamp))
    press(draw,p,f,light)
    flux(draw,p,f,light)
    slip(draw,f,82,light)
    slip(draw,f,112,light)
    if f>=82 and f<153 then swarf(draw,f,light) end
    glint(draw,p,f,light)
end
local root="rbxasset://textures/particles/"
function S.emitters(rig,base,options)
    local fired={}
    local sources={}
    local previous=-1
    local function release()
        for _,o in ipairs(sources) do o:Destroy() end
        table.clear(sources)
    end
    local function burst(cf,name,count,color0,color1,scale,life,speed,glow,drag,rise,atlas)
        local at=Instance.new("Part")
        at.Name="PressVent"
        at.Transparency=1
        at.Anchored=true
        at.CanCollide=false
        at.CanQuery=false
        at.CanTouch=false
        at.CastShadow=false
        at.Size=V(.07,.07,.07)
        at.CFrame=base*cf
        at.Parent=rig
        table.insert(sources,at)
        local e=Instance.new("ParticleEmitter")
        e.Enabled=false
        e.Rate=0
        e.Name=name
        e.Texture=root..name..".dds"
        if atlas and S.atlasId>0 then
            e.Texture="rbxassetid://"..S.atlasId
            e.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid8x8
            e.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
            e.FlipbookStartRandom=false
            color0,color1="D4FDFF","406497"
            glow=.19
        end
        e.Lifetime=NumberRange.new(life*.91,life)
        e.Speed=NumberRange.new(speed*.4,speed)
        e.Drag=drag
        e.SpreadAngle=Vector2.new(31,32)
        e.Acceleration=base.UpVector*rise
        e.Rotation=NumberRange.new(-41,41)
        e.RotSpeed=NumberRange.new(-29,29)
        e.LightEmission=glow
        e.LightInfluence=.24
        e.Color=ColorSequence.new(H(color0),H(color1))
        local key=NumberSequenceKeypoint.new
        e.Size=NumberSequence.new({key(0,.27*scale),key(.21,.76*scale),key(.54,scale),key(1,1.18*scale)})
        local dim=options.flash and 0 or .24
        e.Transparency=NumberSequence.new({key(0,.94),key(.084,.11+dim),key(.53,.32+dim),key(1,1)})
        e.Parent=at
        e:Emit(count)
    end
    return function(p)
        local f=p.age*30+1e-6
        if f>=155 then release() return end
        local function cue(key,frame)
            if fired[key] or f<frame then return false end
            fired[key]=true
            return previous<frame and f-frame<6
        end

        for side=-1,1,2 do
            local port=F(2.07*side,.36,.15)*A(-.15,0,-1.34*side)
            if cue(side.."vent",70) then
                burst(port,"smoke_main",3,"CDF8FF","588ABC",2.4,.36,9,.21,1,-1)
            end
            if cue(side.."shear",82) then
                burst(port,"smoke_main",6,"D4FFFF","7DC2F1",5.2,.96,20,.14,1.3,1)
                burst(port,"fire_sparks_main",7,"FFF8CC","FF973B",1.4,.75,19,.62,1.6,-6)
                for j=1,3 do
                    local cf=F(side*(1.9+j*.33),1.32,-1.8-j*.52)*A(-.33,0,side*(j*.38-1.42))
                    burst(cf,"smoke_main",2,"DBFFFF","5684C4",7+j,1.27,14,.62,1.43,2,true)
                end
            end
            if cue(side.."bed",112) then
                burst(port,"smoke_main",6,"CDEAFC","7694B9",4.4,.96,18,.15,1,-1)
                burst(port,"fire_sparks_main",4,"D4FCFF","7CACFF",1.65,.67,17,.47,1.5,-8)
            end
        end
        previous=f
    end
end
return S

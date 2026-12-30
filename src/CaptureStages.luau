-- A stage is evaluated in absolute exposure time. Skips go straight to the
-- settled pose without playing the missed impacts or running delayed tweens.
local Anomaly=require(script.Parent.CaptureAnomaly)
local Frame=require(script.Parent.CaptureFrame)
local T=require(script.Parent.CaptureTiming)
local U,H=UDim2.fromOffset,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local ranks={
    {"NORMAL","BDDFFF",1},
    {"SUPER RARE","86EF54",1.022,"spring"},
    {"EPIC","C388FF",1.047,"epic"},
    {"METALLIC FRAME","9BDEFF",1.045,"alloy"},
    {"GOLDEN FRAME","FFC53A",1.058,"crown"},
    {"BLACK GALACTIC FRAME","E895FF",1.041,"eclipse"},
}
local function tile(K,parent,c)
    local p=K.new(parent,"Frame",0,0,1,1)
    p.BackgroundColor3=H(c)
    p.AnchorPoint=Vector2.new(.5,.5)
    return p
end
local function place(p,x,y,w,h,angle,alpha)
    p.Visible=alpha>.003 and w>0 and h>0
    if not p.Visible then return end
    p.Position=U(x,y)
    p.Size=U(w,h)
    p.Rotation=angle
    p.BackgroundTransparency=1-T.unit(alpha)
end
local function spokes(K,parent)
    local strips={}
    for i=1,18 do
        local p=tile(K,parent,"FFFFFF")
        local g=Instance.new("UIGradient",p)
        g.Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.33,.04),NumberSequenceKeypoint.new(1,1)})
        strips[i]=p
    end
    return function(t,scale,light,tint)
        for i,p in ipairs(strips) do
            local a=i*pi/9+t*.18
            local radius=(310+33*sin(i*7.9+t*2))*scale
            p.BackgroundColor3=i%3==0 and H("FFFFDC") or tint
            place(p,cos(a)*radius,sin(a)*radius,(326+i%4*43)*scale,10+(i%3)*16,math.deg(a),light)
        end
    end
end
local function pop(K,parent)
    local stars={}
    for i=1,18 do
        stars[i]=tile(K,parent,i%3==0 and "FFF69D" or "B7FF8C")
    end
    return function(u)
        for i,p in ipairs(stars) do
            local k=T.unit((u-.14-i%4*.024)/.73)
            local a=2.4*i-.46*k
            local r=152+(130+33*(i%4))*(1-(1-k)^3)
            local w=(9+4*(i%3))*sin(pi*k^.59)
            place(p,cos(a)*r*1.14,sin(a)*r+54*k*k,w,w,45+185*k,.96)
        end
    end
end
-- Four viewfinder brackets pull in like a shutter, then flip open. The
-- second outline follows four frames behind the first, never crossing the print.
local function brackets(K,parent)
    local marks={}
    for j=1,2 do
        for _,x in ipairs({-1,1}) do
            for _,y in ipairs({-1,1}) do
                local c=j==1 and "C7FF77" or "57FADD"
                table.insert(marks,{x,y,j,tile(K,parent,c),tile(K,parent,c),tile(K,parent,"FFFABE")})
            end
        end
    end
    return function(age)
        for _,p in ipairs(marks) do
            local x,y,j=p[1],p[2],p[3]
            local start=age-(j-1)*.067
            local press=T.ease(start/.154)
            local pop=T.unit((start-.18)/.42)
            local open=1-(1-pop)^3
            local swing=(1-press)*.20+.57*open
            local a=-x*y*swing
            local r=88*(1-press)+142*open
            local w=(50+29*press)*(1-.66*open)
            local alpha=T.ease(start/.07)*(1-pop^2)*(j==1 and 1 or .59)
            local px,py=x*(191+r),y*(221+.54*r)
            local thick=13-3*j-3*pop
            place(p[4],px-x*w*.5*cos(a),py-x*w*.5*sin(a),w,thick,math.deg(a),alpha)
            place(p[5],px+y*w*.5*sin(a),py-y*w*.5*cos(a),thick,w,math.deg(a),alpha)
            place(p[6],px,py,thick*1.63,thick*1.63,45+180*open,alpha)
        end
    end
end
-- Two opposing arcs pass behind the film. Particles appear close at the
-- horizontal extrema of the orbit, then shrink and fall away.
local function spectrum(K,parent)
    local chips={}
    for i=1,28 do
        local p=tile(K,parent,"FFFFFF")
        p.BackgroundColor3=Color3.fromHSV((.56+i*.152)%1,.61,1)
        chips[i]=p
    end
    return function(t,u,light)
        local rise=T.ease(u/.25)
        for i,p in ipairs(chips) do
            local hand=i%2==0 and 1 or -1
            local lane=(i%7)/7
            local a=i*2.39+hand*(t*.91+rise*1.7)
            local z=.55+.45*cos(a)
            local r=(268+lane*207+54*sin(pi*u))*rise
            local x=cos(a)*r*1.18
            local y=sin(a)*r*.69+hand*x*.33
            local w=(4+10*z)*(1+.9*light)
            place(p,x,y,w*(.28+math.abs(cos(t*6+i))),w*1.62,math.deg(a)+270*u,
                rise*(.46+.33*z+.21*light)*(1-T.ease((u-.77)/.23)))
        end
    end
end
-- Split light into two opposing spectral trails. Perspective is applied to
-- their endpoints before measuring the streak, so the far half foreshortens.
local function prism(K,parent)
    local tails={}
    for lane=1,2 do
        local strip={}
        for i=1,17 do
            local p=tile(K,parent,"FFFFFF")
            p.BackgroundColor3=Color3.fromHSV((.42+lane*.18+i*.033)%1,.64,1)
            strip[i]=p
        end
        for i=18,20 do strip[i]=tile(K,parent,i==20 and "FFFFFF" or "A2F6FF") end
        tails[lane]=strip
    end
    return function(u,light)
        local rise=T.ease(u/.27)
        local drift=T.ease((u-.17)/.73)
        local fade=rise*(1-T.ease((u-.64)/.36))
        for lane,strip in ipairs(tails) do
            local sign=lane==1 and -1 or 1
            local function project(j)
                local a=1.5+drift*5.2-j*(.052+.047*rise)
                local d=1/(1-.36*sin(a))
                local r=rise*(294+98*light+48*drift)
                local x=sign*r*cos(a)*d
                local y=sign*r*sin(a)*.58*d-.46*x
                return x,y,d
            end
            local x,y=project(0)
            for i=1,17 do
                local nx,ny,z=project(i)
                local dx,dy=nx-x,ny-y
                local f=1-i/18
                place(strip[i],(x+nx)/2,(y+ny)/2,math.sqrt(dx*dx+dy*dy)+.7,
                    2+z*f*12,math.deg(math.atan2(dy,dx)),f*fade*.91)
                x,y=nx,ny
            end
            local a,b,z=project(0)
            for j=0,2 do
                place(strip[18+j],a,b,(j==2 and 12 or 54)*z,7*z,45+j*90+u*240,fade)
            end
        end
    end
end
-- A brief spray at the physical joining corner. The rail order is
-- clockwise from top-right; account for the card's position and rotation.
local function filings(K,parent)
    local metal={}
    for i=1,4 do
        metal[i]={}
        for j=1,7 do
            metal[i][j]=tile(K,parent,j%2==0 and "B4E3FF" or "FFFBEA")
        end
    end
    return function(age,result)
        local rot=math.rad(result.angle)
        for i,group in ipairs(metal) do
            local x=(i<=2 and 181 or -181)*result.size
            local y=(i==1 or i==4) and -217*result.size or 217*result.size
            local px=x*cos(rot)-y*sin(rot)+result.x
            local py=x*sin(rot)+y*cos(rot)+result.y-6
            for j,p in ipairs(group) do
                local u=T.unit((age-T.locks[i])/(.14+.025*(j%4)))
                local a=math.atan2(py,px)+.29*(j-4)
                local d=9+(55+17*(j%3))*(1-(1-u)^2)
                place(p,px+cos(a)*d,py+sin(a)*d+32*u^2,5+23*(1-u),2+j%3,
                    math.deg(a)+17*u,(1-u)*T.unit(u*14))
            end
        end
    end
end
local function goldFountain(K,parent)
    local fan={}
    -- Symmetric brass vanes hinge outward like a fan. Leave the vertical
    -- centre line free so neither the meter nor the rank has to fight the light.
    for j=1,2 do
        for i=1,9 do
            table.insert(fan,{j==1 and -1 or 1,i,
                tile(K,parent,"A74916"),tile(K,parent,"FFD34B"),tile(K,parent,"FFFAC4"),
                tile(K,parent,"FFEE8E")})
        end
    end
    local shards={}
    for i=1,28 do
        shards[i]=tile(K,parent,({"FFCE2A","FFFAD2","FF9342","FFE678"})[i%4+1])
    end
    return function(t,u,active)
        for _,v in ipairs(fan) do
            local side,index=v[1],v[2]
            local f=(index-5)/4
            local open=T.ease((u-.38-.11*math.abs(f))/.204)
            local shut=T.ease((u-.73-.065*math.abs(f))/.185)
            local a=f*(.15+.77*open)+.12*sin(pi*u)
            local c,s=side*cos(a),sin(a)
            local length=(137+57*(index%2)+82*(1-f*f))*open*(1-.82*shut)
            local alpha=open*(1-shut)*active
            local r=156+length/2
            local rot=side*math.deg(a)
            place(v[3],c*r,s*r+7,length,13,rot,alpha*.67)
            place(v[4],c*r,s*r,length,9,rot,alpha*.94)
            place(v[5],c*r,s*r-2,length,3,rot,alpha)
            local tip=177+length
            place(v[6],c*tip,s*tip,14,14,rot+45+180*shut,alpha)
        end
        for i,p in ipairs(shards) do
            local side=i%2==0 and 1 or -1
            local row=i%7
            local f=(u*1.13+.137*i+t*.099)%1
            local r=sin(pi*f)
            local w=(4+2*(i%4))*r
            local x=side*(168+(74+24*row)*r)
            local y=267-559*f+39*cos(i+f*3)
            place(p,x,y,w,w*(1.9+r),side*(31-86*f),active*r)
        end
    end
end
-- Film light on a wider canvas than the paper. These 48 elements are
-- shared between ranks, allocated once, and never created for Normal.
local function field(K,back)
    local cells={}
    for i=1,48 do cells[i]=tile(K,back,"FFFFFF") end
    local function stroke(i,x,y,length,height,rotation,color,opacity)
        local p=cells[i]
        p.BackgroundColor3=type(color)=="string" and H(color) or color
        place(p,x,y,length,height,rotation,opacity)
    end
    return function(stage,u,t,age,pose,flash)
        local intensity=flash and 1 or .46
        local dx,dy=pose.x,pose.y-6
        if stage==2 then
            -- Two octagonal apertures open in opposite directions and draw
            -- faint bevels on the very edges of the screen.
            for ring=0,1 do
                local f=T.unit((age-.134-ring*.062)/.512)
                local opening=1-(1-f)^3
                local r=118+(372+ring*61)*opening
                local opacity=sin(pi*f^.58)*intensity
                for j=0,7 do
                    local a=pi*(.125+j*.25)+(ring==0 and 1 or -1)*(.152+.54*opening)
                    local x,y=r*1.46*cos(a),r*.78*sin(a)
                    local vx,vy=-1.46*sin(a),.78*cos(a)
                    local len=r*.82*math.sqrt(vx*vx+vy*vy)
                    local rot=math.deg(math.atan2(vy,vx))
                    local id=ring*16+j*2
                    stroke(id+1,dx+x,dy+y,len,14-8*f,rot,ring==0 and "4EED90" or "FBDA56",opacity*.64)
                    stroke(id+2,dx+x*.97,dy+y*.97,len*.76,3,rot,"E9FFBE",opacity)
                end
            end
            for j=1,16 do
                local v=T.unit((age-.152-j%4*.014)/.455)
                local a=pi*j/8+.15-.21*v
                local z=sin(pi*v^.68)
                local radius=148+525*(1-(1-v)^2)
                stroke(j+32,cos(a)*radius,sin(a)*radius,(50+j%3*41)*z,5+j%3*5,
                    math.deg(a),j%2==0 and "FFED82" or "B3FF94",z*.78*intensity)
            end
        elseif stage==3 then
            -- A pair of broken prism wings, with a different focal distance
            -- for each feather. The two sides pass the film in opposite depth.
            for j=0,11 do
                local side=j<6 and -1 or 1
                local k=j%6
                local v=T.unit((age-.076-.022*k)/.704)
                local approach=T.ease(v/.42)
                local exit=T.ease((v-.43)/.57)
                local a=(k-2.5)*.242+.39*(1-approach)-.37*exit
                local z=1/(1.59-.67*approach-.42*exit+.105*side*sin(t*4+k))
                local r=(223+125*approach+256*exit+12*k)*z
                local x=dx+side*r*cos(a)
                local y=dy+r*sin(a)*.94+side*32*sin(pi*v)
                local angle=math.deg(a)*side+side*(21-49*exit)
                local length=(134+17*(k%3))*z
                local width=(34+16*sin(pi*v))*z
                local alpha=sin(pi*v^.82)
                local id=j*4
                local hue=(.46+.052*k+(side<0 and .17 or 0)+u*.13)%1
                local body=Color3.fromHSV(hue,.66,1)
                local light=Color3.fromHSV(hue,.23,1)
                local nx=-sin(math.rad(angle))*width
                local ny=cos(math.rad(angle))*width
                stroke(id+1,x,y,length,width,angle,body,alpha*.67)
                stroke(id+2,x-nx*.39,y-ny*.39,length+8,width*.17,angle,light,alpha*intensity)
                stroke(id+3,x+nx*.35,y+ny*.35,length*.93,width*.22,angle,"433488",alpha*.78)
                stroke(id+4,x+side*length*.46*cos(math.rad(angle)),y+side*length*.46*sin(math.rad(angle)),
                    width*.62,width*.62,angle+45,light,alpha)
            end
        else
            for _,p in ipairs(cells) do p.Visible=false end
        end
    end
end
return function(K,back,card,clock,options,play)
    local max=math.min(#clock.start,#ranks)
    local wide=max>=2 and field(K,back)
    local sky=max>=6 and Anomaly(K,back,tile,place)
    local rays=max>=2 and spokes(K,back)
    local corners=max>=2 and brackets(K,back)
    local burst=max>=2 and pop(K,back)
    local arcs=max>=3 and prism(K,back)
    local chips=max>=3 and spectrum(K,back)
    local inner=max>=3 and spokes(K,back)
    local gold=max>=5 and goldFountain(K,back)
    local spray=max>=4 and filings(K,back)
    local metal=max>=4 and Frame(K,card,max)
    local sounded,locks,forging=1,0,false
    local low,charge=false,false
    return function(t,stage,u)
        back.Visible=t>=clock.base
        stage=math.min(stage,max)
        local rank=ranks[stage]
        local prev=ranks[math.max(1,stage-1)]
        local age=t-clock.start[stage]
        local peak=T.beats[stage]
        local since=age-peak
        local tone=H(rank[2])
        local result={size=rank[3],angle=0,x=0,y=0,depth=0,shade=0,flare=0}
        if metal then metal(t,stage,u) end
        if stage==1 then return result end
        local time=math.max(0,since)
        local hit=math.exp(-time*8)*math.sin(36*time)*(1-T.ease(time/.48))*(1-T.ease((u-.92)/.08))
        local spring=sin(pi*T.unit((u-.04)/.48))
        local ramp=T.ease(u/.32)
        result.size=prev[3]+(rank[3]-prev[3])*ramp
        local sparkle=0
        if stage==2 then
            local wind=T.ease(age/.133)*(1-T.ease((age-.133)/.083))
            local launch=T.ease((age-.14)/.108)*(1-T.ease((age-.248)/.19))
            local rock=sin(pi*T.unit((age-.376)/.364))
            result.size+=.206*launch-.159*wind-.047*rock
            result.angle=-10*wind+11*launch-3.4*rock
            result.y=20*wind-34*launch+7*rock
            result.x=8*wind-7*launch+(options.shake and 6*hit or 0)
            result.depth=-.065*wind+.047*launch
            sparkle=sin(pi*T.unit((age-.151)/.253))^2
        elseif stage==3 then
            local inhale=T.ease(u/.165)*(1-T.ease((u-.165)/.129))
            local surge=T.ease((u-.196)/.164)*(1-T.ease((u-.36)/.293))
            local settle=sin(pi*T.unit((u-.557)/.443))^2
            result.size+=-.203*inhale+.235*surge-.081*settle
            result.angle=12*inhale-14*surge+5*settle
            result.depth=-.22*inhale+.089*surge-.057*settle
            result.parallax=.32*inhale-.22*surge+.091*settle
            result.x=53*sin(2*pi*u)*sin(pi*u)+(options.shake and 8*hit or 0)
            result.y=-22*surge+16*settle
            sparkle=sin(pi*T.unit((u-.177)/.362))^2
        elseif stage==4 then
            local sweep=sin(pi*u)
            local strike=sin(pi*T.unit((u-.713)/.287))^2
            result.size+=-.109*sweep+.086*strike
            result.angle=-7*sin(2*pi*u)*sweep+2.6*strike
            result.depth=-.08*sweep
            result.y=12*sweep+13*strike-(options.shake and 8*hit or 0)
            sparkle=strike^2
            for i,stamp in ipairs(T.locks) do
                local dt=age-stamp
                local impulse=sin(pi*T.unit(dt/.177))^2
                result.angle+=(i%2==1 and -1 or 1)*1.9*impulse
                result.y+=impulse*5
                if i<4 and age>=stamp and locks<i then
                    locks=i
                    if age-stamp<.09 then play("lock",.56,.86+.13*i) end
                end
            end
        elseif stage==5 then
            if not forging then
                forging=true
                if age<.12 then play("forge") end
            end
            local wind=T.ease(u/.56)
            local open=T.ease((u-.524)/.128)
            local tension=wind*(1-open)
            local crown=T.ease((u-.55)/.127)*(1-T.ease((u-.677)/.32))
            result.size+=-.21*tension+.126*crown
            result.angle=13*sin(2*pi*u)*sin(pi*u)-9*tension+9*crown
            result.parallax=-.19*tension+.13*crown
            result.depth=-.14*tension+.07*crown
            result.y=31*tension-32*crown
            result.x=17*sin(pi*2*u)*tension+(options.shake and 10*hit or 0)
            sparkle=sin(pi*T.unit((u-.53)/.30))^2
        elseif stage==6 then
            if not low then
                low=true
                if age<.12 then play("void") end
            end
            if not charge and age>=.21 then
                charge=true
                if age<.34 then play("gravity") end
            end
            local pull=T.ease(u/.68)
            local snap=T.ease((u-.71)/.13)
            local tension=pull*(1-snap)
            local spin=T.ease(T.unit((u-.238)/.508)^2.48)
            local finish=sin(pi*T.unit((u-.748)/.252))
            local kick=sin(pi*T.unit((u-.71)/.194))
            result.size+=-.593*tension+.179*kick-.048*finish
            result.angle=360*spin-26*tension+8*finish
            result.x=49*sin(pi*2*u)*tension+(options.shake and 14*hit or 0)
            result.y=67*tension-17*kick+(options.shake and 8*hit or 0)
            result.depth=-.37*tension+.085*kick
            result.parallax=.40*tension*sin(2*pi*spin)-.12*kick
            result.eclipse=tension
            sparkle=sin(pi*T.unit((u-.705)/.143))^2
            sky(t,u,sparkle,options.flash,result)
        end
        if sounded<stage and since>=0 then
            sounded=stage
            if since<.13 then play(rank[4]) end
        end
        result.title=since>=0 and rank[1] or prev[1]
        local intro=T.ease((since+.085)/.15)
        result.titleScale=since<-.085 and 1 or (since<0 and T.ease(-since/.085)
            or T.ease(since/.105)+.25*sin(pi*T.unit(since/.23))-.06*sin(pi*T.unit((since-.23)/.17)))
        if stage==2 then
            result.titleScale=since<0 and 0 or T.ease(since/.086)
                +.31*sin(pi*T.unit(since/.19))-.082*sin(pi*T.unit((since-.19)/.17))
            result.titleAngle=-8*math.exp(-10*time)*cos(21*time)*(1-u)
        end
        if stage==6 and since>=0 then
            local rising=T.ease(since/.128)
            result.titleScale=rising+.14*sin(pi*T.unit(since/.257))-.052*sin(pi*T.unit((since-.257)/.208))
            result.titleDrop=-27*(1-rising)+6*sin(pi*T.unit(since/.285))
            result.ink=H("CEF8FF"):Lerp(tone,T.ease(time/.49))
        end
        if stage==5 and since>=0 then
            result.titleDrop=19*(1-T.ease(time/.138))-7*sin(pi*T.unit(time/.241))
            result.titleScale*=1+.105*sin(pi*T.unit(time/.238))
        end
        if stage==4 and since>=0 then
            local drop=T.ease(time/.086)
            result.titleScale=drop*(1+.11*sin(pi*T.unit(time/.20)))
            result.titleDrop=-18*(1-drop)+5*sin(pi*T.unit(time/.19))
        end
        if stage==3 and since>=0 then
            result.titleAngle=11*math.exp(-8*time)*cos(16*time)*(1-u)
            result.titleScale*=1+.105*sin(pi*T.unit(time/.268))
        end
        if u>=1 then result.titleScale=1 end
        result.ink=H(prev[2]):Lerp(tone,intro)
        result.flare=options.flash and sparkle*(stage==2 and .065 or .11) or 0
        wide(stage,u,t,age,result,options.flash)
        result.shade=stage==2 and .065*ramp or .065+.052*ramp
        if stage>=4 then result.shade=.117+.043*ramp end
        if stage>=5 then result.shade=.16+.063*ramp end
        if stage==6 then result.shade=.223+.14*ramp-.061*T.ease((u-.76)/.24) end
        if spray then spray(stage==4 and age or -1,result) end
        if gold then gold(t,stage==5 and u or 0,stage==5 and ramp or 0) end
        if chips then
            arcs(stage==3 and u or 0,stage==3 and sparkle or 0)
            chips(t,stage~=3 and 0 or u,stage==3 and sparkle or 0)
            local occlusion=1-.92*(result.eclipse or 0)
            inner(-t*1.7,1.21+.23*spring,stage>=3 and (.17+sparkle*.15)*(stage==3 and ramp or 1)*occlusion or 0,result.ink)
        end
        corners(stage==2 and age or 1)
        burst(stage==2 and u or 1)
        rays(t,1+.32*spring,(.14+sparkle*(options.flash and .63 or .19))*(stage==2 and ramp or 1)*(1-.96*(result.eclipse or 0)),result.ink)
        return result
    end
end

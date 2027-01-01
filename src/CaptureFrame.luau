-- Physical laminate and frame, entirely below the client-owned LocalExposure folder.
local T=require(script.Parent.CaptureTiming)
local V,F,H,A=Vector3.new,CFrame.new,Color3.fromHex,CFrame.Angles
local pi,sin,cos=math.pi,math.sin,math.cos
local steel={"19223D","526784","CBEBFF","809FBA","F3FFFF","56769F","ACF4FF"}
local gold={"532438","A04511","FFF1A2","FFAB19","FFFFD7","FB670B","F94C36"}
local cosmic={"06051C","100921","A365FF","14102F","B6FFFF","322156","FF7DF3"}
-- offset across, z, width, depth, bevel tilt, material stop
local profile={
    {0,-10,25,17,0,1},{0,0,21,6,0,2},{6.8,4,5,3,-.56,3},
    {0,4,9,3,0,4},{-6.2,4.2,5,3,.56,5},{.7,5.7,2,1.4,0,6},
}
local function rails(parent,max)
    local function part()
        local p=Instance.new("Part")
        p.Anchored=true
        p.Name="Rail"
        p.CanCollide=false
        p.CanTouch=false
        p.CanQuery=false
        p.CastShadow=true
        p.Material=Enum.Material.Metal
        p.Reflectance=.16
        p.Transparency=1
        p.Parent=parent
        return p
    end
    local rails={}
    for i=1,4 do
        local vertical=i%2==0
        local axis=CFrame.Angles(0,0,-(i-1)*pi/2)*F(0,vertical and 181 or 217,0)
        local rail={axis=axis,length=vertical and 434 or 362,layers={},plate=part(),rivet=part(),glint=part()}
        for j in ipairs(profile) do rail.layers[j]=part() end
        rail.slide,rail.catch,rail.slot=part(),part(),part()
        rail.etch={part(),part(),part()}
        rail.socket,rail.bolt,rail.slit=part(),part(),part()
        rail.bolt.Shape=Enum.PartType.Cylinder
        rail.socket.Shape=Enum.PartType.Cylinder
        if max>=5 then
            rail.fins={part(),part(),part()}
            rail.gild={}
            rail.burnish=part()
            rail.burnish.Material=Enum.Material.Neon
            rail.jewel={part(),part(),part()}
            for j in ipairs(profile) do rail.gild[j]=part() end
        end
        rails[i]=rail
    end
    return function(frame,scale,t,stage,u,flight)
        local build=stage==4 and u or 1
        local k=scale*.01
        local function shape(p,cf,x,y,z,color,alpha)
            if alpha<=.001 then p.Transparency=1 return end
            p.Size=V(math.max(x,.04),y,z)*k
            p.CFrame=frame*(cf.Rotation+cf.Position*k)
            p.Color=color
            p.Transparency=1-T.unit(alpha)
        end
        for i,r in ipairs(rails) do
            -- Each exact contact time is also an audio marker. The extrusion
            -- starts edge-on, rolls into its seat, then latches over the seam.
            local age=build*T.durations[4]
            local bar=flight and flight[i]
            local dt=bar and bar.dt or age-T.locks[i]
            local duration=i==1 and T.locks[1] or i==4 and .36 or .29
            local progress=bar and bar.alpha or T.ease(1+dt/duration)
            local length=bar and r.length or r.length*(.36+.64*progress)
            local inset=1-T.ease(1+dt/math.min(duration,.17))
            local seat=sin(pi*T.unit(dt/.16))^2
            local axis=bar and bar.axis or r.axis*F(0,31*inset-2.8*seat,6-48*inset)
                *CFrame.Angles((i%2==0 and 1 or -1)*1.34*inset,0,0)
            local origin=axis*F(-r.length*.5,0,0)
            local shine=(t*.86+i*.27)%1
            -- Heat climbs from the bottom corners up both sides, then seals the crown.
            local order=({.425,.19,0,.19})[i]
            local coat=stage==5 and T.ease((u-order)/(i%2==0 and .34 or .25)) or stage>5 and 1 or 0
            local melt=T.ease((coat-.82)/.18)
            local heat=math.max(0,sin(pi*coat))
            local void=stage==6 and T.ease((u-.23-.039*i)/.283) or 0
            local impact=stage==6 and sin(pi*T.unit((u-.56)/.094))^2 or 0
            local function color(j)
                local alloy=H(steel[j]):Lerp(H(gold[j]),melt):Lerp(H("FFF9CB"),.17*heat)
                return alloy:Lerp(H(cosmic[j]),void):Lerp(H(j%2==0 and "FF80F8" or "ADFFFF"),impact*.64)
            end
            for j,b in ipairs(profile) do
                -- Splice a real gold extrusion into each profile, rather than fading
                -- the entire frame. The right upright runs against local X.
                local sign=i==2 and -1 or 1
                local hot=stage==5 and coat or 0
                local coldLength=length*(1-hot)
                local cf=origin*F(length*.5+sign*hot*length*.5,b[1],b[2])*CFrame.Angles(b[5],0,0)
                local light=math.max(0,cos(t*4+i*pi/2+j*.64))^6
                local base=stage==5 and H(steel[b[6]]) or color(b[6])
                shape(r.layers[j],cf,coldLength,b[3],b[4],base:Lerp(H("FFFFFF"),light*.34),
                    coldLength>.03 and (bar and progress or T.unit(progress*5)) or 0)
                if r.gild then
                    local goldCF=origin*F(length*.5-sign*coldLength*.5,b[1],b[2])*CFrame.Angles(b[5],0,0)
                    local lightGold=H(gold[b[6]]):Lerp(H("FFFFFF"),light*.34)
                    shape(r.gild[j],goldCF,hot*length,b[3],b[4],lightGold,hot*length>.03 and 1 or 0)
                end
            end
            local lock=T.ease(1+dt/.118)
            local endPoint=origin*F(r.length,0,9)
            local stamp=22+6*sin(pi*lock)+3*seat+6*melt-3*void+impact*4
            local clamp=T.ease((dt+.04)/.113)
            local cap=endPoint*F(-25-23*(1-clamp),0,1.3)
            shape(r.slide,cap,32,14,4,color(1),lock)
            shape(r.catch,cap*F(0,0,2.4),25,11,3,color(3),lock)
            shape(r.slot,cap*F(0,0,4.1),16,4,1,color(2),clamp)
            for k,notch in ipairs(r.etch) do
                local f=axis*F(-r.length*.28+k*10,0,7)*CFrame.Angles(0,0,-.46)
                shape(notch,f,4,11,1.5,color(k==2 and 5 or 2),lock)
            end
            shape(r.plate,endPoint*CFrame.Angles(0,0,pi/2*(1-lock)+void*pi/4),stamp,stamp,5,color(2),lock)
            shape(r.rivet,endPoint*F(0,0,4)*CFrame.Angles(0,0,pi/4+void*t*1.72),11,11,4,color(7),lock)
            local swivel=endPoint*F(0,0,9+12*(1-lock))*CFrame.Angles(0,0,pi*1.25*lock+void*t*.42)
            local pin=swivel*CFrame.Angles(0,pi*.5,0)
            shape(r.socket,pin,5,14,14,color(1),lock)
            shape(r.bolt,swivel*F(0,0,2.4)*CFrame.Angles(0,pi*.5,0),4,10,10,color(5),lock)
            shape(r.slit,swivel*F(0,0,4.7),7,1.43,1,color(2),lock)
            if r.fins then
                local edge=origin*F(length*(i==2 and 1-coat or coat),0,8.35)*CFrame.Angles(0,0,-.17)
                shape(r.burnish,edge,5+29*heat,20,1.3,H("FFF4A2"),heat^.5)
                for j,fin in ipairs(r.fins) do
                    local open=T.ease((melt-j*.061)/.775)
                    local span=(48-9*j)*open*(1-.35*void+.22*impact)
                    local hinge=endPoint*F(-12-span*.5,5+j*3,1)
                        *CFrame.Angles(0,0,(.59-j*.07+void*(.55+.103*sin(t*3+i+j)))*open)
                    shape(fin,hinge,span,6-j*.72,5,color(j+2),open)
                    local stone=hinge*F(-span*.5,0,2)*CFrame.Angles(.4+open,.6*open,pi/4)
                    shape(r.jewel[j],stone,8,8,7,color(j==2 and 5 or 7),open)
                end
            end
            local glint=origin*F(length*shine,0,8)*CFrame.Angles(0,0,.37)
            shape(r.glint,glint,9+heat*45+18*seat,16,1,color(5),.94*progress*sin(pi*shine))
        end
    end
end

local Frame={}
function Frame.new(parent)
    local pool,used={},0
    local artist={}
    function artist.box(name,cf,x,y,z,color,opacity,material,shadow)
        if opacity<=.002 then return end
        used+=1
        local p=pool[used]
        if not p then
            p=Instance.new("Part")
            p.Anchored=true
            p.CanCollide=false
            p.CanTouch=false
            p.CanQuery=false
            p.Transparency=1
            pool[used]=p
        end
        p.Name=name
        p.Size=V(math.max(.006,x),math.max(.006,y),math.max(.006,z))
        p.CFrame=artist.base*cf
        p.Color=if type(color)=="string" then H(color) else color
        p.Material=material or Enum.Material.SmoothPlastic
        p.Reflectance=material==Enum.Material.Metal and .19 or 0
        p.CastShadow=shadow==true
        p.Transparency=1-T.unit(opacity)
        if not p.Parent then p.Parent=parent end
    end
    function artist.line(name,a,b,width,color,alpha,mat)
        local d=(a-b).Magnitude
        if d<.005 then return end
        local up=math.abs((a-b).Y/d)>.995 and Vector3.xAxis or Vector3.yAxis
        artist.box(name,CFrame.lookAt((a+b)*.5,b,up),width,width,d,color,alpha,mat)
    end
    function artist.ring(name,cf,r,w,c,alpha,n,arc)
        if alpha<=.003 then return end
        for j=1,n do
            local angle=2*pi*j/n
            artist.box(name,cf*A(0,angle,0)*F(0,0,r),r*2*math.tan(pi/n)*(arc or .96),
                w,w,c,alpha,Enum.Material.Neon)
        end
    end
    local metal
    function artist.finish(p)
        for j=used+1,#pool do pool[j].Transparency=1 end
        used=0
        if p.stage>=4 then
            metal=metal or rails(parent,#p.clock.start)
            metal(artist.base*p.cf,p.size3,p.t,p.stage,p.gild or p.u,p.rails)
        end
    end
    return artist
end

function Frame.paper(draw,p)
    local s,cf=p.size3,p.cf
    local appear=T.ease((p.fold-.11)/.66)
    local dev=p.aperture and p.drop or T.ease(p.drop)
    local function plate(name,x,y,z,w,h,d,c,alpha,angle)
        draw.box(name,cf*F(x*s,y*s,z*s)*(angle or CFrame.identity),
            w*s,h*s,d*s,c,appear*alpha,nil,name=="Stock")
    end
    -- The reverse is charcoal with a double seam and a recessed foil mark.
    plate("Stock",0,0,0,3.47,4.19,.166,"DBD8D2",1)
    plate("Backing",0,0,-.093,3.42,4.14,.033,"282743",1)
    plate("Paper",0,0,.088,3.47,4.19,.034,"FFFDF4",1)
    for i=0,3 do
        local r=A(0,0,i*pi/2)
        local vertical=i%2==1
        local width,edge=vertical and 4.19 or 3.47,vertical and 1.736 or 2.096
        for _,sign in ipairs({-1,1}) do
            draw.box("Bevel",cf*r*F(0,edge*s,sign*.066*s)*A(-sign*.68,0,0),
                width*s,.063*s,.073*s,sign>0 and "FFFCEF" or "ACA9BF",appear)
        end
        draw.box("Seam",cf*r*F(0,(edge-.145)*s,-.117*s),(width-.26)*s,.032*s,.019*s,"B6CDD5",appear)
        plate("Foil",0,0,-.129-i*.005,.065,1.03,.024,"C9E6EC",1,A(0,0,i*pi/4))
    end
    plate("Photo well",0,.424,.117,3.24,3.09,.038,"484358",1)
    plate("Emulsion",0,.424,.142,3.17,3.015,.026,H("24375C"):Lerp(H("A6DAF5"),dev),1)
    plate("Horizon",0,-.68,.161,3.16,.797,.016,H("17284C"):Lerp(H("6D9CCD"),dev),1)
    for i=1,12 do
        local x=(i-6.5)*.258
        local h=.12+.08*((i*5)%4)+.04*math.abs(i-6.5)
        plate("Skyline",x,-.29+h*.5,.167,.256,h,.016,"83B6D7",dev*.91)
    end
    for _,x in ipairs({-1,1}) do
        for _,y in ipairs({-1,1}) do
            plate("Register",1.33*x,.424+1.39*y,.19,.28,.044,.026,"FCFFFF",dev)
            plate("Register",1.45*x,.424+1.28*y,.19,.044,.26,.026,"FCFFFF",dev)
        end
    end
    plate("Process",0,.42+1.47*(1-2*dev),.23,3.15,.048,.03,"F9F9D8",sin(pi*dev))
    -- Exposed film code, always the same length, no fabricated rarity.
    plate("Negative",0,-1.56,.116,2.77,.45,.041,"282940",1)
    for i=0,8 do
        local x=(i-4)*.295
        local d=i-8*(p.stage==1 and dev or p.u)
        plate("Cell",x,-1.56,.146,.243,.242,.027,H("556783"):Lerp(p.ink,.47+.51*math.exp(-d*d*.42)),1)
        for _,y in ipairs({-1,1}) do
            plate("Sprocket",x,-1.56+.17*y,.152,.091,.042,.024,"FFF1DB",1)
        end
    end
end
return Frame

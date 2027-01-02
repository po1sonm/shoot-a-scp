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
    local pieces={}
    local function part()
        local p=Instance.new("Part")
        p.Anchored=true
        p.Name="Rail"
        table.insert(pieces,p)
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
        if not frame then
            for _,piece in pieces do piece.Transparency=1 end
            return
        end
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
        if p.customStock then
            if metal then metal(nil) metal=nil end
        elseif p.stage>=4 then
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
-- Local-space fabrication plans. Cache the bevels, etching and inlays once
-- per exposure. Stock and the 3.17 x 3.015 emulsion are the existing print.
local finishes={}
Frame.finishes=finishes
local function plan(f,build,options)
    local parts={}
    local lit=options.flash and Enum.Material.Neon or Enum.Material.SmoothPlastic
    local alloy=Enum.Material.Metal
    local function add(name,axis,x,y,z,w,h,d,color,angle,mat,travel)
        local cf=axis*F(x,y,z)*A(0,0,angle or 0)
        table.insert(parts,{name=name,cf=cf,w=w,h=h,d=d,color=H(color),material=mat or alloy,travel=travel})
    end
    for i=0,3 do
        -- Local +Y points out from the edge. Leave the picture well clear.
        local side=i%2==1
        local axis=A(0,0,-i*pi/2)*F(0,side and 1.775 or 2.135,0)
        local len=side and 4.27 or 3.55
        local function bar(name,x,y,z,w,h,color,angle,bright,travel,depth)
            add(name,axis,x,y,z,w,h,depth or .026,color,angle,bright and lit or alloy,travel)
        end
        build(bar,len,i,f)
    end
    -- A stamped physical seal on the film strip, clear of the specimen.
    if f.geometry=="absolute" or f.geometry=="paradox" then
        local center=F(0,-1.56,.227)
        local function stamp(x,y,d,w,h,color,r,mat)
            add("Chronometer",center,x,y,d,w,h,.018,color,r,mat)
        end
        stamp(0,0,0,2.83,.5,f.body)
        for _,sign in {-1,1} do
            stamp(sign*.92,0,.02,.92,.026,f.ink,0,lit)
            for i=0,4 do stamp(sign*(.60+i*.154),-.096,.02,.024,.048+.014*i,f.accent) end
        end
        if f.geometry=="absolute" then
            stamp(0,0,.04,.57,.57,f.body,pi/4)
            for j=1,32 do
                local a=j*2*pi/32
                stamp(cos(a)*.333,sin(a)*.333,.065,.067,j%4==0 and .053 or .024,f.ink,a+pi/2,lit)
            end
            stamp(0,0,.08,.23,.23,f.accent,pi/4)
            stamp(0,0,.1,.132,.132,f.ink,pi/4,lit)
        else
            for _,s in {-1,1} do
                stamp(0,.177*s,.045,.36,.038,f.ink)
                stamp(0,0,.064,.043,.436,f.ink,s*.651,lit)
            end
        end
    end
    return parts
end

function finishes.steel(b,l,i,f)
    b("Plate",0,0,.12,l+.145,.21,f.body,0,false,nil,.14)
    b("Brushed band",0,0,.202,l,.126,"849AB0")
    b("Cold bevel",0,-.074,.211,l,.023,f.ink)
    b("Seam",l*.21,0,.224,.034,.186,"202C40",-.26)
    for _,s in {-1,1} do
        b("Rivet",s*(l*.5-.087),0,.237,.106,.106,"30465A",pi/4)
        b("Pin",s*(l*.5-.087),0,.254,.059,.059,f.ink,pi/4)
    end
    if i==0 or i==2 then
        for j=1,8 do b("Batch mark",-.34+j*.074,0,.235,j%3==0 and .052 or .022,.12,"172135",-.16) end
    end
end
function finishes.titanium(b,l,i,f)
    b("Core",0,0,.13,l+.16,.246,f.body,0,false,nil,.16)
    for _,s in {-1,1} do
        b("Flange",0,s*.081,.235,l,.044,s==1 and "52698B" or "AFC6DB")
        b("CNC shoulder",s*(l/2-.24),.03,.257,.47,.154,"78889E",-.19*s)
        b("Ion notch",s*(l/2-.28),.026,.281,.26,.055,f.ink,-.19*s,true)
        b("Recess",s*l*.22,0,.246,l*.27,.041,f.accent,0,true)
    end
    b("Coupler",0,.025,.27,.39,.189,"17273C",0,false,nil,.08)
    for j=-1,1 do b("Vent",j*.079,.021,.325,.043,.119,f.ink,-.32,true) end
end
function finishes.obsidian(b,l,i,f)
    b("Glass",0,.01,.14,l+.1,.205,f.body,0,false,nil,.15)
    for j=1,5 do
        local x=l*(j-3)/5
        local sense=(i+j)%2==0 and 1 or -1
        b("Splinter",x,.049,.223,l*.201,.153,sense>0 and "392747" or "21182D",sense*.127)
        b("Hot seam",x+.025,0,.25,.033,.2,sense>0 and f.accent or f.ink,.46*sense,true)
        b("Vein",x+.018*sense,.061,.266,.138,.022,"FF2745",sense*.38,true)
    end
    b("Flint",l/2,.055,.244,.25,.25,"3D2346",pi/4)
    b("Heart",l/2,.055,.269,.119,.119,f.ink,pi/4,true)
end
function finishes.antimatter(b,l,i,f)
    b("Void",0,.007,.13,l+.09,.19,f.body,0,false,nil,.14)
    local sign=i%2==0 and 1 or -1
    for j=1,3 do
        local x=l*(j-2)/3
        local d=.038*(j-1)*sign
        b("Offset field",x,d+.046,.208,l*.291,.111,"412566",.04*sign)
        b("Lightbreak",x,d+.071,.233,l*.264,.029,f.accent,.04*sign,true)
        b("Event edge",x-.06,-.061,.247,l*.233,.02,f.ink,0,true)
    end
    b("Hollow",l*.42,.10,.245,.242,.242,f.accent,pi/4,true)
    b("Absorber",l*.42,.10,.271,.194,.194,"090917",pi/4)
    b("Satellite",-l*.328,.167,.238,.385,.028,f.ink,0,true)
end
function finishes.paradox(b,l,i,f)
    local s=i<2 and 1 or -1
    b("Past",.091*s,.074*s,.106,l+.174,.122,"B89B61",0,false,nil,.132)
    b("Present",0,0,.199,l+.135,.16,f.body,0,false,nil,.099)
    b("Second outline",-.056*s,.126,.244,l+.035,.043,f.ink,0,true)
    b("Fold",l/2-.101,.05,.264,.441,.098,"C6A971",pi/4)
    b("Reflection",0,-.057,.267,l-.14,.027,f.accent,0,true)
    for j=-2,2 do b("Minute",j*.158,0,.265,.022,j==0 and .105 or .062,f.ink) end
    for _,sign in {-1,1} do
        b("Counterweight",sign*l*.278,.04,.291,.133,.133,sign==1 and f.ink or f.accent,pi/4,true,sign)
        b("Split time",sign*l*.278,.04,.319,.075,.075,f.body,pi/4,false,sign)
    end
end
function finishes.rift(b,l,i,f)
    b("Cut",0,-.052,.124,l,.066,f.accent,0,true)
    for j=1,4 do
        local sign=(i+j)%2==0 and 1 or -1
        local x=l*(j-2.5)/4
        local y=.07+.068*sign
        b("Disconnected",x,y,.153+sign*.046,l*.235,.194,f.body,sign*.041,false,nil,.159)
        b("Fault face",x,y,.281,l*.221,.083,sign>0 and "57245E" or "410F32",sign*.041)
        b("Fault line",x,y-.032,.304,l*.174,.028,sign>0 and f.accent or "DD64FF",sign*.082,true)
        b("Rupture",x-l*.116,y,.312,.045,.266,f.ink,sign*.36,true)
        b("Branch",x-l*.094,y+.05,.329,.15,.02,f.ink,-sign*.62,true)
    end
    b("Floating corner",l/2,.086,.291,.184,.184,f.accent,pi/4,true)
end
function finishes.absolute(b,l,i,f)
    b("Carbon casing",0,.027,.115,l+.257,.246,f.body,0,false,nil,.194)
    b("Contour",0,.124,.23,l+.25,.032,"839DB5")
    b("Hollow bevel",0,.052,.25,l+.107,.084,"20324B")
    b("Light well",0,.015,.27,l+.023,.067,"030713")
    b("White core",0,-.044,.283,l-.014,.041,f.ink,0,true)
    b("Mitre",l/2,.038,.305,.217,.217,"070C16",pi/4)
    b("Cut gem",l/2,.038,.32,.113,.113,f.ink,pi/4,true)
    local spectrum={"A391FF","6DD6FF","9FFDEC","FFDBB8","FFADDF"}
    for j,c in spectrum do b("Prism",.068*(j-3),.096,.284,.064,.037,c,0,true) end
end

function Frame.trim(draw,p,f,build,age,options)
    if not draw.trimParts then draw.trimParts=plan(f,build,options) end
    local s=p.size3
    for _,d in ipairs(draw.trimParts) do
        local cf=d.cf
        if d.travel and options.shake then cf*=F(.081*d.travel*sin(age*2.7),0,0) end
        draw.box(d.name,p.cf*(cf.Rotation+cf.Position*s),d.w*s,d.h*s,d.d*s,d.color,1,d.material)
    end
end

return Frame

-- Four extruded rails on the paper's own transform. 32 design pixels per stud.
-- Lighting baked into the cross-section stays legible without world reflections.
local T=require(script.Parent.CaptureTiming)
local V,F,H=Vector3.new,CFrame.new,Color3.fromHex
local pi,sin,cos=math.pi,math.sin,math.cos
local steel={"19223D","526784","CBEBFF","809FBA","F3FFFF","56769F","ACF4FF"}
local gold={"532438","A04511","FFF1A2","FFAB19","FFFFD7","FB670B","F94C36"}
local cosmic={"06051C","100921","A365FF","14102F","B6FFFF","322156","FF7DF3"}
local function part(view)
    local p=Instance.new("Part")
    p.Anchored=true
    p.CanCollide=false
    p.CanQuery=false
    p.CastShadow=false
    p.Material=Enum.Material.Metal
    p.Parent=view
    return p
end
local function shape(p,cf,x,y,z,color,alpha)
    if alpha<=.001 then p.Transparency=1 return end
    p.Size=V(math.max(x,.04),y,z)/32
    p.CFrame=cf.Rotation+cf.Position/32
    p.Color=color
    p.Transparency=1-T.unit(alpha)
end
-- offset across, z, width, depth, bevel tilt, material stop
local profile={
    {0,-5,22,6,0,1},{0,0,18,6,0,2},{6.8,4,5,3,-.56,3},
    {0,4,9,3,0,4},{-6.2,4.2,5,3,.56,5},{.7,5.7,2,1.4,0,6},
}
return function(K,card,max)
    local view=K.new(card,"ViewportFrame",-44,-44,440,512)
    view.Name="FrameMetal"
    view.ZIndex=0
    view.Ambient=H("C6D4EB")
    view.LightColor=H("FFF8EF")
    local camera=Instance.new("Camera",view)
    view.CurrentCamera=camera
    camera.FieldOfView=20
    camera.CFrame=F(0,0,8/math.tan(math.rad(10)))
    local rails={}
    for i=1,4 do
        local vertical=i%2==0
        local axis=CFrame.Angles(0,0,-(i-1)*pi/2)*F(0,vertical and 181 or 217,0)
        local rail={axis=axis,length=vertical and 434 or 362,layers={},plate=part(view),rivet=part(view),glint=part(view)}
        for j in ipairs(profile) do rail.layers[j]=part(view) end
        rail.slide,rail.catch,rail.slot=part(view),part(view),part(view)
        rail.etch={part(view),part(view),part(view)}
        if max>=5 then
            rail.fins={part(view),part(view),part(view)}
            rail.gild={}
            rail.burnish=part(view)
            for j in ipairs(profile) do rail.gild[j]=part(view) end
        end
        rails[i]=rail
    end
    return function(t,stage,u)
        view.Visible=stage>=4
        if not view.Visible then return end
        local build=stage==4 and u or 1
        view.LightDirection=V(.72*cos(4*t),-.48+.35*sin(t*4),-.91).Unit
        for i,r in ipairs(rails) do
            -- Each exact contact time is also an audio marker. The extrusion
            -- starts edge-on, rolls into its seat, then latches over the seam.
            local age=build*T.durations[4]
            local dt=age-T.locks[i]
            local duration=i==1 and T.locks[1] or i==4 and .36 or .29
            local progress=T.ease(1+dt/duration)
            local length=r.length*(.36+.64*progress)
            local inset=1-T.ease(1+dt/math.min(duration,.17))
            local seat=sin(pi*T.unit(dt/.16))^2
            local axis=r.axis*F(0,20*inset-2.8*seat,-28*inset)
                *CFrame.Angles((i%2==0 and 1 or -1)*1.34*inset,0,0)
            local origin=axis*F(-r.length*.5,0,0)
            local shine=(t*.86+i*.27)%1
            -- Heat climbs from the bottom corners up both sides, then seals the crown.
            local order=({.425,.19,0,.19})[i]
            local coat=stage==5 and T.ease((u-order)/(i%2==0 and .34 or .25)) or stage>5 and 1 or 0
            local melt=T.ease((coat-.82)/.18)
            local heat=math.max(0,sin(pi*coat))
            local void=stage==6 and T.ease((u-.23-.039*i)/.283) or 0
            local impact=stage==6 and sin(pi*T.unit((u-.70)/.18))^2 or 0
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
                    coldLength>.03 and T.unit(progress*5) or 0)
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
            if r.fins then
                local edge=origin*F(length*(i==2 and 1-coat or coat),0,8.35)*CFrame.Angles(0,0,-.17)
                shape(r.burnish,edge,5+29*heat,20,1.3,H("FFF4A2"),heat^.5)
                for j,fin in ipairs(r.fins) do
                    local open=T.ease((melt-j*.061)/.775)
                    local span=(48-9*j)*open*(1-.35*void+.22*impact)
                    local hinge=endPoint*F(-12-span*.5,5+j*3,1)
                        *CFrame.Angles(0,0,(.59-j*.07+void*(.55+.103*sin(t*3+i+j)))*open)
                    shape(fin,hinge,span,6-j*.72,5,color(j+2),open)
                end
            end
            local glint=origin*F(length*shine,0,8)*CFrame.Angles(0,0,.37)
            shape(r.glint,glint,9+heat*45+18*seat,16,1,color(5),.94*progress*sin(pi*shine))
        end
    end
end

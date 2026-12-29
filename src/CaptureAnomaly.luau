-- The iris in the dark. All geometry lives behind the print in one GUI subtree.
local T=require(script.Parent.CaptureTiming)
local pi,cos,sin=math.pi,math.cos,math.sin
local U,H=UDim2.fromOffset,Color3.fromHex

return function(K,parent,tile,place)
    local sky=K.new(parent,"Frame",0,0,0,0)
    sky.Visible=false
    local shafts,orbits,embers,wings={},{},{},{}
    for i=1,10 do
        local p=tile(K,sky,i%2==0 and "725BFF" or "6DFBFF")
        local g=Instance.new("UIGradient",p)
        g.Rotation=90
        g.Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.47,.02),NumberSequenceKeypoint.new(1,1)})
        shafts[i]=p
    end
    -- A single, faceted aperture emerging above two articulated banks of shutters.
    local mask=tile(K,sky,"07061A")
    for _,side in ipairs({-1,1}) do
        for i=1,5 do
            local edge=tile(K,sky,"785BD9")
            local blade=tile(K,sky,i%2==0 and "15112D" or "0C0921")
            local slit=tile(K,sky,i%2==0 and "B978FF" or "8EEDFF")
            table.insert(wings,{side,i,edge,blade,slit})
        end
    end
    local iris={}
    for i,color in ipairs({"574AAA","17102C","F979FF","FFF6FE","140C29"}) do
        local p=tile(K,sky,color)
        if i<5 then K.round(p,160) end
        iris[i]=p
    end
    for i=1,2 do
        local ring={}
        for j=1,32 do
            ring[j]=tile(K,sky,j%4==0 and "FFF8FF" or i==1 and "876AFF" or "70EAFF")
        end
        orbits[i]=ring
    end
    for i=1,38 do
        embers[i]=tile(K,sky,({"DA70FF","5186FF","90F9FF","FAFBFF"})[i%4+1])
    end
    return function(t,u,burst,flash)
        sky.Visible=true
        local dusk=T.ease(u/.25)
        local pull=T.ease((u-.22)/.48)
        local snap=T.ease((u-.715)/.128)
        local after=T.ease((u-.84)/.16)
        local presence=dusk*(1-T.ease((u-.695)/.145))
        local y=-123-100*presence+9*cos(t*3)
        place(mask,0,y+93,480,256,0,presence)
        for _,w in ipairs(wings) do
            local side,i=w[1],w[2]
            local tilt=side*(-42+10*i-16*presence+26*pull)
            local x=side*(196+i*59+65*(1-presence)-78*pull)
            local z=y+20+i*i*7+sin(t*3+i*.72)*21
            place(w[3],x,z-5,102,382-i*25,tilt,.75*presence)
            place(w[4],x,z,102,382-i*25,tilt,presence)
            place(w[5],x,z-41,7,82-i*6,tilt,presence*(.41+.38*sin(i-t*4)))
        end
        local aperture=T.ease((u-.18)/.21)*(1-T.ease((u-.62)/.12))
        for i,p in ipairs(iris) do
            local diameter=({254,241,158,105,42})[i]
            place(p,0,y,diameter,((i==5 and 76 or diameter*.55)*aperture)+3,0,presence)
        end
        for i,b in ipairs(shafts) do
            local x=(i%2==0 and 1 or -1)*(176+math.floor((i-1)/2)*69)
            local sway=sin(i*3+t*2.7)
            local energy=.11+.22*pull+burst*(flash and .62 or .25)-.19*after
            place(b,x*(1-.38*pull+.48*snap),sway*62,4+i%3*9+burst*11,1020,
                12*sway*(1-pull),energy*dusk)
        end
        for i,ring in ipairs(orbits) do
            local hand=i==1 and 1 or -1
            local tilt=hand*(.37+.079*sin(t*3))
            local r=(302+i*43)*(.65+.35*dusk-.52*pull+.58*snap+.28*burst)
            local k=.49-.19*pull+.17*snap
            for j,b in ipairs(ring) do
                local a=pi*j/16+hand*(t*.59+pull*2.64+snap*1.17)
                local x,y=r*cos(a),r*k*sin(a)
                local rot=tilt+math.atan2(k*cos(a),-sin(a))
                local w=r*.186*math.sqrt(sin(a)^2+(k*cos(a))^2)
                place(b,x*cos(tilt)-y*sin(tilt),x*sin(tilt)+y*cos(tilt),
                    w,2.4+1.85*(1+sin(a)),math.deg(rot),(.57+.36*sin(a))*dusk*(1-.38*after))
            end
        end
        for j,p in ipairs(embers) do
            local a=j*2.39996+t*.61+pull*(3.25+j%5*.53)+snap*2
            local lane=(t*.21+j*.618)%1
            local r=(265+239*lane)*(1-.83*pull+.84*snap)+burst*174
            local w=(4+j%5)*sin(pi*lane)
            place(p,r*cos(a),r*sin(a)*.78,w,w*(1.72+6*burst),math.deg(a)+90,dusk)
        end
    end
end

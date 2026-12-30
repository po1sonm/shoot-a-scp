-- The iris in the dark. All geometry lives behind the print in one GUI subtree.
local T=require(script.Parent.CaptureTiming)
local pi,cos,sin=math.pi,math.cos,math.sin
local U,H=UDim2.fromOffset,Color3.fromHex

-- Star trails are projected around the moving exposure centre. Deflection
-- increases at small radii. During the recoil the same paths flare outward.
local function gravity(K,parent,tile,place)
    local stars,blades,shards={},{},{}
    for i=1,38 do
        stars[i]=tile(K,parent,({"9A81FA","B2E5FF","FA8BE9","FFFFFF"})[i%4+1])
    end
    for i=1,14 do
        local face=tile(K,parent,i%2==0 and "23104A" or "11102B")
        local edge=tile(K,parent,i%2==0 and "AF53FF" or "3EDEFF")
        blades[i]={face,edge}
    end
    for i=1,9 do
        local body=tile(K,parent,i%2==0 and "5620AA" or "364CC5")
        local side=tile(K,parent,i%2==0 and "A96AFF" or "72DAFF")
        local tip=tile(K,parent,"FFF6FF")
        shards[i]={body,side,tip}
    end
    return function(t,u,pose,dusk,pull,snap,pulse,flash)
        local mass=pull*(1-snap)
        local fade=dusk*(1-T.ease((u-.865)/.135))
        local x,y=pose.x,pose.y-6
        local flare=flash and 1 or .42
        for i,p in ipairs(stars) do
            local lane=(i*.618034+t*.144)%1
            local phase=i*2.399963+t*.22
            local function lens(k)
                local seed=lane+k*(.013+.091*mass+.105*pulse)
                local r=191+535*seed
                local bend=mass*(275/r)^1.42
                local a=phase+bend*3.47+snap
                local dist=r*(1-.64*mass+.69*pulse)
                return x+1.32*dist*cos(a),y+.86*dist*sin(a)+31*mass*cos(2*a)
            end
            local ax,ay=lens(0)
            local bx,by=lens(1)
            local dx,dy=bx-ax,by-ay
            place(p,(ax+bx)/2,(ay+by)/2,math.sqrt(dx*dx+dy*dy),1+(i%3)+2*pulse,
                math.deg(math.atan2(dy,dx)),fade*sin(pi*lane)*(.54+.4*mass))
        end
        local open=T.ease((u-.27)/.25)*(1-T.ease((u-.79)/.14))
        for i,pair in ipairs(blades) do
            local a=2*pi*i/14-t*.27-2.85*pull-1.42*snap
            local r=392-204*mass+108*pulse
            local phi=math.deg(a)+56+24*mass
            local px,py=x+cos(a)*r,y+sin(a)*r
            place(pair[1],px,py,.57*r,44+55*mass,phi,.9*open)
            place(pair[2],px-cos(a)*32,py-sin(a)*32,.48*r,6+6*pulse,phi,
                (.57+.33*mass)*open*flare)
        end
        -- The fragments start as a ring of cold prisms. Their facets light
        -- in sequence as the orbit collapses, then shoot past the edges.
        for i,parts in ipairs(shards) do
            local a=pi*2*i/9+t*.52+pull*3.15+1.63*snap
            local z=1/(1-.36*sin(a))
            local r=z*(372-203*mass+197*snap)
            local px=x+r*cos(a)
            local py=y+r*.71*sin(a)+px*.17
            local angle=a+.63+mass
            local w=z*(16+5*(i%3))*(1+.43*pulse)
            local alpha=fade*(.51+.27*z)
            local degrees=math.deg(angle)
            place(parts[1],px,py,w*1.52,w*.92,degrees,alpha)
            place(parts[2],px-w*.21*sin(angle),py+w*.21*cos(angle),w*1.49,w*.4,degrees,alpha)
            place(parts[3],px+w*.62*cos(angle),py+w*.62*sin(angle),w*.56,w*.56,degrees+45,
                alpha*(.66+.29*cos(i*4-t*5)))
        end
    end
end

return function(K,parent,tile,place)
    local sky=K.new(parent,"Frame",0,0,0,0)
    sky.Visible=false
    local warp=gravity(K,sky,tile,place)
    local shafts,orbits,embers,wings={},{},{},{}
    local column={}
    for i,c in ipairs({"763CEC","37D8FF","FFF9FA"}) do
        column[i]=tile(K,sky,c)
    end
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
    return function(t,u,burst,flash,pose)
        sky.Visible=true
        local dusk=T.ease(u/.25)
        local pull=T.ease((u-.22)/.48)
        local snap=T.ease((u-.715)/.128)
        local after=T.ease((u-.84)/.16)
        warp(t,u,pose,dusk,pull,snap,burst,flash)
        local presence=dusk*(1-T.ease((u-.695)/.145))
        local y=-103-84*presence+7*cos(t*3)
        -- A single contraction rather than a repeating strobe. The filament
        -- terminates at the white print under the UI, never across its image.
        local collapse=T.ease((u-.61)/.132)*(1-T.ease((u-.752)/.117))
        local target=pose.y-6
        for i,p in ipairs(column) do
            local dx,dy=pose.x,target-y
            local length=math.sqrt(dx*dx+dy*dy)
            local w=({103,44,12})[i]
            place(p,dx*.5,y+dy*.5,length,w*collapse,math.deg(math.atan2(dy,dx)),
                collapse*(flash and 1 or .49)*(.15+.255*i))
        end
        place(mask,0,y+142,448,182,0,presence)
        for _,w in ipairs(wings) do
            local side,i=w[1],w[2]
            local tilt=side*(-42+10*i-16*presence+26*pull)
            local x=side*(196+i*59+65*(1-presence)-78*pull)
            local z=y+20+i*i*7+sin(t*3+i*.72)*21
            place(w[3],x,z-5,102,382-i*25,tilt,.75*presence)
            place(w[4],x,z,102,382-i*25,tilt,presence)
            place(w[5],x,z-41,7,82-i*6,tilt,presence*(.41+.38*sin(i-t*4)))
        end
        local aperture=T.ease((u-.16)/.22)*(1-T.ease((u-.636)/.117))
        for i,p in ipairs(iris) do
            local diameter=({254,241,158,105,42})[i]
            local track=i>=4 and pose.x*.38 or 0
            place(p,track,y,diameter,((i==5 and 76 or diameter*.55)*aperture)+3,0,presence)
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

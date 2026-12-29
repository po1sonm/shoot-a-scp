return function(W,C)
local V,CF=Vector3.new,CFrame.new
local function group(p,n)
    local m=Instance.new("Model") m.Name=n m.Parent=p return m
end
local world=group(W,"Patrol")
local map=group(world,"Landscape")
local function part(p,n,x,y,z,w,h,d,col,solid,glow)
    local b=Instance.new("Part")
    b.Name=n b.Size=V(w,h,d) b.CFrame=CF(x,y,z)
    b.Anchored=true b.CanCollide=solid==true b.CanTouch=false b.CanQuery=solid==true
    b.Color=Color3.fromHex(col)
    b.Material=if glow then Enum.Material.Neon else Enum.Material.Plastic
    if not glow then b.TopSurface=Enum.SurfaceType.Studs b.FrontSurface=Enum.SurfaceType.Studs
        b.LeftSurface=Enum.SurfaceType.Studs b.RightSurface=Enum.SurfaceType.Studs b.BackSurface=Enum.SurfaceType.Studs end
    b.Parent=p return b
end
local function floor(z0,z1,x0,x1,a,b,y)
    part(map,"Foundation",(x0+x1)/2,y-1,(z0+z1)/2,x1-x0,1.9,z1-z0,a,true)
    for x=x0,x1-1,6 do for z=z0,z1-1,6 do
        part(map,"Tile",x+3,y-.05,z+3,6,.1,6,if ((x-x0+z-z0)/6)%2==0 then a else b)
    end end
end
local function tree(x,y,z,s,k)
    local l=({"56D418","FF61BC","FFB624","00CDA2"})[k]
    local h=({"9BED12","FF95D6","FFE23D","56EBBA"})[k]
    local t=group(map,"Canopy")
    part(t,"Wood",x,y+3*s,z,1.45*s,6*s,1.45*s,if k==2 then "FFF4EE" else "A55429")
    for j=-1,1 do
        local b=part(t,"Branch",x+j*1.1*s,y+4.8*s,z,1*s,3.6*s,1*s,"AB5527")
        b.CFrame*=CFrame.Angles(0,0,-j*.72)
        part(t,"Leaf",x+j*2.3*s,y+(7-math.abs(j))*s,z,4*s,2.5*s,5.5*s,l)
        part(t,"Leaf",x+j*2.3*s,y+(8.6-math.abs(j))*s,z,3.3*s,1*s,4*s,h)
    end
end
local function portal(side,z,col)
    local m=group(map,"Portal")
    for i=0,2 do
        local w=14-i*3
        local h=({10,2,1.5})[i+1]
        local y=({5,11,12.75})[i+1]
        part(m,"Rim",side*47.55,y,z,1.2,h,w,col)
        part(m,"Void",side*46.9,y-.45,z,.3,h+.1,w-2.5,"181032")
    end
    part(m,"Gate",side*46.65,.15,z,2,.3,11,col,false,true)
    for j=-2,2 do
        part(m,"Pulse",side*46.45,5+j*1.4,z,0.22,.21,8-math.abs(j)*1.6,col,false,true)
    end
    for _,k in {-1,1} do
        part(m,"Column",side*46.6,5,z+6*k,2,11,1.4,"30335C")
        part(m,"Glow",side*45.5,5,z+6*k,.3,9,.45,col,false,true)
    end
    part(m,"Key",side*46.75,13.6,z,.5,1.6,1.6,"FFFFFF",false,true).CFrame*=CFrame.Angles(.78,0,0)
end
local function wall(x,y,z,i,side,zid)
    local green=if zid==1 then {"55CB10","70E50E","8AF116"} else {"FF9A19","FFB72E","FFD42E"}
    local brown=if zid==1 then "9C6044" else "BB5435"
    part(map,"Cliff",x,y+12,z,12,26,12,brown,true)
    for k=-1,1 do
        local h=8+((i*7+k*5)%9)
        part(map,"Turf",x-side*.3,y+31-h/2,z+4*k,12.8,h,4,green[(i+k)%3+1],true)
    end
    local dy=(i%3)*2
    part(map,"Terrace",x+4*side,y+32+dy/2,z,14,2+dy,12,green[2],true)
    if i%2==0 then tree(x,y+33+dy,z,1+(i%5)*.11,if zid==1 then (i%6==0 and 2 or 1) else (i%4==0 and 3 or 4)) end
end
floor(0,84,-108,108,"58DA1F","6EEB26",6)
part(map,"Rear",0,19,90,228,30,12,"975D43",true)
for i=-9,8 do
    local x=i*12+6
    part(map,"Crest",x,34,89,12,10+math.abs(i%4)*2,13,"74DE1A",true)
    if i%2==0 then tree(x,39+i%4,90,1.6,1) end
end
for _,s in {-1,1} do
    for j=0,6 do wall(114*s,6,j*12+6,j,s,1) end
    for j=0,4 do
        local x=s*(54+j*12)
        part(map,"Return",x,18,-6,12,32,12,"985C47",true)
        part(map,"Edge",x,32,-5,12,12+j%3*3,11,"79DC20",true)
    end
end
part(map,"Launch",0,6.9,3,96,2,6,"FFA923",true)
part(map,"Strip",0,7.96,6,96,.16,.34,"FFF8AE",false,true)
part(map,"PhotoRail",0,12,0,96,28,.4,"FFFFFF",true).Transparency=1
for step=1,4 do part(map,"Step",0,6.05+step*.19,10.5-step,96,step*.38,1,step%2==0 and "FFC52D" or "FF9216",true) end
for x=-42,42,12 do for _,s in {-1,1} do
    part(map,"Arrow",x+s*.87,7.96,3,.72,.1,2.8,"FFFFFF",false,true).CFrame*=CFrame.Angles(0,s*.75,0)
end end
for _,side in {-1,1} do
    for j=1,18 do tree(53*side,31,-j*23,1+(j%3)*.35,j%3==1 and 2 or 1) end
end
for i,zdef in ipairs(C.zones) do
    local start=(i-1)*C.length
    floor(-start-C.length,-start,-48,48,zdef[3],if i==1 then "91F11C" else "FFDC36",0)
    for _,s in {-1,1} do
        for j=0,C.length/12-1 do wall(54*s,0,-start-j*12-6,j,s,i) end
        for j=0,3 do
            local z=-start-27-j*54
            portal(s,z,if i==1 then "55CAFF" else "FFE884")
            local x=s*(34+j%2*4)
            tree(x,0,z-19,1.15,if i==1 then 1+j%2 else 3+j%2)
            for k=1,3 do
                local a=x-s*(k*2+1)
                part(map,"Stem",a,.85,z-17-k,1,1.7,1,"FFFADE")
                part(map,"Cap",a,1.95,z-17-k,2.6,.9,2.6,if i==1 then "FF3759" else "1FC6ED")
                part(map,"Dot",a,2.55,z-17-k,1.3,.4,1.3,"FFFEF5")
            end
        end
    end
    part(map,"Zone"..i,0,.11,-start-.8,96,.2,1.6,if i==1 then "B2FF33" else "FFF185",false,true)
end
part(map,"End",0,14,-#C.zones*C.length-6,120,32,12,"FF9B29",true)
local pens=group(world,"Pens")
for i=1,C.seats do
    local x=(i-3.5)*34
    local p=group(pens,"Pen"..i)
    part(p,"Pad",x,6.045,65,30,.12,26,"62E846")
    for _,s in {-1,1} do
        for k=0,4 do part(p,"Post",x+s*15,7.8,52+6.5*k,.85,3.6,.85,"AB6533",true) end
        for _,h in {7,8.45} do
            part(p,"Rail",x+s*15,h,65,.55,.56,26,"FFCA78",true)
            part(p,"Rail",x+s*9.5,h,52,11,.56,.55,"FFCA78",true)
        end
        part(p,"Post",x+s*4,7.8,52,.85,3.6,.85,"B2733A",true)
        part(p,"Stake",x+s*9.5,8,50.8,.8,4,.8,"92441B",true)
        part(p,s==-1 and "DummySign" or "PenSign",x+s*9.5,9.4,50.2,9.3,4.8,.7,"975323",true)
    end
    for _,h in {7,8.45} do part(p,"Rail",x,h,78,30,.56,.58,"FFD37B",true) end
    part(p,"Owner",x,13,64,1,1,1,"FFFFFF").Transparency=1
    part(p,"Base",x-9,6.45,41,4.6,.9,4.6,"534765",true)
    for j=1,16 do local a=j*math.pi/8
        part(p,"Halo",x-9+math.sin(a)*3.8,6.12,41+math.cos(a)*3.8,1.06,.12,.26,"FFF4AD",false,true).CFrame*=CFrame.Angles(0,a,0)
    end
end
-- Pop-up camera kiosk
local booth=group(world,"Kiosk")
part(booth,"Desk",-58,8,13,17,4,6,"FFAF24",true)
part(booth,"Counter",-58,10.2,13,18,.55,6.6,"FFEE9B",true)
for _,s in {-1,1} do part(booth,"Pillar",-58+s*7,13,11,.85,12,.85,"B26737",true) end
for j=-4,4 do
    local c=j%2==0 and "FF3655" or "FFFAED"
    part(booth,"Awning",-58+j*2.3,18,13,2.3,.6,9,c).CFrame*=CFrame.Angles(.15,0,0)
    part(booth,"Frill",-58+j*2.3,16.85,17.4,2.3,1.6,.6,c)
end
part(booth,"Shop",-58,12,16,1,1,1,"FFFFFF").Transparency=1
local npc=group(world,"Scout")
part(npc,"Stand",42,6.25,11,7,.5,7,"FFBF24",true)
part(npc,"Coat",42,9.7,11,2.6,2.9,1.7,"222245",true)
part(npc,"Hunter",42,12,11,2,2,2,"FFD791")
for _,s in {-1,1} do
    part(npc,"Boot",42+s*.7,7.6,11,1.16,2.2,1.45,"283155")
    part(npc,"Arm",42+s*1.75,9.6,11,.9,2.5,1.3,"38305D").CFrame*=CFrame.Angles(0,0,s*.2)
    part(npc,"Eye",42+s*.43,12,12,.55,.47,.2,"121329")
    part(npc,"Glint",42+s*.43,12.09,12.12,.18,.15,.07,"FFFFFF")
end
part(npc,"Scarf",42,10.95,11,2.72,.58,2.1,"FF5334")
part(npc,"Hat",42,13,11,3.4,.38,3.4,"F39A14")
part(npc,"Crown",42,13.5,11,2.3,.8,2.3,"FFC32C")
part(npc,"Badge",42,13.48,12.2,.56,.56,.25,"FFFCAB",false,true)
for _,s in {-1,1} do for j=1,3 do tree(s*(72+10*j),6,8+(j%2)*9,1.6,j==2 and 2 or 1) end end
for _,p in pens:GetChildren() do
    local x=p.Pad.CFrame.Position.X
    for _,side in {-1,1} do
        local xx=x+side*9.5
        part(p,"Trim",xx,12,50.2,10.2,.55,1.15,"FFCD4A")
        for _,s in {-1,1} do
            part(p,"Bolt",xx+s*4,11,49.77,.34,.34,.22,"FFE697")
            part(p,"Cap",x+s*15,9.8,side==1 and 52 or 78,1.24,.5,1.24,"FFDD77")
        end
    end
    for i=1,5 do part(p,"Path",x,6.06,39+i*2.35,6.5,.12,2,i%2==0 and "FFE2A7" or "FFCB84") end
end
for _,s in {-1,1} do
    part(booth,"Lamp",-58+s*7,15.3,16,1.4,1.4,1.4,"FFFF9B",false,true)
    part(booth,"Brace",-58+s*6,8,16.2,.8,4,.65,"D57229")
end
part(booth,"LensBox",-58,20.2,13,8,4.6,3,"272C52")
part(booth,"LensTop",-58,22.9,13,3,1,2,"FFBE14")
for i,c in {"F4F7FF","222447","19CFFF","1458AC"} do
    local b=part(booth,"Lens",-58,20.2,14.4+i*.42,.55,5-i*.85,5-i*.85,c)
    b.Shape=Enum.PartType.Cylinder b.CFrame*=CFrame.Angles(0,math.pi/2,0)
end
part(booth,"Glint",-58.45,20.6,16.5,.55,.55,.25,"FFFFFF",false,true)
for i=1,3 do part(booth,"Doormat",-58,6.08,17+i*1.4,12,.15,1.4,i==2 and "FFF2AE" or "FF5146") end
return world
end

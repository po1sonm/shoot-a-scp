-- Sector 03. Local +Z points into a recess, +Y is world height.
local r=require("@lune/roblox")
local I,V,F,A,H=r.Instance.new,r.Vector3.new,r.CFrame.new,r.CFrame.Angles,r.Color3.fromHex
local E=r.Enum
local function model(parent,name)
    local m=I("Model") m.Name=name m.Parent=parent return m
end
local function part(parent,name,cf,x,y,z,color,mat)
    local p=I("Part")
    p.Name=name p.Size=V(x,y,z) p.CFrame=cf p.Color=H(color)
    p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
    p.TopSurface=E.SurfaceType.Smooth p.BottomSurface=E.SurfaceType.Smooth
    p.Material=E.Material[mat or "SmoothPlastic"] p.Parent=parent
    return p
end
local ink,edge,white,cold="252933","454C57","DBDEE3","EDF7FF"
local function lamp(p,range)
    local l=I("PointLight") l.Range=range l.Brightness=.84 l.Color=p.Color l.Shadows=false l.Parent=p
end
local function label(p,text)
    local g=I("SurfaceGui") g.Name="BioSign" g.Face=E.NormalId.Front
    g.CanvasSize=r.Vector2.new(180*p.Size.X/p.Size.Y,180) g.LightInfluence=.24 g.Parent=p
    local t=I("TextLabel") t.BackgroundTransparency=1 t.Size=r.UDim2.fromScale(1,1)
    t.Text=text t.TextColor3=H(cold) t.TextScaled=true t.Parent=g
end
local function sample(parent,cf,index)
    local m=model(parent,"Capsule"..index)
    local tint=({"94E5DF","C4B4F7","D5E9BA"})[index%3+1]
    local function ring(y,h,d,color,mat)
        local p=part(m,"Ring",cf*F(0,y,0)*A(0,0,math.pi/2),h,d,d,color,mat)
        p.Shape=E.PartType.Cylinder return p
    end
    for _,y in {3,20} do
        ring(y,2.4,9.3,ink)
        ring(y,.84,9.48,edge)
    end
    for _,y in {4.38,18.62} do ring(y,.36,8.35,tint,"Neon") end
    local glass=ring(11.5,13.88,8.64,"ADDDE7","Glass")
    glass.Name="Vessel" glass.Transparency=.73
    local function orb(x,y,z,size)
        local p=part(m,"Culture",cf*F(x,y,z),size,size*1.17,size,tint)
        p.Shape=E.PartType.Ball
    end
    if index%2==0 then
        for i=0,10 do
            local a=i*1.19
            orb(math.cos(a)*1.13,7+i*.89,math.sin(a)*1.13,2.2+.65*math.sin(i*.35))
        end
    else
        local function grow(x,y,a,l,depth)
            local dx,dy=-math.sin(a)*l,math.cos(a)*l
            local d=.16+.096*depth
            part(m,"Branch",cf*F(x+dx/2,y+dy/2,0)*A(0,0,a),d,l+.12,d,tint)
            if depth==0 then orb(x+dx,y+dy,0,.62) return end
            for _,s in {-1,1} do grow(x+dx,y+dy,a*.44+s*.55,l*.63,depth-1) end
        end
        grow(0,4.55,0,4.95,3)
    end
    for i=1,6 do orb(math.sin(i*3.7)*2.7,6+i*1.72,-2,.12+i*.026) end
    local t=cf*F(0,2.9,-4.95)*A(.38,0,0)
    part(m,"Console",t,4,2.54,.48,edge)
    part(m,"Display",t*F(0,0,-.26),3.7,2.18,.06,"183639")
    for j=0,3 do part(m,"Trace",t*F(.46,.61-j*.36,-.31),1.96-j*.23,.11,.06,tint,"Neon") end
    part(m,"Sensor",t*F(-1.07,0,-.31),.82,.82,.06,tint,"Neon").Shape=E.PartType.Ball
end
return function(w)
    assert(not w:FindFirstChild("SectorThree"))
    local old=w.SectorTwo
    local lab=model(w,"SectorThree")
    lab:SetAttribute("SectorId",3)
    local delta=V(0,0,-216)
    local function shift(p) p.CFrame+=delta end
    local function copy(o,parent)
        local c=o:Clone()
        if c:IsA("BasePart") then shift(c) end
        for _,p in c:GetDescendants() do if p:IsA("BasePart") then shift(p) end end
        c.Parent=parent return c
    end
    assert(w.End.CFrame.Z==-438)
    shift(w.End)
    local rear=old.EndFacing
    rear.Parent=lab
    for _,p in rear:GetChildren() do
        shift(p)
        if p.Name=="Facing" then p.Color=H(white) end
        if p.Name=="Lamp" then p.Color=H(cold) for _,l in p:GetChildren() do if l:IsA("PointLight") then l.Color=H(cold) end end end
    end
    label(part(rear,"Header",F(0,27,-648.25),62,8,.6,ink),"SCP   /   SECTOR 03")
    rear.Header.CFrame*=A(0,math.pi,0)
    local ports=model(lab,"Portals")
    for _,p in w:GetChildren() do
        if p.Name=="Foundation" and p.CFrame.Z==-324 then copy(p,lab)
        elseif p.Name=="Portal" and p.Gate.CFrame.Z< -216 then copy(p,ports) end
    end
    local floor=model(lab,"Deck")
    part(floor,"Bed",F(0,-.038,-540),120,.02,216,ink)
    for _,s in {-1,1} do
        part(floor,"Inset",F(s*54,-.015,-540),12,.03,216,edge)
    end
    for x=-42,42,12 do for z=-642,-438,12 do
        part(floor,"Ceramic",F(x,-.015,z),11.95,.03,11.95,"515763","Concrete")
    end end
    for _,s in {-1,1} do
        local side=model(lab,s<0 and "West" or "East")
        copy(old[side.Name].Boundary,side)
        local function at(d) return F(s*48,0,-d)*A(0,s*math.pi/2,0) end
        for i=0,3 do
            local depth=459+i*54
            local bay=model(side,"Suite"..i)
            local cf=at(depth)
            local function box(n,x,y,z,a,b,c,k,mat) return part(bay,n,cf*F(x,y,z),a,b,c,k,mat) end
            box("Liner",0,20.48,12.5,54,40.96,1,ink)
            box("Crown",0,40.08,6.1,54,1.76,12.2,ink)
            box("Rail",0,23.8,6.12,54,1.12,12,ink)
            for x=-22.5,22.5,9 do for y=0,1 do
                box("Enamel",x,28.08+y*7.42,.97,8.94,7.36,1.06,white)
            end end
            box("UpperBacking",0,31.78,1.92,54,14.84,.84,edge)
            box("Hood",0,19.12,2.18,22.08,8.24,2.2,white)
            box("InnerWall",0,11.62,4.55,22.08,23.24,1,ink)
            for _,q in {-1,1} do
                box("JambPanel",q*8.39,7.5,2.06,5.28,15,2.55,white)
                box("Reveal",q*7.13,7.5,1.28,.72,15,.88,ink)
                box("Plinth",q*8.4,.51,1.18,5.28,1.02,1.4,edge)
                local x=q*12.7
                box("Pier",x,19.59,6.15,3.32,39.18,11.86,ink)
                box("PierFace",x,20,1.03,2.75,37.35,2.06,edge)
                box("Head",x,40.48,5.95,3.62,2.56,11.9,edge)
                box("Skirt",q*20.68,.9,6.1,12.64,1.8,12,edge)
                box("LightCase",q*20.68,22.96,2,10,.56,2,edge)
                lamp(box("Light",q*20.68,22.6,2,9,.16,1.36,cold,"Neon"),16)
                sample(bay,cf*F(q*20.64,0,6.34),i*2+(q==s and 1 or 2))
            end
            label(box("Tag",0,19.03,.86,13,2.7,.48,ink),"BIO  /  03-"..(i+1+(s>0 and 4 or 0)))
        end
        local joint=model(side,"Transition")
        part(joint,"Post",at(433.65)*F(0,20.48,6.18),4.3,40.96,11.64,ink)
        part(joint,"Trim",at(433.65)*F(0,20.48,.25),3.63,39.8,.24,edge)
        part(joint,"Beacon",at(433.65)*F(0,12,.075),3,.48,.15,cold,"Neon")
    end
    require("./lab-doors")(lab)
    return lab
end

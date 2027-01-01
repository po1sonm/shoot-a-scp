-- Build time only. Local X runs along the wall, +Z into the service pocket.
local r=require("@lune/roblox")
local I,V,F,A,H=r.Instance.new,r.Vector3.new,r.CFrame.new,r.CFrame.Angles,r.Color3.fromHex
local E,U=r.Enum,r.UDim2.fromScale
local ink,frame,steel,silver,ochre,stone,amber="19191D","2D2D32","45454B","82817F","BC831F","BFBDB9","FFBC50"
local function group(parent,n)
    local m=I("Model") m.Name=n m.Parent=parent return m
end
local function part(parent,n,cf,w,h,d,color,mat)
    local p=I("Part")
    p.Name=n p.CFrame=cf p.Size=V(w,h,d) p.Color=H(color)
    p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
    p.TopSurface=E.SurfaceType.Smooth p.BottomSurface=E.SurfaceType.Smooth
    p.Material=E.Material[mat or "SmoothPlastic"] p.Parent=parent return p
end
local function canvas(p,n,top)
    local g=I("SurfaceGui") g.Name=n g.Face=top and E.NormalId.Top or E.NormalId.Front
    g.CanvasSize=r.Vector2.new(p.Size.X*42,(top and p.Size.Z or p.Size.Y)*42)
    g.LightInfluence=.42 g.MaxDistance=250 g.Parent=p return g
end
local function mark(p,str,c)
    local t=I("TextLabel") t.BackgroundTransparency=1 t.Size=U(.93,.86) t.Position=U(.035,.07)
    t.Text=str t.TextColor3=H(c) t.TextScaled=true t.Parent=canvas(p,"BioSign")
end
local function stripe(p,top)
    local g=canvas(p,"Chevron",top)
    local a,b=g.CanvasSize.X,g.CanvasSize.Y
    local horizontal=a>b
    local count=math.max(1,math.round(math.max(a,b)/math.min(a,b)*.52))
    local crop=I("Frame") crop.Size=U(1,1) crop.BackgroundTransparency=1 crop.ClipsDescendants=true crop.Parent=g
    for i=0,count do
        local bar=I("Frame") bar.BorderSizePixel=0 bar.BackgroundColor3=H(ink)
        bar.AnchorPoint=r.Vector2.new(.5,.5)
        bar.Position=horizontal and U(i/count,.5) or U(.5,i/count)
        bar.Size=horizontal and U(.39/count,2) or U(2,.39/count)
        bar.Rotation=-34 bar.Parent=crop
    end
end
local function light(p,c,range,power)
    local l=I("PointLight") l.Range=range l.Brightness=power l.Color=H(c) l.Parent=p
end
local function door(parent,base,original,depth,side)
    local m=group(parent,original.Name)
    local rolling=original:GetAttribute("Garage")
    m:SetAttribute("Depth",depth) m:SetAttribute("Side",side) m:SetAttribute("Garage",rolling)
    local function box(n,x,y,z,w,h,d,c,mat)
        return part(m,n,base*F(x,y,z),w,h,d,c,mat)
    end
    for _,q in {-1,1} do
        box("Stile",q*6.57,6.75,.91,1.64,13.5,1.58,frame)
        box("Track",q*5.89,6.75,.08,.28,13.5,.08,steel)
        stripe(box("Caution",q*6.46,6.75,.08,.74,13.5,.08,ochre))
        box("Boot",q*7.11,1,.08,.56,2,.08,steel)
        box("Reveal",q*5.91,6.75,1.94,.32,13.5,.48,ink)
    end
    box("Lintel",0,14.4,1.15,14.78,1.8,2.06,frame)
    stripe(box("Warning",0,14.18,.08,13.66,.74,.08,ochre))
    box("Housing",0,16,.47,5.6,1.4,.78,ink)
    light(box("Amber",0,16,.05,4.76,.86,.06,amber,"Neon"),"FFB454",14,1.2)
    -- Separate moving leaves. The lock splits on the centre seam on service gates.
    local function leaf(q)
        local panel=group(m,rolling and "Shutter" or q==1 and "Left" or "Right")
        local function plate(n,x,y,z,w,h,d,c,angle)
            return part(panel,n,base*F(x,y,z)*A(0,0,angle or 0),w,h,d,c,"Metal")
        end
        local x,w=q*2.965,rolling and 11.86 or 5.93
        panel.PrimaryPart=plate(rolling and "Curtain" or "Insignia",x,6.78,3.8,w,13.54,.26,ink)
        plate("Shield",x,6.87,3.53,w-.18,12.95,.28,frame)
        plate("Armour",x,7.02,3.31,w-.72,10.38,.16,"39393E")
        stripe(plate("Sill",x,.94,3.31,w-.22,.81,.16,ochre))
        for _,s in {-1,1} do
            plate("Brace",x+s*(w/2-.54),7.04,3.16,.22,9.96,.14,steel)
            for _,y in {2.35,11.72} do
                plate("Stud",x+s*(w/2-.54),y,3.04,.17,.17,.1,silver,math.pi/4)
            end
        end
        if rolling then
            for _,y in {2.8,3.9,10.1,11.2} do plate("Rib",0,y,3.15,10.3,.22,.16,steel) end
        end
        for i=0,15 do
            local a=(i+.5)*math.pi/8
            if rolling or q==math.sign(math.sin(a)) then
                plate("Lock",2*math.sin(a),7+2*math.cos(a),2.95,.72,.28,.54,silver,-a)
            end
        end
        for _,s in {-1,1} do
            if rolling or q==s then
                plate("Hub",s*.31,7,2.91,.56,1.09,.61,steel)
                for _,j in {-1,1} do plate("Spoke",s*.9,7+j*.9,2.93,1.02,.19,.41,silver,s*j*math.pi/4) end
            end
        end
    end
    if rolling then leaf(0) else leaf(-1) leaf(1) end
end
local status={"SYSTEM ONLINE","FILTER READY","BIOHAZARD","SEAL VERIFIED","AIRLOCK READY","BIOHAZARD","ACCESS LEVEL 3","ISOLATION OK"}
return function(w)
    local lab=w.SectorThree
    assert(not w:FindFirstChild("SectorFour") and w.End.CFrame.Z==-654)
    local sector=group(w,"SectorFour") sector:SetAttribute("SectorId",4)
    local length=lab.Foundation.Size.Z
    local delta=V(0,0,-length)
    local function move(o)
        if o:IsA("BasePart") then o.CFrame+=delta end
        for _,p in o:GetDescendants() do if p:IsA("BasePart") then p.CFrame+=delta end end
        return o
    end
    local function copy(o,parent)
        local v=move(o:Clone()) v.Parent=parent return v
    end
    move(w.End)
    local rear=move(lab.EndFacing) rear.Parent=sector
    rear.Header:Destroy()
    for _,p in rear:GetChildren() do
        if p.Name=="Facing" then p.Color=H(p.CFrame.Y<16 and ochre or stone) end
        if p.Name=="Lamp" then
            p.Color=H(amber)
            for _,l in p:GetChildren() do if l:IsA("Light") then l.Color=H(amber) end end
        end
    end
    mark(part(rear,"Header",F(0,26,-864.014)*A(0,math.pi,0),44,6,.026,stone),"SECTOR IV  /  QUARANTINE",ink)
    local floor=copy(lab.Foundation,sector)
    local ports=copy(lab.Portals,sector)
    local deck=group(sector,"Deck")
    part(deck,"Bed",F(0,-.04,-756),120,.02,216,ink)
    part(deck,"Division",F(0,-.015,-648.25),96,.03,.5,ochre)
    for i=0,17 do
        local z=-654-12*i
        local trim=i==0 and .5 or 0
        for j=-4,3 do
            local edge=(j==-4 or j==3) and 1 or 0
            local x=j*12+6-math.sign(j+.5)*edge*.5
            part(deck,"Tread",F(x,-.015,z-trim*.5),11.95-edge,.03,11.95-trim,
                (i+j)%3==0 and "38383E" or "35353B","DiamondPlate")
        end
    end
    for _,s in {-1,1} do
        part(deck,"Inset",F(54*s,-.015,-756),12,.03,216,frame)
        for i=0,3 do
            local trim=i==0 and .5 or 0
            stripe(part(deck,"Safety",F(47.5*s,-.015,-675-54*i-trim*.5),1,.03,54-trim,ochre),true)
        end
        local side=group(sector,s>0 and "East" or "West")
        copy(lab[side.Name].Boundary,side)
        local function at(z) return F(s*48,0,-z)*A(0,s*math.pi/2,0) end
        for i=0,4 do
            local cf=at(math.clamp(648+54*i,650,862))
            local post=group(side,i==0 and "Transition" or "Pier"..i)
            part(post,"Shaft",cf*F(0,20.64,6.04),3.4,37.12,11.92,frame,"Concrete")
            part(post,"Head",cf*F(0,40.48,6),4,2.56,12,steel)
            part(post,"Base",cf*F(0,1.04,6),4,2.08,12,steel)
            if i==0 then part(post,"Divide",cf*F(0,20.64,.04),.28,37.1,.08,ochre) end
        end
    end
    for _,portal in ports:GetChildren() do
        local g=portal.Gate
        local s=math.sign(g.CFrame.X)
        local depth=-g.CFrame.Z
        local i=(depth-675)/54
        local n=i+1+(s>0 and 4 or 0)
        local side=sector[s>0 and "East" or "West"]
        local bay=group(side,"Bay"..i)
        local base=F(s*48,0,-depth)*A(0,s*math.pi/2,0)
        local source=lab[g:GetAttribute("Facade")]
        assert(source:GetAttribute("Depth")+length==depth)
        door(sector,base,source,depth,s)
        local function box(name,x,y,z,w,h,d,c,mat)
            return part(bay,name,base*F(x,y,z),w,h,d,c,mat)
        end
        -- Ends meet the posts. Reserve an uninterrupted travel pocket
        -- between the inner cladding and the black rear liner.
        local lo=i==(s>0 and 0 or 3) and -23 or -25
        local hi=i==(s>0 and 3 or 0) and 23 or 25
        local mid,width=(hi+lo)/2,hi-lo
        box("Liner",mid,19.6,8.05,width,39.2,7.9,ink)
        box("Crown",mid,40.08,6,width,1.76,12,frame)
        box("Backing",mid,27.25,1.58,width,23.9,1,steel)
        for j=0,4 do
            local x=lo+(j+.5)*width/5
            box("Panel",x,17.78,.975,width/5-.045,4.92,.21,ochre,"Concrete")
            box("Porcelain",x,26.67,.975,width/5-.045,12.78,.21,stone,"Concrete")
            box("Cornice",x,36.98,.975,width/5-.045,4.4,.21,stone,"Concrete")
        end
        stripe(box("Band",mid,33.92,.975,width,1.61,.21,ochre))
        for _,q in {-1,1} do
            local span=(q>0 and hi or -lo)-7.39
            local x=q*(7.39+span/2)
            box("Return",x,7.65,1.56,span,15.3,1.04,frame)
            box("Toe",x,.68,.67,span,1.36,.74,ink)
            for k=0,2 do
                box("Enamel",x,3.69+k*4.64,.93,span-.04,4.595,.22,ochre,"Concrete")
            end
        end
        for _,q in {-1,1} do
            local endX=q>0 and hi or -lo
            box("Seam",q*(endX+.15),20.64,6,.30,37.12,12,frame)
        end
        if i==0 or i==3 then
            mark(box("Mural",0,26.65,.83,26,8,.08,stone),i==0 and "SCP   /   QUARANTINE" or "SECTOR IV",ink)
        end
        local code=string.format("04-%02d",n)
        mark(box("ID",-12.5,9.3,.63,6.25,4,.38,ink),code,amber)
        mark(box("Level",-12.5,6.36,.63,6.25,1.74,.38,frame),"ACCESS  3",stone)
        box("Reader",-8.42,5.9,.51,1.38,2.4,.62,frame)
        box("LED",-8.42,6.48,.15,.84,.16,.10,amber,"Neon")
        box("Cabinet",15.6,4,.52,12,4.4,.60,frame,"Metal")
        for j=0,3 do box("Slot",15.6,3.2+j*.51,.17,9,.21,.10,ink) end
        box("Bezel",15.6,10.36,.55,12.6,6.75,.54,frame)
        mark(box("Status",15.6,11.91,.24,11.96,2.98,.08,ink),status[n],amber)
        mark(box("Seal",15.6,9.22,.24,11.96,2.4,.08,ink),"CH "..code.."  /  SEALED",ochre)
        if status[n]=="BIOHAZARD" then
            local face=canvas(box("WarningIcon",15.6,15.98,.59,3.8,3.8,.36,ochre),"Symbol")
            -- Draw the trefoil without depending on Unicode font fallback.
            local function pixel(x,y)
                local r2=x*x+y*y
                if r2<.055^2 then return false end
                local ring=r2<.274^2 and r2>.228^2
                for i=0,2 do
                    local a=i*math.pi*2/3
                    local u=x*math.sin(a)-y*math.cos(a)
                    local v=x*math.cos(a)+y*math.sin(a)
                    if (u-.213)^2+v*v<.218^2 and (u-.293)^2+v*v>.155^2
                        and not (math.abs(v)<.022 and u>.31) then return true end
                end
                return ring
            end
            local N=64
            face.CanvasSize=r.Vector2.new(N,N)
            for y=0,N-1 do
                local start
                for x=0,N do
                    if pixel((x+.5)/N-.5,(y+.5)/N-.53) then start=start or x
                    elseif start then
                        local row=I("Frame") row.BorderSizePixel=0 row.BackgroundColor3=H(ink)
                        row.Position=U(start/N,y/N) row.Size=U((x-start)/N,1/N) row.Parent=face
                        start=nil
                    end
                end
            end
        end
        light(box("Fill",0,38.52,.62,7,.38,.50,steel),"FFF4DF",46,.68)
    end
    return sector
end

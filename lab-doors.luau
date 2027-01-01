-- Build-only lab airlocks. Local X runs along the wall, +Z into the jamb.
local r=require("@lune/roblox")
local I,V,F,A,H=r.Instance.new,r.Vector3.new,r.CFrame.new,r.CFrame.Angles,r.Color3.fromHex
local E=r.Enum
local ink,metal,face,trim,white="131922","252C37","363F4B","616E79","D6DEE5"
local function group(parent,n)
    local o=I("Model") o.Name=n o.Parent=parent return o
end
local function mark(p,text)
    local g=I("SurfaceGui") g.Name="BioSign" g.Face=E.NormalId.Front
    g.CanvasSize=r.Vector2.new(600,600*p.Size.Y/p.Size.X) g.LightInfluence=.25 g.Parent=p
    local t=I("TextLabel") t.BackgroundTransparency=1 t.Size=r.UDim2.fromScale(1,1)
    t.Text=text t.TextColor3=H("E8F0F6") t.TextScaled=true t.Parent=g
end
-- Remove only the concealed volume swept by the open panel, maintaining both skins.
local function channel(p,axis,lower,upper)
    local origin,size=p.CFrame,p.Size
    local function segment(name,start,finish,target)
        local q=target or p:Clone()
        q.Name=name
        q.Size=size+axis*(finish-start-size:Dot(axis))
        q.CFrame=origin*F(axis*((start+finish)*.5))
        q.Parent=p.Parent
    end
    local half=size:Dot(axis)*.5
    assert(-half<lower and upper<half)
    segment(p.Name.."Back",upper,half)
    segment(p.Name,-half,lower,p)
end
return function(lab)
    local count=0
    for _,portal in lab.Portals:GetChildren() do
        local g=portal.Gate
        local id=g:GetAttribute("Facade")
        local side=math.sign(g.CFrame.X)
        local depth=math.round(-g.CFrame.Z)
        local index=(depth-459)/54
        assert(index%1==0 and index>=0 and index<=3)
        local rolling=index%2==0
        local bay=lab[side>0 and "East" or "West"]["Suite"..index]
        local base=F(48*side,0,-depth)*A(0,side*math.pi/2,0)
        local old=lab:FindFirstChild(id)
        if old then
            assert(old:GetAttribute("Garage")==rolling and old:GetAttribute("Depth")==depth)
            assert(not old:GetAttribute("LabDoor"))
            old:Destroy()
        end
        local door=group(lab,id)
        door:SetAttribute("Depth",depth) door:SetAttribute("Side",side)
        door:SetAttribute("Garage",rolling) door:SetAttribute("LabDoor",true)
        count+=1
        local cut=0
        for _,p in bay:GetChildren() do
            if p.Name=="Reveal" then p:Destroy()
            elseif p.Name=="JambPanel" then
                p.Size=V(5.28,13.5,2.55)
                p.CFrame-=V(0,.75,0)
            elseif (rolling and p.Name=="Rail") or (not rolling and p.Name=="Pier") then
                -- Pocket 3.40..4.00. Only split the section that carries the moving panel.
                local f=base:ToObjectSpace(p.CFrame)
                local span=rolling and 12.20 or 1.76
                local x=rolling and 0 or math.sign(f.X)*(11.04+span/2)
                local function extend(lo,hi)
                    if hi-lo<.001 then return end
                    local q=p:Clone()
                    q.Name=p.Name.."Return"
                    q.Size=V(hi-lo,p.Size.Y,p.Size.Z)
                    q.CFrame=base*F((lo+hi)/2,f.Y,f.Z) q.Parent=bay
                end
                extend(f.X-p.Size.X/2,x-span/2)
                extend(x+span/2,f.X+p.Size.X/2)
                p.Size=V(span,p.Size.Y,p.Size.Z)
                p.CFrame=base*F(x,f.Y,f.Z)
                channel(p,V(0,0,1),3.4-f.Z,4-f.Z)
                cut+=1
            end
        end
        assert(cut==(rolling and 1 or 2))
        local function box(m,n,x,y,z,w,h,d,c,lit)
            local p=I("Part")
            p.Name=n p.Size=V(w,h,d) p.CFrame=base*F(x,y,z)
            p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
            p.TopSurface=E.SurfaceType.Smooth p.BottomSurface=E.SurfaceType.Smooth
            p.Color=H(c) p.Material=lit and E.Material.Neon or E.Material.SmoothPlastic
            p.Parent=m
            return p
        end
        -- Replace the concealed industrial frame with a single flush perimeter.
        for _,s in {-1,1} do
            box(door,"Post",s*6.37,6.75,.355,1.24,13.50,.25,metal)
            box(door,"Cheek",s*6.37,7.26,.6525,1.24,12.48,.345,metal)
            box(door,"Porcelain",s*6.77,7.25,.17,.22,12.5,.12,white)
            box(door,"Track",s*5.91,6.75,.178,.14,13.5,.104,trim)
            box(door,"Boot",s*6.37,.5,.16,1.24,1,.14,trim)
            box(door,"Sensor",s*6.29,8,.159,.36,2.1,.142,ink)
            box(door,"Signal",s*6.29,8,.055,.17,1.24,.066,"E6F3FF",true)
        end
        box(door,"Lintel",0,14.25,1.79,13.98,1.5,3.12,metal)
        for _,s in {-1,1} do
            box(door,"Infill",s*9.01,14.25,2.06,4.04,1.5,2.55,white)
        end
        box(door,"Lightwell",0,14.26,.154,5.12,.7,.152,ink)
        box(door,"ColdBar",0,14.26,.055,4.6,.24,.046,"EAF4FF",true)
        for _,s in {-1,1} do
            box(door,"Key",s*5.98,14.25,.16,1.04,.74,.14,trim)
        end
        if rolling then
            local leaf=group(door,"Shutter")
            leaf.PrimaryPart=box(leaf,"Curtain",0,6.78,3.84,11.86,13.54,.18,ink)
            for i=0,8 do
                local y=1.56+i*1.4
                box(leaf,"Cassette",0,y,3.675,11.78,1.345,.15,i%2==0 and face or "333C47")
                box(leaf,"Hem",0,y-.587,3.567,11.7,.074,.066,trim)
            end
            box(leaf,"Seal",0,.42,3.64,11.82,.82,.22,metal)
            box(leaf,"Inlay",0,.44,3.50,9.86,.19,.06,white)
            mark(box(leaf,"Serial",0,8.56,3.548,5.32,1.04,.104,metal),"SCP  /  03")
        else
            for _,s in {-1,1} do
                local leaf=group(door,s>0 and "Left" or "Right")
                leaf.PrimaryPart=box(leaf,"Insignia",s*2.965,6.78,3.84,5.93,13.54,.18,ink)
                box(leaf,"Shell",s*3,6.81,3.67,5.72,13.36,.16,metal)
                box(leaf,"RecessPanel",s*3.07,7.34,3.54,4.72,10.64,.10,face)
                box(leaf,"EdgeBand",s*.38,6.81,3.54,.16,13.32,.1,trim)
                box(leaf,"SealBar",s*3.07,1.19,3.54,4.72,.23,.1,trim)
                box(leaf,"Handle",s*1.03,5.94,3.456,.38,1.89,.068,ink)
                mark(box(leaf,"Serial",s*3.07,9.52,3.455,3.91,1.52,.07,metal),s>0 and "SCP" or "03")
            end
        end
    end
    assert(count==8)
end

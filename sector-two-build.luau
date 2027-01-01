-- Build time only. Local projection of the Blender module catalogue.
local r=require("@lune/roblox")
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local def=serde.decode("json",fs.readFile("assets/SectorTwo/modules.json"))
local V,F,I=r.Vector3.new,r.CFrame.new,r.Instance.new
local function model(parent,name)
    local o=I("Model")
    o.Name=name o.Parent=parent
    return o
end
local function part(parent,name,cf,size,key,pipe)
    local p=I("Part")
    p.Name=name p.Anchored=true p.CanTouch=false
    p.CanCollide=not key p.CanQuery=not key
    p.Size=size p.CFrame=cf
    if pipe then p.Shape=r.Enum.PartType.Cylinder end
    p.TopSurface=r.Enum.SurfaceType.Smooth p.BottomSurface=r.Enum.SurfaceType.Smooth
    if key then
        p.Color=r.Color3.fromHex(def.colors[key])
        p.Material=if key=="Amber" then r.Enum.Material.Neon elseif key=="Cast" or key=="Block" or key=="Slab" then r.Enum.Material.Concrete else r.Enum.Material.SmoothPlastic
        if name=="Lamp" or name=="Indicator" then
            local l=I("PointLight")
            l.Color=r.Color3.fromRGB(255,199,119)
            l.Range=name=="Lamp" and 13 or 7
            l.Brightness=name=="Lamp" and 1.65 or .8
            l.Shadows=false l.Parent=p
        end
    else p.Transparency=1 end
    p.Parent=parent
    return p
end
local function stamp(parent,base,key)
    for _,row in def.modules[key] do
        local n,m,x,y,z,w,d,h,a,pipe=table.unpack(row)
        part(parent,n,base*F(x,z,y)*r.CFrame.Angles(0,0,a),V(w,h,d),m,pipe)
    end
end
return function(w)
    assert(not w:FindFirstChild("SectorTwo"))
    local sector=model(w,"SectorTwo")
    local anchors={}
    local remove={Cliff=36,Turf=108,Terrace=36,Stem=24,Cap=24,Dot=24,Canopy=26,Tile=576}
    for _,o in w:GetChildren() do
        local k=o.Name
        local pos=if k=="Canopy" then o.Wood elseif k=="Portal" then o.Gate elseif o:IsA("BasePart") then o else nil
        if pos and pos.CFrame.Z< -216 and pos.CFrame.Z> -432 then
            if remove[k] then
                if k=="Tile" then assert(not o.CanCollide) end
                remove[k]-=1
                o:Destroy()
            elseif k=="Zone2" then assert(not o.CanCollide) o.Transparency=1
            elseif k=="Portal" then
                for _,item in o:GetChildren() do if item~=pos then item:Destroy() end end
                pos.Transparency=1
                anchors[-pos.CFrame.Z*math.sign(pos.CFrame.X)]=pos
            else assert(k=="Foundation" and pos.CanCollide) end
        end
    end
    for k,n in remove do assert(n==0,k) end
    -- No physical floor is created. The joints show the charcoal bedding.
    local floor=model(sector,"Apron")
    part(floor,"Bedding",F(0,-.038,-324),V(103.8,.02,216.0),"Grout")
    for x=-40,40,16 do
        for z=-423,-225,18 do
            local a=def.modules.Apron[2]
            part(floor,"Slab",F(x,a[5],z),V(a[6],a[8],a[7]),a[2])
        end
    end
    local templates=r.deserializeModel(fs.readFile("assets/SectorOne/Modules.rbxm"))[1]
    for _,s in {-1,1} do
        local side=model(sector,s<0 and "West" or "East")
        local function at(depth)
            return F(s*48,0,-depth)*r.CFrame.Angles(0,s*math.pi/2,0)
        end
        -- One hard boundary along each original cliff line. Never move a collider with a door.
        part(side,"Boundary",at(324)*F(0,19.98,2.8),V(216,41.96,5.6))
        part(side,"ApronEdge",at(324)*F(0,-.014,1.94),V(216,.028,3.88),"Steel")
        for i=0,3 do
            local d=243+54*i
            local base=at(d)
            local bay=model(side,"Bay"..(i+1))
            stamp(bay,base,"Bay")
            for _,dx in {-13.5,13.5} do
                local pier=model(bay,"Truss")
                stamp(pier,base*F(dx,0,0),"Truss")
            end
            local garage=i%2==0
            local door=model(sector,(garage and "Garage" or "Service")..(i+1)..side.Name)
            door:SetAttribute("Depth",d) door:SetAttribute("Side",s)
            door:SetAttribute("Garage",garage)
            assert(anchors[d*s]):SetAttribute("Facade",door.Name)
            stamp(door,base,"Frame")
            if garage then
                local leaf=model(door,"Shutter")
                stamp(leaf,base,"Shutter")
                leaf.PrimaryPart=leaf.Curtain
            else
                for _,q in {-1,1} do
                    local leaf=templates["Leaf"..(1+i+(s>0 and 4 or 0))..(q<0 and "L" or "R")]:Clone()
                    local pair=model(door,q<0 and "Left" or "Right")
                    stamp(pair,base*F(-q*3.65,0,0),"KickPlate")
                    leaf.Name="Insignia"
                    leaf.CFrame=base*F(-q*3.65,11.055,3.663)
                    leaf.PivotOffset=F()
                    leaf.Color=r.Color3.new(1,1,1)
                    leaf.Anchored=true leaf.CanCollide=false leaf.CanTouch=false leaf.CanQuery=false
                    leaf.Parent=pair
                    pair.PrimaryPart=leaf
                end
            end
        end
        -- A closed return inside the side wall at either end of the run.
        for _,d in {216.09,431.91} do
            part(side,"Return",at(d)*F(0,20.48,2.87),V(.18,40.96,5.5),"Block")
        end
    end
    -- Keep the exact existing End collision and its forward plane at Z=-432.
    local rear=model(sector,"EndFacing")
    assert(w.End.CanCollide and math.abs(w.End.CFrame.Z+w.End.Size.Z/2+432)<.001)
    w.End.Transparency=1
    part(rear,"Joint",F(0,-.029,-432.23),V(103.8,.045,.46),"Grout")
    part(rear,"Back",F(0,20.48,-433.2),V(107.04,40.96,1.6),"Grout")
    for x=-42,42,12 do
        for j=0,3 do
            part(rear,"Facing",F(x,5.12+j*10.24,-432.215),V(11.94,10.18,.37),"Block")
        end
    end
    for x=-36,36,24 do
        part(rear,"Lamp",F(x,36,-432.02),V(2.6,.68,.04),"Amber")
    end
    require("./transition-build")(w)
    return sector
end

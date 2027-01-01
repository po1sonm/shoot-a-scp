local r=require("@lune/roblox")
local fs=require("@lune/fs")
local def=require("@lune/serde").decode("json",fs.readFile("assets/Transition/joint.json"))
local F,V=r.CFrame,r.Vector3.new
return function(w)
    assert(not w:FindFirstChild("Transition"))
    local pair=r.Instance.new("Model")
    pair.Name="Transition"
    pair.Parent=w
    for _,s in {-1,1} do
        local name=s<0 and "West" or "East"
        local side=w.SectorTwo[name]
        local post=r.Instance.new("Model")
        post.Name=name post.Parent=pair
        local cut={Guardrail=true,Walkway=true,Fascia=true}
        local count=0
        for _,p in side.Bay1:GetChildren() do
            if p.Name=="Upright" and math.abs(p.CFrame.Z+218)<.01 then
                assert(not p.CanCollide) p:Destroy() count+=1
            elseif cut[p.Name] and math.abs(p.CFrame.Z+p.Size.X/2+216)<.01 then
                assert(not p.CanCollide)
                p.Size-=V(4.64,0,0)
                p.CFrame-=V(0,0,2.32)
                count+=1
            end
        end
        assert(count==5,count)
        local base=F.new(s*48,0,-216)*F.Angles(0,s*math.pi/2,0)
        for _,row in def.parts do
            local n,m,x,y,z,width,d,h,a,bolt=table.unpack(row)
            local p=r.Instance.new("Part")
            p.Name=n p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false
            p.TopSurface=r.Enum.SurfaceType.Smooth p.BottomSurface=r.Enum.SurfaceType.Smooth
            p.Size=bolt and V(d,h,width) or V(width,h,d)
            p.CFrame=base*F.new(s*x,z,y)*(bolt and F.Angles(0,math.pi/2,0) or F.Angles(0,0,s*a))
            if bolt then p.Shape=r.Enum.PartType.Cylinder end
            p.Color=r.Color3.fromHex(def.colors[m])
            p.Material=(m=="Cast" or m=="Block") and r.Enum.Material.Concrete or r.Enum.Material.SmoothPlastic
            if m=="White" or m=="Amber" then
                p.Material=r.Enum.Material.Neon
                local l=r.Instance.new("PointLight")
                l.Color=p.Color l.Brightness=.9 l.Range=8 l.Shadows=false l.Parent=p
            end
            p.Parent=post
        end
    end
    return pair
end
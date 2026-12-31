-- Sector-only handed elbow, from the Blender solid's construction cells.
-- Roblox native wedges avoid creating new network assets. The continuous
-- wall and pier colliders remain in the parent and are never duplicated.
local r=require("@lune/roblox")
local fs=require("@lune/fs")
local cells=require("@lune/serde").decode("json",fs.readFile("assets/SectorOne/Corner.json"))
local V,F=r.Vector3.new,r.CFrame
return function(side,s,wall)
 local group=r.Instance.new("Model")
 group.Name="CornerConnector"
 assert(not side:FindFirstChild(group.Name))
 local atlas=wall.TextureContent
 for _,c in cells do
    local x,u,d,v,y,h=table.unpack(c.bounds)
    local wedge=c.name:find("Mitre")~=nil
    local p=r.Instance.new(wedge and "WedgePart" or "Part")
    p.Name=c.name
    local center=V(s*(48+(x+u)/2),(y+h)/2,-(d+v)/2)
    if wedge then
        p.Size=V(h-y,u-x,v-d)
        p.CFrame=F.fromMatrix(center,V(0,-s,0),V(s,0,0),V(0,0,1))
    else
        p.Size=V(u-x,h-y,v-d)
        p.CFrame=F.new(center)
    end
    p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
    p.TopSurface=r.Enum.SurfaceType.Smooth p.BottomSurface=r.Enum.SurfaceType.Smooth
    p.Color=r.Color3.fromRGB(54,55,59)
    local ids=r.Enum.NormalId
    local faces={W=s==1 and ids.Left or ids.Right,E=s==1 and ids.Right or ids.Left,
        N=ids.Front,S=ids.Back,U=ids.Top,D=ids.Bottom,T=ids.Top}
    if wedge then faces.U=faces.W faces.D=faces.E end
    for letter in c.faces:gmatch(".") do
        if (letter=="U" and (h==40.96 or h==19.55 or h==7.12 or h==.62 or h==40.56))
            or (letter=="D" and (y==39.01 or y==18.84 or y==5.96 or y==9.20))
            or (letter~="D" and letter~="U" and not(letter=="S" and y>=5.96 and not c.name:find("Fold"))) then
            local t=r.Instance.new("Texture")
            t.Face=faces[letter]
            t.TextureContent=atlas
            -- Texture projects the existing atlas directly, without a second RGB tint.
            t.Color3=r.Color3.new(1,1,1)
            local horizontal=letter=="U" or letter=="D"
            local width=if letter=="T" then h-y elseif letter=="N" or letter=="S" then u-x elseif horizontal then (wedge and v-d or u-x) else v-d
            local height=if letter=="T" then math.sqrt(2)*(u-x) elseif horizontal then v-d else h-y
            t.StudsPerTileU=4096/34 t.StudsPerTileV=2048/34
            t.OffsetStudsU=(1024*(c.tile%4)+512)/34-width/2
            t.OffsetStudsV=(1024*(1-math.floor(c.tile/4))+512)/34-height/2
            t.Parent=p
        end
    end
    p.Parent=group
 end
 group.Parent=side
end
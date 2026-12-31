local rb=require("@lune/roblox")
local RGB=rb.Color3.fromRGB
return function(wheel)
 local count=0
 for _,o in wheel:GetDescendants() do
  if o:IsA("MeshPart") and (o.Name=="Housing" or o.Name=="Base" or o.Name=="Rotor") then
   local s=o:FindFirstChild("GraphiteTint")
   if not s then s=rb.Instance.new("SurfaceAppearance") s.Name="GraphiteTint" s.ColorMapContent=o.TextureContent s.Parent=o end
   s.Color=if o.Name=="Rotor" then RGB(235,219,211) else RGB(220,192,178)
   count+=1
  end
 end
 assert(count==3,"Expected three wheel visual meshes, got "..count)
end

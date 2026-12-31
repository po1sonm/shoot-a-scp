local rb=require("@lune/roblox")
local RGB=rb.Color3.fromRGB
local body={CabinGeometry=true,RoofGeometry=true,CounterGeometry=true,PlinthAndStepsGeometry=true,MonitorGeometry=true,CrownCameraGeometry=true,Shelf_DSLRGeometry=true,Shelf_CamcorderGeometry=true,Shelf_ActionCamGeometry=true}
return function(kiosk)
 local count=0
 for _,o in kiosk:GetDescendants() do
  if o:IsA("MeshPart") and (body[o.Name] or o.Name=="SignageGeometry") then
   local s=o:FindFirstChild("GraphiteTint")
   if not s then s=rb.Instance.new("SurfaceAppearance") s.Name="GraphiteTint" s.ColorMapContent=o.TextureContent s.Parent=o end
   s.Color=if o.Name=="SignageGeometry" then RGB(229,226,225) else RGB(205,187,184)
   count+=1
  elseif o:IsA("MeshPart") and o.Name=="OpticsGeometry" then o.Color=RGB(83,85,91) count+=1
  elseif o:IsA("MeshPart") and o.Name=="LightsGeometry" then o.Color=RGB(221,224,230) count+=1
  elseif o:IsA("PointLight") then o.Color=RGB(221,224,230) count+=1 end
 end
 assert(count==14,"Expected 14 kiosk visual changes, got "..count)
end

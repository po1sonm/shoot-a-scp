-- Lune 0.11 rejects fractional UDim offsets at the i32 boundary.
-- Mirror Studio's integer pixel conversion in the headless GUI doubles only.
local U=require("@lune/roblox").UDim2
local function pixel(n) return (math.modf(n)) end
return setmetatable({
    fromOffset=function(x,y) return U.fromOffset(pixel(x),pixel(y)) end,
    new=function(a,b,c,d)
        if type(b)~="number" or type(d)~="number" then return U.new(a,b,c,d) end
        return U.new(a,pixel(b),c,pixel(d))
    end,
},{__index=U})

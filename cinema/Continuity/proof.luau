-- This fixture is a review exposure, never a live reward or a new roll.
local C=require("../../src/Catalog")
local T=require("../../src/CaptureTiming")
local fs=require("@lune/fs")
local json=require("@lune/serde")
local args=require("@lune/process").args
local item={kind=4,tier=6,dice={1,4,3,6},frameId=6}
local clock=T.timeline(item)
local m=C.frameMultiplier(item.dice,C.frameFactors(5,1,0,"A",C.species[4].rarity,nil))
local exposure=C.exposure(item,m)
local values={}
for f=0,864 do
    local stage,u=T.phase(clock,f/30)
    values[f+1]=if f>=844 then exposure.oneIn else T.dial(exposure,stage,u)
end
assert(C.diceMultiplier(item.dice)==144)
print("Review",C.diceMultiplier(item.dice),exposure.tickets,exposure.total,exposure.oneIn)
fs.writeFile(args[1],json.encode("json",values))

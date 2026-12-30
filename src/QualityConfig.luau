-- Server tuning. Distances are from the physical viewfinder, in studs.
return {
    weights={composition=.40,focus=.35,distance=.25},
    ranks={{90,"S"},{75,"A"},{50,"B"},{0,"C"}},
    fov=68, -- Sight at full focus
    finalWeight=.56, -- emphasis on the shutter, independent of sample count
    bodyScale=1.30, reticleFloor=.40, centreGrace=.11,
    focusRadius=.74, smoothGrace=.13, smoothPerSecond=1.35,
    -- Near, far, near falloff, far falloff. The starter can frame lane 27 or 81.
    zones={{28,65,21,62},{31,74,24,76}},
    -- Small differences in working distance, no rank or point bonus.
    lens={0,1,2,3,4,5,6,7,8,9},
}

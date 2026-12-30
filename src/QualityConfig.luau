-- Server tuning. Distances are from the physical viewfinder, in studs.
return {
    weights={composition=.40,focus=.35,distance=.25},
    -- Minimum overall score, grade, weakest permitted component.
    ranks={{97,"S",95},{80,"A",55},{60,"B",25},{0,"C",0}},
    fov=68, -- Sight at full focus
    renderLag=.034, maxRewind=.135, -- frame + input, capped including network time
    finalWeight=.56, -- emphasis on the shutter, independent of sample count
    bodyScale=.95, reticleFloor=.30, centreGrace=.02,
    focusRadius=.42, aimGrace=.01, smoothGrace=.032, smoothPerSecond=.55,
    driftBand=.29, stability=.55, sampleGap=.135, gapWeight=.85,
    -- Near, far, near falloff, far falloff. The starter can frame lane 27 or 81.
    zones={{30,47,19,48},{32,53,21,56}},
    -- Small differences in working distance, no rank or point bonus.
    lens={0,1,2,3,4,5,6,7,8,9},
}

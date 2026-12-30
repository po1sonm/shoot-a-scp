-- Server only. Durations in seconds, interval measured between warning starts.
return {
    interval={480,900}, duration={60,90}, warning=8, ending=5,
    cooldown=120, chance=1, -- probability per scheduled attempt, from 0 to 1
    -- Relative weights in percent by C.rarity, not drop probabilities.
    -- 100 preserves the original weight. Only new spawns in the active zone use these.
    events={
        {type="fog",weight=40,rewardSeconds=2,spawnPct={100,100,150,165,180,195,210,225}},
        {type="magnetic_storm",weight=35,rewardSeconds=3,spawnPct={100,100,190,210,230,250,270,290}},
        {type="scp_surge",weight=25,spawnPct={100,100,270,300,330,360,390,420}},
    },
}

-- Server only. Durations in seconds, interval measured between warning starts.
return {
    interval={480,900}, duration={60,90}, warning=8, ending=5,
    cooldown=120, chance=1, -- probability per scheduled attempt, from 0 to 1
    -- rewardSeconds pays cash once. A surge keeps the rarest of N ordinary draws.
    events={
        {type="fog",weight=40,rewardSeconds=2},
        {type="magnetic_storm",weight=35,rewardSeconds=3},
        {type="scp_surge",weight=25,draws=2},
    },
}

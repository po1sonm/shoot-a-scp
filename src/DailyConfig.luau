-- Amounts are fractions of a server-owned progression budget, never of the wallet.
return {
    cooldown=24*60*60,
    -- Budgets by highest owned camera. Starter: less than 10% of Polaris.
    coins={100,300,800,2300,6800,18000,49000,125000,320000,520000},
    coinCap=520000,
    -- At most three training shots; never more than 30 XP on a new account.
    drills=3, xpCap=390,
    sectors={
        {name="Монеты",       weight=30,cash=.20,xp=0,  tint="66D9D0"},
        {name="Опыт",         weight=22,cash=0,  xp=.20,tint="75CAFF"},
        {name="Монеты +",     weight=18,cash=.40,xp=0,  tint="62E7A8"},
        {name="Опыт +",       weight=12,cash=0,  xp=.40,tint="8B9CFF"},
        {name="Монеты ++",    weight=8, cash=.75,xp=0,  tint="FFD276"},
        {name="Опыт ++",      weight=5, cash=0,  xp=.75,tint="CE9DFF"},
        {name="Снабжение",    weight=4, cash=.60,xp=.60,tint="FF9C77"},
        {name="Спецкомплект", weight=1, cash=1,  xp=1,  tint="FFDC45"},
    },
    -- No prompt or live product. Requires a separate rollout and policy review.
    paid={enabled=false,productId=0,approvedPrice=0},
}

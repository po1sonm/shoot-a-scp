-- Cash multipliers are seconds of income. XP multipliers are fractions of a full level.
return {
    cooldown=24*60*60,
    maxLensShare=2, -- maximum cash prize = half the next unowned lens
    zeroIncome=1, -- use 1 coin/sec when the pen produces nothing
    sectors={
        {name="Монеты",       weight=30,cash=10, xp=0,  tint="66D9D0"},
        {name="Опыт",         weight=22,cash=0,  xp=.03,tint="75CAFF"},
        {name="Монеты +",     weight=18,cash=30, xp=0,  tint="62E7A8"},
        {name="Опыт +",       weight=12,cash=0,  xp=.07,tint="8B9CFF"},
        {name="Монеты ++",    weight=8, cash=100,xp=0,  tint="FFD276"},
        {name="Опыт ++",      weight=5, cash=0,  xp=.15,tint="CE9DFF"},
        {name="Снабжение",    weight=4, cash=40, xp=.05,tint="FF9C77"},
        {name="Спецкомплект", weight=1, cash=120,xp=.18,tint="FFDC45"},
    },
    -- No prompt or live product. Requires a separate rollout and policy review.
    paid={enabled=false,productId=0,approvedPrice=0},
}

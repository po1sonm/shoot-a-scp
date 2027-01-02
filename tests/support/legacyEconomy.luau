-- Economic inputs from 01920c0 for paired tests. Never loaded by the game.
return function(C)
    local prior=table.clone(C)
    for k,prices in {
        cameras={0,1200,4000,10500,24000,65000,200000,680000,2000000,5200000},
        pens={110,900,4200,0},
        dummy={60,650,3800,18500,91000,405000,1590000,0},
    } do
        prior[k]={}
        for i,v in C[k] do
            prior[k][i]=table.clone(v)
            prior[k][i][2]=prices[i]
        end
    end
    prior.collectionRewards={12000,24000}
    prior.questReward=4500
    return prior
end

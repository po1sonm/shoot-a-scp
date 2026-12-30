-- Fixed inputs for the older transaction tests. Production accepts arbitrary coordinates.
return function(g,uid,seat,id,n,near)
    local p=g.profiles[uid]
    local others={}
    for _,v in p.pen do others[v.id]={x=v.position.x,z=v.position.z,r=2} end
    local x,z=(n-1)%4*6-9,math.floor((n-1)/4)*7-4
    return g.place(uid,seat,id,{x=x,z=z,revision=p.penRevision},near,{r=2,w=30,h=26,others=others})
end

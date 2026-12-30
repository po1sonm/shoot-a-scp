-- A sibling of the final photograph. Nothing is shown during the dice or flight.
local UI={}
local colors={C="C4CEDD",B="5AD4FF",A="CD9AFF",S="FFDA57"}
local names={"Композиция","Фокус","Дистанция"}
local fields={"composition","focus","distance"}
local tips={"Цель ближе к центру","Плавнее веди цель","Подбери дистанцию"}
local nextRank={C="B",B="A",A="S"}

-- Only species records belong in the dossier. Never infer a grade for legacy items.
function UI.record(p,i)
    local key=tostring(i)
    if p.seen[key] and p.bestShots then return p.bestShots[key] end
end
function UI.perfect(p,species)
    local n=0
    for i in ipairs(species) do
        local q=UI.record(p,i)
        if q and q.rank=="S" then n+=1 end
    end
    return n
end
function UI.hint(q)
    if not q then return "Сними SCP ещё раз" end
    if q.rank=="S" then return "Идеальный кадр" end
    local low
    for i,field in fields do
        if type(q[field])~="number" then return "Улучши результат" end
        if not low or q[field]<q[fields[low]] then low=i end
    end
    return "До "..nextRank[q.rank].." • "..tips[low]
end
function UI.badge(K,b,q)
    local tint=q and colors[q.rank] or "CFD1E2"
    local tag=K.panel(b,5,32,31,31,"282640","19172B",9,tint,true)
    tag.Name="PhotoRank"
    K.label(tag,0,0,31,31,q and q.rank or "–",23,tint)
end
function UI.instance(K,parent,q,bonus)
    local text=if q then "Класс снимка: "..q.rank.." · "..q.score.."/100" else "Нет оценки"
    if bonus then text=(q and q.rank.." · "..q.score.."/100" or "Нет оценки").."   "..bonus end
    K.label(parent,4,91,190,25,text,17,q and colors[q.rank] or "CFD1E2")
end
function UI.best(K,parent,q)
    local tint=q and colors[q.rank] or "CFD1E2"
    local row=K.panel(parent,10,213,248,67,"282640","19172B",11,tint,true)
    row.Name="BestShot"
    K.label(row,5,2,91,34,"Рекорд",18,"EEEEFF")
    K.label(row,97,2,145,34,q and (q.rank.."  "..q.score.."/100") or "Нет оценки",22,tint)
    K.label(row,4,36,240,26,UI.hint(q),17,q and q.rank=="S" and tint or "EEEEFF")
end

-- Keep clear of the centre frame (including metal trim), the counters and Next.
function UI.layout(w,h,cardScale)
    local top=h*.5+400*cardScale
    local bottom=h-77
    local below=math.min((bottom-top)/222,(w-32)/280)
    local gutter=w*.5-215*cardScale
    local side=math.min((gutter-34)/280,(h-112)/222)
    if below>side and below>.52 then
        return w*.5,(top+bottom)*.5,math.min(1.25,below)
    end
    return w-gutter*.5,math.min(h*.5,h-70-111*side),math.min(1.35,side)
end
function UI.create(root,K,item,options)
    local q=item.quality
    local tint=colors[q.rank]
    local panel=K.panel(root,0,0,280,222,"302D54","15132C",20,tint,true)
    panel.Name="ShotQuality"
    panel.Visible=false
    panel.AnchorPoint=Vector2.new(.5,.5)
    local scale=Instance.new("UIScale",panel)
    local badge=K.panel(panel,14,14,68,66,tint,"544675",14,"17122C",true)
    local rank=K.label(badge,0,0,68,66,q.rank,54,"FFFFFF")
    rank.Name="Rank"
    K.label(panel,92,12,175,25,"ДОХОД  "..("×%.2f"):format(item.photoMultiplier or 1),18,"E2E4FF")
    K.label(panel,90,35,180,44,q.score.."/100",37,tint).Name="Score"
    local bars={}
    for i,name in names do
        local y=86+(i-1)*34
        local value=q[fields[i]]
        K.label(panel,17,y,185,22,name,19,"FFFFFF",true)
        K.label(panel,212,y,50,22,value,19,tint)
        local track=K.panel(panel,18,y+23,244,6,"0E1025",nil,3,false,true)
        local fill=K.panel(track,0,0,244,6,tint,nil,3,false,true)
        bars[i]=fill
    end
    local text=if item.newRecord then "Новый личный рекорд!" elseif q.rank=="S" then "ИДЕАЛЬНЫЙ КАДР" else "ОЦЕНКА СНИМКА"
    K.label(panel,9,189,262,26,text,19,item.newRecord and "FFDA57" or "D7DBFF").Name="Record"
    local glints={}
    if q.rank=="S" and options.flash then
        for i=1,6 do
            local star=K.new(panel,"Frame",0,0,6,6)
            star.BackgroundColor3=Color3.fromHex("FFF3A1")
            star.Rotation=45
            glints[i]=star
        end
    end
    return function(elapsed,bounds,cardScale)
        panel.Visible=elapsed>=0
        if not panel.Visible then return end
        local x,y,k=UI.layout(bounds.X,bounds.Y,cardScale)
        local rise=math.clamp(elapsed/.18,0,1)
        panel.Position=UDim2.fromOffset(x,y)
        scale.Scale=math.max(.01,k)*(.93+.07*(1-(1-rise)^3))
        for i,bar in bars do
            bar.Size=UDim2.fromScale(q[fields[i]]*.01*(1-(1-rise)^3),1)
        end
        if #glints==0 then return end
        local u=math.clamp(elapsed/.63,0,1)
        panel.UIStroke.Thickness=2+2*math.sin(math.pi*u)
        for i,star in glints do
            local a=i*math.pi/3+.5*u
            star.Position=UDim2.fromOffset(45+(33+12*u)*math.cos(a),43+(29+11*u)*math.sin(a))
            star.BackgroundTransparency=1-math.sin(math.pi*u)
        end
    end
end
return UI

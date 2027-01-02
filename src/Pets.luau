return function(K,C,card,send,notice,open)
    local sort,ascending=2,false
    local chosen={}
    local position=0
    local filter=1
    local names={"Цена","Доход","Редкость"}
    local function value(it)
        return if sort==1 then it.price elseif sort==2 then C.rate10(it) else C.species[it.kind].rarity
    end
    return function(win,p,slot)
        if slot then filter=1 end
        local _,weak=C.penView(p,false)
        local full=#p.pen>=C.pens[p.capacity][1]
        local items,valid={},{}
        local sum,count=0,0
        for n,collection in {p.bag,p.pen} do
            for _,it in collection do
                if n==1 and it.id~=p.hand and not it.favorite then valid[it.id]=it.price end
                if filter==1 or filter==n+1 or (filter==4 and it.favorite) then
                    table.insert(items,{item=it,inPen=n==2})
                end
            end
        end
        for id in chosen do
            if valid[id] then sum=C.adjust(sum,valid[id]) count+=1 else chosen[id]=nil end
        end
        table.sort(items,function(a,b)
            if sort==2 then return C.byIncome(a.item,b.item,ascending) end
            local order=C.compare(value(a.item),value(b.item))
            if order==0 then return a.item.id>b.item.id end
            return if ascending then order<0 else order>0
        end)
        local box,label,button=K.panel,K.label,K.button
        local head=box(win,17,93,886,87,"353240","14121A",17,"FFFFFF",true)
        K.icon(head,"Sell",13,10,66)
        label(head,94,6,270,29,"Выбрано  "..count,20,nil,true)
        label(head,94,35,274,46,C.money(sum),30,"8AFF59",true)
        local function refresh() open("Альбом") end
        button(head,365,15,146,56,"gray","Сбросить",function() table.clear(chosen) refresh() end,20)
        local function confirm(ids,amount,description)
            if win:FindFirstChild("ConfirmSale") then return end
            local modal=box(win,198,195,524,239,"463B59","191624",24,"FFFFFF")
            modal.Name="ConfirmSale" modal.ZIndex=20
            local block=K.new(win,"TextButton",-900,-900,3000,3000)
            block.Text="" block.ZIndex=19 block.BackgroundColor3=Color3.new() block.BackgroundTransparency=.5
            label(modal,0,21,524,54,"Продать "..#ids.." за "..C.money(amount).."?",32)
            label(modal,0,84,524,42,description,20)
            button(modal,20,143,225,66,"gray","Назад",refresh)
            button(modal,267,143,232,66,"red","Подтвердить",function()
                if not modal.Parent then return end
                if #ids==1 then send("sell",ids[1]) else send("batch",ids) end
                modal:Destroy() block:Destroy()
            end)
        end
        button(head,529,13,344,61,count>0 and "lime" or "gray","Продать выбранных",function()
            if count==0 then notice("Отметь снимки в списке") return end
            local ids={}
            for id in chosen do table.insert(ids,id) end
            confirm(ids,sum,"Только отмеченные снимки")
        end,23)
        local tab=({"Все SCP","Альбом","В загоне","Избранное"})[filter]
        button(win,18,196,201,48,"blue",tab.."  ›",function() filter=filter%4+1 position=0 refresh() end,19)
        for i,title in names do
            button(win,232+(i-1)*160,196,149,48,sort==i and "gold" or "gray",title,function()
                ascending=if sort==i then not ascending else false
                sort=i position=0 refresh()
            end,19)
        end
        button(win,715,196,188,48,"purple",ascending and "По возрастанию" or "По убыванию",function()
            ascending=not ascending position=0 refresh()
        end,17)
        local sc=K.new(win,"ScrollingFrame",11,257,899,371)
        sc.ScrollBarThickness=7 sc.ScrollBarImageColor3=Color3.new(1,1,1)
        sc.CanvasSize=UDim2.fromOffset(0,math.max(360,#items*134+10))
        if #items==0 then
            K.icon(sc,"Camera",376,7,141)
            label(sc,0,159,884,53,"Здесь пока нет SCP",31)
            button(sc,302,238,280,62,"gold","Все питомцы",function() filter=1 position=0 refresh() end)
        end
        for j,d in items do
            local it=d.item
            local s=C.species[it.kind]
            local picked=chosen[it.id]
            local color=C.rarity[s.rarity][2]
            if s.rarity==7 then color="D3BAFF" end
            local a=box(sc,6,6+(j-1)*134,884,122,picked and "455640" or "36363F","101117",16,picked and "A3FF53" or "E4E4E4",true)
            if slot==it.id then position=(j-1)*134 end
            local preview=card(a,10,9,103,103,it.kind,it.mut)
            local frame=C.frameOf(it)
            if frame then
                preview.UIStroke.Color=Color3.fromHex(frame.ink)
                local plate=box(preview,3,68,97,32,"272940","111327",8,frame.ink,true)
                K.frameStamp(plate,frame,5,4,24)
                label(plate,30,2,63,28,"№ "..frame.rank,16,frame.ink)
            end
            label(a,127,3,278,33,s.name.."  №"..it.id,23,color,true)
            label(a,127,34,287,25,C.rarity[s.rarity][1].."  •  ×"..it.mult,18,nil,true)
            label(a,127,58,279,26,(it.quality and it.quality.rank.." · "..it.quality.score.."/100" or "Нет оценки").."  "..C.bonusText(it),18,"FFDE8D",true)
            local gain=full and not d.inPen and C.improvement(it,weak)
            local extra=gain and ("   "..gain.." вместо №"..weak.id) or ""
            label(a,127,84,225,32,C.itemRateText(it).."/с"..extra,22,"87FF54",true)
            label(a,421,1,174,26,d.inPen and "В загоне" or p.hand==it.id and "В руках" or "В альбоме",20,d.inPen and "99FF70" or "9DD7FF")
            if frame then label(a,410,27,196,26,frame.name,17,frame.ink) end
            label(a,618,6,178,44,C.money(it.price),27,"8EFF5E")
            button(a,359,62,52,46,it.favorite and "gold" or "gray","★",function() send("favorite",it.id) end,22)
            button(a,430,62,159,46,d.inPen and "blue" or "lime",d.inPen and "Забрать" or p.hand==it.id and "Убрать" or "В руки",function()
                send(d.inPen and "take" or p.hand==it.id and "stash" or "carry",it.id)
            end,20)
            if valid[it.id] then
                button(a,606,62,166,46,"red","Продать",function()
                    confirm({it.id},it.price,s.name.."  •  №"..it.id.."  •  "..C.itemRateText(it).."/с")
                end,20)
                button(a,799,38,66,60,picked and "lime" or "gray",picked and "✓" or "○",function()
                    chosen[it.id]=not picked or nil
                    refresh()
                end,29)
            else
                label(a,605,58,264,50,d.inPen and "Сначала забери" or p.hand==it.id and "Сначала убери" or "В избранном",18,"FFD981")
            end
        end
        task.defer(function()
            if not sc.Parent then return end
            sc.CanvasPosition=Vector2.new(0,position)
            sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function() position=sc.CanvasPosition.Y end)
        end)
    end
end

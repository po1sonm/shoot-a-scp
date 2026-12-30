-- Dormant adapter. No purchase prompt, product registration or receipt
-- callback assignment. The future single ProcessReceipt router calls process.
return function(config,daily,policy,profiles,commit)
    local product={}
    function product.matches(id)
        return config.enabled and config.productId>0 and config.approvedPrice>0 and id==config.productId
    end
    local function allowed(player)
        if not product.matches(config.productId) then return false end
        local ok,info=pcall(function() return policy:GetPolicyInfoForPlayerAsync(player) end)
        return ok and type(info)=="table" and info.ArePaidRandomItemsRestricted==false
    end
    -- Invoke prepare on the server before a future purchase. Only one
    -- outstanding quote is allowed. No client-supplied prices or prizes.
    function product.offer(player)
        local p=profiles[player.UserId]
        if not p or not allowed(player) or p~=profiles[player.UserId] then return nil end
        if p.daily and p.daily.quote then return nil end
        return {productId=config.productId,price=config.approvedPrice,sectors=daily.preview(p).sectors}
    end
    function product.prepare(player)
        local offer=product.offer(player)
        local p=profiles[player.UserId]
        if not offer or not commit(player,p,"quote",nil,nil,offer) then return nil end
        -- The caller must display these amounts/odds and get confirmation.
        return offer
    end
    function product.canPrompt(player)
        local p=profiles[player.UserId]
        local quote=p and p.daily and p.daily.quote
        return quote~=nil and product.matches(quote.productId) and quote.price==config.approvedPrice
            and allowed(player) and profiles[player.UserId]==p and p.daily.quote==quote
    end
    function product.process(player,receipt)
        if not player or receipt.PlayerId~=player.UserId or not product.matches(receipt.ProductId) then return false end
        local id=receipt.PurchaseId
        if type(id)~="string" or id=="" then return false end
        local p=profiles[player.UserId]
        if not p or not p.daily then return false end
        if p.daily.receipts and p.daily.receipts[id] then return true end
        local quote=p.daily.quote
        if not quote or quote.productId~=receipt.ProductId or not allowed(player) then return false end
        if profiles[player.UserId]~=p or p.daily.quote~=quote then return false end
        return commit(player,p,"receipt",nil,id,quote.sectors)~=nil
    end
    -- Only a durable grant or a previously committed ID acknowledges a receipt.
    function product.receipt(player,receipt)
        local ok,granted=pcall(product.process,player,receipt)
        return if ok and granted then Enum.ProductPurchaseDecision.PurchaseGranted
            else Enum.ProductPurchaseDecision.NotProcessedYet
    end
    return product
end

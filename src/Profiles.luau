-- Unpublished Studio sessions never call a real DataStore.
local Http=game:GetService("HttpService")
local localCache={}
local store
if game.GameId~=0 and not game:GetService("RunService"):IsStudio() and game:GetAttribute("PatrolSandboxId")==game.GameId then
    store=game:GetService("DataStoreService"):GetDataStore("PhotoPatrol_Sandbox_v1")
end
local function retry(fn)
    for i=1,3 do
        local ok,v=pcall(fn)
        if ok then return v end
        warn("Profile",v)
        task.wait(i)
    end
    error("Profile unavailable")
end
local P={}
function P.read(id)
    local raw=localCache[id]
    if store then raw=retry(function() return store:GetAsync("user_"..id) end) end
    if raw then
        local p=Http:JSONDecode(raw)
        assert(p.version==1)
        return p
    end
end
function P.write(id,p)
    local raw=Http:JSONEncode(p)
    localCache[id]=raw
    if store then
        retry(function() return store:UpdateAsync("user_"..id,function() return raw end) end)
    end
end
return P

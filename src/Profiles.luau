-- Studio servers are isolated. A published experience owns its own store.
local Http=game:GetService("HttpService")
local lease=require(script.Parent.Lease)
local localCache={}
local keys={}
local store
local scope=game:GetAttribute("PatrolSandboxId")
if game.GameId~=0 and not game:GetService("RunService"):IsStudio() and (scope==nil or scope==game.GameId) then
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
    if store then
        local key=Http:GenerateGUID(false)
        local record=retry(function()
            local v=store:UpdateAsync("user_"..id,function(current)
                return lease.acquire(current,key,os.time())
            end)
            assert(v and v.owner==key,"Profile in use")
            return v
        end)
        keys[id]=key
        raw=record.snapshot
    end
    if raw then
        local p=Http:JSONDecode(raw)
        assert(p.version==1 or p.version==2 or p.version==3)
        return p
    end
end
function P.release(id)
    local key=keys[id]
    if not store or not key then return end
    keys[id]=nil
    retry(function()
        store:UpdateAsync("user_"..id,function(current)
            if type(current)=="table" and current.owner==key then return {snapshot=current.snapshot,untilTime=0} end
            return nil
        end)
    end)
end
function P.write(id,p,final)
    if not p then return end
    local raw=Http:JSONEncode(p)
    if not store then localCache[id]=raw return end
    local key=assert(keys[id],"No active session")
    local result=retry(function()
        return store:UpdateAsync("user_"..id,function(current)
            return lease.commit(current,key,os.time(),raw,final)
        end)
    end)
    assert(result~=nil,"Stale server write cancelled")
    if final then keys[id]=nil end
end
return P

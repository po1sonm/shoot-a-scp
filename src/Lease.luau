-- Keep an expiring session lock in the same atomic record as the snapshot.
-- Legacy keys are bare JSON strings. Roblox UpdateAsync cancels on nil.
local L={}
function L.acquire(record,key,now)
    if type(record)=="table" then
        if record.owner and record.owner~=key and record.untilTime>now then return nil end
        record=record.snapshot
    end
    assert(record==nil or type(record)=="string","Invalid profile record")
    return {owner=key,untilTime=now+180,snapshot=record}
end
function L.commit(record,key,now,raw,final)
    if type(record)~="table" or record.owner~=key then
        if final and record==raw then return raw end -- retry of a completed release
        return nil
    end
    if final then return raw end
    return {owner=key,untilTime=now+180,snapshot=raw}
end
return L

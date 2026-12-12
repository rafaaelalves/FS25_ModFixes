ModFixesRegistry={}
local R=ModFixesRegistry
R.__index=R
function R.new() return setmetatable({definitions={},rows={},order={}},R) end
function R:register(def)
    assert(type(def.id)=="string" and type(def.prepare)=="function" and not self.definitions[def.id])
    self.definitions[def.id]=def
    self.order[#self.order+1]=def.id
    self.rows[def.id]={state="PENDING",count=0,hooks={}}
end
local function detach(row)
    row.active=false
    row.pendingClose=nil
    local drift=0
    for i=#row.hooks,1,-1 do
        local h=row.hooks[i]
        if h.target[h.key]==h.wrapper then h.target[h.key]=h.original else drift=drift+1 end
    end
    row.hooks={}
    return drift
end
function R:disable(id,reason)
    local row=self.rows[id]
    if not row then return false end
    row.drift=(row.drift or 0)+detach(row)
    row.state="DISABLED";row.reason=reason or "USER"
    return true
end
function R:install(id,env)
    local row,def=self.rows[id],self.definitions[id]
    if not row or row.state~="PENDING" then return false end
    local ok,specs,why=pcall(def.prepare,env)
    if not ok or type(specs)~="table" or #specs==0 then
        row.state=ok and why=="OWNER_PATCH_SUPERSEDES" and "SUPERSEDED" or "UNSUPPORTED";row.reason=ok and (why or "CONTRACT") or "PREPARE_ERROR";return false
    end
    -- Validate whole set before changing any callable.
    for i,s in ipairs(specs) do
        if type(s.target)~="table" or type(s.key)~="string" or type(s.target[s.key])~="function" or type(s.invoke)~="function" then
            row.state="UNSUPPORTED";row.reason="MISSING_METHOD";return false
        end
        for j=1,i-1 do
            if specs[j].target==s.target and specs[j].key==s.key then
                row.state="UNSUPPORTED";row.reason="DUPLICATE_METHOD";return false
            end
        end
    end
    local token={}
    row.token=token
    for _,s in ipairs(specs) do
        local original=s.target[s.key]
        local invoke=s.invoke
        local h={target=s.target,key=s.key,original=original}
        h.wrapper=function(...)
            if not row.active or row.token~=token then return original(...) end
            return invoke(row,original,...)
        end
        row.hooks[#row.hooks+1]=h
    end
    local installed,err=pcall(function()
        for _,h in ipairs(row.hooks) do h.target[h.key]=h.wrapper end
    end)
    if not installed then
        detach(row);row.state="FAILED";row.reason="INSTALL_ERROR";return false
    end
    row.active=true;row.state="ACTIVE";row.reason="AUDITED_CONTRACT"
    return true
end
function R:check()
    for _,id in ipairs(self.order) do
        local row=self.rows[id]
        if row.active then
            for _,h in ipairs(row.hooks) do
                if h.target[h.key]~=h.wrapper then
                    self:disable(id,"HOOK_CHANGED");break
                end
            end
        end
    end
end
function R:stop()
    for _,id in ipairs(self.order) do self:disable(id,"MAP_UNLOAD") end
end

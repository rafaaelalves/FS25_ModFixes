ModFixesDetector={}
local D=ModFixesDetector
function D.reifen()
    if not g_modManager or type(g_modManager.getActiveMods)~="function"
        or type(g_modManager.getModByName)~="function" then return nil,"WAIT_MANAGER",true end
    local active=g_modManager:getActiveMods()
    if type(active)~="table" then return nil,"WAIT_ACTIVE_MODS",true end
    local names={}
    for key,mod in pairs(active) do
        local name=type(mod)=="string" and mod or (type(mod)=="table" and (mod.name or mod.modName or mod.id)) or (type(key)=="string" and key)
        if type(name)=="string" and (name=="FS25_Reifenverschleiss" or name:sub(1,#"FS25_Reifenverschleiss_RELEASE_")=="FS25_Reifenverschleiss_RELEASE_") then names[name]=true end
    end
    local n,count=nil,0
    for name in pairs(names) do n=name;count=count+1 end
    if count~=1 then return nil,count==0 and "ABSENT" or "AMBIGUOUS" end
    local info=g_modManager:getModByName(n)
    local version=info and (info.version or info.versionString or (info.modDesc and (info.modDesc.version or info.modDesc.versionString)))
    if tostring(version)~="1.2.2.70" then return nil,"VERSION:"..tostring(version) end
    local env=_G[n]
    local c=type(env)=="table" and env.ReifenVerschleissCore
    if type(c)~="table" or type(c.getCompatibilityApiVersion)~="function" then return nil,"WAIT_CORE",true end
    local ok,api=pcall(c.getCompatibilityApiVersion)
    if not ok or api~=1 or c.VERSION~="DEV_1_2_2_68_COMPAT_API_TEST" then return nil,"API_OR_SOURCE_MARKER" end
    -- No double application with the previously delivered local patch.
    if c.LOCAL_LIFECYCLE_PATCH_VERSION~=nil
        and not (c.LOCAL_LIFECYCLE_PATCH_VERSION=="2026-12-11.2"
            and c.MF_RESIDUAL_CONTRACT=="RV_OWNER_RESIDUAL_V2"
            and type(c.getOwnerExtensionApiVersion)=="function"
            and c.getOwnerExtensionApiVersion()==1) then return nil,"LOCAL_PATCH_PRESENT" end
    if c.LOCAL_CONTACT_PATCH_VERSION~=nil
        and not (c.LOCAL_CONTACT_PATCH_VERSION=="2026-12-11.4"
            and c.LOCAL_LIFECYCLE_PATCH_VERSION=="2026-12-11.2"
            and c.MF_RESIDUAL_CONTRACT=="RV_OWNER_RESIDUAL_V2") then return nil,"UNKNOWN_CONTACT_PATCH" end
    return env,n
end

-- Each family resolves its own prerequisites. Never infer active from installed.
function D.courseplayPersonnel()
    if not g_modManager or type(g_modManager.getActiveMods)~="function"
        or type(g_modManager.getModByName)~="function" then return nil,"WAIT_MANAGER",true end
    local active=g_modManager:getActiveMods()
    if type(active)~="table" then return nil,"WAIT_ACTIVE_MODS",true end
    local names={}
    for key,mod in pairs(active) do
        local n=type(mod)=="string" and mod or (type(mod)=="table" and (mod.name or mod.modName or mod.id)) or (type(key)=="string" and key)
        if type(n)=="string" then names[n]=true end
    end
    if names.FS25_CourseplayPersonnelCompat then return nil,"STANDALONE_PRESENT" end
    if not names.FS25_Courseplay or not names.FS25_PersonnelManagement then return nil,"ABSENT" end
    local function version(n)
        local info=g_modManager:getModByName(n)
        return tostring(info and (info.version or info.versionString or (info.modDesc and (info.modDesc.version or info.modDesc.versionString))))
    end
    local pm=version("FS25_PersonnelManagement")
    if version("FS25_Courseplay")~="8.1.0.3" or (pm~="1.1.4.2" and pm~="1.1.4.5") then
        return nil,"PAIR_VERSION:"..version("FS25_Courseplay").."/"..version("FS25_PersonnelManagement")
    end
    if type(AIJobStartRequestEvent)~="table" or type(AIJobStartRequestEvent.new)~="function" then
        return nil,"WAIT_EVENT",true
    end
    return {event=AIJobStartRequestEvent}
end

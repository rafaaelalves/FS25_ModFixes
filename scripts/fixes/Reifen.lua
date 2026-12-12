-- Original addon code. No vendor functions are copied or replaced.
ModFixesReifen={}
local F=ModFixesReifen
local function retired(v)
    -- A missing root/shape during rebuild does NOT prove deletion.
    return type(v)=="table" and (v.isDeleted==true or v.isDeleting==true)
end
local function clearSelection(row,self)
    local v=self.currentVehicle
    if not retired(v) then return end
    self.currentVehicle=nil
    self.manifest=nil
    self.tireWearManifest=nil
    if self.lastVehicleForMotion==v then self.lastVehicleForMotion=nil end
    row.count=row.count+1
    -- No private-state access, wear reset or persistence change.
end
local function method(t,key,invoke) return {target=t,key=key,invoke=invoke} end
local function ownerCoversPublicGuards(env)
    local c=env.ReifenVerschleissCore
    return c and c.LOCAL_LIFECYCLE_PATCH_VERSION=="2026-12-11.2"
        and c.MF_RESIDUAL_CONTRACT=="RV_OWNER_RESIDUAL_V2"
end
function F.register(reg)
    reg:register({id="RV_RETIRED_CORE",detect=ModFixesDetector.reifen,prepare=function(env)
        if ownerCoversPublicGuards(env) then return nil,"OWNER_PATCH_SUPERSEDES" end
        local c=env.ReifenVerschleissCore
        return {
            method(c,"update",function(row,original,self,...)
                clearSelection(row,self)
                return original(self,...)
            end),
            method(c,"setVehicle",function(row,original,self,vehicle,...)
                clearSelection(row,self)
                if retired(vehicle) then row.count=row.count+1;return end
                return original(self,vehicle,...)
            end),
            method(c,"processAutomatedVehicleUpdate",function(row,original,self,vehicle,...)
                if retired(vehicle) then row.count=row.count+1;return end
                return original(self,vehicle,...)
            end)
        }
    end})
    reg:register({id="RV_RETIRED_VISUAL",detect=ModFixesDetector.reifen,prepare=function(env)
        if ownerCoversPublicGuards(env) then return nil,"OWNER_PATCH_SUPERSEDES" end
        local v,m=env.ReifenVerschleissVisual,env.RPMudOverlayCompatibility
        return {
            method(v,"refreshVehicleWearVisualsImmediate",function(row,original,vehicle,...)
                if retired(vehicle) then row.count=row.count+1;return end
                return original(vehicle,...)
            end),
            method(v,"refreshAttachedImplementVisuals",function(row,original,vehicle,...)
                if retired(vehicle) then row.count=row.count+1;return 0 end
                return original(vehicle,...)
            end),
            method(m,"refreshVehicleImmediate",function(row,original,self,vehicle,...)
                if retired(vehicle) then row.count=row.count+1;return end
                return original(self,vehicle,...)
            end)
        }
    end})
    reg:register({id="RV_EWFS_RETIRED",detect=ModFixesDetector.reifen,prepare=function(env)
        local w=env.ReifenVerschleissWegfahrsperre
        if type(w)~="table" or w.VERSION~="TEST2_3_30_EWFS_ALL_GAS_PATHS"
            or type(w.registeredVehicles)~="table" or type(w.nodeVehicles)~="table"
            or type(w.shapeVehicles)~="table" or type(w.lockedVehicles)~="table" then
            return nil,"EWFS_CONTRACT"
        end
        -- V2 core ABI is unchanged; the separate EWFS ownership revision
        -- preserves the public cache tables consumed by this correction.
        if w.LOCAL_EWFS_PATCH_VERSION~=nil
            and w.LOCAL_EWFS_PATCH_VERSION~="2026-12-11.3" then return nil,"UNKNOWN_EWFS_PATCH" end
        local function guard(row,original,v,...)
            if retired(v) then row.count=row.count+1;return end
            return original(v,...)
        end
        local elapsed=1000
        local function cleanup(row)
            local removed={}
            -- Only final deletion proves the old object's lock is no
            -- longer needed. Never infer deletion from a missing shape.
            for _,key in ipairs({"registeredVehicles","lockedVehicles","startTime","lockedSpeedLimit",
                "originalBrakeForce","controlVehicleWrapped","adWearCruiseOriginal","adWearCruiseLastCap","rollerMaxForwardSpeedState"}) do
                local t=w[key]
                if type(t)=="table" then
                    for v in pairs(t) do
                        if type(v)=="table" and v.isDeleted==true then t[v]=nil;removed[v]=true end
                    end
                end
            end
            for _,key in ipairs({"nodeVehicles","shapeVehicles"}) do
                for id,v in pairs(w[key]) do
                    if type(v)=="table" and v.isDeleted==true then w[key][id]=nil;removed[v]=true end
                end
            end
            for _ in pairs(removed) do row.count=row.count+1 end
        end
        return {
            method(w,"registerVehicle",guard),method(w,"refreshVehicleState",guard),
            method(w,"reset",guard),
            method(w,"update",function(row,original,dt,...)
                -- Inspect the owner maps at most 1Hz, no extra fleet scan.
                -- Private mission discovery remains the owner's job.
                if type(dt)=="number" and dt>=0 and dt<math.huge then
                    elapsed=elapsed+dt
                    if elapsed>=1000 then elapsed=0;cleanup(row) end
                end
                return original(dt,...)
            end)
        }
    end})
end

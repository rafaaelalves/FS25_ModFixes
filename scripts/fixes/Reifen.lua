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
function F.register(reg)
    reg:register({id="RV_RETIRED_CORE",prepare=function(env)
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
    reg:register({id="RV_RETIRED_VISUAL",prepare=function(env)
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
end

dofile("scripts/Config.lua")
dofile("scripts/ModDetector.lua")
dofile("scripts/FixRegistry.lua")
dofile("scripts/fixes/Reifen.lua")
dofile("scripts/Core.lua")
local calls=0
local function original(...) calls=calls+1;return 7,nil,9 end
local c={VERSION="DEV_1_2_2_68_COMPAT_API_TEST",getCompatibilityApiVersion=function()return 1 end,
    update=original,processAutomatedVehicleUpdate=original,
    setVehicle=function(self,v)if v~=nil then self.currentVehicle=v end;return original()end}
local visual={refreshVehicleWearVisualsImmediate=original,refreshAttachedImplementVisuals=original}
local overlay={refreshVehicleImmediate=original}
local env={ReifenVerschleissCore=c,ReifenVerschleissVisual=visual,RPMudOverlayCompatibility=overlay}
local name="FS25_Reifenverschleiss"
_G[name]=env
local active={name}
local version="1.2.2.70"
g_modManager={getActiveMods=function()return active end,getModByName=function()return {version=version}end}
assert(ModFixesDetector.reifen()==env)
version="1.2.2.71";assert(not ModFixesDetector.reifen());version="1.2.2.70"
active={name,name.."_RELEASE_x"};assert(not ModFixesDetector.reifen());active={name}
c.LOCAL_LIFECYCLE_PATCH_VERSION="x";assert(not ModFixesDetector.reifen());c.LOCAL_LIFECYCLE_PATCH_VERSION=nil
local r=ModFixesRegistry.new();ModFixesReifen.register(r)
assert(r:install("RV_RETIRED_CORE",env));assert(r:install("RV_RETIRED_VISUAL",env))
local live={rootNode=0}
local dead={isDeleted=true};local deleting={isDeleting=true}
c.currentVehicle=live;c.manifest={};c.tireWearManifest={};c.wear=0.6
local a,b,d=c:update(16);assert(a==7 and b==nil and d==9 and c.currentVehicle==live)
c:setVehicle(nil);assert(c.currentVehicle==live)
local before=calls;c:setVehicle(dead);assert(calls==before and c.currentVehicle==live)
c.currentVehicle=dead;c.lastVehicleForMotion=dead
c:update(16);assert(c.currentVehicle==nil and c.manifest==nil and c.tireWearManifest==nil and c.lastVehicleForMotion==nil and c.wear==0.6)
before=calls;c:processAutomatedVehicleUpdate(deleting,16);assert(calls==before)
assert(visual.refreshAttachedImplementVisuals(dead)==0);visual.refreshVehicleWearVisualsImmediate(dead);overlay:refreshVehicleImmediate(dead);assert(calls==before)
visual.refreshAttachedImplementVisuals(live);assert(calls==before+1)
local captured=c.update
local outer=function(...)return captured(...)end
c.update=outer;r:check()
assert(r.rows.RV_RETIRED_CORE.reason=="HOOK_CHANGED" and c.update==outer and c.setVehicle~=nil)
assert(c.processAutomatedVehicleUpdate==original)
c.currentVehicle=dead;c:update(16);assert(c.currentVehicle==dead) -- dormant captured wrapper
r:stop();assert(visual.refreshAttachedImplementVisuals==original and c.update==outer)
c.update=original
-- Incomplete group fails before any replacement.
local r2=ModFixesRegistry.new();ModFixesReifen.register(r2)
local saved=c.processAutomatedVehicleUpdate;c.processAutomatedVehicleUpdate=nil
assert(not r2:install("RV_RETIRED_CORE",env) and c.update==original)
c.processAutomatedVehicleUpdate=saved
-- Rejected owner errors and nil holes are not swallowed.
local r3=ModFixesRegistry.new();ModFixesReifen.register(r3)
local bad=function()error("owner exception",0)end
c.update=bad;assert(r3:install("RV_RETIRED_CORE",env))
local ok,err=pcall(c.update,c,16);assert(not ok and err=="owner exception")
r3:stop();assert(c.update==bad);c.update=original
-- Lifecycle: unknown MP state refuses; confirmed SP installs, unload restores.
g_server={};g_currentMission={missionDynamicInfo={isMultiplayer=true}}
ModFixes:loadMap();ModFixes:update(16000);assert(ModFixes.registry.rows.RV_RETIRED_CORE.state=="UNSUPPORTED")
ModFixes:deleteMap()
g_currentMission.missionDynamicInfo.isMultiplayer=false
ModFixes:loadMap();ModFixes:update(1000);assert(ModFixes.registry.rows.RV_RETIRED_CORE.state=="ACTIVE")
ModFixes:consoleDisable("RV_RETIRED_CORE");assert(c.update==original)
ModFixes:deleteMap();assert(visual.refreshAttachedImplementVisuals==original)
print("ModFixes foundation harness: OK")

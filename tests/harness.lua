dofile("scripts/Config.lua")
dofile("scripts/ModDetector.lua")
dofile("scripts/FixRegistry.lua")
dofile("scripts/fixes/Reifen.lua")
dofile("scripts/fixes/CourseplayPersonnel.lua")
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

-- EWFS: completed deletion removes public references, while a merely
-- deleting object's existing lock and a live object's state stay intact.
local w={VERSION="TEST2_3_30_EWFS_ALL_GAS_PATHS",registeredVehicles={},lockedVehicles={},startTime={},
    nodeVehicles={},shapeVehicles={},rollerMaxForwardSpeedState={},
    update=original,registerVehicle=original,refreshVehicleState=original,reset=original}
env.ReifenVerschleissWegfahrsperre=w
local ew=ModFixesRegistry.new();ModFixesReifen.register(ew)
assert(ew:install("RV_EWFS_RETIRED",env))
for _,v in ipairs({live,dead,deleting}) do w.registeredVehicles[v]=true;w.lockedVehicles[v]=true;w.startTime[v]=10;w.rollerMaxForwardSpeedState[v]={original=10} end
w.nodeVehicles[1]=dead;w.nodeVehicles[2]=live;w.nodeVehicles[3]=deleting
w.shapeVehicles[10]=dead;w.shapeVehicles[11]=live
local before=calls
w.registerVehicle(dead);w.refreshVehicleState(deleting);w.reset(dead);assert(calls==before)
local a,b,d=w.update(16);assert(a==7 and b==nil and d==9)
assert(w.registeredVehicles[dead]==nil and w.nodeVehicles[1]==nil and w.shapeVehicles[10]==nil)
assert(w.rollerMaxForwardSpeedState[dead]==nil and w.lockedVehicles[dead]==nil)
assert(w.registeredVehicles[live] and w.registeredVehicles[deleting] and w.lockedVehicles[deleting])
assert(w.nodeVehicles[2]==live and w.shapeVehicles[11]==live)
assert(ew.rows.RV_EWFS_RETIRED.count==4)
ew:stop();assert(w.update==original and w.reset==original)
w.VERSION="unknown";local no=ModFixesRegistry.new();ModFixesReifen.register(no)
assert(not no:install("RV_EWFS_RETIRED",env))
print("EWFS retired public boundary harness: OK")

-- Only the exact residual owner contract is admitted. Its private
-- lifecycle work supersedes the public core/visual fallback groups.
w.VERSION="TEST2_3_30_EWFS_ALL_GAS_PATHS"
c.LOCAL_LIFECYCLE_PATCH_VERSION="2026-12-11.2";c.MF_RESIDUAL_CONTRACT="RV_OWNER_RESIDUAL_V2"
c.getOwnerExtensionApiVersion=function()return 1 end
assert(ModFixesDetector.reifen()==env)
local mix=ModFixesRegistry.new();ModFixesReifen.register(mix)
assert(not mix:install("RV_RETIRED_CORE",env) and mix.rows.RV_RETIRED_CORE.reason=="OWNER_PATCH_SUPERSEDES" and mix.rows.RV_RETIRED_CORE.state=="SUPERSEDED")
assert(not mix:install("RV_RETIRED_VISUAL",env) and mix:install("RV_EWFS_RETIRED",env))
mix:stop()
c.MF_RESIDUAL_CONTRACT="unknown";assert(not ModFixesDetector.reifen())
c.MF_RESIDUAL_CONTRACT="RV_OWNER_RESIDUAL_V2";c.getOwnerExtensionApiVersion=function()return 2 end
assert(not ModFixesDetector.reifen())
print("Exact residual owner boundary: OK")

-- Audited EWFS-only follow-up: preserve core/visual supersession and public
-- retirement cleanup, including table-valued brake ownership records.
c.getOwnerExtensionApiVersion=function()return 1 end
w.LOCAL_EWFS_PATCH_VERSION="2026-12-11.3"
assert(ModFixesDetector.reifen()==env)
local final=ModFixesRegistry.new();ModFixesReifen.register(final)
assert(not final:install("RV_RETIRED_CORE",env) and not final:install("RV_RETIRED_VISUAL",env))
assert(final:install("RV_EWFS_RETIRED",env))
w.originalBrakeForce={[dead]={motor={},base=4,last=104},[live]={motor={},base=6,last=106}}
w.registeredVehicles[dead]=true;w.update(16)
assert(w.originalBrakeForce[dead]==nil and w.originalBrakeForce[live].last==106)
final:stop()
w.LOCAL_EWFS_PATCH_VERSION="unknown"
local unknownEW=ModFixesRegistry.new();ModFixesReifen.register(unknownEW)
assert(not unknownEW:install("RV_EWFS_RETIRED",env) and unknownEW.rows.RV_EWFS_RETIRED.reason=="UNKNOWN_EWFS_PATCH")
assert(w.update==original)
print("EWFS ownership follow-up contract: OK")

-- Exact contact-readiness follow-up retains the core API and supersession.
w.LOCAL_EWFS_PATCH_VERSION="2026-12-11.3"
c.LOCAL_CONTACT_PATCH_VERSION="2026-12-11.4"
assert(ModFixesDetector.reifen()==env)
local contact=ModFixesRegistry.new();ModFixesReifen.register(contact)
assert(not contact:install("RV_RETIRED_CORE",env) and not contact:install("RV_RETIRED_VISUAL",env))
assert(contact:install("RV_EWFS_RETIRED",env));contact:stop()
c.LOCAL_CONTACT_PATCH_VERSION="unknown";assert(not ModFixesDetector.reifen())
print("Contact readiness follow-up contract: OK")

-- No Reifen required. Confirm exact pair, late event discovery, returns,
-- stale work, unload, drift, independent failures and standalone exclusion.
active={"FS25_Courseplay","FS25_PersonnelManagement"}
local versions={FS25_Courseplay="8.1.0.3",FS25_PersonnelManagement="1.1.4.2"}
g_modManager.getModByName=function(_,n)return {version=versions[n]}end
local cpFrame={startJobPending=true}
local cpMenu={isOpen=true,pageCourseGenerator=cpFrame}
local closes=0
cpMenu.exitMenu=function(self)closes=closes+1;self.isOpen=false;cpFrame.startJobPending=false end
g_gui={guis={CpInGameMenu={target=cpMenu}}}
local marked={helperPersonnelCancelStart=true}
local normal={}
local constructor=function(mark)
    if mark=="error" then error("native error",0) end
    return mark and marked or normal,nil,9
end
AIJobStartRequestEvent=nil
ModFixes:loadMap();ModFixes:update(1000)
assert(ModFixes.registry.rows.RV_RETIRED_CORE.state=="INACTIVE")
assert(ModFixes.registry.rows.CP_PM_HANDOFF.state=="PENDING")
AIJobStartRequestEvent={new=constructor};ModFixes:update(1000)
local cpRow=ModFixes.registry.rows.CP_PM_HANDOFF
assert(cpRow.state=="ACTIVE")
local e,h,t=AIJobStartRequestEvent.new(false);assert(e==normal and h==nil and t==9)
ModFixes:update(16);assert(closes==0)
e,h,t=AIJobStartRequestEvent.new(true);assert(e==marked and h==nil and t==9 and closes==0)
ModFixes:update(16);assert(closes==1 and cpRow.count==1 and not cpMenu.isOpen)
local ok,err=pcall(AIJobStartRequestEvent.new,"error");assert(not ok and err=="native error")
cpMenu.isOpen=true;cpFrame.startJobPending=true
AIJobStartRequestEvent.new(true);cpFrame.startJobPending=false
ModFixes:update(16);assert(closes==1)
cpFrame.startJobPending=true;AIJobStartRequestEvent.new(true)
g_gui.guis.CpInGameMenu={target={isOpen=true,pageCourseGenerator={startJobPending=true}}}
ModFixes:update(16);assert(closes==1)
g_gui.guis.CpInGameMenu={target=cpMenu}
AIJobStartRequestEvent.new(true);ModFixes:deleteMap();assert(AIJobStartRequestEvent.new==constructor)
ModFixes:loadMap();ModFixes:update(1000);assert(closes==1)
AIJobStartRequestEvent.new(true)
local wrapped=AIJobStartRequestEvent.new
local outer=function(...)return wrapped(...)end
AIJobStartRequestEvent.new=outer
ModFixes:update(16);assert(closes==1)
ModFixes:update(1000);assert(ModFixes.registry.rows.CP_PM_HANDOFF.reason=="HOOK_CHANGED")
ModFixes:deleteMap();assert(AIJobStartRequestEvent.new==outer)
AIJobStartRequestEvent.new=constructor
active={"FS25_Courseplay","FS25_PersonnelManagement","FS25_CourseplayPersonnelCompat"}
ModFixes:loadMap();ModFixes:update(1000)
assert(ModFixes.registry.rows.CP_PM_HANDOFF.state=="SUPERSEDED" and AIJobStartRequestEvent.new==constructor)
ModFixes:deleteMap()
active={"FS25_Courseplay","FS25_PersonnelManagement"}
versions.FS25_PersonnelManagement="1.1.4.5"
ModFixes:loadMap();ModFixes:update(1000)
assert(ModFixes.registry.rows.CP_PM_HANDOFF.state=="ACTIVE")
ModFixes:deleteMap();assert(AIJobStartRequestEvent.new==constructor)
versions.FS25_PersonnelManagement="9.0.0.0"
ModFixes:loadMap();ModFixes:update(1000)
assert(ModFixes.registry.rows.CP_PM_HANDOFF.state=="UNSUPPORTED" and AIJobStartRequestEvent.new==constructor)
ModFixes:deleteMap()
print("Independent CP/PM handoff harness: OK")

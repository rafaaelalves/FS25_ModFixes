ModFixes={VERSION="0.2.0.0"}
local M=ModFixes
local function out(s) print("[ModFixes] "..s) end
local function singlePlayer()
    local mission=g_currentMission
    if not mission or g_server==nil then return false end
    local dynamic=mission.missionDynamicInfo
    if dynamic and dynamic.isMultiplayer~=nil then return dynamic.isMultiplayer==false end
    if type(mission.getIsMultiplayer)=="function" then
        local ok,v=pcall(mission.getIsMultiplayer,mission)
        return ok and v==false
    end
    return false
end
function M:loadMap()
    if self.registry then self.registry:stop() end
    self.registry=ModFixesRegistry.new()
    ModFixesReifen.register(self.registry)
    ModFixesCourseplayPersonnel.register(self.registry)
    self.elapsed=0;self.checkMs=0;self.finished=false;self.nextAttempt=ModFixesConfig.startupDelayMs
    if type(addConsoleCommand)=="function" then
        addConsoleCommand("mfStatus","Show ModFixes status","consoleStatus",self)
        addConsoleCommand("mfDisable","Disable one correction for this session","consoleDisable",self)
    end
    for _,id in ipairs(self.registry.order) do
        if ModFixesConfig.enabled~=true or ModFixesConfig.fixes[id]~=true then self.registry:disable(id,"CONFIG") end
    end
    out("VERSION="..self.VERSION.." scope=SP experimental=true")
end
function M:consoleStatus()
    if not self.registry then return "No mission" end
    for _,id in ipairs(self.registry.order) do
        local row=self.registry.rows[id]
        out(id.." state="..row.state.." reason="..tostring(row.reason).." interventions="..row.count.." drift="..(row.drift or 0)..(row.lastHandoff and (" handoff="..row.lastHandoff) or ""))
    end
    return "ModFixes status written to log"
end
function M:consoleDisable(id)
    if not self.registry or not self.registry:disable(id,"USER") then return "Unknown fix" end
    self:consoleStatus()
    return "Disabled for this session"
end
function M:update(dt)
    if not self.registry then return end
    dt=tonumber(dt) or 0
    if dt~=dt or dt<0 or dt==math.huge then return end
    self.elapsed=self.elapsed+dt
    if not self.finished and self.elapsed>=self.nextAttempt then
        self.nextAttempt=self.elapsed+1000
        local sp=singlePlayer()
        local pending=false
        for _,id in ipairs(self.registry.order) do
            local row,def=self.registry.rows[id],self.registry.definitions[id]
            if row.state=="PENDING" then
                local env,why,retry
                if sp then
                    local ok
                    ok,env,why,retry=pcall(def.detect)
                    if not ok then env=nil;why="DETECTOR_ERROR";retry=false end
                else why="SP_NOT_CONFIRMED";retry=true end
                if env then self.registry:install(id,env)
                elseif not retry or self.elapsed>=ModFixesConfig.startupDeadlineMs then
                    row.state=why=="ABSENT" and "INACTIVE" or
                        (why=="STANDALONE_PRESENT" and "SUPERSEDED" or "UNSUPPORTED")
                    row.reason=why
                else pending=true end
            end
        end
        self.finished=not pending
        if self.finished then self:consoleStatus() end
    end
    self.checkMs=self.checkMs+dt
    if self.checkMs>=1000 then
        self.checkMs=0
        self.registry:check()
    end
    for _,id in ipairs(self.registry.order) do
        local row,def=self.registry.rows[id],self.registry.definitions[id]
        if row.active and def.tick then def.tick(row) end
    end
end
function M:deleteMap()
    if self.registry then self:consoleStatus();self.registry:stop();self.registry=nil end
    if type(removeConsoleCommand)=="function" then
        removeConsoleCommand("mfStatus");removeConsoleCommand("mfDisable")
    end
end
if type(addModEventListener)=="function" then addModEventListener(M) end

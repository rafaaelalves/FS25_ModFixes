-- Independent handoff, based on the observed public event marker and GUI.
ModFixesCourseplayPersonnel={}
local F=ModFixesCourseplayPersonnel
local function pack(...) return {n=select("#",...),...} end
local unpackValues=table.unpack or unpack
local function resolve()
    local entry=g_gui and type(g_gui.guis)=="table" and g_gui.guis.CpInGameMenu
    local menu=type(entry)=="table" and (entry.target or entry)
    return menu, type(menu)=="table" and menu.pageCourseGenerator
end
local function isOpen(menu)
    if type(menu)~="table" then return false end
    if menu.isOpen==true then return true end
    if type(menu.getIsOpen)=="function" then
        local ok,v=pcall(menu.getIsOpen,menu)
        if ok and v==true then return true end
    end
    local current=g_gui and g_gui.currentGui
    return current==menu or (type(current)=="table" and
        (current.target==menu or current.name=="CpInGameMenu"))
end
local function report(row,reason)
    row.lastHandoff=reason
    if not row.reported then row.reported={} end
    if not row.reported[reason] then
        row.reported[reason]=true
        print("[ModFixes] CP_PM_HANDOFF "..reason)
    end
end
function F.register(reg)
    reg:register({id="CP_PM_HANDOFF",detect=ModFixesDetector.courseplayPersonnel,
        prepare=function(env)
            return {{target=env.event,key="new",invoke=function(row,original,...)
                local results=pack(original(...))
                local event=results[1]
                if type(event)=="table" and event.helperPersonnelCancelStart==true then
                    local menu,frame=resolve()
                    if type(frame)=="table" and frame.startJobPending==true and
                        isOpen(menu) and type(menu.exitMenu)=="function" then
                        row.pendingClose={menu=menu,frame=frame}
                    end
                end
                return unpackValues(results,1,results.n)
            end}}
        end,
        tick=function(row)
            local pending=row.pendingClose
            if not pending then return end
            row.pendingClose=nil
            -- Never close a replacement menu, a completed/cancelled start,
            -- or a menu whose hook was superseded before this update.
            for _,h in ipairs(row.hooks) do
                if h.target[h.key]~=h.wrapper then report(row,"HOOK_CHANGED");return end
            end
            local menu,frame=resolve()
            if menu~=pending.menu or frame~=pending.frame or frame.startJobPending~=true
                or not isOpen(menu) or type(menu.exitMenu)~="function" then
                report(row,"STALE_HANDOFF_DISCARDED");return
            end
            local ok=pcall(menu.exitMenu,menu)
            if ok and not isOpen(menu) then
                row.count=row.count+1;report(row,"CLOSED")
            else
                -- Do not call an unverified alternative GUI method or
                -- clear another owner's job/subscription on failure.
                report(row,ok and "MENU_STILL_OPEN" or "CLOSE_ERROR")
            end
        end})
end

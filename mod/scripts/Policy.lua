-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

-- Bounded local A/B/A qualification policy. Update cadence is a proxy, not
-- GPU utilization, VRAM pressure or displayed frame time. No disk/network IO.
SmartVRAMPolicy = {}
local M = SmartVRAMPolicy
local function call(fn, ...)
    if type(fn) ~= "function" then return false, nil end
    return pcall(fn, ...)
end
local function finite(v)
    return type(v) == "number" and v == v and math.abs(v) < math.huge
end
local function stats(values)
    if #values < 120 then return nil end
    table.sort(values)
    return {median=values[math.ceil(#values*0.50)], p95=values[math.ceil(#values*0.95)],
        p99=values[math.ceil(#values*0.99)]}
end
function M.benefit(a,b,c)
    if not a or not b or not c or a.p95 < 12 then return false end
    local gain = math.min(a.p95-b.p95, c.p95-b.p95)
    return b.p95 <= a.p95*0.95 and b.p95 <= c.p95*0.95
        and gain > math.abs(a.p95-c.p95)
        and b.median <= math.min(a.median,c.median)
        and b.p99 <= math.max(a.p99,c.p99)
end
-- Count update callbacks because the game clock can pause in a menu.
local retryDelays = {6, 18, 54}
function M.new(e, runtime, action, log)
    local p = {}
    local phase, since, last, owner, role, original = "WAIT", nil, nil, nil, nil, nil
    local values, a, b = {}, nil, nil
    local nextCheck, equalTicks = 0, 0
    local retries, waitUpdates = 0, nil
    local function note(s) log("[SmartVRAM] " .. s) end
    local function change(name, t)
        phase, since, values = name, t, {}
        note(name)
    end
    local function scheduleRestore(result)
        if result == "restore-read-unverified" or result == "restore-readback-unverified" then
            waitUpdates = retryDelays[retries + 1]
            if waitUpdates then return end
        end
        note("Unresolved restoration (" .. result .. "); trials stopped. Check graphics settings.")
    end
    local function retryRestore()
        if not waitUpdates then return end
        waitUpdates = waitUpdates - 1
        if waitUpdates > 0 then return end
        retries, waitUpdates = retries + 1, nil
        -- Go through the same scope, current-value and enum checks as before.
        local result = runtime:restore()
        note("RESTORE " .. result .. " (retry " .. retries .. ")")
        local _, pending = runtime:status()
        if pending then scheduleRestore(result) end
    end
    local function endTrial(reason, t, terminal, priorResult)
        local result = priorResult or runtime:restore()
        local _, pending, disabled = runtime:status()
        note("RESTORE " .. result .. " (" .. reason .. ")")
        if pending or disabled or (result ~= "idle" and result ~= "restored") or terminal then
            change("STOP", t)
            if pending then scheduleRestore(result) end
        else
            change("COOLDOWN", t)
        end
    end
    local function eligible(r)
        local m = e.g_currentMission
        if r ~= "sp" and r ~= "host" and r ~= "client" then return false end
        if type(m) ~= "table" or m.isMissionStarted ~= true or m.isRunning ~= true or m.isPlayerFrozen == true then return false end
        if type(e.g_gui) ~= "table" then return false end
        local ok, shown = call(e.g_gui.getIsGuiVisible, e.g_gui)
        return ok and shown == false, m, r
    end
    local function apply(t, nextPhase)
        local status, cleanup = runtime:apply()
        if status ~= "applied" then endTrial("apply-failed", t, true, cleanup); return end
        nextCheck = t + 1
        note("APPLIED " .. tostring(action.select(original)) .. " (baseline " .. tostring(original) .. ") role=" .. tostring(role))
        change(nextPhase,t)
    end
    function p:status() return phase end
    function p:update()
        if phase == "STOP" then return retryRestore() end
        local current, pending, disabled = runtime:status()
        if not pending and (e.g_dedicatedServerInfo ~= nil or e.GS_IS_CONSOLE_VERSION or e.GS_IS_MOBILE_VERSION) then return end
        local ok, t = call(e.getTimeSec)
        local allowed, mission, currentRole = eligible(current)
        if disabled then endTrial("runtime-disabled", last or 0, true); return end
        if not ok or not finite(t) or t < 0 or (last and t < last) then
            endTrial("clock-unverified", last or 0, true); return
        end
        if last and t == last then equalTicks = equalTicks+1 else equalTicks = 0 end
        if equalTicks >= 120 then endTrial("clock-stalled",t,true); return end
        if owner and (mission ~= owner or currentRole ~= role) and allowed then
            endTrial("mission-or-role-changed", t, true); return
        end
        if not allowed then
            if pending or (phase ~= "WAIT" and phase ~= "COOLDOWN") then endTrial("not-gameplay", t, false) end
            last = nil
            return
        end
        if not owner then owner, role = mission, currentRole end
        local elapsed = last and (t-last) or nil
        last = t
        if elapsed and elapsed > 0.25 then
            endTrial("update-gap", t, false); return
        end
        if phase == "WAIT" then
            original = action.baseline()
            if original == nil then change("STOP",t); return end
            change("WARM",t); return
        end
        if phase == "COOLDOWN" then
            if t-since >= 120 then
                if action.baseline() ~= original then change("STOP",t); return end
                change("WARM",t)
            end
            return
        end
        -- Check lease ownership/capability periodically while active.
        if pending and t >= nextCheck then
            nextCheck = t+1
            local status, cleanup = runtime:apply()
            if status ~= "unchanged" then endTrial("ownership-or-capability", t, true, cleanup); return end
        elseif not pending and (phase == "B_WARM" or phase == "B" or phase == "ACTIVE") then
            endTrial("lease-lost",t,true); return
        end
        if phase == "WARM" then
            if t-since >= 15 then change("A1",t) end
            return
        elseif phase == "B_WARM" then
            if t-since >= 3 then change("B",t) end
            return
        elseif phase == "A2_WARM" then
            if t-since >= 3 then change("A2",t) end
            return
        elseif phase == "ACTIVE" then
            if t-since >= 60 then endTrial("bounded-treatment",t,false) end
            return
        end
        if elapsed and elapsed > 0 then
            if #values >= 20000 then endTrial("sample-bound",t,true); return end
            values[#values+1] = elapsed*1000
        end
        if t-since < 15 then return end
        local measured = stats(values)
        if not measured then endTrial("insufficient-samples",t,true); return end
        note(string.format("%s n=%d median=%.3f p95=%.3f p99=%.3f",phase,#values,measured.median,measured.p95,measured.p99))
        if phase == "A1" then
            a = measured
            if action.baseline() ~= original then
                endTrial("baseline-change",t,true); return
            end
            if a.p95 < 12 then
                endTrial("no-pressure",t,false); return
            end
            apply(t,"B_WARM")
        elseif phase == "B" then
            b = measured
            local result = runtime:restore()
            if result ~= "restored" then endTrial("A2-rollback",t,true,result); return end
            note("RESTORE restored (A2) baseline=" .. tostring(original))
            change("A2_WARM",t)
        elseif phase == "A2" then
            if M.benefit(a,b,measured) and action.baseline() == original then
                note("BENEFIT update-cadence proxy only")
                apply(t,"ACTIVE")
            else
                endTrial("no-repeatable-benefit",t,true)
            end
        end
    end
    return p
end

-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: EUPL-1.2

-- No engine write without one qualified, explicitly selected action.
-- No disk writes, engine hooks, or speculative telemetry in the ownership core.
SmartVRAMRuntime = {}
local M = SmartVRAMRuntime

local function call(fn, ...)
    if type(fn) ~= "function" then return false, nil end
    return pcall(fn, ...)
end

local function role(engine, mission)
    if engine.g_dedicatedServerInfo ~= nil then return "dedicated" end
    if engine.GS_IS_CONSOLE_VERSION or engine.GS_IS_MOBILE_VERSION then return "unsupported" end
    if type(mission) ~= "table" then return "unknown" end
    local info = mission.missionDynamicInfo
    if type(info) ~= "table" or type(info.isMultiplayer) ~= "boolean" then return "unknown" end
    local okS, server = call(mission.getIsServer, mission)
    local okC, client = call(mission.getIsClient, mission)
    if not okS or not okC or type(server) ~= "boolean" or type(client) ~= "boolean" then
        return "unknown"
    end
    if server and client and not info.isMultiplayer then return "sp" end
    if server and client and info.isMultiplayer then return "host" end
    if not server and client and info.isMultiplayer then return "client" end
    return "unknown"
end

local function valid(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function M.new(engine, action)
    local owner, lease, stopped
    local runtime = {}

    function runtime:status()
        return role(engine, engine.g_currentMission), lease ~= nil, stopped == true
    end

    local function read()
        local ok, value = call(action.read)
        if ok and valid(value) then return value end
    end

    local function restoreScope(teardown)
        local current = engine.g_currentMission
        return engine.g_dedicatedServerInfo == nil and not engine.GS_IS_CONSOLE_VERSION
            and not engine.GS_IS_MOBILE_VERSION
            and (current == owner or (teardown and current == nil))
    end

    local function sameRole(mission, expected)
        return engine.g_currentMission == mission and role(engine, mission) == expected
            and engine.g_currentMission == mission
    end

    local function relinquish()
        lease = nil
        stopped = true
        return "external-change"
    end

    local function release(teardown)
        if not lease then return "idle" end
        if not restoreScope(teardown) then return "restore-scope-unverified" end
        local value = read()
        if not restoreScope(teardown) then return "restore-scope-unverified" end
        if value == nil then return "restore-read-unverified" end
        -- A rejected initial setter may simply have left the original intact.
        -- After a confirmed write, finding it back before we write means we
        -- no longer own the setting. Do not start a second treatment.
        if value == lease.original and not lease.confirmed then
            lease = nil
            return "restored"
        end
        if value ~= lease.applied then return relinquish() end
        call(action.write, lease.original)
        local restored = read()
        if not restoreScope(teardown) then return "restore-scope-unverified" end
        if restored == nil or restored == lease.applied then return "restore-readback-unverified" end
        if restored ~= lease.original then return relinquish() end
        lease = nil
        return "restored"
    end

    -- If cleanup already ran, the second result tells callers not to retry
    -- in the same update. The first result retains the public status string.
    function runtime:apply()
        if stopped then return "disabled" end
        local mission = engine.g_currentMission
        local currentRole = role(engine, mission)
        local eligible = action and action.qualified == true and type(action.roles) == "table"
            and (currentRole == "sp" or currentRole == "host" or currentRole == "client")
            and action.roles[currentRole] == true and type(action.write) == "function"
        if lease then
            if mission ~= owner then stopped = true; return "mission-changed" end
            if eligible and currentRole == lease.role then
                local capable, enabled = call(action.supported)
                if capable and enabled == true then
                    local observed = read()
                    if observed ~= nil and observed ~= lease.applied then
                        local lost = relinquish()
                        return lost, lost
                    end
                    if observed == lease.applied and sameRole(mission, currentRole) then
                        return "unchanged"
                    end
                end
            end
            -- Losing eligibility forbids further tuning, not ownership-checked cleanup.
            stopped = true
            local cleanup = release(false)
            return cleanup, cleanup
        end
        if not eligible then return "unsupported" end
        local capable, enabled = call(action.supported)
        if not capable or enabled ~= true then return "unsupported" end
        local original = read()
        if original == nil then return "baseline-unverified" end
        local ok, applied = call(action.select, original)
        if not ok or not valid(applied) or original == applied then return "no-change" end
        -- Retain on ambiguous write/readback so teardown can still recover.
        if not sameRole(mission, currentRole) then
            stopped = true
            return "scope-changed"
        end
        local stillCapable, stillEnabled = call(action.supported)
        if not stillCapable or stillEnabled ~= true then
            stopped = true
            return "capability-changed"
        end
        if read() ~= original then
            stopped = true
            return "baseline-changed"
        end
        if not sameRole(mission, currentRole) then
            stopped = true
            return "scope-changed"
        end
        owner, lease = mission, {original = original, applied = applied, role = currentRole}
        local written, result = call(action.write, applied)
        if written and result ~= false then
            local observed = read()
            if observed == applied and sameRole(mission, currentRole) then
                lease.confirmed = true
                return "applied"
            end
            if observed ~= nil and observed ~= applied and restoreScope(false) then
                -- Do not reread an observed loss of control and accidentally
                -- reclaim a value the player chose in the meantime.
                local cleanup
                if observed == original then
                    lease, stopped, cleanup = nil, true, "restored"
                else
                    cleanup = relinquish()
                end
                return "apply-failed/" .. cleanup, cleanup
            end
        end
        stopped = true
        local cleanup = release(false)
        return "apply-failed/" .. cleanup, cleanup
    end

    function runtime:restore()
        return release(false)
    end

    function runtime:close()
        stopped = true
        return release(true)
    end

    return runtime
end

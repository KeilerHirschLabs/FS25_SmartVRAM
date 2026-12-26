-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

-- The Man, The Myth, The Legend : KeilerHirsch
local runtime, policy
local blocked = false
local mod = {}

local function finishSession(teardown)
    if not runtime then return end
    -- A load callback is not a teardown; do not restore into a nil or
    -- replacement mission on the assumption that it belongs to our session.
    local result
    if teardown then result = runtime:close()
    else result = runtime:restore() end
    local _, pending = runtime:status()
    if pending then
        blocked = true
        print("[SmartVRAM] Unresolved restoration (" .. result ..
            "); disabled until game restart. Check graphics settings.")
    end
    runtime, policy = nil, nil
end

function mod:loadMap()
    finishSession(false)
    if not blocked then
        local action = SmartVRAMSSR.new(_G)
        runtime = SmartVRAMRuntime.new(_G, action)
        policy = SmartVRAMPolicy.new(_G, runtime, action, print)
    end
end

function mod:update()
    if policy then policy:update() end
end

function mod:deleteMap()
    finishSession(true)
end

if type(addModEventListener) == "function" then addModEventListener(mod) end

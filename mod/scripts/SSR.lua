-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

-- Native SSR adapter. Evidence: GIANTS build 50093, private native A/B/A.
-- Only try High on an Ultra baseline with verified engine support.
SmartVRAMSSR = {}
local M = SmartVRAMSSR
local function call(fn, ...)
    if type(fn) ~= "function" then return false, nil end
    return pcall(fn, ...)
end
local function tier(t, key)
    if type(t) ~= "table" then return nil end
    local v = rawget(t, key)
    if type(v) ~= "number" or v < 0 or v == math.huge or v ~= math.floor(v) then return nil end
    local count = 0
    for name, value in pairs(t) do
        if type(name) == "string" and value == v then count = count + 1 end
    end
    if count == 1 then return v end
end
function M.new(e)
    local ultra, high
    local action = {qualified=true, roles={sp=true, host=true, client=true}}
    function action.supported()
        local u, h = tier(e.ScreenSpaceReflectionsQuality, "ULTRA"), tier(e.ScreenSpaceReflectionsQuality, "HIGH")
        if u == nil or h == nil or u == h then return false end
        if ultra ~= nil and (u ~= ultra or h ~= high) then return false end
        if type(e.getScreenSpaceReflectionsQuality) ~= "function" or type(e.setScreenSpaceReflectionsQuality) ~= "function" then return false end
        local a, x = call(e.getSupportsScreenSpaceReflectionsQuality, u)
        local b, y = call(e.getSupportsScreenSpaceReflectionsQuality, h)
        local c, labelU = call(e.getScreenSpaceReflectionsQualityName, u)
        local d, labelH = call(e.getScreenSpaceReflectionsQualityName, h)
        if not (a and b and x == true and y == true and c and d and
            type(labelU) == "string" and type(labelH) == "string" and
            labelU ~= "" and labelH ~= "" and labelU ~= labelH) then return false end
        ultra, high = u, h
        return true
    end
    function action.read() return e.getScreenSpaceReflectionsQuality() end
    function action.select(value)
        if ultra ~= nil and value == ultra then return high end
    end
    function action.write(value)
        if ultra == nil or (value ~= ultra and value ~= high) then return false end
        if tier(e.ScreenSpaceReflectionsQuality, "ULTRA") ~= ultra
            or tier(e.ScreenSpaceReflectionsQuality, "HIGH") ~= high then return false end
        if type(e.setScreenSpaceReflectionsQuality) ~= "function" then return false end
        return e.setScreenSpaceReflectionsQuality(value)
    end
    function action.baseline()
        if not action.supported() then return nil end
        local ok, value = call(action.read)
        if ok and value == ultra then return ultra end
    end
    return action
end

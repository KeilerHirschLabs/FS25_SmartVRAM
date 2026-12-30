-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

-- Pure projection of the exact reducer's output. No manager or engine access.
local Geometry = {}

local function integer(x, lo, hi)
    return type(x) == "number" and x >= lo and x <= hi and math.floor(x) == x
end

-- Definitions are in XML order. The raster encounter order is intentionally separate.
-- All spatial coordinates stay in half-cell units until conversion to world space.
function Geometry.project(data, ids, side, metres, sentinel)
    if not integer(side, 1, 8192) or not integer(metres, 1, 65536)
        or not integer(sentinel, 2, 255) or type(data) ~= "table"
        or type(ids) ~= "table" or #ids < 1 or #ids >= sentinel
        or type(data.order) ~= "table" or type(data.stats) ~= "table"
        or data.totalCells ~= side * side or data.stats[0] or not data.stats[sentinel]
        or #data.order ~= #ids + 1 then
        return nil, "unsupported raster"
    end
    local expected, records = {[sentinel] = true}, {}
    for _, id in ipairs(ids) do
        if not integer(id, 1, sentinel - 1) or expected[id] then
            return nil, "invalid or duplicate XML id"
        end
        expected[id] = true
    end
    local function axis(n, moment, low, high)
        return integer(low, 0, side - 1) and integer(high, low, side - 1)
            and integer(moment, n * (2 * low - 1), n * (2 * high - 1))
            and (moment + n) % 2 == 0
    end
    local sum, sx, sz, previous = 0, 0, 0, -1
    local scale = metres / side
    local function world(twice) return (twice - side) * (scale / 2) end
    for _, id in ipairs(data.order) do
        local row = data.stats[id]
        if not expected[id] or type(row) ~= "table" then return nil, "unexpected raster id" end
        expected[id] = nil
        local n = row.count
        if not integer(n, 1, side * side)
            or not axis(n, row.sumX2, row.minX, row.maxX)
            or not axis(n, row.sumZ2, row.minZ, row.maxZ)
            or n > (row.maxX - row.minX + 1) * (row.maxZ - row.minZ + 1)
            or not integer(row.first, row.minX * side + row.minZ, row.minX * side + row.maxZ)
            or row.first <= previous then return nil, "inconsistent geometry" end
        previous = row.first
        sum, sx, sz = sum + n, sx + row.sumX2, sz + row.sumZ2
        if id ~= sentinel then
            records[id] = {
                pixels = n, x = world(row.sumX2 / n), z = world(row.sumZ2 / n),
                bounds = { minX = world(2 * row.minX - 1), maxX = world(2 * row.maxX + 1),
                           minZ = world(2 * row.minZ - 1), maxZ = world(2 * row.maxZ + 1) }
            }
        end
    end
    if next(expected) or sum ~= side * side or sx ~= sum * (side - 2) or sz ~= sx then
        return nil, "incomplete partition"
    end
    for id in pairs(data.stats) do
        if id ~= sentinel and not records[id] then return nil, "unlisted id" end
    end
    return {byId = records, squareMetresPerPixel = scale * scale}
end

return Geometry

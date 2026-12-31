-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

local Loader = {}
local RESERVED = 255 -- Only 8-channel layers have been qualified.
local ROOT = "map.farmlands"
local ITEM = ROOT .. ".farmland"

local function empty(t) return type(t) == "table" and next(t) == nil end
function Loader.fresh(m)
    return m.localMap == nil and m.numberOfBits == 8
        and m.localMapWidth == 0 and m.localMapHeight == 0
        and empty(m.farmlandMapping) and empty(m.farmlands)
        and empty(m.sortedFarmlands) and empty(m.sortedFarmlandIds)
        and m.farmlandMapping~=m.farmlands and m.farmlandMapping~=m.sortedFarmlands
        and m.farmlandMapping~=m.sortedFarmlandIds and m.farmlands~=m.sortedFarmlands
        and m.farmlands~=m.sortedFarmlandIds and m.sortedFarmlands~=m.sortedFarmlandIds
end

-- Read the borrowed raw handle only. Do not wrap/delete XML, create objects, advance
-- NPC randomness or touch manager state while the original is still a possible path.
local function definitions(g, raw, profile)
    if g.getXMLString(raw, ROOT .. "#infoLayer") ~= "farmlands"
        or g.hasXMLProperty(raw, ROOT .. "#densityMapFilename") ~= false
        or g.getXMLFloat(raw, ROOT .. "#pricePerHa") ~= profile.price then return nil end
    local ids, seen = {}, {}
    for i = 0, profile.count do
        local key = ITEM .. "(" .. i .. ")"
        if i == profile.count then
            if g.hasXMLProperty(raw, key) then return nil end
            return ids
        end
        -- This profile expects computed indicator positions.
        -- Leave authored indicators to GIANTS before any manager mutation.
        if g.hasXMLProperty(raw, key .. "#indicatorPosition") then return nil end
        local value = g.getXMLString(raw, key .. "#id")
        local id = value and tonumber(value)
        if not id or id < 1 or id >= RESERVED or id % 1 ~= 0 or seen[id] then return nil end
        ids[i + 1], seen[id] = id, true
    end
end

local function eligible(g, m, mission, profile, host)
    if host then
        if mission.missionDynamicInfo.isMultiplayer ~= true or mission:getIsClient() ~= true
            or g.g_dedicatedServerInfo ~= nil or g.g_dedicatedServer ~= nil
            or host(g, m, profile) ~= true then return false end
    elseif mission.missionDynamicInfo.isMultiplayer ~= false then return false end
    return m == g.g_farmlandManager and mission == g.g_currentMission
        and mission.missionInfo.isValid == true
        and mission:getIsServer() == true and not g.g_addCheatCommands
        and (mission.loadingMapModName == profile.mapMod or mission.missionInfo.mapId == profile.mapId)
        and (mission.loadingMapModName == nil or mission.loadingMapModName == profile.mapMod)
        and (mission.missionInfo.mapId == nil or mission.missionInfo.mapId == profile.mapId)
        and mission.terrainSize == profile.metres
        and Loader.fresh(m) and type(g.FarmlandManager.NO_OWNER_FARM_ID) == "number"
        and g.FarmlandManager.xmlSchema ~= nil and type(g.XMLFile.wrap) == "function"
        and type(g.Farmland.new) == "function" and type(g.MathUtil.areaToHa) == "function"
        and type(m.farmDestroyed) == "function" and type(m.onFarmSettingsChanged) == "function"
        and g.MessageType.FARM_DELETED ~= nil and g.MessageType.FARM_SETTINGS_CHANGED ~= nil
        and type(g.g_messageCenter.subscribe) == "function"
end

-- The manager is deliberately still empty here. Derive indices on the layer,
-- without writing temporary dimensions into the manager or trusting a cached map.
function Loader.mapper(width, height, metres)
    if type(width) ~= "number" or width ~= height or width < 1 or width > 8192 or width % 1 ~= 0
        or type(metres) ~= "number" or metres < 1 or metres > 65536 or metres % 1 ~= 0 then return nil end
    local xScale, zScale, half = width / metres, height / metres, metres / 2
    return function(x, z)
        return math.floor((x + half) * xScale), math.floor((z + half) * zScale)
    end
end

function Loader.prepare(g, deps, manager, stock, raw, checks, host)
    local mission, terrain = g.g_currentMission, g.g_terrainNode
    if type(terrain) ~= "number" or terrain % 1 ~= 0 or terrain <= 0 then return nil, "invalid terrain" end
    local profile = deps.profile
    if not profile or type(profile.mapMod) ~= "string" or type(profile.mapId) ~= "string"
        or not (profile.count >= 1 and profile.count < RESERVED and profile.count % 1 == 0)
        or not (profile.price > 0 and profile.price < math.huge) then return nil, "invalid profile" end
    for _, name in ipairs({"load", "delete", "setArea", "addMapHotspot", "setIndicatorPosition", "setBoundingBox"}) do
        if type(g.Farmland[name]) ~= "function" then return nil, "missing farmland API" end
    end
    if not eligible(g, manager, mission, profile, host) then return nil, "outside profile" end
    local entry = manager.loadFarmlandData
    if type(entry) ~= "function" or type(stock) ~= "function" or type(g.getTimeSec) ~= "function" then
        return nil, "missing call boundary or clock"
    end
    local class, schema, wrap = g.FarmlandManager, g.FarmlandManager.xmlSchema, g.XMLFile.wrap
    local generation, outer = g.SmartVRAMFarmlandGeneration, manager.loadMapData
    local reads, permit, within = deps.native.meter(g.getTimeSec)
    local ids = definitions(g, raw, profile)
    if not ids then return nil, "XML outside profile" end
    local handle = g.getInfoLayerFromTerrain(terrain, "farmlands")
    if type(handle) ~= "number" or handle % 1 ~= 0 or handle <= 0 or handle > 9007199254740991 then return nil, "missing terrain layer" end

    local width, height = g.getBitVectorMapSize(handle)
    local mapper = Loader.mapper(width, height, mission.terrainSize)
    if not mapper or width ~= profile.side or g.getBitVectorMapNumChannels(handle) ~= 8 then
        return nil, "unsupported layer"
    end
    function checks.layerCurrent()
        local w,h=g.getBitVectorMapSize(handle)
        return w==width and h==height and g.getBitVectorMapNumChannels(handle)==8
            and g.getInfoLayerFromTerrain(terrain,"farmlands")==handle
    end
    local stable, reason = checks.begin(manager, stock, raw, entry, handle, ids, permit)
    if not stable then return nil, reason end
    local reader, why = deps.native.open(g, {
        handle = handle, terrainNode = terrain, width = width, height = height, bits = 8,
        terrainSize = profile.metres, worldToPixel = mapper,
        beforeRead = permit
    }, profile)
    if not reader then return nil, why end
    local probes = reads.point
    local data, problem = deps.aggregate.collect({
        width = width, height = height, maxId = RESERVED, point = reader.point,
        equalCount = reader.equalCount, boundedScan = true
    })
    if reads.stop then return nil, reads.stop end
    if not data then return nil, problem end
    if reads.point - probes ~= data.pointQueries + data.rectQueries or reads.rectangle ~= data.rectQueries then
        return nil, "unexpected native read count"
    end
    if not (data.nodes > 0 and data.nodes <= 1000000) then return nil, "no live result" end
    local shape, invalid = deps.geometry.project(data, ids, width, profile.metres, RESERVED)
    if not shape then return nil, invalid end
    if not checks.matches(data) then return nil, "reference mismatch" end
    for _, record in pairs(shape.byId) do
        record.ha = g.MathUtil.areaToHa(record.pixels, shape.squareMetresPerPixel)
        if not (record.ha > 0 and record.ha < math.huge) then return nil, "invalid area" end
    end
    if not eligible(g, manager, mission, profile, host) or terrain ~= g.g_terrainNode
        or manager.loadFarmlandData ~= entry or handle ~= g.getInfoLayerFromTerrain(terrain, "farmlands") then
        error("SmartVRAM: layer or mission changed",0)
    end
    if stable() ~= true then
        if reads.stop then return nil, reads.stop end
        error("SmartVRAM: layer verification changed",0)
    end
    local endWidth, endHeight = g.getBitVectorMapSize(handle)
    if endWidth ~= width or endHeight ~= height or g.getBitVectorMapNumChannels(handle) ~= 8 then
        error("SmartVRAM: layer dimensions changed",0)
    end
    local current = definitions(g, raw, profile)
    if not current then error("SmartVRAM: XML changed",0) end
    for i, id in ipairs(ids) do
        if current[i] ~= id then error("SmartVRAM: XML changed",0) end
    end
    -- No additional pixel probes. Recheck the live dispatch and layer after
    -- the final XML/clock calls and again inside the owned wrapper.
    local function boundary()
        return checks.layerCurrent()
            and eligible(g,manager,mission,profile,host)
            and checks.current() and generation==g.SmartVRAMFarmlandGeneration
            and terrain==g.g_terrainNode and mission==g.g_currentMission
            and manager==g.g_farmlandManager and manager.loadMapData==outer
            and manager.loadFarmlandData==entry and class.loadFarmlandData==entry
            and class==g.FarmlandManager and class.xmlSchema==schema and g.XMLFile.wrap==wrap
            and class.NO_OWNER_FARM_ID==0 and Loader.fresh(manager)
    end
    if not within(true) then return nil, reads.stop end
    if not boundary() then error("SmartVRAM: final context changed",0) end
    return {handle = handle, ids = ids, shape = shape.byId, data = data, reads = reads,
        width = width, height = height, price = profile.price, boundary = boundary}
end

-- From here on, errors must stop this load. Never repeat the original after mutation.
function Loader.apply(g, m, raw, batch, checks)
    local class = g.FarmlandManager
    checks.seal()
    local xml = assert(g.XMLFile.wrap(raw, class.xmlSchema), "XML wrapper unavailable")
    local function initialize()
        local price = xml:getValue(ROOT .. "#pricePerHa")
        assert(price == batch.price and xml:getValue(ROOT .. "#infoLayer") == "farmlands", "schema mismatch")
        assert(batch.boundary(), "SmartVRAM context changed inside XML wrapper")
        checks.beforeMutation()
        class.NOT_BUYABLE_FARM_ID = RESERVED
        m.localMap, m.localMapWidth, m.localMapHeight = batch.handle, batch.width, batch.height
        m.isLoadedFromTerrain, m.pricePerHa = true, price
        for _, id in ipairs(batch.data.order) do m.farmlandMapping[id] = class.NO_OWNER_FARM_ID end
        for index, id in ipairs(batch.ids) do
            local field = g.Farmland.new()
            if not field:load(xml, ITEM .. "(" .. (index - 1) .. ")") or field.id ~= id then
                field:delete()
                error("farmland definition changed")
            end
            m.farmlands[id], m.sortedFarmlands[index], m.sortedFarmlandIds[index] = field, field, id
        end
        for id, field in pairs(m.farmlands) do
            local shape = batch.shape[id]
            field:setArea(shape.ha)
            field:addMapHotspot()
            if field.xWorldPos == nil then field:setIndicatorPosition(shape.x, shape.z) end
            local b = shape.bounds
            field:setBoundingBox({minX=b.minX, maxX=b.maxX, minZ=b.minZ, maxZ=b.maxZ})
        end
        checks.checkFields(m, batch)
        local bus, types = g.g_messageCenter, g.MessageType
        bus:subscribe(types.FARM_DELETED, m.farmDestroyed, m)
        bus:subscribe(types.FARM_SETTINGS_CHANGED, m.onFarmSettingsChanged, m)
    end
    local ok, err = pcall(initialize)
    local cleaned, cleanupError = pcall(function() xml:delete() end)
    if not ok then error(err, 0) end
    if not cleaned then error(cleanupError, 0) end
end

return Loader

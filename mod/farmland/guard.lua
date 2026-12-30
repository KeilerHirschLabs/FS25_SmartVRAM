-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

local function normalized(path)
    return (path:gsub("\\","/"):gsub("/+","/"):gsub("/$",""):lower())
end

local function directory(g, mission)
    local dir = mission.missionInfo.savegameDirectory
    if type(dir) ~= "string" or type(g.getUserProfileAppPath) ~= "function" then return nil end
    if normalized(dir) ~= normalized(g.getUserProfileAppPath()).."/savegame1" then return nil end
    return (dir:gsub("[/\\]+$", ""))
end

-- Owned handles only. XMLUtil owns the raw map handle and the normal
-- ownership importer opens its own file later. Keep those lifetimes separate.
local function read(g, dir, file, parse)
    local path = dir.."/"..file
    if not g.fileExists(path) then return nil end
    local h = g.loadXMLFile("SmartVRAMProfile", path)
    if type(h) ~= "number" or h <= 0 then return nil end
    local ok, result = pcall(parse,h)
    g.delete(h)
    if ok then return result end
end

local function integer(x,lo,hi)
    return type(x)=="number" and x>=lo and x<=hi and x==math.floor(x)
end

local function history(g, dir, p, ids, facts)
    local farms = read(g,dir,"farms.xml",function(h)
        local found = {}
        for i=0,254 do
            local key = "farms.farm("..i..")"
            if not g.hasXMLProperty(h,key) then return i>0 and found or nil end
            local id = g.getXMLInt(h,key.."#farmId")
            if not integer(id,1,254) or found[id] then return nil end
            found[id] = true
        end
    end)
    if not farms or not read(g,dir,"FS25_BetterContracts.xml",function(h)
        return g.getXMLBool(h,"BetterContracts#discount")==false
    end) then return nil end
    if not read(g,dir,"precisionFarming.xml",function(h)
        local seen = {}
        for i=0,p.count do
            local key = "precisionFarming.farmlandStatistics.farmlandStatistic("..i..")"
            if i==p.count then return not g.hasXMLProperty(h,key) end
            local id = g.getXMLInt(h,key.."#farmlandId")
            if not facts[id] or seen[id] then return false end
            seen[id] = true
        end
    end) then return nil end
    return read(g,dir,"farmland.xml",function(h)
        local saved = {}
        for i=0,p.count do
            local key = "farmlands.farmland("..i..")"
            local id, farm = g.getXMLInt(h,key.."#id"), g.getXMLInt(h,key.."#farmId")
            if saved[id] or (farm~=0 and not farms[farm]) then return nil end
            if id==255 then
                if farm~=0 or g.hasXMLProperty(h,key.."#npcIndex") then return nil end
                saved[id] = true
            else
                if not facts[id] then return nil end
                local npc = g.getXMLInt(h,key.."#npcIndex")
                if not integer(npc,1,7) then return nil end
                saved[id] = true
            end
        end
        if not saved[255] or g.hasXMLProperty(h,"farmlands.farmland("..(p.count+1)..")") then return nil end
        for _,id in ipairs(ids) do if not saved[id] then return nil end end
        return true
    end)
end

local function statistics(g)
    local pf = g.g_precisionFarming
    if not pf and type(g.FS25_precisionFarming) == "table" then
        pf = g.FS25_precisionFarming.g_precisionFarming
    end
    return pf and pf.farmlandStatistics and pf.farmlandStatistics.statisticsByFarmland
end

local function checkFields(m,batch,facts)
    local counts=#m.sortedFarmlands == #batch.ids and #m.sortedFarmlandIds == #batch.ids
    assert(counts, "parcel count")
    for i,id in ipairs(batch.ids) do
        local f, s = m.farmlands[id], batch.shape[id]
        local b = f.boundingBox
        if not b and f.getBoundingBox then b = f:getBoundingBox() end
        local match=m.sortedFarmlands[i] == f and m.sortedFarmlandIds[i] == id and f.id == id
            and f.areaInHa == s.ha and f.xWorldPos == s.x and f.zWorldPos == s.z
            and b and b.minX == s.bounds.minX and b.maxX == s.bounds.maxX
            and b.minZ == s.bounds.minZ and b.maxZ == s.bounds.maxZ
        local fact=facts[id]
        assert(f.farmId==0 and m.farmlandMapping[id]==0 and f.npcIndex==fact[2]
            and f.showOnFarmlandsScreen==fact[3] and f.fixedPrice==nil and f.priceFactor==fact[1]
            and type(f.price)=="number" and f.price>0 and f.price<math.huge,"field initialization")
        assert(match, "field readback")
    end
    assert(m.farmlandMapping[255]==0 and m.farmlands[255]==nil,"sentinel")
end

-- Pinned SHA-256 of canonical XML facts, ordered aggregate rows and
-- one live grid witness per ID. No map data is materialized from a pin.
local XML_PIN="11b49a330202a413d8b651cf6338f76aea858e137086e69198894fb9eb0bf105"
local RASTER_PIN="6fb11dc9dbfb3690f5fd3f6a338c6131d807a090aa3d267dd19361a991e806b0"
local PROBE_PIN="e0e08b023c5b73ffb54412f3167831c702121d0e7cfd3058d506ccc26ee83a63"

local function properties(g,raw,ids)
    local fields,lines={},{}
    for i,id in ipairs(ids) do
        local key="map.farmlands.farmland("..(i-1)..")"
        local name=g.getXMLString(raw,key.."#npcName")
        local npc=name and g.g_npcManager:getNPCByName(name)
        local scale=g.getXMLFloat(raw,key.."#priceScale")
        local visible=true
        if g.hasXMLProperty(raw,key.."#showOnFarmlandsScreen") then
            visible=g.getXMLBool(raw,key.."#showOnFarmlandsScreen")
        end
        if g.hasXMLProperty(raw,key.."#price") or not npc or not integer(npc.index,1,7)
            or not integer(scale,1,5) or type(visible)~="boolean" then return nil end
        fields[id]={scale,npc.index,visible}
        lines[i]=string.format("%d,%d,%d,%d",id,scale,npc.index,visible and 1 or 0)
    end
    if checksum(table.concat(lines,"\n"))==XML_PIN then return fields end
end

-- Sample column-major ordinals before the scan. The stride and offset
-- cover all 205 IDs in this profile, including the two-cell parcel.
-- Rechecking these locations after the scan cannot prove immutability.
local function witnesses(g,handle,p,fields,permit)
    local points,lines={},{}
    for ordinal=309,p.side*p.side-1,2221 do
        if not permit("point") then return nil end
        local x,z=math.floor(ordinal/p.side),ordinal%p.side
        local id=g.getBitVectorMapPoint(handle,x,z,0,8)
        if id~=255 and not fields[id] then return nil end
        if not points[id] then
            points[id]={x,z}
            lines[#lines+1]=string.format("%d,%d",id,ordinal)
            if #lines==p.count+1 then
                if checksum(table.concat(lines,"\n"))==PROBE_PIN then return points end
                return nil
            end
        end
    end
end

local function matches(data,p)
    if #data.order~=p.count+1 or data.totalCells~=p.side*p.side then return false end
    local lines={}
    for i,id in ipairs(data.order) do
        local r=data.stats[id]
        lines[i]=string.format("%d,%.0f,%.0f,%.0f,%d,%d,%d,%d,%d",
            id,r.count,r.sumX2,r.sumZ2,r.minX,r.maxX,r.minZ,r.maxZ,r.first)
    end
    return checksum(table.concat(lines,"\n"))==RASTER_PIN
end

return function(g,c,p,stock,raw)
    local m,mission=c.manager,c.mission
    local fm,terrain=c.class,c.terrain
    local pf=statistics(g)
    local importer=fm.loadFromXMLFile
    local dir=c.host and directory(g,mission)
    local fields,points,live
    local api={}
    function api.current()
        return c.current() and not c.invalid and m==g.g_farmlandManager
            and mission==g.g_currentMission and terrain==g.g_terrainNode
            and fm==g.FarmlandManager and fm.NO_OWNER_FARM_ID==0
            and c.entry==fm.loadFarmlandData and c.entry==m.loadFarmlandData
            and c.outer==m.loadMapData and c.generation==g.SmartVRAMFarmlandGeneration
            and type(pf)=="table" and statistics(g)==pf and next(pf)==nil
            and (not c.host or (dir and dir==directory(g,mission) and type(importer)=="function"
                and importer==fm.loadFromXMLFile and importer==m.loadFromXMLFile))
            and c.compatible(g,m,p)
    end
    function api.begin(manager,base,xml,entry,handle,ids,permit)
        if manager~=m or base~=stock or xml~=raw or entry~=c.entry or #ids~=p.count
            or not api.current() then return nil,"dispatch" end
        fields=properties(g,raw,ids)
        if not fields or (c.host and not history(g,dir,p,ids,fields)) then return nil,"profile" end
        points=witnesses(g,handle,p,fields,permit)
        if not points or not api.current() then return nil,"probe" end
        return function()
            if not live or not api.current() or handle~=g.getInfoLayerFromTerrain(terrain,"farmlands")
                or not properties(g,raw,ids) then return false end
            for _,id in ipairs(live.order) do
                local point=points[id]
                local first=live.stats[id].first
                if not point or not permit("point") or g.getBitVectorMapPoint(handle,point[1],point[2],0,8)~=id
                    or not permit("point") or g.getBitVectorMapPoint(handle,math.floor(first/p.side),first%p.side,0,8)~=id
                    then return false end
            end
            return true
        end
    end
    function api.matches(data)
        if not matches(data,p) then return false end
        live=data
        return true
    end
    function api.checkFields(manager,batch) checkFields(manager,batch,fields) end
    api.seal=c.seal
    return api
end

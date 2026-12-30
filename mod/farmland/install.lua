-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

-- Observe the class entry point once. The existing map and precision
-- farming wrappers retain their load order and all return values.
return function(g)
    local fm=g.FarmlandManager
    if type(fm)~="table" or type(fm.loadMapData)~="function" or type(fm.loadFarmlandData)~="function"
        or type(g.addModEventListener)~="function" then return end
    local baseOuter,baseInner=fm.loadMapData,fm.loadFarmlandData
    local generation=(g.SmartVRAMFarmlandGeneration or 0)+1
    local p=profile.profile()
    local deps={native=native,geometry=geometry,aggregate=aggregate,profile=p}
    local outer,inner,active,sealed,retired,used
    local function log(message)
        pcall(g.print,"[SmartVRAM] "..message)
    end
    local function selectContext(m)
        local mission=g.g_currentMission
        if not mission or not mission.missionDynamicInfo or not m or m~=g.g_farmlandManager
            or fm~=g.FarmlandManager or g.SmartVRAMFarmlandGeneration~=generation then return end
        local host=mission.missionDynamicInfo.isMultiplayer
        if host~=true and host~=false then return end
        if host and (mission:getIsServer()~=true or mission:getIsClient()~=true) then return end
        if not host and not profile.inScope(g,m) then return end
        local entry=m.loadFarmlandData
        if type(entry)~="function" or entry~=fm.loadFarmlandData or entry==inner or entry==baseInner then return end
        local c={mission=mission,manager=m,class=fm,generation=generation,terrain=g.g_terrainNode,
            host=host,entry=entry,outer=m.loadMapData,compatible=host and profile.hostCompatible or profile.compatible}
        function c.current() return not retired and active==c and not c.invalid end
        function c.seal()
            assert(not sealed and c.current(),"SmartVRAM: invalid load boundary")
            sealed=m
        end
        return c
    end

    local function prepare(c,m,raw)
        if type(raw)~="number" or raw<=0 or raw%1~=0 or raw==math.huge then return nil,"xml" end
        local allowed,status=c.compatible(g,m,p)
        if not allowed then return nil,status and ("identity-"..status) or "scope" end
        local checks=guard(g,c,p,baseInner,raw)
        if not checks.current() then return nil,"context" end
        local batch,reason=terrain.prepare(g,deps,m,baseInner,raw,checks,c.host and c.compatible)
        if not batch then return nil,reason end
        return batch,checks
    end

    local function checkEntry(m)
        if sealed and sealed==m then error("SmartVRAM: repeated load after apply boundary",0) end
        if active and active.preparing and active.manager==m then
            active.invalid=true
            error("SmartVRAM: recursive preparation",0)
        end
    end

    inner=function(m,...)
        checkEntry(m)
        local c=active
        if not c or retired then return baseInner(m,...) end
        if c.invalid or c.seen or m~=c.manager or type(select)~="function" or select("#",...)~=1 then
            c.invalid=true
            return baseInner(m,...)
        end
        c.seen,c.preparing=true,true
        local ok,batch,checks=pcall(prepare,c,m,(...))
        c.preparing=false
        if not ok or not batch then
            c.invalid=true
            if ok and type(checks)=="string" and checks~="scope" then log("Farmland original ("..checks..")") end
            return baseInner(m,...)
        end
        -- Never call the predecessor after wrapping XML, even on an exception.
        terrain.apply(g,m,(...),batch,checks)
        log(c.host and "Farmland applied (host)" or "Farmland applied (local)")
        return true
    end

    local function finish(...)
        active=nil
        return ...
    end
    outer=function(m,...)
        checkEntry(m)
        if active then active.invalid=true end
        if used or retired then return baseOuter(m,...) end
        used=true
        local ok,c=pcall(selectContext,m)
        if not ok or not c then return baseOuter(m,...) end
        active=c
        return finish(baseOuter(m,...))
    end

    local listener={}
    function listener:loadMap() end
    function listener:deleteMap()
        retired,active,sealed=true,nil,nil
        if fm.loadFarmlandData==inner then fm.loadFarmlandData=baseInner end
        if fm.loadMapData==outer then fm.loadMapData=baseOuter end
    end
    g.addModEventListener(listener)
    g.SmartVRAMFarmlandGeneration=generation
    fm.loadFarmlandData,fm.loadMapData=inner,outer
end

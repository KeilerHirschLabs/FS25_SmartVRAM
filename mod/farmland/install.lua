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
    local outer,inner,active,sealed,retired,used,failed,busy
    local function log(message)
        pcall(g.print,"[SmartVRAM] "..message)
    end
    local function selectContext(m)
        local mission=g.g_currentMission
        if not mission or not mission.missionDynamicInfo or not m or m~=g.g_farmlandManager
            or fm~=g.FarmlandManager or g.SmartVRAMFarmlandGeneration~=generation then return end
        local host=mission.missionDynamicInfo.isMultiplayer
        if host~=true and host~=false then return end
        if host and (g.g_dedicatedServerInfo~=nil or g.g_dedicatedServer~=nil
            or mission:getIsServer()~=true or mission:getIsClient()~=true) then return end
        if not host and not profile.inScope(g,m) then return end
        local entry=m.loadFarmlandData
        if type(entry)~="function" or entry~=fm.loadFarmlandData or entry==inner or entry==baseInner then return end
        local info=mission.missionInfo
        local dir=profile.saveDirectory(g,info)
        if not dir then return end
        local index=info.savegameIndex
        local c={mission=mission,manager=m,class=fm,generation=generation,terrain=g.g_terrainNode,
            directory=dir,host=host,entry=entry,outer=m.loadMapData,
            compatible=host and profile.hostCompatible or profile.compatible}
        function c.current()
            return not retired and active==c and not c.invalid and mission==g.g_currentMission
                and mission.missionInfo==info and profile.saveDirectory(g,info)==dir
                and info.savegameIndex==index and mission.missionDynamicInfo.isMultiplayer==host
                and m==g.g_farmlandManager and fm==g.FarmlandManager and c.terrain==g.g_terrainNode
                and generation==g.SmartVRAMFarmlandGeneration and m.loadMapData==c.outer
                and m.loadFarmlandData==entry and fm.loadFarmlandData==entry
        end
        function c.seal()
            -- All callback-based checks have just run inside the protected
            -- attempt. No callback between the last check and this assignment.
            assert(busy==m and not sealed and not failed and active==c and not c.invalid
                and not retired,"SmartVRAM: invalid load boundary")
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
        c.checks=checks
        local batch,reason=terrain.prepare(g,deps,m,baseInner,raw,checks,c.host and c.compatible)
        if not batch then return nil,reason end
        return batch,checks
    end

    -- Snapshot direct fields and check the four initially empty collections.
    -- No rollback: exceptions or a changed manager must stop this load.
    local function attempt(c,m,raw)
        if not terrain.fresh(m) then return false end
        local snapshot={}
        for key,value in next,m do snapshot[key]=value end
        assert(c.current(),"SmartVRAM: initial context changed")
        local batch,checks=prepare(c,m,raw)
        if not batch and type(checks)~="string" then error("SmartVRAM: unknown refusal",0) end
        if not batch and checks~="scope" then log("Farmland original ("..checks..")") end
        -- Revalidate even on an early budget/profile refusal. A previously
        -- accepted guard must still hold before *either* loader can proceed.
        local gate=c.checks
        if gate and gate.layerCurrent then assert(gate.layerCurrent(),"SmartVRAM: layer changed") end
        if gate then assert(gate.current(),"SmartVRAM: profile changed")
        else assert(c.current(),"SmartVRAM: load context changed") end
        assert(not failed and not c.invalid and terrain.fresh(m),"SmartVRAM: dirty preparation")
        for key,value in next,snapshot do
            local now=rawget(m,key)
            -- Table keys compare by identity, even with a custom __eq.
            if now==nil or not ({[value]=true})[now] then error("SmartVRAM: manager changed",0) end
        end
        for key in next,m do
            if snapshot[key]==nil then error("SmartVRAM: manager changed",0) end
        end
        if not batch then return false end
        terrain.apply(g,m,raw,batch,checks)
        return true
    end

    local function checkEntry(m)
        if failed and failed==m then error("SmartVRAM: previous preparation failed",0) end
        if sealed and sealed==m then error("SmartVRAM: repeated load after apply boundary",0) end
        if busy and busy==m then
            failed=m
            error("SmartVRAM: recursive preparation",0)
        end
    end

    -- Include context selection itself: role and profile getters can call
    -- back into either hook. Leave predecessor calls outside pcall for yields.
    local function protected(m,fn,...)
        busy=m
        local ok,result=pcall(fn,...)
        busy=nil
        if not ok or (failed and failed==m) then
            failed=m
            if not ok then error(result,0) end
            error("SmartVRAM: nested load refused",0)
        end
        return result
    end

    inner=function(m,...)
        checkEntry(m)
        local c=active
        if not c or retired then return baseInner(m,...) end
        if c.invalid or c.seen or m~=c.manager or type(select)~="function" or select("#",...)~=1 then
            c.invalid=true
            return baseInner(m,...)
        end
        c.seen=true
        if not protected(m,attempt,c,m,(...)) then
            c.invalid=true
            return baseInner(m,...)
        end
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
        local c=protected(m,selectContext,m)
        if not c then return baseOuter(m,...) end
        active=c
        return finish(baseOuter(m,...))
    end

    local listener={}
    function listener:loadMap() end
    function listener:deleteMap()
        retired,active,sealed,failed=true,nil,nil,nil
        if fm.loadFarmlandData==inner then fm.loadFarmlandData=baseInner end
        if fm.loadMapData==outer then fm.loadMapData=baseOuter end
    end
    g.addModEventListener(listener)
    g.SmartVRAMFarmlandGeneration=generation
    fm.loadFarmlandData,fm.loadMapData=inner,outer
end

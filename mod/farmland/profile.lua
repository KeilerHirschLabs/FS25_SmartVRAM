-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

local A = {}

function A.profile()
    return {
        key="ausseerland-sp", mapMod="FS25_ausseerland",
        mapId="FS25_ausseerland.Auseerland", mapVersion="1.4.0.9",
        mapHash="333904d1815d801d01388f3689cc8e79",
        pfVersion="1.5.3.0", side=8192, metres=4096,
        count=204, price=37000
    }
end

function A.inScope(g, manager)
    local m = g.g_currentMission
    return manager~=nil and manager==g.g_farmlandManager
        and m and m.missionInfo and m.missionInfo.isValid==true
        and m.missionDynamicInfo and m.missionDynamicInfo.isMultiplayer==false
        and m:getIsServer()==true and not g.g_addCheatCommands
        and g.g_dedicatedServerInfo==nil and g.g_dedicatedServer==nil
end

-- Only existing saves directly under the active profile. Never construct a
-- file path from the index, or guess a slot when the directory is absent.
function A.saveDirectory(g,info)
    if not info or info.isValid~=true or type(g.getUserProfileAppPath)~="function" then return end
    local root=g.getUserProfileAppPath()
    local dir=info.savegameDirectory
    if type(root)~="string" or type(dir)~="string" then return end
    root=root:gsub("\\","/"):gsub("/+$","")
    dir=dir:gsub("\\","/"):gsub("/+$","")
    local parent,digits=dir:lower():match("^(.+)/savegame([1-9]%d*)$")
    if not parent or parent~=root:lower() then return end
    local slot=tonumber(digits)
    if not slot or slot>9007199254740991 then return end
    local index=info.savegameIndex
    if index~=nil and index~=slot and index~=digits then return end
    return dir
end

local function sameMap(m, profile)
    local id = m.missionInfo.mapId
    local name = m.loadingMapModName
    if id~=nil and id~=profile.mapId then return false end
    if name~=nil and name~=profile.mapMod then return false end
    return id==profile.mapId or name==profile.mapMod
end

-- This profile pins the full map/PF/BC stack for both authoritative roles.
-- Inspect currently loaded packages only. Missing evidence cannot grant a write.
function A.stack(g,p)
    local mods,loaded=g.g_modManager,g.g_modIsLoaded
    if not mods or type(mods.getModByName)~="function" or not loaded then return "UNOBSERVED" end
    local status="MATCH"
    local function present(name,version,hash)
        local item=mods:getModByName(name)
        local flag=loaded[name]
        if flag==false or (item and ((item.version~=nil and item.version~=version)
            or (item.fileHash~=nil and item.fileHash~=hash))) then return false end
        if flag~=true or not item or not version or not hash or not item.version or not item.fileHash then
            status="UNOBSERVED"
        end
        return true
    end
    if not present(p.mapMod,p.mapVersion,p.mapHash)
        or not present("FS25_precisionFarming",p.pfVersion,"44229538c7eebdcc22934ec83895164c")
        or not present("FS25_BetterContracts","1.3.0.7","d998287d523e6fd16e86ad3eca19668e") then
        return "DIFFERENT"
    end
    return status
end

function A.compatible(g, manager, profile)
    local m = g.g_currentMission
    if not (A.inScope(g,manager) and sameMap(m,profile)
        and m.terrainSize==profile.metres and A.saveDirectory(g,m.missionInfo)) then return false end
    local status=A.stack(g,profile)
    return status=="MATCH",status
end

local function hostScope(g,manager,p)
    local m=g.g_currentMission
    return p and p.key == "ausseerland-sp" and p.side == 8192 and p.metres == 4096
        and p.count == 204 and p.mapMod == "FS25_ausseerland"
        and manager and manager == g.g_farmlandManager and m and m.missionInfo and m.missionInfo.isValid == true
        and m.missionDynamicInfo and m.missionDynamicInfo.isMultiplayer == true
        and m:getIsServer() == true and m:getIsClient() == true
        and not g.g_addCheatCommands and g.g_dedicatedServerInfo == nil and g.g_dedicatedServer == nil
        and m.terrainSize == p.metres and sameMap(m,p) and A.saveDirectory(g,m.missionInfo)~=nil
end

function A.hostCompatible(g,manager,p)
    if not hostScope(g,manager,p) then return false end
    local status=A.stack(g,p)
    return status=="MATCH",status
end

return A

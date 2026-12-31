-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: EUPL-1.2
-- Synthetic inputs only. No game installation, save or mod archive required.
local function unit(name) return dofile("mod/farmland/"..name..".lua") end
local sha=unit("checksum")
assert(sha("")=="e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
assert(sha("abc")=="ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
assert(sha(string.rep("a",64))=="ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb")

local aggregate=unit("aggregate")
local cfg={width=8,height=8,maxId=255,boundedScan=true}
cfg.point=function(x,z)
    if x>=4 then return 255 end
    return z<4 and 3 or 1
end
cfg.equalCount=function(x,z,w,h,id)
    local n=0
    for i=x,x+w-1 do
        for j=z,z+h-1 do
            if cfg.point(i,j)==id then n=n+1 end
        end
    end
    return n,w*h
end
local data=assert(aggregate.collect(cfg))
assert(data.pointQueries==5 and data.rectQueries==5 and data.totalCells==64)
assert(data.order[1]==3 and data.order[2]==1 and data.order[3]==255)
local geom=assert(unit("geometry").project(data,{1,3},8,8,255))
assert(geom.byId[3].pixels==16 and geom.byId[1].pixels==16 and not geom.byId[255])
assert(geom.byId[3].x==-3 and geom.byId[1].z==1)
cfg.equalCount=function() return 63,63 end
assert(not aggregate.collect(cfg))

-- A loaded flag alone must not qualify a package.
local profile=unit("profile")
local p=profile.profile()
local g={g_modManager={getModByName=function() return {} end},g_modIsLoaded={}}
assert(profile.stack(g,p)=="UNOBSERVED")
g.g_modIsLoaded[p.mapMod]=false
assert(profile.stack(g,p)=="DIFFERENT")

-- Forward every return slot, including nil, on client and unqualified server.
local chunk=assert(loadfile("mod/farmland/install.lua"))
setfenv(chunk,setmetatable({profile=profile},{__index=_G}))
local install=chunk()
local function pack(...) return {n=select("#",...),...} end
for _,server in ipairs({true,false}) do
    local fm,listener,calls={},nil,0
    local m=setmetatable({},{__index=fm})
    function fm:loadFarmlandData(raw)
        assert(self==m and raw==9)
        calls=calls+1
        return nil,false,17,nil
    end
    function fm:loadMapData(...) return self:loadFarmlandData(...) end
    local previous=fm.loadMapData
    local mission={getIsServer=function() return server end,getIsClient=function() return true end,
        missionDynamicInfo={isMultiplayer=true},missionInfo={isValid=true}}
    install({FarmlandManager=fm,g_farmlandManager=m,g_currentMission=mission,
        addModEventListener=function(l) listener=l end,print=function() end})
    local inner=fm.loadFarmlandData
    local function foreign(...) return inner(...) end
    fm.loadFarmlandData=foreign
    local r=pack(m:loadMapData(9))
    assert(r.n==4 and r[1]==nil and r[2]==false and r[3]==17 and r[4]==nil and calls==1)
    listener:deleteMap()
    assert(fm.loadMapData==previous and fm.loadFarmlandData==foreign)
end
local root={getUserProfileAppPath=function() return "C:\\Profile\\" end}
local function directory(index,path)
    return profile.saveDirectory(root,{isValid=true,savegameIndex=index,savegameDirectory=path})
end
for _,i in ipairs({1,3,12,20}) do
    local dir="C:/Profile/savegame"..i
    assert(directory(i,dir.."/")==dir and directory(nil,dir)==dir)
    assert(directory(tostring(i),dir:gsub("/","\\"))==dir)
end
for _,dir in ipairs({"C:/Profile/savegame1","C:/Profile/savegame03","C:/Other/savegame3",
    "C:/Profile/../Profile/savegame3","C:/Profile/savegame3/extra","C:/Profile/savegame0"}) do
    assert(not directory(3,dir))
end
assert(not directory(3,nil) and not directory("3.0","C:/Profile/savegame3"))

-- A small prepare double exercises the real dispatch without a map or save.
local terrain=unit("terrain")
local function attempt(mode)
    local fm,stock,marker,stats={NO_OWNER_FARM_ID=0},0,{},{}
    local m=setmetatable({numberOfBits=8,localMapWidth=0,localMapHeight=0,farmlandMapping={},
        farmlands={},sortedFarmlands={},sortedFarmlandIds={}},{__index=fm})
    local info={isValid=true,savegameIndex=3,savegameDirectory="C:/Profile/savegame3"}
    local mission={missionInfo=info,missionDynamicInfo={isMultiplayer=true}}
    function mission:getIsServer() return true end
    function mission:getIsClient() return true end
    function fm:loadFromXMLFile() end
    function fm:loadMapData() return self:loadFarmlandData(9) end
    function fm:loadFarmlandData() stock=stock+1;return nil,false,17,nil end
    local deps={profile={saveDirectory=profile.saveDirectory,
        profile=profile.profile,hostCompatible=function() return true end},
        guard=unit("guard"),
        terrain={fresh=terrain.fresh}}
    local reads,final=0,false
    local function getRoot()
        reads=reads+1
        if mode=="firstDirty" and reads==1 then m.farmlands[7]=true;return "Other" end
        if (mode=="firstSwap" and reads==1) or (mode=="lateSwap" and final) then
            mission.missionInfo={isValid=true,savegameIndex=1,savegameDirectory="C:/Profile/savegame1"}
        end
        if (mode=="firstRecursion" and reads==1) or (mode=="innerRecursion" and reads==2)
            or (mode=="finalRecursion" and final) then m:loadFarmlandData(9) end
        if (mode=="firstThrow" and reads==1) or (mode=="innerThrow" and reads==2)
            or (mode=="finalThrow" and final) then m.farmlands[7]=true;error(marker,0) end
        return root.getUserProfileAppPath()
    end
    function deps.terrain.prepare(_,_,_,_,_,checks)
        if mode=="pf" then stats[1]={} end
        if mode=="importer" then fm.loadFromXMLFile=function() end end
        if mode=="resize" then checks.layerCurrent=function() return false end end
        if mode=="finalRecursion" or mode=="finalThrow" or mode=="lateSwap" then final=true;return {} end
        if mode=="throw" then m.localMap=71;error(marker,0) end
        if mode=="cleanThrow" then error(marker,0) end
        if mode=="dirty" then m.farmlands[2]=true end
        if mode=="replace" then m.sortedFarmlands={} end
        if mode=="switch" then info.savegameIndex=5;info.savegameDirectory="C:/Profile/savegame5" end
        if mode=="recursion" then m:loadFarmlandData(9) end
        if mode=="sealed" then return {} end
        return nil,"declined"
    end
    function deps.terrain.apply(_,_,_,_,checks) checks.seal();error(marker,0) end
    local code=assert(loadfile("mod/farmland/install.lua"))
    setfenv(code,setmetatable(deps,{__index=_G}))
    if mode=="initialPF" then stats[1]={} end
    code()({FarmlandManager=fm,g_currentMission=mission,g_farmlandManager=m,
        g_precisionFarming={farmlandStatistics={statisticsByFarmland=stats}},
        getUserProfileAppPath=getRoot,addModEventListener=function() end,print=function() end})
    local inner=fm.loadFarmlandData
    fm.loadFarmlandData=function(...) return inner(...) end
    local result=pack(pcall(m.loadMapData,m))
    if mode=="clean" or mode=="initialPF" then
        assert(stock==1 and result.n==5 and result[1] and result[3]==false and result[4]==17)
    else
        assert(not result[1] and stock==0,mode)
        if mode=="throw" or mode:find("Throw") or mode=="sealed" then assert(result[2]==marker) end
        if mode:find("Recursion") then assert(tostring(result[2]):find("recursive preparation"),mode) end
        assert(not pcall(m.loadMapData,m) and stock==0,mode)
    end
end
for _,mode in ipairs({"clean","throw","cleanThrow","dirty","replace","switch","recursion","sealed",
    "firstRecursion","innerRecursion","finalRecursion","firstThrow","innerThrow","finalThrow",
    "initialPF","pf","importer","resize","firstDirty","firstSwap","lateSwap"}) do
    attempt(mode)
end
print("PASS farmland geometry, coverage, slot identity, preparation failures, fallback and teardown")

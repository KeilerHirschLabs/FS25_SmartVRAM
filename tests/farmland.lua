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
print("PASS farmland checksum, geometry, coverage, identity, fallback and teardown")

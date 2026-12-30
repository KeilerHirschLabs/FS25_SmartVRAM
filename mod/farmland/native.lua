-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

local M={}
local MAX=9007199254740991
local function int(n,lo,hi)
    return type(n)=="number" and n>=lo and n<=hi and n==math.floor(n)
end
local function finite(n)
    return type(n)=="number" and n==n and math.abs(n)<math.huge
end
-- Internal ceiling for a speculative attempt, not a latency prediction. A native
-- call already under way cannot be interrupted. Check again before applying.
function M.meter(clock)
    local first = clock()
    local last = first
    local reads = {point = 0, rectangle = 0}
    local function within(final)
        local t = clock()
        if type(t) ~= "number" or type(last) ~= "number" or not (t >= last and t - first < 30)
            or (final and t == first) then
            reads.stop = "invalid clock or time budget"
            return false
        end
        last, reads.elapsed = t, t - first
        return true
    end
    local function permit(kind)
        if reads.stop then return false end
        if (reads.point + reads.rectangle) % 1024 == 0 and not within(false) then return false end
        if reads[kind] >= (kind == "point" and 2500000 or 1000000) then
            reads.stop = "native " .. kind .. " budget"
            return false
        end
        reads[kind] = reads[kind] + 1
        return true
    end
    return reads, permit, within
end

local function reader(env,cfg)
    if type(env)~="table" or type(cfg)~="table" then return nil,"invalid config" end
    local W,H,bits,T=cfg.width,cfg.height,cfg.bits,cfg.terrainSize
    if not int(W,1,65536) or W~=H or not int(bits,1,16) or not finite(T) or T<=0 then
        return nil,"unsupported dimensions or terrain"
    end
    if not int(cfg.handle,1,MAX) or not int(cfg.terrainNode,1,MAX) then return nil,"invalid native handles" end
    if type(cfg.worldToPixel)~="function" then return nil,"missing coordinate conversion" end
    local pointFn,sizeFn,bitsFn=env.getBitVectorMapPoint,env.getBitVectorMapSize,env.getBitVectorMapNumChannels
    local D,F,C,V=env.DensityMapModifier,env.DensityMapFilter,env.DensityCoordType,env.DensityValueCompareType
    if type(pointFn)~="function" or type(sizeFn)~="function" or type(bitsFn)~="function"
        or type(D)~="table" or type(D.new)~="function" or type(F)~="table" or type(F.new)~="function"
        or type(C)~="table" or C.POINT_POINT_POINT==nil or type(V)~="table" or V.EQUAL==nil then
        return nil,"native query API unavailable"
    end
    local ok,w,h=pcall(sizeFn,cfg.handle)
    if not ok or w~=W or h~=H then return nil,"native raster size differs" end
    local okBits,actualBits=pcall(bitsFn,cfg.handle)
    if not okBits or actualBits~=bits then return nil,"native channel count differs" end
    local cell=T/W
    if not finite(cell) or cell<=0 then return nil,"invalid cell size" end
    local half=T*0.5
    local function mappingAt(x,z)
        local wx,wz=(x+0.5)*cell-half,(z+0.5)*cell-half
        local pass,mx,mz=pcall(cfg.worldToPixel,wx,wz)
        return pass and mx==x and mz==z
    end
    local mid=math.floor(W/2)
    if not mappingAt(0,0) or not mappingAt(W-1,0) or not mappingAt(0,H-1)
        or not mappingAt(W-1,H-1) or not mappingAt(mid,mid) then return nil,"world mapping disagrees" end
    local okMod,modifier=pcall(D.new,cfg.handle,0,bits,cfg.terrainNode)
    if not okMod or modifier==nil then return nil,"modifier construction failed" end
    local okFilter,filter=pcall(F.new,modifier)
    if not okFilter or filter==nil then return nil,"filter construction failed" end
    local cap=2^bits-1
    -- Charge at the native call boundary, including the independent seed reread.
    local permit=cfg.beforeRead
    if permit~=nil and type(permit)~="function" then return nil,"invalid budget callback" end
    local function point(x,z)
        if not int(x,0,W-1) or not int(z,0,H-1) then return nil,"invalid point bounds" end
        if permit and not permit("point") then return nil,"native read budget" end
        local p,v=pcall(pointFn,cfg.handle,x,z,0,bits)
        if not p or not int(v,0,cap) then return nil,"invalid native point" end
        return v
    end
    local function query(x,z,x1,z1,expected)
        if not int(x,0,W-1) or not int(z,0,H-1) or not int(x1,x+1,W) or not int(z1,z+1,H) then
            return nil,"invalid rectangle bounds"
        end
        if not mappingAt(x,z) or not mappingAt(x1-1,z1-1) then return nil,"world mapping disagrees" end
        local id,err=point(x,z)
        if id==nil then return nil,err end
        if expected~=nil and expected~=id then return nil,"representative disagreement" end
        local area=(x1-x)*(z1-z)
        -- Start/width/height points lie inside the cell-border rectangle, but
        -- outside its center hull. This avoids shared boundary pixels when
        -- engine rasterisation uses geometric containment. Exact coverage is
        -- checked below; other rasterisation conventions must fail closed.
        local inset=cell/8
        local sx,sz=x*cell-half+inset,z*cell-half+inset
        local ex,ez=x1*cell-half-inset,z1*cell-half-inset
        if not finite(sx) or not finite(sz) or not finite(ex) or not finite(ez)
            or sx>=ex or sz>=ez then return nil,"unsupported world rectangle" end
        local pass,matched,total=pcall(function()
            modifier:setParallelogramWorldCoords(sx,sz,ex,sz,sx,ez,C.POINT_POINT_POINT)
            filter:setValueCompareParams(V.EQUAL,id)
            if permit and not permit("rectangle") then return nil end
            local _,n,t=modifier:executeGet(filter)
            return n,t
        end)
        if not pass then return nil,"native rectangle query failed" end
        if total~=area then return nil,"native rectangle coverage differs" end
        if not int(matched,1,area) then return nil,"invalid native matched count" end
        return id,matched,total
    end
    -- Use half-open extents. Errors intentionally
    -- abort aggregation instead of silently turning into a different scan.
    local function equalCount(x,z,width,height,id)
        if not int(width,1,W) or not int(height,1,H) or not int(id,0,cap)
            or not int(x,0,W-1) or not int(z,0,H-1) then error("invalid rectangle request",0) end
        local v,n,t=query(x,z,x+width,z+height,id)
        if v==nil then error(n,0) end
        return n,t
    end
    return {point=point,query=query,equalCount=equalCount}
end
function M.open(env,cfg,profile)
    if type(profile)~="table" or type(cfg)~="table" or cfg.bits~=8
        or not int(profile.side,1,8192) or not int(profile.metres,1,65536)
        or cfg.width~=profile.side or cfg.height~=profile.side
        or cfg.terrainSize~=profile.metres or cfg.mappingVerified~=nil or type(cfg.beforeRead)~="function" then
        return nil,"invalid map profile"
    end
    return reader(env,cfg)
end

return M

-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

-- Contract: point(x,z) returns an integer ID at an in-bounds 0-based cell.
-- equalCount(x,z,w,h,id) returns (matching cells, total sampled cells) for
-- the exact half-open rectangle [x,x+w) x [z,z+h), or nil,nil if unavailable.
-- The caller must independently verify that both counts cover exactly these
-- cells and use the same immutable raster as point(). No sampling shortcut.
-- A malformed result, failed callback, or exhausted budget returns no stats.
local M = {}
local MAX_EXACT = 9007199254740991
local function int(n, min, max)
    return type(n)=="number" and n>=min and n<=max and n==math.floor(n)
end
local function default(x, v)
    if x==nil then return v end
    return x
end
function M.collect(cfg)
    if type(cfg)~="table" then return nil,"invalid config" end
    local W,H,limit=cfg.width,cfg.height,cfg.maxId
    if not int(W,1,MAX_EXACT) or not int(H,1,MAX_EXACT) then return nil,"invalid dimensions" end
    -- Every integer count, moment, and first ordinal must fit exactly in a Lua double.
    local d=math.max(W,H)
    if d>MAX_EXACT/2 or W>math.floor(MAX_EXACT/H) or W*H>math.floor(MAX_EXACT/(2*d)) then
        return nil,"unsafe integer range"
    end
    if not int(limit,0,MAX_EXACT) then return nil,"invalid maxId" end
    local tile,minTile=default(cfg.tileSize,32),default(cfg.minTile,2)
    if not int(tile,1,65536) or not int(minTile,1,tile) then return nil,"invalid tile size" end
    local maxPoints,maxRects=default(cfg.maxPointQueries,2500000),default(cfg.maxRectQueries,1000000)
    if not int(maxPoints,0,MAX_EXACT) or not int(maxRects,0,MAX_EXACT) then return nil,"invalid budget" end
    if type(cfg.point)~="function" then return nil,"point unavailable" end
    local oracle=cfg.equalCount
    if oracle~=nil and oracle~=false and type(oracle)~="function" then return nil,"invalid oracle" end
    if cfg.boundedScan~=true or type(oracle)~="function" then return nil,"bounded scan required" end
    local nodes,maxNodes,maxCoverage=0,1000000,4*W*H
    local function terminal(w,h) return w<=minTile and h<=minTile end
    local function children(x,z,w,h,visitor)
        local a,b=math.floor(w/2),math.floor(h/2)
        -- Full power-of-two tiles take this path. Preserve the x-major
        -- order, without allocating four short-lived arrays on every split.
        if a*2==w and b*2==h then
            for dx=0,1 do
                for dz=0,1 do
                    local ok,err=visitor(x+dx*a,z+dz*b,a,b)
                    if not ok then return false,err end
                end
            end
            return true
        end
        local widths,heights={w},{h}
        if a>0 then widths={a,w-a} end
        if b>0 then heights={b,h-b} end
        local px=x
        for _,cw in ipairs(widths) do
            local pz=z
            for _,ch in ipairs(heights) do
                local pass,failure=visitor(px,pz,cw,ch)
                if not pass then return false,failure end
                pz=pz+ch
            end
            px=px+cw
        end
        return true
    end
    local function roots(visitor)
        for x=0,W-1,tile do
            for z=0,H-1,tile do
                local ok,err=visitor(x,z,math.min(tile,W-x),math.min(tile,H-z))
                if not ok then return false,err end
            end
        end
        return true
    end
    local stats,order={},{}
    local total,pointQueries,rectQueries,queryCoverage=0,0,0,0
    local function point(x,z)
        if pointQueries>=maxPoints then return nil,"point query budget" end
        pointQueries=pointQueries+1
        local ok,id=pcall(cfg.point,x,z)
        if not ok then return nil,"point error" end
        if not int(id,0,limit) then return nil,"invalid point value" end
        return id
    end
    local function add(id,x,z,w,h)
        local n=w*h
        local sx2=n*(2*x+w-2)
        local sz2=n*(2*z+h-2)
        local first=x*H+z
        local s=stats[id]
        if s==nil then
            s={count=0,sumX2=0,sumZ2=0,minX=x,maxX=x+w-1,minZ=z,maxZ=z+h-1,first=first}
            stats[id]=s
            order[#order+1]=id
        end
        s.count=s.count+n; s.sumX2=s.sumX2+sx2; s.sumZ2=s.sumZ2+sz2
        s.minX=math.min(s.minX,x); s.maxX=math.max(s.maxX,x+w-1)
        s.minZ=math.min(s.minZ,z); s.maxZ=math.max(s.maxZ,z+h-1)
        s.first=math.min(s.first,first)
        total=total+n
    end
    local function scan(x,z,w,h)
        local required=w*h
        if required>maxPoints-pointQueries then return false,"point query budget" end
        for i=x,x+w-1 do
            for j=z,z+h-1 do
                local id,err=point(i,j)
                if id==nil then return false,err end
                add(id,i,j,1,1)
            end
        end
        return true
    end
    local function visit(x,z,w,h)
        if nodes>=maxNodes then return false,"node budget" end
        nodes=nodes+1
        if terminal(w,h) then return scan(x,z,w,h) end
        if rectQueries>=maxRects then return false,"rectangle query budget" end
        local area=w*h
        if area>maxCoverage-queryCoverage then return false,"rectangle coverage budget" end
        local id,err=point(x,z)
        if id==nil then return false,err end
        rectQueries=rectQueries+1
        queryCoverage=queryCoverage+area
        local ok,matched,covered=pcall(oracle,x,z,w,h,id)
        if not ok then return false,"oracle error" end
        if covered~=area then return false,"invalid oracle coverage" end
        -- The independently sampled point belongs to the rectangle, so count
        -- zero is inconsistent even if the native filter did return a number.
        if not int(matched,1,area) then return false,"invalid oracle match count" end
        if matched==area then
            add(id,x,z,w,h); return true
        end
        return children(x,z,w,h,visit)
    end
    -- Tiles avoid repeatedly querying the entire large map.
    local ok,err=roots(visit)
    if not ok then return nil,err end
    if total~=W*H then return nil,"incomplete aggregate" end
    table.sort(order,function(a,b)return stats[a].first<stats[b].first end)
    return {stats=stats,order=order,totalCells=total,pointQueries=pointQueries,
        rectQueries=rectQueries,queryCoverage=queryCoverage,
        nodes=nodes}
end
return M

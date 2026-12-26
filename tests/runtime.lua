-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: EUPL-1.2
dofile("mod/scripts/Runtime.lua")
local function mission(s,c,m)
    return {getIsServer=function() return s end,getIsClient=function() return c end,
        missionDynamicInfo={isMultiplayer=m}}
end
local function fixture()
    local env={g_currentMission=mission(true,true,false)}
    local s={value=2,writes={}}
    local a={qualified=true,roles={sp=true},supported=function() return true end,
        read=function() return s.value end, select=function(x) if x==2 then return 1 end end,
        write=function(x) s.writes[#s.writes+1]=x; s.value=x end}
    return env,a,s
end

local function run(env,a)
    return SmartVRAMRuntime.new(env,a)
end

local cases={
 {"foreign restore readback releases ownership",function(e,a,s)
    local x=run(e,a)
    assert(x:apply()=="applied")
    a.write=function()s.value=0 end
    assert(x:restore()=="external-change")
    local _,pending,stopped=x:status()
    assert(stopped and not pending and x:apply()=="disabled" and x:close()=="idle")
 end},
 {"observed external edit survives a second change during recheck",function(e,a,s)
    local x=run(e,a)
    assert(x:apply()=="applied")
    local read=a.read
    a.read=function()a.read=read;return 0 end
    assert(x:apply()=="external-change" and s.value==1 and #s.writes==1)
 end},
 {"foreign initial readback is never reclaimed",function(e,a,s)
    local x=run(e,a)
    local read,write=a.read,a.write
    a.write=function(v)
        write(v)
        a.read=function()a.read=read;return 0 end
    end
    assert(x:apply()=="apply-failed/external-change" and #s.writes==1)
    assert(x:close()=="idle")
 end},
 {"external baseline is not our rollback",function(e,a,s)
    local x=run(e,a)
    assert(x:apply()=="applied")
    s.value=2
    assert(x:restore()=="external-change" and x:apply()=="disabled" and #s.writes==1)
 end},
 {"rejected initial write has no confirmed change to lose",function(e,a,s)
    a.write=function()return false end
    local x=run(e,a)
    assert(x:apply()=="apply-failed/restored" and not select(2,x:status()) and s.value==2)
 end},
 {"no candidate",function(e,a,s) assert(run(e,nil):apply()=="unsupported" and #s.writes==0) end},
 {"unqualified",function(e,a,s) a.qualified=false;assert(run(e,a):apply()=="unsupported" and #s.writes==0) end},
 {"missing capability",function(e,a,s) a.supported=nil;assert(run(e,a):apply()=="unsupported" and #s.writes==0) end},
 {"capability throws",function(e,a,s) a.supported=function()error("engine")end;assert(run(e,a):apply()=="unsupported" and #s.writes==0) end},
 {"sp",function(e,a,s) assert(run(e,a):status()=="sp") end},
 {"host classified but not accepted",function(e,a,s) e.g_currentMission=mission(true,true,true);local x=run(e,a);assert(x:status()=="host" and x:apply()=="unsupported" and #s.writes==0) end},
 {"client classified but not accepted",function(e,a,s) e.g_currentMission=mission(false,true,true);local x=run(e,a);assert(x:status()=="client" and x:apply()=="unsupported" and #s.writes==0) end},
 {"dedicated cannot be enabled",function(e,a,s) e.g_dedicatedServerInfo={};a.roles.dedicated=true;local x=run(e,a);assert(x:status()=="dedicated" and x:apply()=="unsupported" and #s.writes==0) end},
 {"unsupported platform",function(e,a,s) e.GS_IS_CONSOLE_VERSION=true;a.roles.unsupported=true;assert(run(e,a):status()=="unsupported" and run(e,a):apply()=="unsupported" and #s.writes==0) end},
 {"unknown role",function(e,a,s) e.g_currentMission=mission(false,true,false);a.roles.unknown=true;assert(run(e,a):apply()=="unsupported" and #s.writes==0) end},
 {"missing baseline",function(e,a,s) s.value=math.huge;assert(run(e,a):apply()=="baseline-unverified" and #s.writes==0) end},
 {"same baseline",function(e,a,s) a.select=function(x)return x end;assert(run(e,a):apply()=="no-change" and #s.writes==0) end},
 {"SP apply, idempotency, exact restore",function(e,a,s) local x=run(e,a);assert(x:apply()=="applied" and x:apply()=="unchanged" and x:restore()=="restored");assert(s.value==2 and #s.writes==2) end},
 {"foreign write preserved",function(e,a,s) local x=run(e,a);assert(x:apply()=="applied");s.value=0;assert(x:apply()=="external-change" and x:apply()=="disabled" and s.value==0 and #s.writes==1) end},
 {"missing mission only on teardown",function(e,a,s) local x=run(e,a);assert(x:apply()=="applied");e.g_currentMission=nil;assert(x:restore()=="restore-scope-unverified" and x:close()=="restored" and s.value==2 and #s.writes==2) end},
 {"replacement mission cannot be changed",function(e,a,s) local x=run(e,a);assert(x:apply()=="applied");e.g_currentMission=mission(true,true,false);assert(x:close()=="restore-scope-unverified" and #s.writes==1) end},
 {"partial setter failure recovered",function(e,a,s) local write=a.write;a.write=function(x)write(x);if x==1 then error("partial") end end;local x=run(e,a);assert(x:apply()=="apply-failed/restored" and x:apply()=="disabled" and s.value==2 and #s.writes==2) end},
 {"failed restoration retained",function(e,a,s) local x=run(e,a);assert(x:apply()=="applied");local fn=a.write;a.write=function()end;assert(x:restore()=="restore-readback-unverified" and select(2,x:status())==true);a.write=fn;assert(x:close()=="restored" and s.value==2) end},
 {"unexpected readback preserved",function(e,a,s) a.write=function()s.value=0;s.writes[1]=0 end;local x=run(e,a);assert(x:apply()=="apply-failed/external-change" and s.value==0 and #s.writes==1) end},
 {"role loss restores active action",function(e,a,s) local x=run(e,a);assert(x:apply()=="applied");e.g_currentMission.missionDynamicInfo=nil;assert(x:apply()=="restored" and x:apply()=="disabled" and s.value==2 and #s.writes==2) end},
 {"SP to host restores before requalification",function(e,a,s) a.roles.host=true;local x=run(e,a);assert(x:apply()=="applied");e.g_currentMission.missionDynamicInfo.isMultiplayer=true;assert(x:apply()=="restored" and x:apply()=="disabled" and s.value==2 and #s.writes==2) end},
 {"foreign edit on role loss preserved",function(e,a,s) local x=run(e,a);assert(x:apply()=="applied");e.g_currentMission.missionDynamicInfo=nil;s.value=0;assert(x:apply()=="external-change" and s.value==0 and #s.writes==1) end},
 {"role changed during selection",function(e,a,s) a.select=function()e.g_currentMission.missionDynamicInfo.isMultiplayer=true;return 1 end;local x=run(e,a);assert(x:apply()=="scope-changed" and #s.writes==0) end},
 {"baseline changed during selection",function(e,a,s) a.select=function()s.value=0;return 1 end;local x=run(e,a);assert(x:apply()=="baseline-changed" and #s.writes==0) end},
 {"active capability lost",function(e,a,s)
    local x=run(e,a);assert(x:apply()=="applied")
    a.supported=function()return false end
    assert(x:apply()=="restored" and x:apply()=="disabled" and s.value==2 and #s.writes==2)
 end},
 {"scope changed in final baseline read",function(e,a,s)
    local n=0
    a.read=function()n=n+1;if n==2 then e.g_currentMission=mission(true,true,false) end;return s.value end
    assert(run(e,a):apply()=="scope-changed" and #s.writes==0)
 end},
 {"scope changed in rollback read",function(e,a,s)
    local x=run(e,a);assert(x:apply()=="applied")
    a.read=function()e.g_currentMission=mission(true,true,false);return s.value end
    assert(x:restore()=="restore-scope-unverified" and select(2,x:status()) and #s.writes==1)
 end},
 {"scope changed during setter",function(e,a,s)
    local write=a.write
    a.write=function(v)write(v);e.g_currentMission=mission(true,true,false)end
    local x=run(e,a)
    assert(x:apply()=="apply-failed/restore-scope-unverified" and select(2,x:status()) and #s.writes==1)
 end},
 {"capability changed during selection",function(e,a,s)
    a.select=function()a.supported=function()return false end;return 1 end
    assert(run(e,a):apply()=="capability-changed" and #s.writes==0)
 end},
}

local integration={
 {"unresolved map teardown disables next session",function(e,a,s)
    local originalNew=SmartVRAMRuntime.new
    local created,mod,active=0,nil,nil
    SmartVRAMRuntime.new=function()
        created=created+1
        active=originalNew(e,a)
        return active
    end
    addModEventListener=function(x)mod=x end
    dofile("mod/scripts/Entry.lua")
    mod:loadMap()
    assert(active:apply()=="applied")
    e.g_currentMission=mission(true,true,false)
    mod:deleteMap()
    local count=created
    mod:loadMap()
    mod:deleteMap()
    SmartVRAMRuntime.new=originalNew
    assert(created==count and #s.writes==1)
 end},
 {"clean map teardown permits next session",function(e,a,s)
    local originalNew=SmartVRAMRuntime.new
    local created,mod,active=0,nil,nil
    SmartVRAMRuntime.new=function()
        created=created+1
        active=originalNew(e,a)
        return active
    end
    addModEventListener=function(x)mod=x end
    dofile("mod/scripts/Entry.lua")
    mod:loadMap()
    assert(active:apply()=="applied")
    mod:deleteMap()
    local count=created
    e.g_currentMission=mission(true,true,false)
    mod:loadMap()
    SmartVRAMRuntime.new=originalNew
    assert(created==count+1 and s.value==2 and #s.writes==2)
 end},
 {"real entry no writes",function()
    local mod
    addModEventListener=function(x) mod=x end
    g_currentMission=mission(true,true,false)
    setShadowDistanceQuality=function()error("unqualified native write")end
    setScreenSpaceReflectionsQuality=setShadowDistanceQuality
    setTextureStreamingMemoryBudget=setShadowDistanceQuality
    dofile("mod/scripts/Entry.lua")
    assert(mod and mod.update)
    mod:loadMap()
    mod:update()
    mod:deleteMap()
 end}
}
if not arg or arg[1] ~= "--core-only" then
    dofile("mod/scripts/SSR.lua")
    dofile("mod/scripts/Policy.lua")
    for _,case in ipairs(integration) do cases[#cases+1]=case end
end
for _,case in ipairs(cases) do case[2](fixture());print("PASS "..case[1]) end
print(("%d/%d runtime cases PASS"):format(#cases,#cases))

-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: EUPL-1.2
dofile("mod/scripts/Runtime.lua")
dofile("mod/scripts/SSR.lua")
dofile("mod/scripts/Policy.lua")

local function mission(s,c,m)
    return {getIsServer=function() return s end,getIsClient=function() return c end,
        missionDynamicInfo={isMultiplayer=m},isMissionStarted=true,isRunning=true,isPlayerFrozen=false}
end
local function fixture()
    local state={value=3,t=0,visible=false,writes={},caps={},logs={},allow=true}
    local e={g_currentMission=mission(true,true,false),ScreenSpaceReflectionsQuality={OFF=0,HIGH=1,VERY_HIGH=2,ULTRA=3}}
    e.getSupportsScreenSpaceReflectionsQuality=function(v)
        assert(v==3 or v==1,"native capability requires enum")
        state.caps[#state.caps+1]=v
        return state.allow
    end
    e.getScreenSpaceReflectionsQualityName=function(v) return tostring(v) end
    e.getScreenSpaceReflectionsQuality=function() return state.value end
    e.setScreenSpaceReflectionsQuality=function(v) state.writes[#state.writes+1]=v;state.value=v end
    e.getTimeSec=function() return state.t end
    e.g_gui={getIsGuiVisible=function() return state.visible end}
    local action=SmartVRAMSSR.new(e)
    local runtime=SmartVRAMRuntime.new(e,action)
    local p=SmartVRAMPolicy.new(e,runtime,action,function(s)state.logs[#state.logs+1]=s end)
    local function step(dt)
        state.t=state.t+(dt or 0.016)
        p:update()
    end
    local function untilPhase(phase,poor)
        for i=1,30000 do
            if p:status()==phase then return end
            if p:status()=="STOP" then error("Stopped before "..phase..": "..table.concat(state.logs,"; ")) end
            local interval=(state.value==1 and not poor) and 0.012 or 0.016
            step(interval)
        end
        error("Timed out before "..phase.." at "..p:status())
    end
    return e,state,p,runtime,action,step,untilPhase
end

-- A cleanup already attempted inside apply() must count as the first try.
local function checkRestoreSchedule(partial)
    local e,s,p,r,a,step,go=fixture()
    if not partial then go("ACTIVE");s.allow=false end
    local tick,attempts=0,{}
    e.setScreenSpaceReflectionsQuality=function(v)
        if v==1 then s.value=1;return false end
        attempts[#attempts+1]=tick
        return false
    end
    go("STOP")
    for i=1,160 do tick=i;step() end
    assert(table.concat(attempts,",")=="0,6,24,78",table.concat(attempts,","))
    assert(s.value==1 and select(2,r:status()))
    e.setScreenSpaceReflectionsQuality=function(v)s.value=v end
    assert(r:close()=="restored" and s.value==3)
end

local cases={
 {"capability loss counts the first restore",function()checkRestoreSchedule(false)end},
 {"partial apply counts the first restore",function()checkRestoreSchedule(true)end},
 {"foreign value after a restore prevents further retries",function(e,s,p,r,a,step,go)
    go("ACTIVE")
    local write=e.setScreenSpaceReflectionsQuality
    e.setScreenSpaceReflectionsQuality=function()s.value=0 end
    s.visible=true
    step()
    assert(s.value==0)
    e.setScreenSpaceReflectionsQuality=write
    s.value=1
    for i=1,100 do step() end
    assert(s.value==1 and #s.writes==3 and p:status()=="STOP")
    assert(r:close()=="idle")
 end},
 {"timer retries one failed Ultra write without restarting",function(e,s,p,r,a,step,go)
    go("ACTIVE")
    local write=e.setScreenSpaceReflectionsQuality
    local attempts=0
    e.setScreenSpaceReflectionsQuality=function(v)
        assert(v==3)
        attempts=attempts+1
        if attempts==1 then return false end
        write(v)
    end
    go("STOP")
    assert(s.value==1 and attempts==1 and select(2,r:status()))
    step()
    assert(attempts==1)
    for i=1,100 do step() end
    assert(s.value==3 and attempts==2 and not select(2,r:status()) and p:status()=="STOP")
 end},
 {"menu retries one failed read with a paused clock",function(e,s,p,r,a,step,go)
    go("ACTIVE")
    s.visible=true
    local read=e.getScreenSpaceReflectionsQuality
    e.getScreenSpaceReflectionsQuality=function()
        e.getScreenSpaceReflectionsQuality=read
        error("one missing read")
    end
    step()
    assert(select(2,r:status()) and s.value==1)
    for i=1,100 do step(0) end
    assert(s.value==3 and not select(2,r:status()) and #s.writes==4 and p:status()=="STOP")
 end},
 {"external Ultra just before B ends stops further trials",function(e,s,p,r,a,step,go)
    go("B")
    for i=1,1249 do step(0.012) end
    assert(p:status()=="B" and s.value==1)
    s.value=3
    step(0.016)
    for i=1,1600 do step() end
    assert(p:status()=="STOP" and not select(2,r:status()) and s.value==3 and #s.writes==1)
 end},
 {"retry respects foreign value and never changes replacement mission",function(e,s,p,r,a,step,go)
    for _,mode in ipairs({"foreign","replacement","remapped"}) do
        local env,state,policy,rt,action,tick,advance=fixture()
        advance("ACTIVE")
        local write=env.setScreenSpaceReflectionsQuality
        env.setScreenSpaceReflectionsQuality=function()return false end
        state.visible=true
        tick()
        assert(select(2,rt:status()))
        env.setScreenSpaceReflectionsQuality=write
        if mode=="foreign" then state.value=2
        elseif mode=="replacement" then env.g_currentMission=mission(true,true,false)
        else env.ScreenSpaceReflectionsQuality.ULTRA=4 end
        for i=1,200 do tick() end
        assert(#state.writes==3 and policy:status()=="STOP")
        assert(select(2,rt:status())==(mode~="foreign"))
    end
 end},
 {"permanent write failure has a retry limit and one warning, then teardown",function(e,s,p,r,a,step,go)
    go("B")
    local write=e.setScreenSpaceReflectionsQuality
    local attempts=0
    e.setScreenSpaceReflectionsQuality=function()attempts=attempts+1;return false end
    s.visible=true
    for i=1,500 do step() end
    local warnings=0
    for _,line in ipairs(s.logs) do
        if line:find("Unresolved restoration",1,true) then warnings=warnings+1 end
    end
    assert(warnings==1 and attempts==4 and select(2,r:status()) and p:status()=="STOP")
    e.setScreenSpaceReflectionsQuality=write
    assert(r:close()=="restored" and s.value==3)
 end},
 {"native enum argument pair",function(e,s,p,r,a) assert(a.baseline()==3 and s.caps[1]==3 and s.caps[2]==1) end},
 {"unsupported tier refuses",function(e,s,p,r,a) e.getSupportsScreenSpaceReflectionsQuality=function(v)return v==3 end;assert(a.baseline()==nil and #s.writes==0) end},
 {"ambiguous enum refuses",function(e,s,p,r,a) e.ScreenSpaceReflectionsQuality.ALIAS=3;assert(a.baseline()==nil) end},
 {"equal labels refuse",function(e,s,p,r,a) e.getScreenSpaceReflectionsQualityName=function()return "same" end;assert(a.baseline()==nil) end},
 {"missing getter refuses",function(e,s,p,r,a) e.getScreenSpaceReflectionsQuality=nil;assert(a.baseline()==nil) end},
 {"already High untouched",function(e,s,p,r,a,step) s.value=1;step();assert(p:status()=="STOP" and #s.writes==0) end},
 {"SP A/B/A and bounded active",function(e,s,p,r,a,step,go)
    go("ACTIVE");assert(table.concat(s.writes,",")=="1,3,1")
    go("COOLDOWN");assert(s.value==3 and table.concat(s.writes,",")=="1,3,1,3")
 end},
 {"no benefit reverts and stops",function(e,s,p,r,a,step,go)
    go("STOP",true);assert(s.value==3 and table.concat(s.writes,",")=="1,3")
 end},
 {"fast baseline untouched",function(e,s,p,r,a,step)
    for i=1,4000 do step(0.010) end
    assert(p:status()=="COOLDOWN" and #s.writes==0)
 end},
 {"later pressure after quiet period",function(e,s,p,r,a,step,go)
    for i=1,4000 do step(0.010) end
    assert(p:status()=="COOLDOWN" and #s.writes==0)
    go("B");assert(s.value==1 and #s.writes==1)
 end},
 {"GUI opens during treatment",function(e,s,p,r,a,step,go)
    go("B");s.visible=true;step();assert(s.value==3 and p:status()=="COOLDOWN")
 end},
 {"GUI opens during ACTIVE",function(e,s,p,r,a,step,go)
    go("ACTIVE");s.visible=true;step();assert(s.value==3 and p:status()=="COOLDOWN")
 end},
 {"freeze restores",function(e,s,p,r,a,step,go)
    go("B");e.g_currentMission.isPlayerFrozen=true;step();assert(s.value==3)
 end},
 {"mission not started stays passive",function(e,s,p,r,a,step)
    e.g_currentMission.isMissionStarted=false
    for i=1,2000 do step() end
    assert(#s.writes==0 and p:status()=="WAIT")
 end},
 {"loading or stopped mission passive",function(e,s,p,r,a,step)
    e.g_currentMission.isRunning=false
    for i=1,2000 do step() end
    assert(#s.writes==0 and p:status()=="WAIT")
 end},
 {"unknown GUI refuses",function(e,s,p,r,a,step) e.g_gui=nil;step();assert(#s.writes==0) end},
 {"MP host local action",function(e,s,p,r,a,step,go)
    e.g_currentMission=mission(true,true,true);go("ACTIVE");assert(s.value==1);assert(r:close()=="restored")
 end},
 {"MP client local action",function(e,s,p,r,a,step,go)
    e.g_currentMission=mission(false,true,true);go("ACTIVE");assert(s.value==1);assert(r:close()=="restored")
 end},
 {"dedicated passive, no native reads",function(e,s,p,r,a,step)
    e.g_dedicatedServerInfo={};e.getTimeSec=function()error("must not read")end
    e.getSupportsScreenSpaceReflectionsQuality=function()error("must not read")end
    step();assert(#s.writes==0 and #s.caps==0 and p:status()=="WAIT")
 end},
 {"unknown role passive",function(e,s,p,r,a,step)
    e.g_currentMission=mission(false,true,false);step();assert(#s.writes==0)
 end},
 {"role loss restores",function(e,s,p,r,a,step,go)
    go("B");e.g_currentMission.missionDynamicInfo.isMultiplayer=true;step()
    assert(s.value==3 and p:status()=="STOP")
 end},
 {"replacement mission no stale write",function(e,s,p,r,a,step,go)
    go("B");e.g_currentMission=mission(true,true,false);step()
    assert(#s.writes==1 and p:status()=="STOP" and select(2,r:status()))
 end},
 {"foreign graphics value preserved",function(e,s,p,r,a,step,go)
    go("B");s.value=2;for i=1,100 do step() end
    assert(s.value==2 and #s.writes==1 and p:status()=="STOP")
 end},
 {"capability loss restores",function(e,s,p,r,a,step,go)
    go("B");s.allow=false;for i=1,100 do step() end
    assert(s.value==3 and p:status()=="STOP")
 end},
 {"clock rewind restores",function(e,s,p,r,a,step,go)
    go("B");s.t=s.t-1;p:update();assert(s.value==3 and p:status()=="STOP")
 end},
 {"clock stall restores",function(e,s,p,r,a,step,go)
    go("B");for i=1,120 do p:update() end;assert(s.value==3 and p:status()=="STOP")
 end},
 {"long frame gap restores",function(e,s,p,r,a,step,go)
    go("B");step(0.5);assert(s.value==3 and p:status()=="COOLDOWN")
 end},
 {"native write failure retains baseline",function(e,s,p,r,a,step,go)
    e.setScreenSpaceReflectionsQuality=function()return false end
    go("STOP");assert(s.value==3 and not select(2,r:status()))
 end},
 {"teardown restores active lease",function(e,s,p,r,a,step,go)
    go("ACTIVE");assert(r:close()=="restored" and s.value==3)
 end},
 {"enum remapping forbids stale restore",function(e,s,p,r,a,step,go)
    go("B");e.ScreenSpaceReflectionsQuality.ULTRA=4
    for i=1,100 do step() end
    assert(#s.writes==1 and p:status()=="STOP" and select(2,r:status()))
 end},
 {"cooldown user baseline change stays untouched",function(e,s,p,r,a,step,go)
    go("ACTIVE");go("COOLDOWN");s.value=2
    for i=1,8000 do step() end
    assert(s.value==2 and #s.writes==4 and p:status()=="STOP")
 end},
 {"console passive",function(e,s,p,r,a,step)
    e.GS_IS_CONSOLE_VERSION=true;step();assert(#s.writes==0 and #s.caps==0 and p:status()=="WAIT")
 end},
 {"real entry active for each render role, teardown restores",function()
    for _,role in ipairs({{true,true,false},{true,true,true},{false,true,true}}) do
        local e,s=fixture()
        e.g_currentMission=mission(unpack(role))
        local mod
        e._G=e;e.type=type;e.tostring=tostring;e.print=function()end
        e.SmartVRAMRuntime=SmartVRAMRuntime;e.SmartVRAMSSR=SmartVRAMSSR;e.SmartVRAMPolicy=SmartVRAMPolicy
        e.addModEventListener=function(x)mod=x end
        local chunk=assert(loadfile("mod/scripts/Entry.lua"))
        setfenv(chunk,e);chunk()
        assert(mod and mod.update);mod:loadMap()
        for i=1,9000 do
            s.t=s.t+(s.value==1 and 0.012 or 0.016)
            mod:update()
            if #s.writes==3 then break end
        end
        assert(table.concat(s.writes,",")=="1,3,1")
        mod:deleteMap();assert(s.value==3 and #s.writes==4)
    end
 end},
 {"drift and tails rejected",function()
    local a={median=15,p95=16,p99=18};local b={median=12,p95=13,p99=16};local c={median=17,p95=19,p99=20}
    assert(not SmartVRAMPolicy.benefit(a,b,c))
    c={median=15,p95=16,p99=18};b.p99=19;assert(not SmartVRAMPolicy.benefit(a,b,c))
    b.p99=16;assert(SmartVRAMPolicy.benefit(a,b,c))
 end}
}
for _,case in ipairs(cases) do case[2](fixture());print("PASS "..case[1]) end
print(("%d/%d SSR/policy cases PASS"):format(#cases,#cases))

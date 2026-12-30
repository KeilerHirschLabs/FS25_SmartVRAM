-- SPDX-FileCopyrightText: 2026 KeilerHirsch
-- SPDX-License-Identifier: LicenseRef-SmartVRAM-Mod-1.0

-- SHA-256 for short canonical profile records in Lua 5.1 (FIPS 180-4).
-- Used only for equality checks. Package authenticity is handled separately.
local K = {
    0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
    0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
    0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
    0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
    0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
    0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
    0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
    0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2
}
local floor,modulus = math.floor,4294967296
local bits = {}
for i=0,255 do
    local x,y=floor(i/16),i%16
    local v=0
    for j=0,3 do
        if x%2~=y%2 then v=v+2^j end
        x,y=floor(x/2),floor(y/2)
    end
    bits[i]=v
end
local function xor(x,y)
    local v=0
    for i=1,8 do
        v=v/16+bits[(x%16)*16+y%16]*268435456
        x,y=floor(x/16),floor(y/16)
    end
    return v
end
local function band(x,y) return (x+y-xor(x,y))/2 end
local function rotate(x,n)
    local scale=2^n
    return floor(x/scale)+(x%scale)*(modulus/scale)
end
local function sigma(x,a,b,c)
    return xor(xor(rotate(x,a),rotate(x,b)),c)
end
local function word(x)
    return string.char(floor(x/16777216),floor(x/65536)%256,floor(x/256)%256,x%256)
end
return function(text)
    assert(#text<=65535)
    local data=text..string.char(128)..string.rep(string.char(0),(55-#text)%64+4)..word(#text*8)
    local state={0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19}
    local w={}
    for pos=1,#data,64 do
        for i=1,16 do
            local j=pos+4*(i-1)
            local a,b,c,d=string.byte(data,j,j+3)
            w[i]=((a*256+b)*256+c)*256+d
        end
        for i=17,64 do
            local x,y=w[i-15],w[i-2]
            w[i]=(w[i-16]+sigma(x,7,18,floor(x/8))+w[i-7]+sigma(y,17,19,floor(y/1024)))%modulus
        end
        local a,b,c,d=state[1],state[2],state[3],state[4]
        local e,f,g,h=state[5],state[6],state[7],state[8]
        for i=1,64 do
            local choice=band(e,f)+band(modulus-1-e,g)
            local majority=band(a,b)+band(xor(a,b),c)
            local t=h+sigma(e,6,11,rotate(e,25))+choice+K[i]+w[i]
            local u=sigma(a,2,13,rotate(a,22))+majority
            a,b,c,d,e,f,g,h=(t+u)%modulus,a,b,c,(d+t)%modulus,e,f,g
        end
        for i,v in ipairs({a,b,c,d,e,f,g,h}) do state[i]=(state[i]+v)%modulus end
    end
    for i,v in ipairs(state) do
        state[i]=string.format("%04x%04x",floor(v/65536),v%65536)
    end
    return table.concat(state)
end

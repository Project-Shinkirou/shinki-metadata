-- The local font is OFL licensed. Build a private Unicode cmap for the
-- translation's CP932 placeholders. MES lengths and branch targets stay intact.
local M = {}
local function be16(b, p)
    return buffer.readu8(b,p)*256 + buffer.readu8(b,p+1)
end
local function be32(b,p)
    return be16(b,p)*65536 + be16(b,p+2)
end
local function put16(b,p,n)
    buffer.writeu8(b,p,math.floor(n/256)%256)
    buffer.writeu8(b,p+1,n%256)
end
local function put32(b,p,n)
    put16(b,p,math.floor(n/65536))
    put16(b,p+2,n%65536)
end
local function sum(b)
    local n = 0
    for i=0,buffer.len(b)-4,4 do n = (n + be32(b,i)) % 4294967296 end
    return n
end
function M.install(ctx, font, mapping)
    local map = mapping:read(0,mapping:size())
    local count = buffer.readu32(map,8)
    assert(buffer.readstring(map,0,8)=="DC4MAP01" and count*4+12==buffer.len(map))
    local head = font:read(0,12)
    local directory = font:read(0,12+be16(head,4)*16)
    local index, header, total = nil, nil, 0
    for i=12,buffer.len(directory)-16,16 do
        local tag = buffer.readstring(directory,i,4)
        if tag=="head" then header = be32(directory,i+8) end
        if tag=="cmap" then index = i end
        total += be32(directory,i+4)
    end
    assert(index and header)
    local cmap = font:read(be32(directory,index+8),be32(directory,index+12))
    local first = nil
    for i=4,be16(cmap,2)*8,8 do
        local off = be32(cmap,i+4)
        if be16(cmap,off)==12 then first=off break end
    end
    assert(first)
    local glyphs, codes = {}, {}
    for i=0,be32(cmap,first+12)-1 do
        local off = first+16+i*12
        local a,b,g = be32(cmap,off),be32(cmap,off+4),be32(cmap,off+8)
        assert(a<=b and b<=0x10ffff and #codes+b-a<100000)
        for u=a,b do glyphs[u]=g+u-a table.insert(codes,u) end
    end
    for i=12,buffer.len(map)-4,4 do
        local a,b = buffer.readu16(map,i),buffer.readu16(map,i+2)
        assert(glyphs[b] and glyphs[b]~=0)
        if not glyphs[a] then table.insert(codes,a) end
        glyphs[a]=glyphs[b]
    end
    table.sort(codes)
    local out = buffer.create(36+#codes*12)
    put16(out,2,2)
    put16(out,6,4)
    put32(out,8,20)
    put16(out,12,3)
    put16(out,14,10)
    put32(out,16,20)
    put16(out,20,12)
    put32(out,24,buffer.len(out)-20)
    put32(out,32,#codes)
    for i,code in ipairs(codes) do
        local p = 36+(i-1)*12
        put32(out,p,code)
        put32(out,p+4,code)
        put32(out,p+8,glyphs[code])
    end
    local pos = math.ceil(font:size()/4)*4
    local checksum = sum(out)
    put32(directory,index+4,checksum)
    put32(directory,index+8,pos)
    put32(directory,index+12,buffer.len(out))
    local target = ctx.create("dc4-display.ttf")
    target:write(0,directory)
    local at=buffer.len(directory)
    assert(header>=at)
    local adjust = buffer.create(4)
    put32(adjust,0,(0xb1b0afba-sum(directory)-total-checksum)%4294967296)
    while at<font:size() do
        local len=math.min(1048576,font:size()-at)
        local block=font:read(at,len)
        if header+8>=at and header+12<=at+len then buffer.copy(block,header+8-at,adjust) end
        target:write(at,block)
        at+=len
    end
    if pos>at then target:write(at,buffer.create(pos-at)) end
    target:write(pos,out)
    target:close()
end
return M

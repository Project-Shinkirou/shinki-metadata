-- Unpacked PS2A scenarios and PNG replacements. No launcher code is copied.
-- Build the release's font aliases from the supplied Unicode membership
-- bitmap. CP932-encodable characters keep their native glyph positions.
-- The remaining characters share spare double-byte slots in ascending order.
local function aliases(ctx)
    local input=ctx.open("patch","mai/word.mai")
    assert(input:size()==65536)
    local words=input:read(0,65536)
    local used,missing={},{}
    for cp=128,65535 do
        if buffer.readu8(words,cp)==1 then
            local ch=utf8.char(cp)
            local ok,bytes=pcall(ctx.encoding.encode,ch,"cp932")
            if not ok then
                table.insert(missing,ch)
            elseif buffer.len(bytes)==2 then
                used[buffer.readu8(bytes,0)*256+buffer.readu8(bytes,1)]=true
            end
        end
    end
    local result,nextSlot={},0x889f
    for _,ch in ipairs(missing) do
        while nextSlot<0xf000 do
            local hi,lo=math.floor(nextSlot/256),nextSlot%256
            if (hi<0xa0 or hi>=0xe0) and lo>=0x40 and lo<=0xfc and lo~=0x7f and lo~=0x9f and not used[nextSlot] then break end
            nextSlot+=1
        end
        assert(nextSlot<0xf000)
        result[nextSlot]=ch
        nextSlot+=1
    end
    return result
end

local function rewrite(ctx,file,alias,cache)
    local source=ctx.open("patch",file.path)
    assert(source:size()>=48 and source:size()<=16777216)
    local data=source:read(0,source:size())
    local size=buffer.readu32(data,28)
    local start=48+4*buffer.readu32(data,16)+buffer.readu32(data,20)+buffer.readu32(data,24)
    assert(start+size==buffer.len(data) and 48+buffer.readu32(data,40)==buffer.len(data))
    -- Only two-byte display characters change. NULs, VM bytecode, the
    -- label table, all string offsets and single-byte operands stay put.
    local p=start
    while p<buffer.len(data) do
        local a=buffer.readu8(data,p)
        if (a>=0x81 and a<=0x9f or a>=0xe0 and a<=0xfc) and p+1<buffer.len(data) and buffer.readu8(data,p+1)~=0 then
            local code=a*256+buffer.readu8(data,p+1)
            local value=cache[code]
            if not value then
                value=buffer.readu16(data,p)
                local ch=alias[code]
                if not ch then
                    local ok,decoded=pcall(ctx.encoding.decode,buffer.fromstring(buffer.readstring(data,p,2)),"cp932")
                    if ok then ch=decoded end
                end
                if ch then
                    local ok,encoded=pcall(ctx.encoding.encode,ch,"gbk")
                    if ok and buffer.len(encoded)==2 then value=buffer.readu16(encoded,0) end
                end
                cache[code]=value
            end
            buffer.writeu16(data,p,value)
            p+=2
        else
            p+=1
        end
    end
    local out=ctx.create(file.target..".ps3")
    out:write(0,data)
    out:close()
end

local M = {}
function M.install(ctx, count, images, digest)
    local copy=ctx.load("common/copy.luau")
    local resources=ctx.load("common/patch_resources.luau")
    local files={}
    local function collect(dir,ext,expected,magic,out)
        local found=0
        for _,e in ctx.list("patch",dir) do
            if e.kind=="file" and e.name:lower():sub(-#ext)==ext then
                local path=dir.."/"..e.name
                local f=ctx.open("patch",path)
                ctx.check(path,f:size()>=4 and buffer.tostring(f:read(0,4))==magic,"Unexpected resource type")
                found+=1
                table.insert(files,{path=path,sha=f:sha256(),target=out.."/"..e.name:sub(1,#e.name-#ext)})
            end
        end
        ctx.check(dir,found==expected,"Incomplete translation")
    end
    collect("mai/sc",".ps3",count,"PS2A","localized/cmvs/sc")
    collect("mai/pic",".mai",images,"\137PNG","localized/cmvs/pic")
    table.sort(files,function(a,b) return a.path<b.path end)
    local rows={}
    for _,item in files do table.insert(rows,item.path.." "..item.sha) end
    ctx.check("MAI resources",ctx.hash.sha256(buffer.fromstring(table.concat(rows,"\n")))==digest,"Different patch revision")
    copy.files(ctx,"source",{"cmvs32.exe","cmvs64.exe","cmvs.cfg","initial.cfg","key.cfg"})
    for _,file in ctx.list("source","") do
        if file.kind=="file" and file.name:lower():match("^[%w_%-]+%.ico$") then
            ctx.copy("source",file.name,file.name)
        end
    end
    copy.tree(ctx,"source","data","data",resources.extensions({ogg=true,cpz=true,cur=true,cmv=true,ps3=true}))
    ctx.mkdir("localized/cmvs/sc")
    ctx.mkdir("localized/cmvs/pic")
    local alias,cache=aliases(ctx),{}
    for i,item in files do
        if item.path:sub(-4)==".ps3" then
            rewrite(ctx,item,alias,cache)
        else
            ctx.copy("patch",item.path,item.target..".png")
        end
        ctx.progress("CMVS localized files",i,#files)
    end
    return {plugin_id="crysirror-cmvs",configuration={nls="gbk"}}
end
return M

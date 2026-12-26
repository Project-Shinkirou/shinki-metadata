-- PKP stores raw DEFLATE streams. Pin each expanded resource's Adler-32 so
-- the existing bounded zlib decoder checks both its exact length and checksum.
local scripts = {
    0x61f18a8d, 0xb0286f16, 0x2460d1a2, 0xe88459ba, 0xcfa3452e, 0xd0153425, 0x74be99af, 0xb8151866,
    0xb6cc9a00, 0xeeea0981, 0x763df132, 0xc1a901e3, 0xefa34f65, 0x02d4accf, 0x18a66372, 0xae2c9447,
    0x2252b99f, 0xc3f170d1, 0x17ed8776, 0x1d1d9813, 0xcba11b64, 0xc17cd398, 0xa2c3df27, 0xc38dbc9d,
    0xb450308f, 0x528391f7, 0x5d217a93, 0x2e0d5fef, 0x4f1369ed, 0xc974eeae, 0x58da3d8d, 0xe2c1a341,
    0xcd4e0281, 0xb051e6a4, 0x95c42aa7, 0x4d716779, 0xde5d01a6, 0x1716f9ad, 0xe9f95552, 0x42220dd6,
    0x2e9c06b3, 0x05ed1819, 0x0ee9732d, 0xbdebfea3, 0xed3b858e, 0x060a722a, 0x3fb8da7a, 0xf710ab76,
    0xd06c0e2e, 0x7c56fe55, 0xd8de43d9, 0x8cbba5d8, 0xe30273ae, 0x432a6412, 0x9a1b0d67, 0x756d456f,
    0x65753b21, 0x825903e7, 0x6d185a36, 0xc002653d, 0x3cce82bf, 0xbcd49323, 0xf652619c, 0x9544d66c,
    0x6e118078, 0x74e50a25, 0x7c7dfbae, 0x1326b5f9, 0xf2ea45e1, 0xf76eb7fc, 0x155fd3e2, 0x9ad04baa,
    0xbd085820, 0x3396a0af, 0x35100eac, 0xdd53882e, 0xc3f5e1f2, 0x60db982e, 0x10b33f73, 0x6da41be4,
    0x4801e5ea, 0x0d1d63ac, 0xe7e8a277, 0x00d82e7c, 0x3dc733a6, 0xbd3a5161,
}
local pictures = {
    0x95903364, 0xae44ada6, 0xaffd568c, 0x50c9a282, 0x4ba3dd3b, 0x5cbbd3d4, 0x2bae9d64, 0xc0c3468a,
    0x00e7e1f1, 0xeec3e910, 0x4c2fffc8, 0x2d92b2ad, 0x3d05aea6, 0x72010716, 0xe080a1fa, 0x35fe3c8e,
    0xf00f4626, 0x27c64bf8, 0x3e066735, 0xe561eb65, 0x9a412df8, 0x559b6480, 0xfee38aec, 0x79739089,
    0x8d929f34, 0x559b6480, 0xfee38aec, 0x81731067, 0x3a9ea6fb, 0x89d17665, 0x5c2a4e1a, 0x37aac624,
    0xef6a9a2c, 0x2b778880, 0xeaf2f2e0, 0x7db3579e, 0x7fcf1925, 0xea210120, 0x8ea835fa, 0xc5e3092d,
    0xe9744c9b, 0x74759e4f, 0x9e867780, 0xeac4f1fa, 0xcabaed92, 0x04328b60, 0x00cc0d91, 0x2ba721c9,
    0x17e71f7e, 0x4093e4d1, 0xa9fe823e, 0xc0dfcda2, 0x330eb970, 0xe723937a, 0xf0da7641, 0xd6f77699,
    0xc0dfcda2, 0x330eb970, 0x2f445867, 0xc42e22ff, 0x3ae6cc31, 0x45663b0d, 0xe738f560, 0x06dfce74,
    0x489fee9c, 0x4248e66d, 0xaa4eda5f, 0x6ec748d9, 0x8cab3806, 0x11db0642, 0x09708bc2, 0x3dd935b6,
    0x86c81d3d, 0x4b4c369e, 0x9585952a, 0x4b03bf68, 0xbe11e02c, 0x3380cef0, 0xfe941527, 0xa1aaed23,
    0x3ce2bf1a, 0x959fdad1, 0x4c4e4afd, 0x68483fa4, 0x109b2925, 0xe09fba97, 0xb6fc0e77, 0x75501738,
    0x269ec5d1, 0x482fbf6a, 0x0462e4a1, 0xdd526e17, 0x3825f95e, 0x68ad13d7, 0x363ff210, 0x29cebe0a,
    0x9d6bc58a, 0x11b59e99, 0x7813ccad, 0xb8acc6ce, 0x65bf1e77, 0x2c96da31, 0xd20369f0, 0xaa8cb057,
    0x1965c22b, 0x962c5a93, 0x8a2640fd, 0xf39a5397, 0x91915048, 0x3ef47def, 0x688ffe8e, 0x293cd259,
    0x846f02b7, 0xc25a8e04,
}
local function unpack_bank(ctx, path, dir, extension, signature, checksums)
    local bank=ctx.open("patch",path)
    local index=bank:read(0,12+176*#checksums)
    assert(buffer.readstring(index,0,3)=="PKP" and buffer.readu32(index,8)==#checksums)
    local pos=buffer.len(index)
    ctx.mkdir(dir)
    for i,checksum in ipairs(checksums) do
        ctx.check_cancelled()
        local p=12+(i-1)*176
        local off,size,packed=buffer.readu32(index,p),buffer.readu32(index,p+4),buffer.readu32(index,p+8)
        assert(off==pos and size>=4 and size<=8388608 and packed>0 and packed<=8388608)
        local last=p+48
        while last<p+176 and buffer.readu16(index,last)~=0 do last+=2 end
        local name=ctx.encoding.decode(buffer.fromstring(buffer.readstring(index,p+48,last-p-48)),"utf16le")
        assert(name:match("^[%w_%-%.]+$") and name:lower():sub(-4)==extension)
        local stream=buffer.create(packed+6)
        buffer.writeu16(stream,0,0x0178)
        buffer.copy(stream,2,bank:read(off,packed))
        buffer.writeu32(stream,packed+2,bit32.byteswap(checksum))
        local data=ctx.codec.inflate(stream,size)
        assert(buffer.readstring(data,0,4)==signature)
        local out=ctx.create(dir.."/"..name)
        out:write(0,data)
        out:close()
        pos+=packed
        ctx.progress(path,i,#checksums)
    end
    assert(pos==bank:size())
end
return {install=function(ctx)
    unpack_bank(ctx,"Pk/Scripts.pk","localized/cmvs/imported-scripts",".ps3","PS2A",scripts)
    unpack_bank(ctx,"Pk/Graphic.pk","localized/cmvs/pic",".png","\137PNG",pictures)
end}

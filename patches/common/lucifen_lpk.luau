-- SPDX-License-Identifier: MIT OR Apache-2.0
-- LPK1 and SOB format logic adapted from ShinkiEMU-CoreKit's Lucifen formats
-- crate (MIT OR Apache-2.0), revision 6226892f724679f8a662c9c92d1bece29a981ba2.
-- Copyright (c) 2026 Project-Shinkirou contributors (formerly AstraEngine contributors)
--
-- Format references: GARbro (https://github.com/morkt/GARbro) and
-- Lucifen-Tools (https://github.com/UBTL/Lucifen-Tools), under the MIT license:
-- Copyright (C) 2015-2017 by morkt
-- Copyright (c) 2025 Uncle Bane
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.

local lpk = {}
local CHUNK = 1024 * 1024
local MAX_INDEX = 32 * CHUNK
local MAX_BOOTSTRAP = 16 * CHUNK
local U32_MAX = 0xffffffff
local schemes = {
    {0xa5b9ac6b, 0x9a639de5, 0x31746285, 0x5d},
    {0x39a4e1fd, 0xd63b1e29, 0x36147352, 0xa6},
}

local function expect(ctx, condition, detail)
    if not condition then ctx.fail("UNSUPPORTED_INPUT", detail) end
end

local function scheme_for(stem, base, auxiliary)
    local entry, index, rotation, xor_byte = unpack(base)
    for i = 1, #stem do
        entry = bit32.rrotate(bit32.bxor(entry, stem:byte(#stem - i + 1)), 7)
        index = bit32.lrotate(bit32.bxor(index, stem:byte(i)), 7)
    end
    if auxiliary then
        entry = bit32.bxor(entry, auxiliary[1])
        index = bit32.bxor(index, auxiliary[2])
    end
    return {entry = entry, index = index, rotation = rotation, xor_byte = xor_byte}
end

local function crypt_words(ctx, bytes, key, rotation, header)
    local size = buffer.len(bytes)
    if header then size = math.min(size, 256) end
    for i = 0, size - 4, 4 do
        if i % CHUNK == 0 then ctx.check_cancelled() end
        buffer.writeu32(bytes, i, bit32.bxor(buffer.readu32(bytes, i), key))
        if header then
            rotation = bit32.rrotate(rotation, 4)
            key = bit32.lrotate(key, bit32.band(rotation, 31))
        else
            rotation = bit32.lrotate(rotation, 4)
            key = bit32.rrotate(key, bit32.band(rotation, 31))
        end
    end
end

local function crypt_content(bytes, key, encode)
    -- Rotating every byte by four bits is a swap of the two nibble lanes.
    -- Four bytes can be processed at once without mixing lanes.
    local nibble = function(value)
        return bit32.bor(bit32.lshift(bit32.band(value, 0x0f0f0f0f), 4),
            bit32.rshift(bit32.band(value, 0xf0f0f0f0), 4))
    end
    local limit = buffer.len(bytes)
    local last_word = limit - limit % 4
    local repeated = key * 0x01010101
    for i = 0, last_word - 4, 4 do
        local value = buffer.readu32(bytes, i)
        buffer.writeu32(bytes, i, if encode then bit32.bxor(nibble(value), repeated) else nibble(bit32.bxor(value, repeated)))
    end
    for i = last_word, limit - 1 do
        local value = buffer.readu8(bytes, i)
        buffer.writeu8(bytes, i, if encode then bit32.bxor(nibble(value), key) else nibble(bit32.bxor(value, key)))
    end
end

local function member_key(name)
    local key = string.gsub(name, "\\", "/")
    if key == "" or key:sub(1, 1) == "/" or key:sub(-1) == "/" or key:find("//", 1, true)
        or key:find("[%c:]") then return nil end
    for part in key:gmatch("[^/]+") do
        if part == "." or part == ".." then return nil end
    end
    return (key:gsub("[A-Z]", string.lower))
end

local function read_index(ctx, source, path, auxiliary)
    local stem = path:match("^([A-Za-z0-9_]+)%.[Ll][Pp][Kk]$")
    local size = source:size()
    expect(ctx, stem ~= nil and size >= 18, "Invalid Lucifen archive: " .. path)
    local header = source:read(0, 8)
    expect(ctx, buffer.readstring(header, 0, 4) == "LPK1", "Missing LPK1 signature: " .. path)
    for _, base in ipairs(schemes) do
        local scheme = scheme_for(stem:upper(), base, auxiliary)
        local code = bit32.bxor(buffer.readu32(header, 4), scheme.index)
        local flags = bit32.rshift(code, 24)
        local alignment = if bit32.btest(flags, 1) then 2048 else 1
        local length = bit32.band(code, 0xffffff)
        if alignment == 2048 then length = length * 2048 - 8 end
        if bit32.btest(flags, 2) and flags <= 0x1f and length >= 10
            and length <= MAX_INDEX and length + 8 <= size then
            local index = buffer.create(length)
            for offset = 0, length - 1, CHUNK do
                ctx.check_cancelled()
                buffer.copy(index, offset, source:read(8 + offset, math.min(CHUNK, length - offset)))
            end
            crypt_words(ctx, index, scheme.index, scheme.rotation, false)
            return {
                source = source, size = size, path = path, header = header, index = index, scheme = scheme,
                alignment = alignment, packed = bit32.btest(flags, 8), header_crypt = bit32.btest(flags, 4),
                content_crypt = bit32.btest(flags, 16) and stem:upper() ~= "PATCH",
            }
        end
    end
    ctx.fail("UNSUPPORTED_INPUT", "Unsupported LPK1 index: " .. path)
end

function lpk.open(ctx, source, path, auxiliary)
    local archive = read_index(ctx, source, path, auxiliary)
    local index = archive.index
    local length = buffer.len(index)
    local count = buffer.readu32(index, 0)
    local prefix_size = buffer.readu8(index, 4)
    local first_node = 10 + prefix_size
    local function valid(condition)
        expect(ctx, condition, "Invalid LPK1 index: " .. path)
    end
    valid(count >= 1 and count <= 1048576 and first_node < length)
    archive.prefix = buffer.readstring(index, 5, prefix_size)
    local width = if buffer.readu8(index, first_node - 5) == 0 then 2 else 4
    local delta = if width == 2 then buffer.readu16 else buffer.readu32
    local first_record = first_node + buffer.readu32(index, first_node - 4)
    valid(first_record > first_node and first_record <= length)
    local base = if archive.packed then 12 else 8
    local stride = math.min(base + 1, math.floor((length - first_record) / count))
    valid(stride >= base)

    local entries, names, visited, records = {}, {}, {}, {}
    local function visit(node, raw_name)
        valid(node < first_record and not visited[node])
        visited[node] = true
        local branches = buffer.readu8(index, node)
        local at = node + 1
        valid(at + branches * (1 + width) <= first_record)
        for _ = 1, branches do
            local letter, relative = buffer.readu8(index, at), delta(index, at + 1)
            at += 1 + width
            if letter ~= 0 then
                valid(#raw_name < 259)
                visit(at + relative, raw_name .. string.char(letter))
            else
                valid(relative < count and not records[relative])
                records[relative] = true
                local name = member_key(ctx.encoding.decode(buffer.fromstring(raw_name), "cp932"))
                valid(name and not names[name])
                local record = first_record + (relative + 1) * stride - base
                local offset = buffer.readu32(index, record) * archive.alignment
                local size = buffer.readu32(index, record + 4)
                local unpacked = if archive.packed then buffer.readu32(index, record + 8) else 0
                local stored = if size ~= 0 and unpacked == 0 then size - prefix_size else size
                valid(stored >= 0 and (stored == 0 or (offset >= 8 + length and offset + stored <= archive.size)))
                local entry = {name = name, record = record, offset = offset, stored = stored, unpacked = unpacked, size = size}
                entries[#entries + 1], names[name] = entry, entry
            end
        end
    end
    visit(first_node, "")
    valid(#entries == count)
    table.sort(entries, function(a, b)
        return if a.offset == b.offset then a.record < b.record else a.offset < b.offset
    end)
    archive.entries, archive.names = entries, names
    return archive
end

local function expand_bootstrap(ctx, input, output, begin)
    -- LPK1 LZSS uses a zeroed window at cursor 0xfee, unlike Silvana's window.
    local ring = buffer.create(4096)
    local read, write, cursor = 0, begin, 0xfee
    local length, encoded = buffer.len(output), buffer.len(input)
    local function emit(byte)
        buffer.writeu8(output, write, byte)
        buffer.writeu8(ring, cursor, byte)
        write += 1
        cursor = (cursor + 1) % 4096
    end
    while write < length do
        expect(ctx, read < encoded, "Truncated LPK1 bootstrap flag byte")
        local flags = buffer.readu8(input, read)
        read += 1
        for bit = 0, 7 do
            if write == length then break end
            expect(ctx, read < encoded, "Truncated LPK1 bootstrap token")
            local first = buffer.readu8(input, read)
            read += 1
            if bit32.btest(flags, 2 ^ bit) then
                emit(first)
            else
                expect(ctx, read < encoded, "Truncated LPK1 bootstrap reference")
                local second = buffer.readu8(input, read)
                read += 1
                local pos = first + bit32.band(second, 0xf0) * 16
                for i = 0, math.min(bit32.band(second, 0xf) + 3, length - write) - 1 do
                    emit(buffer.readu8(ring, (pos + i) % 4096))
                end
            end
        end
    end
end

local mount_operands = {
    [0] = 0x28, [1] = 0, [3] = 8, [4] = 1, [5] = 8, [6] = 1, [7] = 8, [9] = 8, [11] = 5,
    [17] = 0x28, [18] = 0, [20] = 8, [22] = 8, [23] = U32_MAX, [24] = 8, [25] = 1, [26] = 8, [27] = 1, [28] = 5,
}

function lpk.mount_keys(ctx, sob)
    local length = buffer.len(sob)
    expect(ctx, length >= 16 and buffer.readstring(sob, 0, 4) == "SOB0", "Invalid Lucifen gameinit.sob")
    local after_reloc = 8 + buffer.readu32(sob, 4)
    local function valid(condition)
        expect(ctx, condition, "Invalid Lucifen gameinit.sob sections")
    end
    valid(after_reloc + 8 <= length)
    local code_size, image_size = buffer.readu32(sob, after_reloc), buffer.readu32(sob, after_reloc + 4)
    local image = after_reloc + 8
    valid(image_size >= code_size and image + image_size <= length)
    local keys = {}
    for at = image, image + math.min(code_size - 4, image_size - 29 * 4), 4 do
        if buffer.readu32(sob, at) ~= 0x28 then continue end
        local matches = true
        for operand, value in pairs(mount_operands) do
            if buffer.readu32(sob, at + operand * 4) ~= value then
                matches = false
                break
            end
        end
        if not matches then continue end
        local offset = at + 0x34 + buffer.readi32(sob, at + 21 * 4) - buffer.readi32(sob, at + 2 * 4)
        if offset < image or offset >= image + image_size then continue end
        local stop = offset
        while stop < math.min(image + image_size, offset + 260) and buffer.readu8(sob, stop) ~= 0 do
            stop += 1
        end
        if stop >= math.min(image + image_size, offset + 260) then continue end
        local name = member_key(ctx.encoding.decode(buffer.fromstring(buffer.readstring(sob, offset, stop - offset)), "cp932"))
        if not name or name:find("/", 1, true) or name:sub(-4) ~= ".lpk" then continue end
        local entry, index = buffer.readu32(sob, at + 32), buffer.readu32(sob, at + 40)
        local previous = keys[name]
        valid(not previous or (previous[1] == entry and previous[2] == index))
        keys[name] = {entry, index}
    end
    return keys
end

function lpk.bootstrap(ctx, archive)
    local entry = archive.names["gameinit.sob"]
    local prefix = #archive.prefix
    expect(ctx, entry and entry.stored > 0, "SCRIPT.LPK is missing gameinit.sob")
    local size = if entry.unpacked ~= 0 then entry.unpacked else entry.stored
    expect(ctx, size + prefix <= MAX_BOOTSTRAP and entry.stored <= MAX_BOOTSTRAP, "Oversized Lucifen bootstrap")
    local data = archive.source:read(entry.offset, entry.stored)
    if entry.unpacked ~= 0 then
        local expanded = buffer.create(size)
        expand_bootstrap(ctx, data, expanded, 0)
        data = expanded
    end
    local scheme = archive.scheme
    if archive.content_crypt then crypt_content(data, scheme.xor_byte, false) end
    if archive.header_crypt then crypt_words(ctx, data, scheme.entry, scheme.rotation, true) end
    if prefix == 0 then return data end
    local full = buffer.create(size + prefix)
    buffer.writestring(full, 0, archive.prefix)
    buffer.copy(full, prefix, data)
    return full
end

function lpk.rewrite(ctx, binary, archive, replacements)
    for name in pairs(replacements) do
        expect(ctx, archive.names[name] ~= nil, archive.path .. " has no member " .. name)
    end
    local index, prefix = archive.index, #archive.prefix
    local ending = 8 + buffer.len(index)
    for _, entry in ipairs(archive.entries) do
        local replacement = replacements[entry.name]
        local size = entry.size
        if replacement then
            local input = replacement.input
            size = input:size()
            expect(ctx, size >= prefix and size <= 512 * CHUNK and (prefix == 0
                or (size > prefix and buffer.readstring(input:read(0, prefix), 0, prefix) == archive.prefix)),
                "Invalid LPK1 replacement size or shared prefix: " .. replacement.path)
            entry.unpacked, entry.stored = 0, size - prefix
        end
        entry.output = binary.align(ending, archive.alignment)
        ending = entry.output + entry.stored
        local offset = entry.output / archive.alignment
        expect(ctx, offset <= U32_MAX, "LPK1 archive exceeds its offset range: " .. archive.path)
        buffer.writeu32(index, entry.record, offset)
        buffer.writeu32(index, entry.record + 4, size)
        if archive.packed then buffer.writeu32(index, entry.record + 8, entry.unpacked) end
    end

    local output = ctx.create(archive.path)
    local scheme = archive.scheme
    crypt_words(ctx, index, scheme.index, scheme.rotation, false)
    output:write(0, archive.header)
    for at = 0, buffer.len(index) - 1, CHUNK do
        local bytes = buffer.create(math.min(CHUNK, buffer.len(index) - at))
        buffer.copy(bytes, 0, index, at, buffer.len(bytes))
        output:write(8 + at, bytes)
    end
    for i, entry in ipairs(archive.entries) do
        local replacement = replacements[entry.name]
        for at = 0, entry.stored - 1, CHUNK do
            ctx.check_cancelled()
            local size = math.min(CHUNK, entry.stored - at)
            local bytes
            if replacement then
                bytes = replacement.input:read(prefix + at, size)
                if at == 0 and archive.header_crypt then crypt_words(ctx, bytes, scheme.entry, scheme.rotation, true) end
                if archive.content_crypt then crypt_content(bytes, scheme.xor_byte, true) end
            else
                bytes = archive.source:read(entry.offset + at, size)
            end
            output:write(entry.output + at, bytes)
        end
        ctx.progress(archive.path, i, #archive.entries)
    end
    output:close()
end

return lpk

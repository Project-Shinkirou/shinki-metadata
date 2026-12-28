-- Standard Musica PAZ v1 archive reader and writer.
-- Re-encodes override volumes from the selected edition into base archives with
-- the native header, index encryption, entry cipher and video transform.
local M = {}

local MAX_INDEX_BYTES = 32 * 1024 * 1024
local MAX_ENTRY_BYTES = 64 * 1024 * 1024
local COPY_CHUNK = 8 * 1024 * 1024
local MOV_CHUNK = 4 * 1024 * 1024
local MOV_BLOCK = 0x10000
local MAX_EXACT = 9007199254740991

local function fail(ctx, code, message)
    ctx.fail(code, message)
    error(message)
end

local function align8(value)
    local remainder = value % 8
    return remainder == 0 and value or value + 8 - remainder
end

local function slice(ctx, source, offset, length)
    if offset < 0 or length < 0 or offset % 1 ~= 0 or length % 1 ~= 0
        or offset > buffer.len(source) or length > buffer.len(source) - offset then
        fail(ctx, "BOUNDS", "PAZ slice is outside its input")
    end
    local result = buffer.create(length)
    if length > 0 then buffer.copy(result, 0, source, offset, length) end
    return result
end

local function u32le(bytes, offset)
    return buffer.readu32(bytes, offset)
end

local function u64le(ctx, bytes, offset)
    local low = buffer.readu32(bytes, offset)
    local high = buffer.readu32(bytes, offset + 4)
    if high > 0x1fffff then fail(ctx, "BOUNDS", "PAZ u64 offset exceeds exact integer range") end
    return high * 4294967296 + low
end

local function write_u64(bytes, offset, value)
    local low = value % 4294967296
    local high = (value - low) / 4294967296
    buffer.writeu32(bytes, offset, low)
    buffer.writeu32(bytes, offset + 4, high)
end

local function xor_bytes(bytes, key)
    if key == 0 then return bytes end
    for i = 0, buffer.len(bytes) - 1 do
        buffer.writeu8(bytes, i, bit32.bxor(buffer.readu8(bytes, i), key))
    end
    return bytes
end

-- PAZ Blowfish blocks store little-endian words; the sandbox primitive uses
-- big-endian ECB blocks. Swap before and after every primitive call.
local function swap_words(bytes)
    local length = buffer.len(bytes)
    if length % 4 ~= 0 then error("PAZ word block is not aligned") end
    for i = 0, length - 4, 4 do
        local v = buffer.readu32(bytes, i)
        local b0 = bit32.band(v, 0xff)
        local b1 = bit32.band(v, 0xff00)
        local b2 = bit32.band(v, 0xff0000)
        local b3 = bit32.band(v, 0xff000000)
        buffer.writeu32(bytes, i,
            bit32.lshift(b0, 24) + bit32.lshift(b1, 8) + bit32.rshift(b2, 8) + bit32.rshift(b3, 24))
    end
    return bytes
end

local function blowfish_block(ctx, bytes, key, decrypt)
    if buffer.len(bytes) % 8 ~= 0 then fail(ctx, "CODEC", "PAZ Blowfish input is not 8-byte aligned") end
    bytes = swap_words(bytes)
    bytes = ctx.crypto.blowfish(bytes, key, decrypt)
    return swap_words(bytes)
end

function M.hex(ctx, text)
    if type(text) ~= "string" or #text % 2 ~= 0 or #text == 0 or string.find(text, "[^%x]") then
        fail(ctx, "UNSUPPORTED_INPUT", "PAZ profile contains invalid hexadecimal key data")
    end
    local bytes = buffer.create(#text / 2)
    for i = 0, buffer.len(bytes) - 1 do
        buffer.writeu8(bytes, i, tonumber(string.sub(text, i * 2 + 1, i * 2 + 2), 16))
    end
    return bytes
end

function M.load_key(ctx, source)
    if source:size() == 0 or source:size() > 1024 * 1024 then
        fail(ctx, "BOUNDS", "Musica profile is empty or oversized")
    end
    local key = ctx.toml.decode(buffer.tostring(source:read(0, source:size())))
    if type(key) ~= "table" or key.schema ~= "shinki.emu.musica.keys.v2"
        or type(key.archive_keys) ~= "table" then
        fail(ctx, "UNSUPPORTED_INPUT", "Expected a Musica keys.v2 profile")
    end
    if key.paz_version ~= 1 then
        fail(ctx, "UNSUPPORTED_INPUT", "This recipe writes only standard PAZ version 1 archives")
    end
    return key
end

local function scheme_for(ctx, key, role)
    local scheme = key.archive_keys[role]
    if type(scheme) ~= "table" then
        fail(ctx, "UNSUPPORTED_INPUT", "Musica profile does not declare archive role " .. role)
    end
    return scheme
end

local function audio_role(role)
    return role == "bgm" or role == "se" or role == "voice"
        or role == "pmbgm" or role == "pmse" or role == "pmvoice"
end

-- Mirrors GARbro's PazScheme.GetTypePassword: extensionless names in audio
-- roles use the ogg key; dotted names try png, then audio/ogg, sc, then avi.
local function type_password(role, scheme, name, packed)
    if packed then return nil end
    local passwords = scheme.type_passwords or {}
    local audio = audio_role(role)
    if not string.find(name, ".", 1, true) then
        if audio then return passwords.ogg end
        return nil
    end
    local lower = string.lower(name)
    local function ends(suffix) return string.sub(lower, -#suffix) == suffix end
    if ends(".png") then return passwords.png end
    if ends(".ogg") or audio then return passwords.ogg end
    if ends(".sc") then return passwords.sc end
    if ends(".avi") or ends(".mpg") or ends(".mpeg") then return passwords.avi end
    return nil
end

local function entry_skip(ctx, scheme, key, version)
    if version >= 2 and scheme.rc4_skip_crc then
        return bit32.band(bit32.rshift(ctx.hash.crc32(key), 12), 255)
    end
    return 0
end

local function parse_index(ctx, index, role, file_size, data_start)
    local length = buffer.len(index)
    if length < 4 then fail(ctx, "CODEC", "PAZ index is truncated") end
    local count = u32le(index, 0)
    if count > 1000000 then fail(ctx, "BOUNDS", "PAZ entry count exceeds the configured limit") end
    local at = 4
    local video_key = nil
    if role == "mov" then
        if length < at + 256 then fail(ctx, "CODEC", "PAZ movie key is truncated") end
        video_key = slice(ctx, index, at, 256)
        at += 256
    end
    if count > (length - at) / 25 then
        fail(ctx, "CODEC", "PAZ index count exceeds available descriptors")
    end
    local entries = table.create(count)
    for i = 1, count do
        ctx.check_cancelled()
        local stop = -1
        for p = at, length - 1 do
            if buffer.readu8(index, p) == 0 then
                stop = p
                break
            end
        end
        if stop < 0 then fail(ctx, "CODEC", "PAZ entry name is not terminated") end
        local name = ctx.encoding.decode(slice(ctx, index, at, stop - at), "cp932")
        at = stop + 1
        if at + 24 > length then fail(ctx, "CODEC", "PAZ entry descriptor is truncated") end
        local offset = u64le(ctx, index, at)
        local unpacked = u32le(index, at + 8)
        local stored = u32le(index, at + 12)
        local aligned = u32le(index, at + 16)
        local packed = buffer.readi32(index, at + 20) ~= 0
        at += 24
        if stored > aligned or (role ~= "mov" and aligned % 8 ~= 0)
            or offset < data_start or offset + aligned > file_size then
            fail(ctx, "INTEGRITY", "PAZ entry descriptor is oversized, unaligned, or out of bounds")
        end
        entries[i] = {
            name = name, offset = offset, unpacked = unpacked,
            stored = stored, aligned = aligned, packed = packed,
        }
    end
    return entries, video_key
end

local function read_index(ctx, source, role, scheme, encrypted)
    local file_size = source:size()
    if file_size < 36 then fail(ctx, "CODEC", "PAZ header is truncated") end
    local header = source:read(0, 36)
    if string.sub(buffer.tostring(header), 1, 11) ~= "mashiroiro\0" then
        fail(ctx, "UNSUPPORTED_INPUT", "PAZ header does not match this Musica edition")
    end
    local raw = u32le(header, 32)
    local xor = 0
    local index_size
    if encrypted then
        xor = bit32.rshift(raw, 24)
        index_size = bit32.bxor(raw, xor * 0x01010101)
    else
        if bit32.rshift(raw, 24) ~= 0 then
            fail(ctx, "UNSUPPORTED_INPUT", "PAZ override volume has an encrypted index")
        end
        index_size = raw
    end
    if index_size == 0 or index_size > MAX_INDEX_BYTES or index_size % 8 ~= 0
        or 36 + index_size > file_size then
        fail(ctx, "INTEGRITY", "PAZ index size is empty, unaligned, or out of bounds")
    end
    local index = source:read(36, index_size)
    if encrypted then
        xor_bytes(index, xor)
        index = blowfish_block(ctx, index, M.hex(ctx, scheme.index_key_hex), true)
    end
    local data_start = 36 + index_size
    local entries, video_key = parse_index(ctx, index, role, file_size, data_start)
    return {
        source = source,
        header = slice(ctx, header, 0, 32),
        xor = xor,
        entries = entries,
        video_key = video_key,
    }
end

local function decode_override_entry(ctx, source, role, scheme, entry)
    if entry.aligned > MAX_ENTRY_BYTES then
        fail(ctx, "BOUNDS", "PAZ override entry exceeds the in-memory transform limit")
    end
    if role ~= "mov" and (scheme.data_key_hex == nil or scheme.data_key_hex == "") then
        fail(ctx, "UNSUPPORTED_INPUT", "Musica profile has no data key for archive role " .. role)
    end
    local bytes = source:read(entry.offset, entry.aligned)
    if role == "mov" then
        return bytes
    end
    bytes = blowfish_block(ctx, bytes, M.hex(ctx, scheme.data_key_hex), true)
    local password = type_password(role, scheme, entry.name, entry.packed)
    if password ~= nil then
        local material = string.lower(entry.name) .. " " .. string.format("%08X", entry.unpacked)
            .. " " .. password
        local key = ctx.encoding.encode(material, "cp932")
        local skip = entry_skip(ctx, scheme, key, 1)
        bytes = ctx.crypto.rc4(bytes, key, skip)
    end
    local stored = slice(ctx, bytes, 0, entry.stored)
    if entry.packed then
        local unpacked = ctx.codec.inflate(stored, entry.unpacked)
        if buffer.len(unpacked) ~= entry.unpacked then
            fail(ctx, "INTEGRITY", "PAZ override entry length disagrees with its descriptor")
        end
        return unpacked
    end
    if entry.stored ~= entry.unpacked then
        fail(ctx, "INTEGRITY", "PAZ override entry length disagrees with its descriptor")
    end
    return stored
end

local function encode_entry(ctx, role, scheme, name, plaintext, xor)
    local length = buffer.len(plaintext)
    local aligned = align8(length)
    local bytes = buffer.create(aligned)
    if length > 0 then buffer.copy(bytes, 0, plaintext, 0, length) end
    local password = type_password(role, scheme, name, false)
    if password ~= nil then
        local material = string.lower(name) .. " " .. string.format("%08X", length) .. " " .. password
        local key = ctx.encoding.encode(material, "cp932")
        local skip = entry_skip(ctx, scheme, key, 1)
        bytes = ctx.crypto.rc4(bytes, key, skip)
    end
    bytes = blowfish_block(ctx, bytes, M.hex(ctx, scheme.data_key_hex), false)
    return xor_bytes(bytes, xor), aligned
end

local function mov_material(ctx, role, scheme, name, unpacked)
    local password = type_password(role, scheme, name, false) or ""
    local material = string.lower(name) .. " " .. string.format("%08X", unpacked) .. " " .. password
    return ctx.encoding.encode(material, "cp932")
end

local function mov_keystream(ctx, video_key, role, scheme, name, unpacked, block_length)
    if video_key == nil or buffer.len(video_key) ~= 256 then
        fail(ctx, "INTEGRITY", "PAZ movie archive has no 256-byte video key")
    end
    local material = mov_material(ctx, role, scheme, name, unpacked)
    local material_length = buffer.len(material)
    if material_length == 0 then fail(ctx, "INTEGRITY", "PAZ movie RC4 material is empty") end
    local key = buffer.create(256)
    for i = 0, 255 do
        buffer.writeu8(key, i,
            bit32.bxor(buffer.readu8(video_key, i), buffer.readu8(material, i % material_length)))
    end
    local zeros = buffer.create(block_length)
    return ctx.crypto.rc4(zeros, key, 0)
end

local function copy_range(ctx, source, offset, output, target, length)
    local done = 0
    while done < length do
        ctx.check_cancelled()
        local count = math.min(COPY_CHUNK, length - done)
        local bytes = source:read(offset + done, count)
        if buffer.len(bytes) ~= count then
            fail(ctx, "INTEGRITY", "PAZ source read returned a short range")
        end
        output:write(target + done, bytes)
        done += count
    end
end

local function xor_repeating(chunk, mask)
    local length = buffer.len(chunk)
    if length % 4 ~= 0 then return nil end
    for base = 0, length - 1, MOV_BLOCK do
        local span = math.min(MOV_BLOCK, length - base)
        local j = 0
        while j + 16 <= span do
            buffer.writeu32(chunk, base + j,
                bit32.bxor(buffer.readu32(chunk, base + j), buffer.readu32(mask, j)))
            buffer.writeu32(chunk, base + j + 4,
                bit32.bxor(buffer.readu32(chunk, base + j + 4), buffer.readu32(mask, j + 4)))
            buffer.writeu32(chunk, base + j + 8,
                bit32.bxor(buffer.readu32(chunk, base + j + 8), buffer.readu32(mask, j + 8)))
            buffer.writeu32(chunk, base + j + 12,
                bit32.bxor(buffer.readu32(chunk, base + j + 12), buffer.readu32(mask, j + 12)))
            j += 16
        end
        while j + 4 <= span do
            buffer.writeu32(chunk, base + j,
                bit32.bxor(buffer.readu32(chunk, base + j), buffer.readu32(mask, j)))
            j += 4
        end
        if j < span then return nil end
    end
    return chunk
end

local function convert_movie(ctx, role, scheme, original_key, override_key, source, entry,
    final_name, aligned, output, target)
    if entry.packed or entry.stored ~= entry.unpacked then
        fail(ctx, "UNSUPPORTED_INPUT", "Packed or truncated PAZ movie overrides are unsupported")
    end
    local old_block = math.min(entry.aligned, MOV_BLOCK)
    local new_block = math.min(aligned, MOV_BLOCK)
    if old_block <= 0 or new_block <= 0 then
        fail(ctx, "INTEGRITY", "PAZ movie override has an empty cipher block")
    end
    local old_key = mov_keystream(ctx, override_key, role, scheme, entry.name, entry.unpacked, old_block)
    local new_key = mov_keystream(ctx, original_key, role, scheme, final_name, entry.unpacked, new_block)
    if old_block == MOV_BLOCK and new_block == MOV_BLOCK and aligned % 4 == 0 then
        local mask = buffer.create(MOV_BLOCK)
        for i = 0, MOV_BLOCK - 1, 4 do
            buffer.writeu32(mask, i,
                bit32.bxor(buffer.readu32(old_key, i), buffer.readu32(new_key, i)))
        end
        local done = 0
        while done < aligned do
            ctx.check_cancelled()
            local count = math.min(MOV_CHUNK, aligned - done)
            local chunk = source:read(entry.offset + done, count)
            if buffer.len(chunk) ~= count then
                fail(ctx, "INTEGRITY", "PAZ movie source read returned a short range")
            end
            if xor_repeating(chunk, mask) == nil then
                fail(ctx, "INTEGRITY", "PAZ movie chunk is not word aligned")
            end
            output:write(target + done, chunk)
            done += count
        end
        return
    end
    local done = 0
    while done < aligned do
        ctx.check_cancelled()
        local count = math.min(MOV_CHUNK, aligned - done)
        local chunk = source:read(entry.offset + done, count)
        if buffer.len(chunk) ~= count then
            fail(ctx, "INTEGRITY", "PAZ movie source read returned a short range")
        end
        for i = 0, count - 1 do
            local position = done + i
            buffer.writeu8(chunk, i,
                bit32.bxor(buffer.readu8(chunk, i),
                    bit32.bxor(buffer.readu8(old_key, position % old_block),
                        buffer.readu8(new_key, position % new_block))))
        end
        output:write(target + done, chunk)
        done += count
    end
end

local function build_index(ctx, entries, video_key)
    local total = 4 + (video_key ~= nil and 256 or 0)
    for _, entry in ipairs(entries) do
        if entry.name_bytes == nil then
            entry.name_bytes = ctx.encoding.encode(entry.name, "cp932")
        end
        total += buffer.len(entry.name_bytes) + 1 + 24
    end
    local size = align8(total)
    local index = buffer.create(size)
    local at = 0
    buffer.writeu32(index, at, #entries)
    at += 4
    if video_key ~= nil then
        buffer.copy(index, at, video_key, 0, 256)
        at += 256
    end
    for _, entry in ipairs(entries) do
        local name_length = buffer.len(entry.name_bytes)
        buffer.copy(index, at, entry.name_bytes, 0, name_length)
        at += name_length
        buffer.writeu8(index, at, 0)
        at += 1
        write_u64(index, at, entry.new_offset or 0)
        at += 8
        buffer.writeu32(index, at, entry.unpacked)
        buffer.writeu32(index, at + 4, entry.stored)
        buffer.writeu32(index, at + 8, entry.aligned)
        buffer.writeu32(index, at + 12, entry.packed and 1 or 0)
        at += 16
    end
    return index
end

function M.inject(ctx, role, key, original_source, override_source, output_path, options)
    local scheme = scheme_for(ctx, key, role)
    if scheme.index_key_hex == nil or scheme.index_key_hex == "" then
        fail(ctx, "UNSUPPORTED_INPUT", "Musica profile has no index key for archive role " .. role)
    end
    local original = read_index(ctx, original_source, role, scheme, true)
    local override = read_index(ctx, override_source, role, scheme, false)
    local entries = {}
    local by_name = {}
    for i, entry in ipairs(original.entries) do
        local lower = string.lower(entry.name)
        if by_name[lower] then
            fail(ctx, "INTEGRITY", "PAZ original index repeats an entry name")
        end
        by_name[lower] = i
        entries[i] = {
            name = entry.name, kind = "copy", original = entry,
            unpacked = entry.unpacked, stored = entry.stored,
            aligned = entry.aligned, packed = entry.packed,
        }
    end
    local replaced = {}
    local seen_override = {}
    local appended = {}
    local function skipped(name)
        return options ~= nil and options.skip_entry ~= nil and options.skip_entry(name)
    end
    for _, entry in ipairs(override.entries) do
        if not skipped(entry.name) then
            local lower = string.lower(entry.name)
            if seen_override[lower] then
                fail(ctx, "INTEGRITY", "PAZ override volume repeats an entry name")
            end
            seen_override[lower] = true
            local index = by_name[lower]
            if index ~= nil then
                local target = entries[index]
                if replaced[index] then
                    fail(ctx, "INTEGRITY", "PAZ override volume replaces one entry twice")
                end
                replaced[index] = true
                target.kind = "override"
                target.override = entry
                target.unpacked = entry.unpacked
                if role == "mov" then
                    target.stored = entry.stored
                    target.aligned = entry.aligned
                    target.packed = false
                else
                    target.stored = entry.unpacked
                    target.aligned = align8(entry.unpacked)
                    target.packed = false
                end
            else
                if role == "mov" then
                    if entry.packed or entry.stored ~= entry.unpacked then
                        fail(ctx, "UNSUPPORTED_INPUT", "Packed or truncated PAZ movie overrides are unsupported")
                    end
                    appended[#appended + 1] = {
                        name = entry.name, kind = "override", override = entry,
                        unpacked = entry.unpacked, stored = entry.stored,
                        aligned = entry.aligned, packed = false,
                    }
                else
                    appended[#appended + 1] = {
                        name = entry.name, kind = "override", override = entry,
                        unpacked = entry.unpacked, stored = entry.unpacked,
                        aligned = align8(entry.unpacked), packed = false,
                    }
                end
            end
        end
    end
    for _, entry in ipairs(appended) do
        entries[#entries + 1] = entry
    end
    if #entries == 0 then fail(ctx, "INTEGRITY", "PAZ archive has no entries") end
    local probe = build_index(ctx, entries, original.video_key)
    local index_size = buffer.len(probe)
    local position = 36 + index_size
    for _, entry in ipairs(entries) do
        entry.new_offset = position
        position += entry.aligned
    end
    if position > MAX_EXACT then fail(ctx, "BOUNDS", "PAZ output exceeds exact integer range") end
    local index = build_index(ctx, entries, original.video_key)
    if buffer.len(index) ~= index_size then
        fail(ctx, "INTEGRITY", "PAZ index length changed between layout passes")
    end
    local index_key = M.hex(ctx, scheme.index_key_hex)
    index = blowfish_block(ctx, index, index_key, false)
    index = xor_bytes(index, original.xor)
    local prefix = buffer.create(36 + index_size)
    buffer.copy(prefix, 0, original.header, 0, 32)
    buffer.writeu32(prefix, 32, bit32.bxor(index_size, original.xor * 0x01010101))
    buffer.copy(prefix, 36, index, 0, index_size)
    local output = ctx.create(output_path)
    output:write(0, prefix)
    for _, entry in ipairs(entries) do
        ctx.check_cancelled()
        if entry.kind == "copy" then
            copy_range(ctx, original_source, entry.original.offset, output, entry.new_offset, entry.aligned)
        elseif role == "mov" then
            convert_movie(ctx, role, scheme, original.video_key, override.video_key,
                override_source, entry.override, entry.name, entry.aligned,
                output, entry.new_offset)
        else
            local plain = decode_override_entry(ctx, override_source, role, scheme, entry.override)
            local encoded, aligned = encode_entry(ctx, role, scheme, entry.name, plain, original.xor)
            if aligned ~= entry.aligned or buffer.len(encoded) ~= entry.aligned then
                fail(ctx, "INTEGRITY", "PAZ entry encoded length disagrees with layout")
            end
            output:write(entry.new_offset, encoded)
        end
    end
    output:truncate(position)
    output:close()
    return { entries = #entries, size = position }
end

return M

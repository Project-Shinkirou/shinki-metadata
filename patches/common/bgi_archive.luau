local bgi = {}
local CHUNK = 1024 * 1024

function bgi.open(ctx, source)
    if source:size() < 16 then return nil end
    local header = source:read(0, 16)
    local magic = buffer.readstring(header, 0, 12)
    local name_size, record_size
    if magic == "PackFile    " then
        name_size, record_size = 0x10, 0x20
    elseif magic == "BURIKO ARC20" then
        name_size, record_size = 0x60, 0x80
    else
        return nil
    end

    local count = buffer.readu32(header, 12)
    local index_size = count * record_size
    local base = 16 + index_size
    if base > source:size() or index_size > 16 * CHUNK then
        ctx.fail("BOUNDS", "invalid BGI archive index size")
    end
    local index = source:read(16, index_size)
    local entries = {}
    for i = 1, count do
        local at = (i - 1) * record_size
        local name = buffer.readstring(index, at, name_size):match("^([^%z]+)")
        local offset = base + buffer.readu32(index, at + name_size)
        local size = buffer.readu32(index, at + name_size + 4)
        if not name or offset + size > source:size() then
            ctx.fail("BOUNDS", "invalid BGI archive entry")
        end
        entries[i] = { name = name, offset = offset, size = size }
    end
    return { source = source, header = header, index = index, entries = entries,
        name_size = name_size, record_size = record_size }
end

function bgi.replace(ctx, path, archive, replacements, additions, write_replacement)
    local count = #archive.entries + #additions
    local record_size, name_size = archive.record_size, archive.name_size
    local index = buffer.create(count * record_size)
    buffer.copy(index, 0, archive.index)
    local entries = table.clone(archive.entries)
    for _, file in ipairs(additions) do
        local at = #entries * record_size
        if #file.name >= name_size or file.name:find("%z") then
            ctx.fail("INVALID_REQUEST", "invalid new BGI entry name")
        end
        buffer.writestring(index, at, file.name)
        entries[#entries + 1] = { name = file.name, size = file.size }
    end

    local offset = 0
    for i, entry in ipairs(entries) do
        local at = (i - 1) * record_size + name_size
        local file = replacements[string.lower(entry.name)]
        local size = if file then file.size else entry.size
        if size > 0xffffffff or offset + size > 0xffffffff then
            ctx.fail("BOUNDS", "BGI archive exceeds its 32-bit data area")
        end
        buffer.writeu32(index, at, offset)
        buffer.writeu32(index, at + 4, size)
        offset += size
    end

    local output = ctx.create(path)
    buffer.writeu32(archive.header, 12, count)
    output:write(0, archive.header)
    output:write(16, index)
    local base = 16 + buffer.len(index)
    for i, entry in ipairs(entries) do
        ctx.check_cancelled()
        local file = replacements[string.lower(entry.name)]
        local output_offset = base + buffer.readu32(index, (i - 1) * record_size + name_size)
        if file then
            write_replacement(file, output, output_offset)
        else
            for part = 0, entry.size - 1, CHUNK do
                ctx.check_cancelled()
                output:write(output_offset + part,
                    archive.source:read(entry.offset + part, math.min(CHUNK, entry.size - part)))
            end
        end
    end
    output:close()
end

return bgi

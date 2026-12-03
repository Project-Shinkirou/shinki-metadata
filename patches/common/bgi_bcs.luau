local M = {}
local MAGIC = "BurikoCompiledScriptVer1.00\0"

function M.is_script(bytes)
    return buffer.len(bytes) >= #MAGIC and buffer.readstring(bytes, 0, #MAGIC) == MAGIC
end

function M.read(ctx, archive, entry)
    if entry.size < #MAGIC then return nil end
    local head = archive.source:read(entry.offset, #MAGIC)
    if M.is_script(head) then
        return archive.source:read(entry.offset, entry.size)
    end
    if buffer.readstring(head, 0, 15) == "DSC FORMAT 1.00" then
        local packed = archive.source:read(entry.offset, entry.size)
        local decoded = ctx.transform("decode-dsc-v1", packed)
        if M.is_script(decoded) then return decoded end
    end
    return nil
end

function M.cp932(ctx, raw)
    if not raw:find("[\128-\255]") then return raw end
    return ctx.encoding.decode(buffer.fromstring(raw), "cp932")
end

function M.rewrite(ctx, script, decode, translated)
    local refs = ctx.transform("bcs-string-references-v1", script)
    local body = buffer.readu32(refs, 0)
    local original = buffer.tostring(script)
    local size = buffer.len(script)
    local offsets, changes, tail = {}, {}, {}
    local supplied = {}

    local function append(operand, offset, value)
        local terminator = original:find("\0", offset + 1, true)
        if not terminator then ctx.fail("INTEGRITY", "unterminated BCS string") end
        local raw = original:sub(offset + 1, terminator - 1)
        value = value or decode(raw)
        if raw == value then return end
        if not offsets[value] then
            offsets[value] = size
            tail[#tail + 1] = value
            size += #value + 1
        end
        changes[operand] = offsets[value] - body
    end

    for _, row in ipairs(translated or {}) do
        local operand, value = table.unpack(row)
        supplied[operand] = true
        append(operand, body + buffer.readu32(script, operand), value)
    end
    for at = 4, buffer.len(refs) - 8, 8 do
        ctx.check_cancelled()
        local operand = buffer.readu32(refs, at)
        if not supplied[operand] then
            append(operand, buffer.readu32(refs, at + 4))
        end
    end
    if #tail == 0 then return nil end

    local result = buffer.create(size)
    buffer.copy(result, 0, script)
    local at = buffer.len(script)
    for _, value in ipairs(tail) do
        buffer.writestring(result, at, value)
        at += #value + 1
    end
    for operand, relative in pairs(changes) do
        buffer.writeu32(result, operand, relative)
    end
    return result
end

function M.configure(ctx, encoding)
    local config = ctx.create("config.toml")
    config:write(0, buffer.fromstring(string.format("[game]\nnls = %q\n", encoding)))
    config:close()
end

return M

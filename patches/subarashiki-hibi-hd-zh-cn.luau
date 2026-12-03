local supplement = {
    ["1-1_0710_dreamdel"] = "data01101.arc",
    ["2_0702_01-3"] = "data02999.arc",
}
local MESSAGE_CURSOR_OFFSET = 0x43B4

local function load_glyph_map(ctx)
    local table_text = ctx.load("common/subarashiki_hibi_hd_glyph_map.luau")
    local mapping = {}
    for encoded, unicode in table_text:gmatch("(%x+)\t(%x+)\n") do
        mapping[tonumber(encoded, 16)] = utf8.char(tonumber(unicode, 16))
    end
    return mapping
end

local function decode_glyphs(ctx, raw)
    local function decode(text)
        return ctx.encoding.decode(buffer.fromstring(text), "gbk")
    end
    local ok, text = pcall(decode, raw)
    if ok then return text end

    -- Some source strings contain a dangling lead byte before ASCII padding.
    local parts = {}
    local first, at = 1, 1
    while at <= #raw do
        local byte = raw:byte(at)
        if byte >= 0x81 and byte <= 0xFE then
            local trail = raw:byte(at + 1)
            if trail and trail >= 0x40 and trail <= 0xFE and trail ~= 0x7F then
                at += 2
                continue
            end
            parts[#parts + 1] = decode(raw:sub(first, at - 1))
            parts[#parts + 1] = utf8.char(0xFFFD)
            first = at + 1
        end
        at += 1
    end
    parts[#parts + 1] = decode(raw:sub(first))
    return table.concat(parts)
end

local function normalized_text(ctx, raw, mapping)
    local parts = {}
    for _, cp in utf8.codes(decode_glyphs(ctx, raw)) do
        parts[#parts + 1] = mapping[cp] or utf8.char(cp)
    end
    return table.concat(parts)
end

local function read_translation(ctx, binary, pe, vfs)
    local source = ctx.open("patch", "BGI_patch.exe")
    local executable = pe.parse(ctx, source, true)
    local section
    for _, item in ipairs(executable.sections) do
        if item.name == ".enigma1" then section = item end
    end
    ctx.check("Enigma VFS section", section ~= nil, "expected the HD translation resource carrier")

    local reader = binary.reader(ctx, source)
    local prefix = buffer.tostring(reader:bytes(section.offset, math.min(section.size, 4096)))
    local position = string.find(prefix, "EVB\0", 1, true)
    ctx.check("VFS header", position ~= nil, "missing Enigma Virtual Box header")

    local base = section.offset + position - 1
    local header_size = reader:u32le(base + 4)
    local total_size = reader:u64le(base + 0x30)
    ctx.check("VFS format",
        header_size == 0x40 and reader:u32le(base + 0x14) == 3
            and header_size + 4 <= total_size and base + total_size <= section.offset + section.size,
        "expected a bounded Enigma format-3 archive")
    local directory_length = reader:u32le(base + header_size)
    local directory_offset = base + header_size + 4
    local payload_offset = directory_offset + directory_length
    return vfs.directory(ctx, source, {
        directory_offset = directory_offset,
        directory_length = directory_length,
        payload_offset = payload_offset,
        payload_length = base + total_size - payload_offset,
    })
end

return {
    id = "subarashiki-hibi-hd-zh-cn",
    version = 5,
    title = "素晴らしき日々 HD 中文资源",
    apply = function(ctx)
        local binary = ctx.load("common/binary.luau")
        local pe = ctx.load("common/pe.luau")
        local vfs = ctx.load("common/enigma_vfs.luau")
        local bgi = ctx.load("common/bgi_archive.luau")
        local bcs = ctx.load("common/bgi_bcs.luau")
        local translation = read_translation(ctx, binary, pe, vfs)
        local replacements, assigned = {}, {}
        for _, file in ipairs(translation.files) do
            local key = string.lower(file.name)
            if replacements[key] then
                ctx.fail("UNSUPPORTED_INPUT", "duplicate translation resource")
            end
            replacements[key] = file
        end

        local glyph_map = load_glyph_map(ctx)
        local function decode_chinese(raw) return normalized_text(ctx, raw, glyph_map) end
        local function decode_japanese(raw) return bcs.cp932(ctx, raw) end
        for _, file in ipairs(translation.files) do
            local first = file.blocks[1]
            if first then
                local header = ctx.codec.aplib(translation.reader:bytes(first.offset, first.stored), first.size)
                if string.lower(file.name) == "scrmsg._bp" then
                    if first.size ~= file.size or first.size <= MESSAGE_CURSOR_OFFSET + 2
                        or buffer.readu16(header, MESSAGE_CURSOR_OFFSET) ~= 0x4690 then
                        ctx.fail("UNSUPPORTED_INPUT", "unexpected message cursor in the translation")
                    end
                    -- Keep the native CP932 down-arrow instead of the patched font's placeholder.
                    buffer.writeu16(header, MESSAGE_CURSOR_OFFSET, 0xA581)
                    file.normalized = header
                elseif bcs.is_script(header) then
                    local raw = buffer.create(file.size)
                    vfs.decode(ctx, translation, file, function(offset, bytes)
                        buffer.copy(raw, offset, bytes)
                    end)
                    file.normalized = bcs.rewrite(ctx, raw, decode_chinese)
                    if file.normalized then file.size = buffer.len(file.normalized) end
                end
            end
        end
        ctx.progress("转换剧本文字", 1, 1)
        local native = { ["bgi.exe"] = true }
        local archives = {}
        for _, entry in ipairs(ctx.list("source", "")) do
            local key = string.lower(entry.name)
            if entry.kind == "file" then
                if key:sub(-4) == ".arc" then
                    local archive = bgi.open(ctx, ctx.open("source", entry.name))
                    local replace, append = {}, {}
                    local scenario_bank = key:match("^data01[0-9]+%.arc$") ~= nil
                    for _, resource in ipairs(if archive then archive.entries else {}) do
                        local name = string.lower(resource.name)
                        if replacements[name] then
                            if assigned[name] then
                                ctx.fail("UNSUPPORTED_INPUT", "translation resource matches more than one original archive")
                            end
                            replace[name] = replacements[name]
                            assigned[name] = true
                        elseif scenario_bank then
                            local script = bcs.read(ctx, archive, resource)
                            local normalized = if script then bcs.rewrite(ctx, script, decode_japanese) else nil
                            if normalized then
                                replace[name] = { normalized = normalized, size = buffer.len(normalized) }
                            end
                        end
                    end
                    for name, destination in pairs(supplement) do
                        if archive and key == destination and replacements[name] then
                            if assigned[name] then
                                ctx.fail("UNSUPPORTED_INPUT", "additional translation resource already has an archive")
                            end
                            replace[name] = replacements[name]
                            append[#append + 1] = replacements[name]
                            assigned[name] = true
                        end
                    end
                    table.sort(append, function(a, b) return a.name < b.name end)
                    if next(replace) then
                        archives[#archives + 1] = {entry.name, replace, append}
                    else
                        ctx.copy("source", entry.name, entry.name)
                    end
                elseif key ~= "config.toml" and (native[key] or key:sub(-4) ~= ".exe") then
                    ctx.copy("source", entry.name, entry.name)
                end
            end
        end
        for name in pairs(replacements) do
            if not assigned[name] then
                ctx.fail("UNSUPPORTED_INPUT", "base edition is missing a translation resource location")
            end
        end

        local function write_replacement(file, output, base)
            if file.normalized then
                output:write(base, file.normalized)
                return
            end
            vfs.decode(ctx, translation, file, function(offset, bytes)
                output:write(base + offset, bytes)
            end)
        end
        for i, item in ipairs(archives) do
            local archive = bgi.open(ctx, ctx.open("source", item[1]))
            bgi.replace(ctx, item[1], archive, item[2], item[3], write_replacement)
            ctx.progress("写入汉化资源包", i, #archives)
        end
        bcs.configure(ctx, "utf8")
        ctx.load("common/bgi_noto_sc.luau").install(ctx)
        return {
            plugin_id = "ethornell-rs",
            configuration = { text_encoding = "utf8", font_path = "bgi-localized.ttf" },
        }
    end,
}

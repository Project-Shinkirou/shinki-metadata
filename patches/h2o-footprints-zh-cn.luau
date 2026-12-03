local substitutions = {
    ["・"] = "·", ["･"] = "·", ["♪"] = "*",
    ["´"] = "'", ["∀"] = "Ａ", ["∇"] = "▽",
    ["､"] = "、", ["ｧ"] = "ァ", ["ｯ"] = "ッ", ["ｲ"] = "イ",
    ["ｺ"] = "コ", ["ﾀ"] = "タ", ["ﾉ"] = "ノ", ["ﾖ"] = "ヨ",
    ["ﾗ"] = "ラ", ["ﾞ"] = "゛", ["ﾟ"] = "゜",
}

local function normalize_for_gbk(text)
    return text:gsub("[\194-\244][\128-\191]*", function(character)
        return substitutions[character] or character
    end)
end

local function recode_legacy_dialogue(ctx, script, name)
    local original = buffer.tostring(script)
    local pool = #original
    local start = 1
    local references, chunks, offsets = {}, {}, {}
    while true do
        local marker = original:find("\xFE\0", start, true)
        if not marker or marker > pool then break end
        start = marker + 1
        local record = marker - 1
        -- A line command ends with the absolute offset of its NUL-terminated text.
        if record + 20 <= pool and buffer.readu16(script, record + 4) == 0x10
            and buffer.readu16(script, record + 18) == 0xFE then
            local operand = record + 14
            local offset = buffer.readu32(script, operand)
            if offset >= record + 18 and offset < #original and original:byte(offset) == 0 then
                pool = math.min(pool, offset)
                references[#references + 1] = { operand, offset }
            end
        end
    end
    ctx.check(name, next(references) ~= nil, "expected a legacy BGI dialogue text pool")

    local size = #original
    for _, reference in ipairs(references) do
        local offset = reference[2]
        if offsets[offset] == nil then
            local terminator = original:find("\0", offset + 1, true)
            ctx.check(name, terminator ~= nil, "expected terminated legacy dialogue text")
            local raw = original:sub(offset + 1, terminator - 1)
            local japanese = ctx.encoding.decode(buffer.fromstring(raw), "cp932")
            local encoded = ctx.encoding.encode(normalize_for_gbk(japanese), "gbk")
            local destination = offset
            if buffer.len(encoded) > #raw then
                destination = size
                size += buffer.len(encoded) + 1
            end
            offsets[offset] = destination
            chunks[#chunks + 1] = { destination, encoded }
        end
    end

    local output = buffer.create(size)
    buffer.copy(output, 0, script)
    for _, chunk in ipairs(chunks) do
        local destination, encoded = table.unpack(chunk)
        buffer.copy(output, destination, encoded)
        buffer.writeu8(output, destination + buffer.len(encoded), 0)
    end
    for _, reference in ipairs(references) do
        local destination = offsets[reference[2]]
        if destination ~= reference[2] then buffer.writeu32(output, reference[1], destination) end
    end
    return output
end

local function write_scenario_archives(ctx, resource_root)
    local bgi = ctx.load("common/bgi_archive.luau")
    local archive = bgi.open(ctx, ctx.open(resource_root, "data060.arc"))
    local replacements = {}
    for _, entry in ipairs(archive.entries) do
        local name = entry.name:lower()
        -- These bundled bonus and staff scripts retain their original Japanese.
        if name:match("^startomake%d%d$") or name:match("^startstaff%d%d$") then
            ctx.check_cancelled()
            local compressed = archive.source:read(entry.offset, entry.size)
            local scenario = ctx.transform("decode-dsc-v1", compressed)
            local output = recode_legacy_dialogue(ctx, scenario, entry.name)
            replacements[name] = { size = buffer.len(output), bytes = output }
        end
    end
    for _, name in ipairs({ "data010.arc", "data060.arc" }) do
        bgi.replace(ctx, name, archive, replacements, {}, function(file, target, offset)
            target:write(offset, file.bytes)
        end)
    end
end
local packs = {
    { "syschn.arc", "system.arc" },
    { "prgchn.arc", "sysprg.arc" },
    { "data060.arc", "data010.arc" },
    { "grpchn.arc", "grpchn.arc" },
}

return {
    id = "h2o-footprints-zh-cn",
    version = 3,
    title = "H2O -Footprints in the Sand- 中文资源",
    apply = function(ctx)
        local resource_root = "patch"
        for _, pack in ipairs(packs) do
            if not ctx.exists("patch", pack[1]) then
                resource_root = "source"
                break
            end
        end
        local replaced = { ["config.toml"] = true }
        for _, pack in ipairs(packs) do
            local input = ctx.open(resource_root, pack[1])
            ctx.check(pack[1], buffer.tostring(input:read(0, 12)) == "PackFile    ",
                "expected a localized BGI PackFile resource archive")
            replaced[pack[1]] = true
            replaced[pack[2]] = true
        end
        local has_movie = ctx.exists(resource_root, "OP_CHN.mfl")
        if has_movie then replaced["op_chn.mfl"] = true end
        for _, entry in ipairs(ctx.list("source", "")) do
            local name = entry.name:lower()
            local is_launcher = name:sub(-4) == ".exe" and name ~= "bgi.exe"
            if entry.kind == "file" and not replaced[name] and not is_launcher then
                ctx.copy("source", entry.name, entry.name)
            end
        end
        for _, pack in ipairs(packs) do
            if pack[1] ~= "data060.arc" then
                ctx.copy(resource_root, pack[1], pack[1])
                if pack[1] ~= pack[2] then
                    ctx.copy(resource_root, pack[1], pack[2])
                end
            end
        end
        if has_movie then
            ctx.copy(resource_root, "OP_CHN.mfl", "OP_CHN.mfl")
        end
        write_scenario_archives(ctx, resource_root)
        ctx.load("common/bgi_noto_sc.luau").install(ctx)
        local configuration = ctx.create("config.toml")
        configuration:write(0, buffer.fromstring("[game]\nsystem_nls = \"gbk\"\nnls = \"gbk\"\n"))
        configuration:close()

        return {
            plugin_id = "ethornell-rs",
            configuration = { text_encoding = "gbk", font_path = "bgi-localized.ttf" },
        }
    end,
}


local gbk_substitutions = {
    ["â"] = "a", ["É"] = "E",
    ["♪"] = "＊", ["❤"] = "◆", ["・"] = "·",
    ["ﾎ"] = "ホ", ["ﾞ"] = "゛", ["ﾗ"] = "ラ", ["ｰ"] = "ー",
    ["､"] = "、", ["｡"] = "。", ["≪"] = "《", ["≫"] = "》",
}

local function encode_scenario(ctx, text)
    -- The script computes a full-width column from two bytes of scenario text.
    text = text:gsub("[\194-\244][\128-\191]*", function(character)
        return gbk_substitutions[character] or character
    end)
    local ok, bytes = pcall(ctx.encoding.encode, text, "gbk")
    if ok then return buffer.tostring(bytes) end
    for _, codepoint in utf8.codes(text) do
        local supported = pcall(ctx.encoding.encode, utf8.char(codepoint), "gbk")
        if not supported then
            ctx.fail("UNSUPPORTED_INPUT", string.format("unmapped scenario character U+%04X", codepoint))
        end
    end
    ctx.fail("UNSUPPORTED_INPUT", "unable to encode scenario text in GBK")
end

local excluded = {
    ["config.toml"] = true,
    ["data01098.arc"] = true,
    ["data02098.arc"] = true,
}

local function sheet(ctx, path)
    local input = ctx.open("patch", path)
    local text = ctx.encoding.decode(input:read(0, input:size()), "utf8"):gsub("^\239\187\191", "")
    local rows = {}
    for line in text:gmatch("[^\r\n]+") do
        local operand, address, count, value =
            line:match("^<%s*(%d+),%s*(%d+),%s*(%d+)>(.*)$")
        if not operand then
            ctx.fail("UNSUPPORTED_INPUT", "unrecognized BGIKit translation row")
        end
        rows[#rows + 1] = { tonumber(operand), tonumber(address), tonumber(count),
            (value:gsub("\\n", "\n")) }
    end
    return rows
end

local function match_script(ctx, script, original)
    if buffer.len(script) < 0x20 then
        return nil
    end
    local base = 0x1c + buffer.readu32(script, 0x1c)
    for _, row in ipairs(original) do
        local operand, address, count, expected = table.unpack(row)
        local start = base + address
        if base + operand + 4 > buffer.len(script) or start + count >= buffer.len(script)
            or buffer.readu32(script, base + operand) ~= address then
            return nil
        end
        local bytes = buffer.fromstring(buffer.readstring(script, start, count))
        local decoded, value = pcall(ctx.encoding.decode, bytes, "cp932")
        if not decoded or value ~= expected or buffer.readu8(script, start + count) ~= 0 then
            return nil
        end
    end
    return base
end

local function translated_rows(ctx, base, original, translation)
    if #translation ~= #original then
        ctx.fail("UNSUPPORTED_INPUT", "different translation row count")
    end
    local strings = {}
    for i, row in ipairs(translation) do
        local source = original[i]
        if row[1] ~= source[1] or row[2] ~= source[2] or row[3] ~= source[3] then
            ctx.fail("UNSUPPORTED_INPUT", "translation changes BCS source metadata")
        end
        strings[i] = {base + row[1], encode_scenario(ctx, row[4])}
    end
    return strings
end

return {
    id = "sakura-no-uta-zh-cn",
    version = 4,
    title = "サクラノ詩 中文剧本",
    apply = function(ctx)
        local bgi = ctx.load("common/bgi_archive.luau")
        local bcs = ctx.load("common/bgi_bcs.luau")
        local function decode_japanese(raw)
            return encode_scenario(ctx, bcs.cp932(ctx, raw))
        end
        local matched, sheets = {}, {}
        for _, entry in ipairs(ctx.list("patch", "Script")) do
            if entry.kind == "file" and string.sub(entry.name, -4) == ".txt" then
                sheets[string.lower(string.sub(entry.name, 1, -5))] = entry.name
            end
        end
        if not next(sheets) then ctx.fail("UNSUPPORTED_INPUT", "missing BGIKit translation sheets") end

        local function write_resource(file, output, offset)
            output:write(offset, file.bytes)
        end
        local applied = 0
        for _, entry in ipairs(ctx.list("source", "")) do
            local name = string.lower(entry.name)
            if entry.kind ~= "file" or excluded[name] or (name:sub(-4) == ".exe" and name ~= "bgi.exe") then
                continue
            end
            local changes, archive = {}, nil
            if name:match("^data01[0-9]+%.arc$") then
                archive = bgi.open(ctx, ctx.open("source", entry.name))
                if archive then
                    for _, resource in ipairs(archive.entries) do
                        ctx.check_cancelled()
                        local script = bcs.read(ctx, archive, resource)
                        if script then
                            local key = string.lower(ctx.encoding.decode(buffer.fromstring(resource.name), "cp932"))
                            local file, rows = sheets[key], nil
                            if file then
                                local original = sheet(ctx, "Script.JP/" .. file)
                                local base = match_script(ctx, script, original)
                                if base then
                                    rows = translated_rows(ctx, base, original, sheet(ctx, "Script/" .. file))
                                    matched[key] = true
                                end
                            end
                            local output = bcs.rewrite(ctx, script, decode_japanese, rows)
                            if output then
                                changes[string.lower(resource.name)] = { bytes = output, size = buffer.len(output) }
                            end
                        end
                    end
                end
            end
            if next(changes) then
                bgi.replace(ctx, entry.name, archive, changes, {}, write_resource)
                applied += 1
                ctx.progress("写入汉化剧本", applied, nil)
            else
                ctx.copy("source", entry.name, entry.name)
            end
        end
        for key, file in pairs(sheets) do
            if not matched[key] then
                ctx.fail("UNSUPPORTED_INPUT", "unable to bind translation sheet to a matching BCS: " .. file)
            end
        end
        bcs.configure(ctx, "gbk")
        ctx.load("common/bgi_noto_sc.luau").install(ctx)
        return {
            plugin_id = "ethornell-rs",
            configuration = { text_encoding = "gbk", font_path = "bgi-localized.ttf" },
        }
    end,
}

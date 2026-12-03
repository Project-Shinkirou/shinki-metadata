-- SPDX-License-Identifier: MIT OR Apache-2.0
-- Import resources from the matching launcher in the source game directory.

local releases = {
    { -- r38626
        archive = "GameData/data15.pack",
        archive_sha256 = "16634c967c0cea2e9c5c2baceb3d83830c4d130980d855ca408f5469d8f9cc2b",
        executable = "月に寄りそう乙女の作法.exe",
        launcher = "近月少女的礼仪_v1.21.exe",
        launcher_sha256 = "a72aa7af0c90f3b56a1d0020a1c25da82b323962f29135ea3c6a9d39e8f1ae86",
    },
    { -- r42516
        archive = "GameData/data16.pack",
        archive_sha256 = "1569085877e548fd11d3235bfb2b17afe5742e0a8824aa9e82711ea2f2de853a",
        executable = "月に寄りそう乙女の作法２.exe",
        launcher = "近月少女的礼仪2_FV_v1.0.exe",
        launcher_sha256 = "2d8fa17996a3ecf562c5ca1350c869939f2b80d290b7237acaab59f6a3137408",
    },
    { -- r58036
        archive = "GameData/data6.pack",
        archive_sha256 = "bcb9976dfd257f76db5aa0acc18c972f0308cf670ac588126abf0be06ae86c36",
        executable = "月に寄りそう乙女の作法2.1.exe",
        launcher = "近月少女的礼仪2.1_v1.1.exe",
        launcher_sha256 = "fe0d0ec1c68d9d9b67204ab532627b6f5b3b1040b434ee16469c8d887da87190",
    },
    { -- r58037
        archive = "GameData/data6.pack",
        archive_sha256 = "34b8f0d81c034d5112896098cc22344d47f3e2ae98bdf81490d9f628e2ef478e",
        executable = "月に寄りそう乙女の作法2.2.exe",
        launcher = "近月少女的礼仪2.2_v1.1.exe",
        launcher_sha256 = "e8dbc3554fdcc6bb82d556e5d5309eaddce2db0a27cbf59b347c0833ff6799d4",
    },
    { -- r47964
        archive = "GameData/data11.pack",
        archive_sha256 = "0f698f59ae4bba597865db1c9e0a31862f1e16ebc710fdbaeff3f8a0340479aa",
        executable = "乙女理論とその周辺.exe",
        launcher = "少女理论及其周边_v1.0.exe",
        launcher_sha256 = "ca5f800fd24e0ba79aa244a8189ec8d61264bec9b47a1c7dc15f940699a2a5e7",
    },
    { -- r58753
        archive = "GameData/Data6.pack",
        archive_sha256 = "fe55f2f93036285fe6b89d1edaf4edab914aaa2137d18d906c33d4c0847441a3",
        executable = "乙女理論とその後の周辺.exe",
        launcher = "少女理论及其之后的周边_FV_v1.0.exe",
        launcher_sha256 = "99f963cf70226fa28c266225d0dd063dccd2fd89b57ba47bd8c50279654caeea",
    },
}

local overlay_name = "zz-shinki-translation.pack"

local function join(directory, name)
    if directory == "" then
        return name
    end
    return directory .. "/" .. name
end

local function volume_name(name)
    return type(name) == "string"
        and string.find(name, "[/\\:]") == nil
        and (string.match(string.lower(name), "%.pack$")
            or string.match(string.lower(name), "%.pac$")) ~= nil
end

local function filepack_version(ctx, input)
    local size = input:size()
    ctx.check("FilePack footer", size > 28, "Archive has no index")
    local footer = input:read(size - 28, 28)
    local signature = buffer.readstring(footer, 0, 16)
    local supported = signature == "FilePackVer1.0\0\0"
        or signature == "FilePackVer2.0\0\0"
        or signature == "FilePackVer3.0\0\0"
        or signature == "FilePackVer3.1\0\0"
    local count = buffer.readu32(footer, 16)
    local offset = buffer.readu32(footer, 20) + buffer.readu32(footer, 24) * 4294967296
    ctx.check("FilePack index", supported and count > 0 and offset < size - 28,
        "Expected a supported FilePack archive with a bounded index")
end

local function feed_checksum(state, bytes)
    local low, high, first, second = state[1], state[2], state[3], state[4]
    local function packed_add(a, b)
        return (a % 65536 + b % 65536) % 65536
            + (math.floor(a / 65536) + math.floor(b / 65536)) % 65536 * 65536
    end
    for offset = 0, buffer.len(bytes) - 8, 8 do
        first = (first + 0x93a7) % 65536
        second = (second + 0xa357) % 65536
        local mask = first + second * 65536
        low = bit32.lrotate(packed_add(low, bit32.bxor(buffer.readu32(bytes, offset), mask)), 3)
        high = bit32.lrotate(packed_add(high, bit32.bxor(buffer.readu32(bytes, offset + 4), mask)), 3)
    end
    state[1], state[2], state[3], state[4] = low, high, first, second
end

local function finish_checksum(state)
    local function signed(value)
        return (value + 32768) % 65536 - 32768
    end
    return (signed(state[1]) * signed(state[2])
        + signed(math.floor(state[1] / 65536)) * signed(math.floor(state[2] / 65536))) % 4294967296
end

local function write_index(out, records, index_size, data_end, unicode_names)
    local trailer = if unicode_names then 1024 else 0
    local index, at = buffer.create(index_size + trailer + 28), 0
    local seed = 0
    if unicode_names then
        local initial = { 0, 0, 0, 0 }
        feed_checksum(initial, buffer.create(256))
        seed = bit32.band(finish_checksum(initial), 0x0fffffff)
    end
    for _, record in ipairs(records) do
        local name = record.name
        local length = if unicode_names then buffer.len(name) / 2 else #name
        buffer.writeu16(index, at, length)
        at += 2
        if unicode_names then
            local salt = bit32.band(bit32.bxor(length * length, length, 0x3e13, bit32.rshift(seed, 16), seed), 0xffff)
            local state = salt
            for unit = 0, length - 1 do
                state = (state * 8 + salt + unit) % 65536
                buffer.writeu16(index, at, bit32.bxor(buffer.readu16(name, unit * 2), state))
                at += 2
            end
        else
            for offset = 1, length do
                local key = (bit32.bxor(offset % 256, 250) + offset) % 256
                buffer.writeu8(index, at, bit32.bxor(string.byte(name, offset), key))
                at += 1
            end
        end
        buffer.writeu32(index, at, record.offset)
        buffer.writeu32(index, at + 8, record.size)
        buffer.writeu32(index, at + 12, record.size)
        if unicode_names then buffer.writeu32(index, at + 24, record.checksum) end
        at += if unicode_names then 28 else 24
    end
    at += trailer
    buffer.writestring(index, at, if unicode_names then "FilePackVer3.1\0\0" else "FilePackVer1.0\0\0")
    buffer.writeu32(index, at + 16, #records)
    buffer.writeu32(index, at + 20, data_end)
    out:write(data_end, index)
    out:close()
end

local function has_gbk_as_cp932(text)
    for line in string.gmatch(text, "[^\r\n]+") do
        local private_use, run, longest = false, 0, 0
        for _, point in utf8.codes(line) do
            if point >= 0xe000 and point <= 0xf8ff then private_use = true end
            if point >= 0xff61 and point <= 0xff9f then
                run += 1
                longest = math.max(longest, run)
            else
                run = 0
            end
        end
        if private_use and longest >= 4 then return true end
    end
    return false
end

local function write_launcher_overlay(ctx, input, destination, gbk_paths)
    ctx.check("QLIE text encoding list", gbk_paths == nil or type(gbk_paths) == "table", "Invalid GBK paths")
    gbk_paths = gbk_paths or {}
    for _, path in ipairs(gbk_paths) do
        ctx.check("QLIE text encoding path", type(path) == "string" and #path > 0, "Invalid GBK path")
    end
    local reader = ctx.load("common/silvana_vfs.luau")
    local entries, read, unicode_names = reader.open(ctx, input)
    local function legacy_marker(value)
        return ctx.encoding.decode(ctx.encoding.encode(value, "cp932"), "gbk")
    end
    local voice, speaker_open, speaker_close, alias = legacy_marker("％"),
        legacy_marker("【"), legacy_marker("】"), legacy_marker("＠")
    local function decode_gbk_script(text, is_script)
        local unicode = ctx.encoding.decode(text, "gbk")
        if not is_script then return unicode end
        -- Some launchers encode dialogue in GBK and keep CP932 reader markers.
        -- Interpret them only at native voice and speaker field boundaries.
        return (string.gsub(unicode, "[^\r\n]+", function(line)
            local indent, body = string.match(line, "^([ \t]*)(.*)$")
            local voice_name = string.sub(body, #voice + 1)
            if string.sub(body, 1, #voice) == voice and string.match(voice_name, "^[%w_]") then
                return indent .. "％" .. voice_name
            end
            if string.sub(body, 1, #speaker_open) == speaker_open
                and string.sub(body, -#speaker_close) == speaker_close
            then
                local name = string.sub(body, #speaker_open + 1, -#speaker_close - 1)
                name = string.gsub(name, alias, "＠")
                return indent .. "【" .. name .. "】"
            end
            return line
        end))
    end
    local out = ctx.create(destination)
    local records, position, index_size = {}, 0, 0
    local resources = { s = true, txt = true, dat = true, b = true, png = true, jpg = true, jpeg = true,
        bmp = true, ogv = true, ogg = true, wav = true, mp3 = true, ttf = true, otf = true }
    for _, entry in ipairs(entries) do
        local path = entry.path
        local extension = string.match(path, "%.([a-z0-9]+)$")
        if resources[extension] and not string.match(path, "^savedata/")
            and not string.match(path, "^script/dvdmediacheck/")
            and not string.match(path, "^script/mediacheck/")
        then
            if string.match(path, "^/") or string.find(path, ":", 1, true) then
                ctx.fail("PATH", "Absolute member in the launcher")
            end
            for part in string.gmatch(path .. "/", "(.-)/") do
                if part == "" or part == "." or part == ".." then
                    ctx.fail("PATH", "Invalid launcher resource path")
                end
            end
            local convert = false
            if extension == "s" or extension == "txt" or extension == "dat" then
                for _, configured in ipairs(gbk_paths) do
                    local pattern = string.lower(configured)
                    if path == pattern or (string.sub(pattern, -1) == "/" and string.sub(path, 1, #pattern) == pattern) then
                        convert = true
                        break
                    end
                end
            end
            local beginning = position
            local checksum = { 0, 0, 0, 0 }
            local function append(block)
                if unicode_names then feed_checksum(checksum, block) end
                out:write(position, block)
                position += buffer.len(block)
            end
            local text_resource = extension == "s" or extension == "txt" or path == "system/etc/game.dat"
                or path == "system/voice/voicedata.dat" or path == "system/font/fontdata.dat"
            if convert or text_resource then
                if entry.size > 16 * 1024 * 1024 then ctx.fail("BOUNDS", "QLIE text resource is too large") end
                local text, used = buffer.create(entry.size), 0
                read(entry, function(block)
                    buffer.copy(text, used, block)
                    used += buffer.len(block)
                end)
                local mark = if used >= 2 then buffer.readu16(text, 0) else 0
                local unicode
                if convert then
                    unicode = decode_gbk_script(text, extension == "s")
                elseif mark ~= 0xfeff then
                    local utf8, decoded = pcall(ctx.encoding.decode, text, "utf8")
                    if utf8 and string.find(decoded, "[\128-\255]") then
                        unicode = if string.sub(decoded, 1, 3) == "\239\187\191"
                            then string.sub(decoded, 4) else decoded
                    elseif not utf8 then
                        local cp932, legacy = pcall(ctx.encoding.decode, text, "cp932")
                        if not cp932 then
                            unicode = decode_gbk_script(text, extension == "s")
                        elseif extension == "s" and has_gbk_as_cp932(legacy) then
                            -- GBK can pass a strict CP932 decoder. A line of
                            -- misdecoded dialogue combines private-use glyphs
                            -- with a long run of half-width kana.
                            local ok, decoded_gbk = pcall(decode_gbk_script, text, true)
                            if ok then unicode = decoded_gbk end
                        end
                    end
                end
                if unicode ~= nil then
                    local native = ctx.encoding.encode(unicode, "utf16le")
                    text = buffer.create(2 + buffer.len(native))
                    buffer.writeu16(text, 0, 0xfeff)
                    buffer.copy(text, 2, native)
                    if buffer.len(text) > 16 * 1024 * 1024 then ctx.fail("BOUNDS", "QLIE text resource is too large") end
                end
                append(text)
            else
                read(entry, append)
            end
            if position >= 1024 * 1024 * 1024 then ctx.fail("BOUNDS", "QLIE overlay exceeds 1 GiB") end
            local name = if unicode_names then ctx.encoding.encode(path, "utf16le") else entry.raw
            records[#records + 1] = { name = name, offset = beginning,
                size = position - beginning, checksum = finish_checksum(checksum) }
            index_size += if unicode_names then 30 + buffer.len(name) else 26 + #name
        end
    end
    ctx.check("QLIE launcher resources", #records > 0 and index_size <= 16 * 1024 * 1024,
        "Launcher has no supported resource archive")
    write_index(out, records, index_size, position, unicode_names)
end

local function matched_release(ctx)
    local selected, selected_launcher
    for _, release in ipairs(releases) do
        if ctx.exists("source", release.launcher) then
            local launcher = ctx.open("source", release.launcher)
            if launcher:sha256() == release.launcher_sha256 and ctx.exists("source", release.archive) then
                local pack = ctx.open("source", release.archive)
                if pack:sha256() == release.archive_sha256 then
                    ctx.check("Unique QLIE release", selected == nil, "Keep one release per source directory")
                    filepack_version(ctx, pack)
                    selected, selected_launcher = release, launcher
                end
            end
        end
    end
    ctx.check("Supported QLIE release", selected ~= nil, "Select a supported game directory containing its original archive and localization launcher")
    return selected, selected_launcher
end

return {
    id = "qlie-silvana-cn",
    version = 1,
    title = "QLIE 简中汉化资源适配",
    apply = function(ctx)
        local release, launcher = matched_release(ctx)
        local directory = "GameData"
        local executable = release.executable
        local volumes = {}
        for _, entry in ipairs(ctx.list("source", directory)) do
            if entry.kind == "file" and volume_name(entry.name) then
                -- CrySirror mounts dataN first, then every named volume in
                -- lowercase lexical order. The overlay must be the last mount.
                ctx.check("QLIE overlay order", string.lower(entry.name) < overlay_name,
                    "An existing archive would mask or conflict with the translation overlay")
                table.insert(volumes, join(directory, entry.name))
            end
        end

        local copy = ctx.load("common/copy.luau")
        local destination = join(directory, overlay_name)
        ctx.mkdir(directory)
        write_launcher_overlay(ctx, launcher, destination)
        copy.files(ctx, "source", volumes)
        if executable then
            ctx.copy("source", executable, executable)
        end
        for _, entry in ipairs(ctx.list("source", "")) do
            local name = string.lower(entry.name)
            if entry.kind == "file" and name == "key.fkey" then
                ctx.copy("source", entry.name, entry.name)
            elseif entry.kind == "directory" and name == "dll" then
                for _, companion in ipairs(ctx.list("source", entry.name)) do
                    if companion.kind == "file" and string.lower(companion.name) == "key.fkey" then
                        copy.files(ctx, "source", {join(entry.name, companion.name)})
                    end
                end
            end
        end
        local function copy_movies(parent)
            for _, entry in ipairs(ctx.list("source", parent)) do
                if entry.kind == "directory" and string.lower(entry.name) == "movie" then
                    local movie = join(parent, entry.name)
                    copy.tree(ctx, "source", movie, movie, function(_, kind)
                        return kind == "directory" or kind == "file"
                    end)
                end
            end
        end
        copy_movies("")
        if directory ~= "" then
            copy_movies(directory)
        end
        return {
            plugin_id = "crysirror-qlie",
            configuration = {font_locale = "zh-Hans", mixed_resource_names = "true"},
        }
    end,
}

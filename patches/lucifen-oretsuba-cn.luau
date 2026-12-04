-- SPDX-License-Identifier: MIT OR Apache-2.0
-- Adapted from Tools/Research/lucifen-oretsuba-cn.luau in ShinkiEMU at 863f9389.
-- Copyright (c) 2026 Project-Shinkirou contributors (formerly AstraEngine contributors)
-- Replaces the retired ctx.lucifen_repack recipe. Select the directory that
-- contains SCRIPT_CHS/, SYS/ and DATA/ as the local patch input; use a new output
-- directory to keep the installed Windows translation and its saves separate.
local original = {
    {archive = "SCRIPT.LPK", directory = "SCRIPT_CHS", size = 8580821,
        sha256 = "578cd025c12d81bf094d99ece5ec87495b35143cc939e3136442fcd9b5505f3f"},
    {archive = "SYS.LPK", directory = "SYS", size = 115566688,
        sha256 = "d08649a4d11f923c912615737473ee96033872e7668ed1dd6ae7f04e29c72155"},
    {archive = "DATA.LPK", directory = "DATA", size = 208840794,
        sha256 = "0a51156efbf789bf5da1ec80412e6c1658a8b2ebc61e144401f89c2c576bbc9d"},
}
local launcher = {archive = "ORE_TUBA.EXE", size = 1101824,
    sha256 = "b269980423e9c85281046e358804b0d66d86001084bae23f5ac75b30ae9d8a4b"}
local untouched = {"BGM.LPK", "CHR.LPK", "PIC.LPK", "SE.LPK", "VOICE.LPK", launcher.archive}

local function source_files(ctx)
    local paths = {}
    for _, entry in ipairs(ctx.list("source", "")) do
        local key = entry.name:upper()
        if entry.kind == "file" then
            if paths[key] then ctx.fail("UNSUPPORTED_INPUT", "Ambiguous source file: " .. key) end
            paths[key] = entry.name
        end
    end
    return paths
end

local function fingerprint(ctx, paths, spec)
    local name = paths[spec.archive]
    ctx.check("Original release: " .. spec.archive, name ~= nil, "Missing original r2181 release file")
    local file = ctx.open("source", name)
    ctx.check("Original release: " .. spec.archive, file:size() == spec.size and file:sha256() == spec.sha256,
        "Expected the original r2181 release file: " .. spec.archive)
    return file
end

local function replacements(ctx, directory, archive)
    ctx.check("Translation folder: " .. directory, ctx.exists("patch", directory),
        "Select the installed Chinese translation folder as patch input (SCRIPT_CHS, SYS and DATA)")
    local result = {}
    for _, entry in ipairs(ctx.list("patch", directory)) do
        ctx.check_cancelled()
        local name = entry.name:lower()
        local path = directory .. "/" .. entry.name
        if entry.kind ~= "file" or not archive.names[name] or result[name] then
            ctx.fail("UNSUPPORTED_INPUT", "Unexpected or duplicate translation resource: " .. path)
        end
        local input = ctx.open("patch", path)
        if input:size() == 0 then ctx.fail("UNSUPPORTED_INPUT", "Empty translation resource: " .. path) end
        result[name] = {input = input, path = path}
    end
    return result
end

return {
    id = "lucifen-oretsuba-cn",
    version = 2,
    title = "我们没有翅膀汉化资源",
    apply = function(ctx)
        local lpk = ctx.load("common/lucifen_lpk.luau")
        local binary = ctx.load("common/binary.luau")
        local copy = ctx.load("common/copy.luau")
        local paths = source_files(ctx)
        fingerprint(ctx, paths, launcher)
        local script = lpk.open(ctx, fingerprint(ctx, paths, original[1]), paths[original[1].archive])
        local keys = lpk.mount_keys(ctx, lpk.bootstrap(ctx, script))
        local script_replacements = replacements(ctx, "SCRIPT_CHS", script)
        local init = script_replacements["gameinit.sob"]
        ctx.check("Chinese startup resources", init ~= nil and script_replacements["title.sob"] ~= nil
            and script_replacements["func_lib.sob"] ~= nil, "Expected translated gameinit.sob, title.sob and func_lib.sob")
        ctx.check("Chinese bootstrap size", init.input:size() <= 16 * 1024 * 1024, "Oversized translated gameinit.sob")
        local translated_keys = lpk.mount_keys(ctx, init.input:read(0, init.input:size()))
        for name, key in pairs(keys) do
            local translated = translated_keys[name]
            ctx.check("Archive mount: " .. name, translated ~= nil and key[1] == translated[1] and key[2] == translated[2],
                "Translated bootstrap does not preserve the original archive mount")
            translated_keys[name] = nil
        end
        ctx.check("Archive mounts", next(translated_keys) == nil, "Translated bootstrap adds an archive mount")
        lpk.rewrite(ctx, binary, script, script_replacements)

        for i = 2, #original do
            local spec = original[i]
            local key = keys[spec.archive:lower()]
            ctx.check("Archive mount: " .. spec.archive, key ~= nil, "Original bootstrap lacks this archive mount")
            local archive = lpk.open(ctx, fingerprint(ctx, paths, spec), paths[spec.archive], key)
            local members = replacements(ctx, spec.directory, archive)
            ctx.check("Translation resources: " .. spec.directory,
                if spec.directory == "DATA" then members["op1.mpg"] ~= nil and members["op2.mpg"] ~= nil else next(members) ~= nil,
                "The translation is missing system images or opening movies")
            lpk.rewrite(ctx, binary, archive, members)
        end
        local files = {}
        for _, name in ipairs(untouched) do
            ctx.check("Original resource: " .. name, paths[name] ~= nil, "Missing original release file: " .. name)
            table.insert(files, paths[name])
        end
        copy.files(ctx, "source", files)
        return {
            plugin_id = "shinki.emu.lucifen",
            configuration = {text_encoding = "gbk"},
            required_capabilities = 256,
        }
    end,
}

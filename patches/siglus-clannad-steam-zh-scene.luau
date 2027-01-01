-- SPDX-License-Identifier: MIT OR Apache-2.0
-- Edition-bound scene pack standardization for CLANNAD - Steam Edition (zh-Hans, r66916).
-- Renames SceneZH.pck to Scene.pck while explicitly preserving every other file
-- (including GameexeZH.dat, SiglusEngine_Steam.exe, key.toml if present, saves,
-- and all game assets). Contains no game data, translation files, or keys.
--
-- Note:
--   * In NewDirectory mode, the original Steam installation is left untouched.
--   * In InPlace mode, SceneZH.pck is backed up under .shinki/backup and can be
--     restored with `restore_latest`; while applied, launching the original
--     Steam SiglusEngine_Steam.exe directly expects SceneZH.pck.

local function pinned(ctx, root, path, size, hash)
    local input = ctx.open(root, path)
    ctx.check(path .. " size", input:size() == size, "Requires CLANNAD Steam Simplified Chinese (r66916)")
    ctx.check(path .. " SHA256", input:sha256() == hash, "Requires the pinned CLANNAD Steam Simplified Chinese edition (r66916)")
end

local function join(directory, name)
    if directory == "" then
        return name
    end
    return directory .. "/" .. name
end

local function resolve_child_case_insensitive(ctx, parent, name)
    local target = string.lower(name)
    local exact, folded = nil, nil
    for _, entry in ipairs(ctx.list("source", parent)) do
        if entry.name == name then
            exact = entry
        elseif string.lower(entry.name) == target then
            ctx.check("Directory entry", folded == nil, "Ambiguous case-insensitive path: " .. join(parent, name))
            folded = entry
        end
    end
    return exact or folded
end

return {
    id = "siglus-clannad-steam-zh-scene",
    version = 1,
    title = "CLANNAD（Steam 简体中文版）：场景包标准化（SceneZH.pck → Scene.pck）",
    apply = function(ctx)
        pinned(ctx, "source", "SiglusEngine_Steam.exe", 9570304,
            "116a1b6ab5902bb6dc49e25086b1ef6f07d941dbb090b497fb7a158e997dea2d")
        pinned(ctx, "source", "GameexeZH.dat", 15565,
            "9600ad98b166126a6867a755f26f3f1ba7f570194d9fb7e4b0c7e9f7e311cb3f")
        pinned(ctx, "source", "SceneZH.pck", 14186016,
            "65fe798ef89a8b019556b2cf87301355a97bb68aa9e1d9cfda42a8dd09b55e3a")

        local existing = resolve_child_case_insensitive(ctx, "", "Scene.pck")
        if existing ~= nil then
            ctx.fail("OUTPUT_EXISTS", "Root directory already contains " .. existing.name)
        end

        local pending = { "" }
        local copied = 0
        while #pending > 0 do
            ctx.check_cancelled()
            local current = table.remove(pending)
            if current ~= "" then
                ctx.mkdir(current)
            end
            for _, entry in ipairs(ctx.list("source", current)) do
                if current == "" then
                    local lower = string.lower(entry.name)
                    if lower == ".shinki" or entry.name == "shinki-patch-result.json" then
                        continue
                    end
                end
                local from = join(current, entry.name)
                local to = if current == "" and string.lower(entry.name) == "scenezh.pck" then "Scene.pck" else from
                if entry.kind == "directory" then
                    table.insert(pending, from)
                elseif entry.kind == "file" then
                    ctx.copy("source", from, to)
                    copied += 1
                    ctx.progress("标准化场景包与保留原文件", copied, nil)
                else
                    ctx.fail("UNSUPPORTED_INPUT", "Unsupported link or special file: " .. from)
                end
            end
        end

        -- Both siglus_rs and crysirror-siglus accept the standardized Scene.pck layout.
        return {
            plugin_id = "siglus_rs",
            configuration = {},
        }
    end,
}

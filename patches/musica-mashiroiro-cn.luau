-- Inject the Simplified Chinese ver 1.1 resource volumes into the original
-- Mashiro Iro Symphony PAZ archives using the standard Musica v1 layout.
-- The patch input directory must contain the extracted, plain-index volumes
-- from mashiroiro_chs_1_1.exe: bg1.dat, scr1.dat, st1.dat, sys1.dat, mov1.dat.
-- No launcher executable, texture override or private archive extension is used.
return {
    id = "musica-mashiroiro-cn",
    version = 1,
    title = "纯白交响曲 汉化资源注入",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        local paz = ctx.load("common/musica_paz.luau")

        local originals = {
            bg = { size = 438778564, sha256 = "1a343f5531ad8c24ca3407bd084b6b433300bb5595f0eb9bb1464695cc95c37e" },
            scr = { size = 6134556, sha256 = "638c5c40d0856105f21a8ac50cca3b6159e831a2361699db108eacfe28f8ee78" },
            st = { size = 536057900, sha256 = "b777857d5235a618b2f96dc05a1c886d0858d5b289861a8ada6a7579347aa524" },
            sys = { size = 28969548, sha256 = "63ad69d452d68b1838e57d0ed9564dcebc02cb5554a1a733c4c13fa902f9a47e" },
            mov = { size = 472859128, sha256 = "05f26c8398fec19910f484b7f94ac06443cdf59d76df8cf47ca30c772cb5ecb4" },
        }
        local overrides = {
            bg = { file = "bg1.dat", size = 18971300, sha256 = "29982b5b59737ef0baeef476472d85d27e1fa5abc7e2402d85d86fc45fd700e5" },
            scr = { file = "scr1.dat", size = 5554972, sha256 = "eeff01f4249b56dd24914cf1ef02f195d1645985e924985fca30a870869e4b89" },
            st = { file = "st1.dat", size = 7265980, sha256 = "2c7b9815db85cb5c9204a3f3f64ef775c22020ab1a473e81c216fd52b91773a5" },
            sys = { file = "sys1.dat", size = 13290372, sha256 = "81fca594f2e93d8063a2cc904d77e234c1a774bf868502742a0de7f74d0aea69" },
            mov = { file = "mov1.dat", size = 152648060, sha256 = "1a488c0526a63f7a0e450ebc4091ef6387235c2864a9a3fbd6a4ac014ab278e2" },
        }

        local exe = resources.check(ctx, "source", "mashiroiro.exe", 1126400,
            "05f51cfe00436c91c6a0102fb79d8e9d751b6ec88795b164b4640d953842f050")
        local original_sources = {}
        for role, expected in pairs(originals) do
            original_sources[role] = resources.check(ctx, "source", role .. ".dat", expected.size, expected.sha256)
        end

        local key_root = nil
        if ctx.exists("patch", "key.toml") then
            key_root = "patch"
        elseif ctx.exists("source", "key.toml") then
            key_root = "source"
        else
            ctx.fail("UNSUPPORTED_INPUT", "Musica key.toml is missing from the patch and source directories")
        end
        local key = paz.load_key(ctx, ctx.open(key_root, "key.toml"))

        local override_sources = {}
        for role, expected in pairs(overrides) do
            local root = nil
            if ctx.exists("patch", expected.file) then
                root = "patch"
            elseif ctx.exists("source", expected.file) then
                root = "source"
            else
                ctx.fail("UNSUPPORTED_INPUT", "Missing " .. expected.file
                    .. "; select a patch directory containing the extracted volumes from mashiroiro_chs_1_1.exe ver 1.1")
            end
            override_sources[role] = resources.check(ctx, root, expected.file, expected.size, expected.sha256)
        end

        local function skip_entry(name)
            local lower = string.lower(name)
            local base = string.match(lower, "[^\\/]+$") or lower
            return base == "thumbs.db" or lower == "sys.rar"
        end


        local order = { "bg", "scr", "st", "sys", "mov" }
        for i, role in ipairs(order) do
            ctx.check_cancelled()
            ctx.progress("注入汉化归档", i, #order)
            paz.inject(ctx, role, key, original_sources[role], override_sources[role], role .. ".dat",
                { skip_entry = skip_entry })
        end

        local shared = { "mashiroiro.exe", "bgm.dat", "se.dat", "voice.dat" }
        for i, path in ipairs(shared) do
            ctx.check_cancelled()
            ctx.copy("source", path, path)
            ctx.progress("复制共享资源", i, #shared + 1)
        end
        ctx.copy(key_root, "key.toml", "key.toml")
        ctx.progress("复制共享资源", #shared + 1, #shared + 1)

        ctx.load("common/musica_config.luau")(ctx, "mashiroiro")
        return {
            plugin_id = "shinki.emu.musica",
            configuration = {
                profile_file = "key.toml",
                script_encoding = "gbk",
                launch_mode = "direct",
                entry_script = "Scenario.sc",
            },
        }
    end,
}

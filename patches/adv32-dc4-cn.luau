-- Local data only. No translation launchers or native code are installed.
return {
    id = "adv32-dc4-cn",
    version = 1,
    title = "D.C.4：中文 MES 与界面安装",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "DC4.exe", 927232, "ff14196edfbf53dc03d78aaf0c0d76603ef7d9438ef541b47d6f0503a137a534")
        resources.check(ctx, "source", "Advdata/MES/start.mes", 19674, "88eba140c1cba9543a25aa9e1a6ca22db21fc06ac778a11712a407eeee6fbc3a")
        resources.check(ctx, "source", "Advdata/MES/config.mes", 44676, "70bfbc57879d78dd47fe91c43571312e1033e4535fa4ef1a72dd93eaf49fedab")
        resources.check(ctx, "patch", "patch/_dc4cn/core-files.tsv", 56712, "88879bb0d4670f5dd473225f213a380dcaf587f1d61ac6a0365cc18b2cba74a2")
        resources.check(ctx, "patch", "patch/_dc4cn/characters.bin", 4356, "25008e7200eaddb58bfa428a7f6183068ec1f84d8e0c3444e538b915c4204e51")
        resources.check(ctx, "patch", "patch/_dc4cn/sarasa-gothic-sc-bold.ttf", 22839132, "dda756bdc25a8481bb9a0546549640d7ea3d1cc29719eb8cdfff1a047c3d0291")
        resources.check(ctx, "patch", "patch/_dc4cn/FONT-LICENSE.txt", 4708, "9caccb70771a676613a8a9a9863f20c49c861383af99c1dd7cc354226b375832")
        local base = "patch/_dc4cn/"
        local manifest = ctx.open("patch", base .. "core-files.tsv")
        local data = buffer.tostring(manifest:read(0,manifest:size()))
        local patch, count = {}, 0
        for row in string.gmatch(data, "[^\r\n]+") do
            local file, sha = string.match(row, "^(_dc4cn/patch/AdvData/[^\t]+)\t([0-9a-f]+)$")
            if file then
                local dest = string.sub(file, #"_dc4cn/patch/" + 1)
                local key = string.lower(dest)
                if patch[key] or not (key:match("^advdata/mes/[^/]+%.mes$") or key:match("^advdata/grp/system/[^/]+%.crx$")) then
                    ctx.fail("UNSUPPORTED_INPUT","Unexpected or duplicate overlay path")
                end
                local path = "patch/" .. file
                ctx.check(path,ctx.open("patch",path):sha256()==sha,"DC4 patch file mismatch")
                patch[key] = path
                count += 1
            end
        end
        ctx.check("Overlay count",count==503,"Expected 478 scenarios and 25 UI images")
        local font = ctx.open("patch",base .. "sarasa-gothic-sc-bold.ttf")
        local mapping = ctx.open("patch",base .. "characters.bin")
        ctx.load("common/dc4_font.luau").install(ctx,font,mapping)
        ctx.copy("patch",base .. "FONT-LICENSE.txt","FONT-LICENSE.txt")
        local keep = resources.extensions({mes=true,crx=true,crm=true,pcm=true,pck=true,mpg=true,dat=true,cur=true,txt=true})
        copy.tree(ctx,"source","Advdata","Advdata",function(path,kind)
            if not keep(path,kind) then return false end
            local key = string.lower(path)
            if kind=="file" and patch[key] then
                ctx.copy("patch",patch[key],path)
                patch[key] = nil
                return false
            end
            return true
        end)
        ctx.check("Overlay coverage",next(patch)==nil,"Missing input resource")
        return {plugin_id="shinki.emu.adv32",configuration={font_file="dc4-display.ttf"}}
    end,
}

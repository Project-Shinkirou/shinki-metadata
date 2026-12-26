-- Local data only. No translation launchers or native code are installed.
return {
    id = "leaf-wa2-cn",
    version = 1,
    title = "白色相簿 2：本篇简体中文资源整合",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "WA2.exe", 1220608, "c395d93f74695d2bb7a4fb2fe30486a5d37715b4c30bf20451883569bba3990b")
        resources.check(ctx, "source", "script.pak", 4737168, "3445cf57d0c3b611380769a13745bde01e7557fd5467237a37d882be299f6d63")
        resources.check(ctx, "patch", "ck-gal.pak", 4851549, "8c52fd631008221216b983e005fb379dcaf1935355a504e1c2c88afdb4e1c7e0")
        resources.check(ctx, "patch", "fon.pak", 6779747, "4f6630ade3a2ae0c7326b2ae3f8aa5488871b2e9fc8eb5df128247c71e7198c0")
        local keep = resources.extensions({pak=true,ass=true})
        for _, f in ctx.list("source", "") do
            local name = string.lower(f.name)
            if name ~= "ck-gal.pak" and name ~= "fon.pak" and f.kind == "file" and keep(f.name, f.kind) then
                ctx.copy("source", f.name, f.name)
            end
        end
        copy.files(ctx, "patch", {"ck-gal.pak", "fon.pak"})
        if ctx.exists("patch", "grp") then
            copy.tree(ctx, "patch", "grp", "grp", resources.extensions({tga=true}))
        end
        if ctx.exists("source", "IC") then
            copy.tree(ctx, "source", "IC", "IC", keep)
        end
        return {plugin_id="whitealbum2-Android", configuration={script_bank="ck-gal", graphics_bank="grp"}}
    end,
}

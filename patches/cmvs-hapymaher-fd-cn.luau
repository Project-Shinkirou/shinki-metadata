-- Local data only. No translation launchers or native code are installed.
return {
    id = "cmvs-hapymaher-fd-cn",
    version = 1,
    title = "幸福噩梦 FD：中文脚本与界面资源",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "cmvs32.exe", 1737728, "9bc51d7f3f9170cb953b20d2b7cb7c2a1e7e7c6e0dd1e0dcb48969298dcf3646")
        resources.check(ctx, "source", "cmvs64.exe", 1192448, "3f3ff8e74027166b16f4e279ce63d3cbee71abf4a5629e3fded33141b3e3b44d")
        resources.check(ctx, "source", "data/pack/start.ps3", 1338, "9e4deb1b1c526d1abdee18fedbf7da622fc09a0e23550bc32e928146b6ba72f0")
        resources.check(ctx, "source", "data/pack/script.cpz", 5859253, "13f8699c9ca44cd43731526aaf0abb5166026c2248d028aadcdd0d80ebcd1ea6")
        resources.check(ctx, "patch", "mai/word.mai", 65536, "f7d717356ad8b7d1190b12199f6f40ee21dbb0552ff7c1c430ba3cf41c1cc638")
        return ctx.load("common/cmvs_mai.luau").install(ctx,241,70,"6e40acf265dc6f8adec4ae5c10611aef7d080b40079d0f2b8d78e0022becf236")
    end,
}

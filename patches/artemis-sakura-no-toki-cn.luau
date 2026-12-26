-- Local data only. No translation launchers or native code are installed.
return {
    id = "artemis-sakura-no-toki-cn",
    version = 1,
    title = "樱之刻：简体中文资源整合",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "sakuranotoki.exe", 5277912, "d1d82f8e517a44cfa612496262a3d26e08a4dbdc07a9dba19ef55dad6475fb9c")
        resources.check(ctx, "source", "sakuranotoki.pfs.010", 325936, "1d842ed07daa4abb865634d54f9562f516564c4b92cf11eb77e9f6cf7c33d802")
        resources.check(ctx, "patch", "sakuranotoki_chs.pfs.021", 772492953, "91ad94e2c6685c4bf8101c368d9481a5acba61e5eff456262fff970a67d3556d")
        resources.check(ctx, "patch", "sakuranotoki_chs.pfs.022", 1230492, "a7a7351c0764588b0369140e74f3b9a7355b308542f2468f3ee4aa4b78c2c035")
        resources.check(ctx, "patch", "sakuranotoki_chs.pfs.030", 2793389, "ef5c081452cc037be3265a2740ec60b7e53b3d2fbc51f5d3c5bfb785d98919d9")
        copy.files(ctx, "source", {
            "sakuranotoki.exe", "sakuranotoki.pfs", "sakuranotoki.pfs.000",
            "sakuranotoki.pfs.001", "sakuranotoki.pfs.002", "sakuranotoki.pfs.010",
        })
        -- The core enumerates numeric parts of the selected base automatically.
        for _, ext in { "021", "022", "030" } do
            ctx.copy("patch", "sakuranotoki_chs.pfs." .. ext, "sakuranotoki.pfs." .. ext)
        end
        copy.tree(ctx, "source", "movie", "movie", resources.extensions({dat=true}))
        copy.tree(ctx, "patch", "movie_chs", "movie_chs", resources.extensions({wmv=true}))
        return {plugin_id="art3m1s-core",configuration={archive="sakuranotoki.pfs"}}
    end,
}

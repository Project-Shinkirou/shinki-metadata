-- Local data only. No translation launchers or native code are installed.
return {
    id = "ig-kara-no-shojo-cn",
    version = 1,
    title = "壳之少女：汉化界面和片头",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "殻ノ少女.exe", 1527808, "a25419d8f8561b118b7bef863b8f5ec27941dc12708557a5e6b8f53718a4118e")
        resources.check(ctx, "source", "script.dat", 2029300, "6e7e21f334ab4e6fa481ab366fae9bcaf31f7ddbd0239ac07588b7aed7516887")
        resources.check(ctx, "patch", "system/cg_base.bmp", 1440056, "25189a0881afc99a109aba1a1af7f4145c5fa210029a6baa99c93028b87d3def")
        resources.check(ctx, "patch", "system/config_base.bmp", 1920056, "04bd3d4a68db4d2d11410d2562bc3b6b95d936bab26d952e776252f549cbb0f8")
        resources.check(ctx, "patch", "sh_opcn.mpg", 49887232, "84da7607ae37bc08396f200d85e169915fbeb81059216c8d3138e44cbaca9111")
        copy.files(ctx,"source",{"殻ノ少女.exe","bgm.dat","bmp.dat","chara.dat","script.dat","se.dat","system.dat","voice.dat"})
        copy.tree(ctx,"patch","system","system",resources.extensions({bmp=true}))
        ctx.copy("patch","sh_opcn.mpg","sh_opcn.mpg")
        ctx.copy("patch","sh_opcn.mpg","sh_op.mpg")
        return {plugin_id="shinki.emu.system-epsilon",configuration={}}
    end,
}

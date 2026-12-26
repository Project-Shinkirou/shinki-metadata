-- Local data only. No translation launchers or native code are installed.
return {
    id = "cmvs-hapymaher-cn",
    version = 1,
    title = "幸福噩梦：中文脚本与界面资源",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "cmvs32.exe", 1737216, "d5d329cb73dd80510259c0f6318feeef5b3224ccffd73f1e13e3fc93dfcc33aa")
        resources.check(ctx, "source", "cmvs64.exe", 1192448, "3f3ff8e74027166b16f4e279ce63d3cbee71abf4a5629e3fded33141b3e3b44d")
        resources.check(ctx, "source", "data/pack/start.ps3", 1315, "afea766208410ea1903ea803487372cebf79ea343bccfcc8bf86cb1184475168")
        resources.check(ctx, "source", "data/pack/script.cpz", 9266893, "ae25d8e3bd2a2f7539c81dafe0b6cba445c5c346c6c26f7702337e10a86ed103")
        resources.check(ctx, "patch", "mai/word.mai", 65536, "b17243120bf957df8da9ad85a4d7ac82b307bb11e2651300a3a7be16a2b028d7")
        return ctx.load("common/cmvs_mai.luau").install(ctx,151,110,"06548910237a8c623812be5d105caab104f17c82889131503d5ae3cb41ae74ae")
    end,
}

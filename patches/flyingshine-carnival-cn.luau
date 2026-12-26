-- Local data only. No translation launchers or native code are installed.
return {
    id = "flyingshine-carnival-cn",
    version = 1,
    title = "CARNIVAL：已安装汉化版资源",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "carnival.exe", 626688, "aef77ebbb62c4f2efa40c8aea13261da32fb8ca006975a0fa960d23d92613f58")
        resources.check(ctx, "source", "script.pd", 877203, "45c3c8dbb5db06bf2f0be5ca5d4793de6f56e5d5859ed323630682d81a10ea07")
        resources.check(ctx, "patch", "cg.pd", 194729096, "e0c8a9664c086655bcebbbb401bed5eaaa15cb789cce4407572169ff3e2e8543")
        copy.files(ctx,"source",{"carnival.exe","script.pd","bgm.pd","cgx.pd","se.pd","voice.pd","carnival.avi","carnival_op.avi"})
        ctx.copy("patch","cg.pd","cg.pd")
        return {plugin_id="shinki.emu.flyingshine-dsf", configuration={text_encoding="gbk"}}
    end,
}

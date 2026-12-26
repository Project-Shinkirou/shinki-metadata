-- Local data only. No translation launchers or native code are installed.
return {
    id = "cmvs-amatsutsumi-cn",
    version = 1,
    title = "天津罪：界面、影片与脚本导出",
    apply = function(ctx)
        local resources = ctx.load("common/patch_resources.luau")
        local copy = ctx.load("common/copy.luau")
        resources.check(ctx, "source", "cmvs32.exe", 1755136, "8b09e6b23e0eeaecccf6a584cb94720d239c00f177ed02036ab8845120d99197")
        resources.check(ctx, "source", "cmvs64.exe", 1216000, "dc74d2001387ae1aefbdc4204216de5ebb9d3896009280720c4e7a91b42d84f5")
        resources.check(ctx, "source", "data/pack/start.ps3", 1295, "14a5f200dc0c8dfc00cbc1c3293d09849fd4da060ecdc1d6cbced031691a4986")
        resources.check(ctx, "source", "data/pack/script.cpz", 6210473, "92b367e8c3d2791f1dd2ca8426581974fbb640d2766f2e82ab12383d2f5359e4")
        resources.check(ctx, "patch", "Pk/Scripts.pk", 7128702, "46d1c5b62f227e07c56fd63d1ab718f03f314b90e333e2d4c67f6b8f3c855a23")
        resources.check(ctx, "patch", "Pk/Graphic.pk", 68693164, "e681f35ee0b6d311ab7894338462b8f13258d6017c0603ec8a8e7d41d352b9dc")
        ctx.load("common/amatsutsumi_pk.luau").install(ctx)
        copy.files(ctx,"source",{"cmvs32.exe","cmvs64.exe","cmvs.cfg","initial.cfg","key.cfg"})
        for _,file in ctx.list("source","") do
            if file.kind=="file" and file.name:lower():match("^[%w_%-]+%.ico$") then
                ctx.copy("source",file.name,file.name)
            end
        end
        copy.tree(ctx,"source","data","data",resources.extensions({ogg=true,cpz=true,cur=true,ps3=true}))
        ctx.mkdir("data/video")
        for _,file in {"c1.cmv","c2.cmv","c3.cmv","c4.cmv","op.cmv","op2.cmv"} do
            ctx.copy("patch","Pk/"..file,"data/video/"..file)
        end
        return {plugin_id="crysirror-cmvs",configuration={nls="sjis"}}
    end,
}
